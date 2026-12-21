import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import { cert, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const projectId = 'health-tracker-ui-ola-2026';
const daysToKeep = 8;
const activityUnits = new Map([
  ['active_energy_burned', new Map([['kcal', 1], ['cal', .001], ['kj', 1 / 4.184]])],
  ['distance_walking_running', new Map([['m', 1], ['km', 1000], ['mi', 1609.344]])],
  ['flights_climbed', new Map([['count', 1]])],
  ['apple_exercise_time', new Map([['min', 1], ['minute', 1], ['minutes', 1], ['s', 1 / 60], ['sec', 1 / 60], ['h', 60]])],
]);
const types = new Set([
  'step_count', 'heart_rate', 'resting_heart_rate', 'sleep_analysis',
  ...activityUnits.keys(),
]);
const typeAliases = new Map([
  ['stepCount', 'step_count'],
  ['heartRate', 'heart_rate'],
  ['restingHeartRate', 'resting_heart_rate'],
  ['sleepAnalysis', 'sleep_analysis'],
  ['active_energy', 'active_energy_burned'],
  ['activeEnergyBurned', 'active_energy_burned'],
  ['distanceWalkingRunning', 'distance_walking_running'],
  ['flightsClimbed', 'flights_climbed'],
  ['appleExerciseTime', 'apple_exercise_time'],
  ['exerciseTime', 'apple_exercise_time'],
  ['exercise_time', 'apple_exercise_time'],
]);
const idPattern = /^healthkit:(?:aggregate:)?[a-z0-9_.:+-]{1,200}$/i;

class RequestError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function firebase() {
  const credential = JSON.parse(process.env.FIREBASE_ADMIN_SERVICE_ACCOUNT ?? '{}');
  if (credential.project_id !== projectId) {
    throw new Error('Firebase project is not configured.');
  }
  return getApps()[0] ?? initializeApp({ projectId, credential: cert(credential) });
}

function digest(value) {
  return createHash('sha256').update(value).digest('hex');
}

function matchesToken(hash, token) {
  return typeof hash === 'string' && /^[a-f0-9]{64}$/.test(hash) &&
    timingSafeEqual(Buffer.from(hash, 'hex'), Buffer.from(digest(token), 'hex'));
}

function normalizeBatch(body, now) {
  if (typeof body === 'string') {
    try {
      body = body.trim() ? JSON.parse(body) : undefined;
    } catch {
      throw new RequestError(400, 'Invalid HealthSync JSON.');
    }
  }
  // An empty connection check must authenticate without changing sync state.
  if (body == null) return null;
  if (typeof body !== 'object' || Array.isArray(body)) {
    throw new RequestError(400, 'Invalid HealthSync batch.');
  }
  if (Object.keys(body).length === 0) return null;
  const { metrics = [], workouts = [], deletions = [] } = body;
  if (![1, 2].includes(body.schema_version ?? 1) ||
      !Array.isArray(metrics) || !Array.isArray(workouts) ||
      !Array.isArray(deletions) || metrics.length + deletions.length > 20000) {
    throw new RequestError(400, 'Invalid HealthSync batch.');
  }
  if (metrics.length === 0 && workouts.length === 0 && deletions.length === 0) {
    return null;
  }
  const cutoff = now - daysToKeep * 86400000;
  const records = new Map();
  for (const point of metrics) {
    const type = typeAliases.get(point?.type) ?? point?.type;
    if (!types.has(type)) continue;
    const start = Date.parse(point.start_at);
    const end = Date.parse(point.end_at);
    const aggregate = typeof point.id === 'string' && point.id.startsWith('healthkit:aggregate:');
    const latestEnd = now + (aggregate ? 26 * 3600000 : 300000);
    if (!idPattern.test(point.id ?? '') || !Number.isFinite(start) ||
        !Number.isFinite(end) || end < start || start > now + 300000 || end > latestEnd ||
        !Number.isFinite(point.value) || point.value < 0 ||
        (type === 'sleep_analysis' && ![1, 2, 3, 4, 5].includes(point.value))) {
      continue;
    }
    if (end < cutoff) continue;
    const units = activityUnits.get(type);
    const scale = units?.get(String(point.unit).trim().toLowerCase());
    if (units && scale === undefined) continue;
    const value = point.value * (scale ?? 1);
    if (!Number.isFinite(value)) continue;
    records.set(point.id, {
      type, value, start, end,
      source: typeof point.source_name === 'string' ? point.source_name.slice(0, 100) : '',
    });
  }
  const deletedIds = deletions
    .filter((entry) => entry?.kind === 'metric' && idPattern.test(entry.id ?? ''))
    .map((entry) => entry.id);
  return { records, deletedIds, cutoff };
}

export default async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store');
  try {
    if (!['GET', 'POST', 'PUT', 'DELETE'].includes(req.method)) {
      res.setHeader('Allow', 'GET, POST, PUT, DELETE');
      throw new RequestError(405, 'Method not allowed.');
    }
    const token = /^Bearer ([^\s]+)$/i.exec(req.headers.authorization ?? '')?.[1];
    if (!token || token.length > 8192) throw new RequestError(401, 'Authorization required.');
    const app = firebase();
    const db = getFirestore(app);
    const collection = db.collection('purrPaceHealthSync');

    if (req.method === 'POST') {
      const match = /^pph_([a-f0-9]{64})\.([a-f0-9]{64})$/.exec(token);
      if (!match) throw new RequestError(401, 'Invalid sync token.');
      const now = Date.now();
      const batch = normalizeBatch(req.body, now);
      const ref = collection.doc(match[1]);
      const result = await db.runTransaction(async (transaction) => {
        const saved = (await transaction.get(ref)).data();
        if (!matchesToken(saved?.tokenHash, token)) {
          throw new RequestError(401, 'Invalid sync token.');
        }
        if (batch == null) return { ok: true, received: 0, duplicates: 0, deleted: 0 };
        const records = Object.fromEntries(
          Object.entries(JSON.parse(saved.recordsJson ?? "{}")).filter(([, point]) => point.end >= batch.cutoff),
        );
        let duplicates = 0;
        for (const [id, point] of batch.records) {
          if (Object.hasOwn(records, id)) duplicates++;
          records[id] = point;
        }
        let deleted = 0;
        for (const id of new Set(batch.deletedIds)) {
          if (Object.hasOwn(records, id)) {
            delete records[id];
            deleted++;
          }
        }
        const recordsJson = JSON.stringify(records);
        if (Buffer.byteLength(recordsJson) > 600000) {
          throw new RequestError(413, 'Too many recent measurements.');
        }
        transaction.set(ref, { recordsJson, syncedAt: now }, { merge: true });
        return { ok: true, received: batch.records.size, duplicates, deleted };
      });
      return res.status(200).json(result);
    }

    let user;
    try {
      user = await getAuth(app).verifyIdToken(token, true);
    } catch {
      throw new RequestError(401, 'Sign in to Purr & Pace.');
    }
    const owner = digest(user.uid);
    const ref = collection.doc(owner);
    if (req.method === 'PUT') {
      const uploadToken = `pph_${owner}.${randomBytes(32).toString('hex')}`;
      await ref.set({ tokenHash: digest(uploadToken) }, { merge: true });
      return res.status(200).json({ uploadToken });
    }
    if (req.method === 'DELETE') {
      await ref.delete();
      return res.status(204).end();
    }
    const saved = (await ref.get()).data();
    const cutoff = Date.now() - daysToKeep * 86400000;
    const records = Object.entries(JSON.parse(saved?.recordsJson ?? "{}"))
      .filter(([, point]) => point.end >= cutoff)
      .map(([id, point]) => ({ id, ...point }));
    return res.status(200).json({
      connected: Boolean(saved?.tokenHash),
      syncedAt: saved?.syncedAt ?? null,
      records,
    });
  } catch (error) {
    if (error instanceof RequestError) {
      return res.status(error.status).json({ error: error.message });
    }
    console.error('HealthSync request failed', error?.code ?? error?.name);
    return res.status(503).json({ error: 'HealthSync is unavailable.' });
  }
}

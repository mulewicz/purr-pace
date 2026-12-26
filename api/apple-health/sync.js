import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import { cert, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const projectId = 'health-tracker-ui-ola-2026';
import { daysToKeep, normalizeBatch, RequestError } from '../../server/health_batch.js';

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

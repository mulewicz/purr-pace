export const daysToKeep = 8;
const activityUnits = new Map([
  ['active_energy_burned', new Map([['kcal', 1], ['cal', .001], ['kj', 1 / 4.184]])],
  ['distance_walking_running', new Map([['m', 1], ['km', 1000], ['mi', 1609.344]])],
  ['flights_climbed', new Map([['count', 1]])],
  ['apple_exercise_time', new Map([['min', 1], ['minute', 1], ['minutes', 1], ['s', 1 / 60], ['sec', 1 / 60], ['h', 60]])],
]);
const types = new Set([
  'step_count', 'heart_rate', 'respiratory_rate', 'resting_heart_rate', 'sleep_analysis',
  ...activityUnits.keys(),
]);
const typeAliases = new Map([
  ['stepCount', 'step_count'],
  ['respiratoryRate', 'respiratory_rate'],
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

export class RequestError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const stages = new Map([
  ['asleep_unspecified', 1], ['asleep', 1], ['awake', 2],
  ['asleep_core', 3], ['asleep_deep', 4], ['asleep_rem', 5],
]);

function sleepStage(point) {
  // HealthySync sends duration in seconds. Only legacy category records use value as a stage.
  const label = point.metadata?.sleep_stage ?? point.metadata?.category_label;
  if (label != null) return stages.get(label);
  const category = point.metadata?.category_value;
  if (category != null) return Number(category);
  if (!point.unit || ['count', 'category'].includes(point.unit)) return point.value;
}

export function normalizeBatch(body, now) {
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
        !Number.isFinite(point.value) || point.value < 0) {
      continue;
    }
    if (end < cutoff) continue;
    const units = activityUnits.get(type);
    const scale = units?.get(String(point.unit).trim().toLowerCase());
    if (units && scale === undefined) continue;
    const value = type === 'sleep_analysis' ? sleepStage(point) : point.value * (scale ?? 1);
    if (type === 'sleep_analysis' && (end === start || ![1, 2, 3, 4, 5].includes(value))) continue;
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

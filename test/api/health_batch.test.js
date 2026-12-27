import test from 'node:test';
import assert from 'node:assert/strict';
import { normalizeBatch } from '../../server/health_batch.js';

const sample = {
  id: 'healthkit:abcd', type: 'sleep_analysis', value: 1800, unit: 'seconds',
  start_at: '2026-12-24T23:45:00+01:00', end_at: '2026-12-25T00:15:00+01:00',
};
function parse(fields) {
  return normalizeBatch({ metrics: [{ ...sample, ...fields }] },
    Date.parse('2026-12-25T12:00:00Z')).records.get(sample.id);
}

test('HealthySync sleep uses stage metadata and preserves the overnight interval', () => {
  for (const [i, sleep_stage] of ['asleep_unspecified', 'awake', 'asleep_core', 'asleep_deep', 'asleep_rem'].entries()) {
    const record = parse({ metadata: { sleep_stage } });
    assert.equal(record.value, i + 1);
    assert.equal(record.end - record.start, 1800000);
  }
  assert.equal(parse({ metadata: { category_value: '4' } }).value, 4);
  assert.equal(parse({ value: 3, unit: 'category' }).value, 3);
});

test('time in bed, unknown stages and short durations alone do not count as sleep', () => {
  for (const sleep_stage of ['in_bed', 'unknown', undefined]) {
    assert.equal(parse({ value: 3, metadata: { sleep_stage } }), undefined);
  }
});

test('respiratory readings retain fractional breaths per minute', () => {
  for (const type of ['respiratoryRate', 'respiratory_rate']) {
    const record = parse({ type, value: 14.5, unit: 'count/min' });
    assert.equal(record.type, 'respiratory_rate');
    assert.equal(record.value, 14.5);
  }
});

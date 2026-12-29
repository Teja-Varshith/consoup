import assert from 'node:assert/strict';
import { test } from 'node:test';
import { clean } from '../lib/ai.js';
import { makeHandler } from '../lib/handler.js';
import { billKey, parseBillKey } from '../lib/ids.js';
import * as real from '../lib/sources.js';

function setup({ explain, limit } = {}) {
  const docs = new Map();
  let calls = 0;
  const store = {
    async claim({ doc }) {
      const d = docs.get(doc);
      if (d?.status === 'ready') return { state: 'ready', data: d };
      if (d) return { state: 'working' };
      if (limit) return { state: 'limit' };
      docs.set(doc, { status: 'working' });
      return { state: 'claimed' };
    },
    async save(doc, data) { docs.set(doc, data); },
    async release(doc) { docs.delete(doc); },
  };
  const handler = makeHandler({
    verify: async (t) => { if (t !== 'good') throw new Error('no'); return 'u1'; },
    store,
    sources: { ...real, bill: async () => null },
    explain: explain ?? (async () => { calls++; await new Promise((r) => setTimeout(r, 20)); return { summary: 's' }; }),
    model: 'm',
  });
  const call = async (body, token = 'good') => {
    let out;
    const res = { status: (code) => ({ json: (data) => (out = { code, data }) }) };
    await handler({ method: 'POST', headers: { authorization: `Bearer ${token}` }, body }, res);
    return out;
  };
  return { call, docs, calls: () => calls };
}

test('writes once, then serves the saved copy', async () => {
  const s = setup();
  assert.equal((await s.call({ kind: 'article', id: '21A' })).code, 200);
  assert.equal((await s.call({ kind: 'article', id: '21A' })).code, 200);
  assert.equal(s.calls(), 1);
  assert.ok(s.docs.has('article-21A-v1'));
});
test('two readers at once cost one call', async () => {
  const s = setup();
  const codes = (await Promise.all([1, 2].map(() => s.call({ kind: 'article', id: '14' })))).map((r) => r.code);
  assert.deepEqual(codes.sort(), [200, 202]);
  assert.equal(s.calls(), 1);
});
test('a failure leaves nothing behind to block a retry', async () => {
  const s = setup({ explain: async () => { throw new Error('down'); } });
  assert.equal((await s.call({ kind: 'article', id: '14' })).code, 502);
  assert.equal(s.docs.size, 0);
});
test('refuses strangers, unknown ids and over-use', async () => {
  const s = setup({ limit: true });
  assert.equal((await s.call({ kind: 'article', id: '14' }, 'bad')).code, 401);
  assert.equal((await s.call({ kind: 'article', id: '9999' })).code, 404);
  assert.equal((await s.call({ kind: 'bill', id: '../../x' })).code, 404);
  assert.equal((await s.call({ kind: 'article', id: '14' })).code, 429);
});
test('bill keys survive a round trip', () => {
  const key = billKey({ billIntroducedInHouse: 'Rajya Sabha', billType: 'Government', billYear: 2026, billNumber: 'CIX' });
  assert.equal(key, 'rs-g-2026-CIX');
  assert.deepEqual(parseBillKey(key), { house: 'rs', type: 'g', year: 2026, number: 'CIX' });
});
test('model output is held to its shape', () => {
  const out = clean('article', { summary: 'A long enough summary here.', points: ['a', 5, ''], junk: 1 });
  assert.deepEqual(out, { summary: 'A long enough summary here.', points: ['a'], example: '' });
  assert.throws(() => clean('article', { summary: '' }));
});
test('a debate extract keeps speeches about the Bill only', () => {
  const talk = 'Sir, I rise to say that this is the change we have asked for and that the House is to have. '.repeat(6);
  const votes = 'Singh, Shri Ujjwal Raman Selja, Kumari Yadav, Shri Dinesh Chandra '.repeat(8);
  const all = Array(30).fill('Contents. ONE HUNDRED THIRTY-SECOND AMENDMENT BILL');
  all[14] = `THE CONSTITUTION (ONE HUNDRED THIRTY-SECOND AMENDMENT) BILL ${talk}`;
  all.fill(talk, 15, 20); all.fill(votes, 20, 28); all[28] = all[14];
  const out = real.debateExtract(all, 'THE CONSTITUTION (ONE HUNDRED AND THIRTY-SECOND AMENDMENT) BILL');
  assert.match(out, /I rise to say/);
  assert.doesNotMatch(out, /Ujjwal|Contents/);
  assert.equal(real.debateExtract(all, 'THE RAILWAYS BILL'), null);

  // Introduced, then notices on other matters, then debated.
  const day = Array(40).fill('Contents.');
  day[13] = `THE RAILWAYS BILL introduced ${talk}`;
  day.fill(`(iv) Need to build a school in Sivakasi. ${talk}`, 14, 20);
  day[20] = day[24] = `THE RAILWAYS BILL ${talk}`;
  day.fill(talk, 21, 24);
  assert.doesNotMatch(real.debateExtract(day, 'THE RAILWAYS BILL'), /school|introduced/);
});

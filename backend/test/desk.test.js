import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { fileDesk } from '../lib/desk-store.js';
import { makeDesk } from '../lib/desk.js';
import { check, copiedRun, strangeNames, readImage, readLink, readPage, shape, writeCards } from '../lib/feed.js';
import { article } from '../lib/sources.js';

const KEY = 'k'.repeat(24);
const SOURCE = 'The Supreme Court on Monday told every State to fill 1,250 vacant posts of judges in district courts within six months. The bench said that long delays hurt the right to a speedy trial for people in prison.';
const STORY = {
  headline: 'Top court sets deadline for filling judge posts',
  what: 'States have six months to appoint 1,250 district judges, after the Supreme Court said empty courtrooms slow down cases.',
  why: 'Slow trials affect the right to life and liberty.', category: 'courts', articles: ['Article 21', '999'],
};

function desk(story = STORY) {
  const dir = mkdtempSync(join(tmpdir(), 'desk-'));
  const store = fileDesk(join(dir, 'desk.json'), join(dir, 'cards.json'));
  const run = makeDesk({ store, article, key: KEY, reader: { write: (a, b) => writeCards(a, b, async () => ({ stories: [story] })) } });
  const call = async (body, key = KEY) => {
    let out;
    await run({ method: 'POST', headers: { 'x-desk-key': key }, body }, { status: (code) => ({ json: (d) => (out = { code, ...d }) }) });
    return out;
  };
  const cards = () => { try { return Object.values(JSON.parse(readFileSync(join(dir, 'cards.json'), 'utf8'))); } catch { return []; } };
  return { call, cards };
}
const add = { action: 'feed', type: 'text', text: SOURCE, name: 'A Paper' };

test('nothing reaches the app until it is approved, and the source text never does', async () => {
  const d = desk();
  assert.equal((await d.call(add)).added, 1);
  assert.equal(d.cards().length, 0);
  const [item] = (await d.call({ action: 'list' })).items;
  assert.deepEqual(item.card.articles, ['21']);
  assert.deepEqual(item.stop, []);
  assert.equal((await d.call({ action: 'publish', id: item.id })).code, 200);
  const [card] = d.cards();
  assert.equal(card.headline, STORY.headline);
  assert.equal(card.source, undefined);
  assert.match(card.date, /^\d{4}-\d\d-\d\d$/);
  await d.call({ action: 'remove', id: item.id });
  assert.equal(d.cards().length, 0);
});

test('match-up pairs are tidied, checked and published with the card', async () => {
  const pairs = [
    { term: 'Supreme Court', meaning: 'Set the six-month deadline.' },
    { term: 'States', meaning: 'Must appoint the judges' },
    { term: 'states', meaning: 'A second go at the same term' },
    { term: 'No meaning', meaning: '' },
  ];
  const d = desk({ ...STORY, pairs });
  await d.call(add);
  const [item] = (await d.call({ action: 'list' })).items;
  assert.deepEqual(item.card.pairs.map((p) => p.term), ['Supreme Court', 'States']);
  const wrong = [...item.card.pairs, { term: 'Courts', meaning: '99 of them' }];
  const saved = await d.call({ action: 'save', id: item.id, card: { ...item.card, pairs: wrong } });
  assert.match(saved.item.look.join(' '), /figure: 99\./);
  await d.call({ action: 'publish', id: item.id });
  assert.equal(d.cards()[0].pairs.length, 3);
  assert.deepEqual(shape({ pairs: [pairs[0]] }, () => true).pairs, []);
});

test('copied wording cannot be published, before or after going live', async () => {
  const copied = SOURCE.split('. ')[0];
  const d = desk({ ...STORY, what: copied });
  await d.call(add);
  const [item] = (await d.call({ action: 'list' })).items;
  assert.match(item.stop[0], /Too close/);
  assert.equal((await d.call({ action: 'publish', id: item.id })).code, 422);
  assert.equal((await d.call({ action: 'publish', id: item.id, card: { ...item.card, what: STORY.what } })).code, 200);
  assert.equal((await d.call({ action: 'save', id: item.id, card: { ...item.card, what: copied } })).code, 422);
  assert.equal(d.cards()[0].what, STORY.what);
});

test('the desk is shut without the key', async () => {
  const d = desk();
  assert.equal((await d.call({ action: 'list' }, 'wrong')).code, 401);
  assert.equal((await d.call({ action: 'constructor' })).code, 400);
});

test('figures that are not in the source are pointed out', () => {
  const card = shape({ ...STORY, what: 'There are 1250 posts and 77 courts.', sources: [{ name: 'P' }] }, () => true);
  assert.match(check(card, { source: SOURCE }).look.join(' '), /figure: 77\./);
  assert.equal(copiedRun(card, SOURCE), null);
});

test('opinion pieces do not become cards', async () => {
  const out = await writeCards({ text: SOURCE, source: { name: 'P' } }, () => true, async () => ({ stories: [{ ...STORY, opinion: true }, STORY] }));
  assert.equal(out.cards.length, 1);
  assert.equal(out.opinions, 1);
});

test('reads the article on a page and respects paywalls', () => {
  const para = `<p>${'The court heard the matter &amp; reserved its order. '.repeat(5)}</p>`;
  const page = (extra = '') => `<title>T</title><meta property="og:site_name" content="A Paper">${extra}<nav><p>${'Menu item here and there and more. '.repeat(3)}</p></nav><article>${para}${para}</article>`;
  const got = readPage(page(), 'www.a.in');
  assert.match(got.text, /matter & reserved/);
  assert.doesNotMatch(got.text, /Menu/);
  assert.equal(got.name, 'A Paper');
  assert.throws(() => readPage(page('<script type="application/ld+json">{"@type":"NewsArticle","isAccessibleForFree":"False"}</script>'), 'a.in'), /subscribers/);
});

test('links cannot reach private addresses, even by redirect', async () => {
  for (const u of ['http://127.0.0.1/', 'http://169.254.169.254/latest', 'http://[::1]/', 'file:///etc/passwd', 'http://localhost/']) await assert.rejects(readLink(u), { name: 'Error' }, u);
  const hop = async () => new Response(null, { status: 302, headers: { location: 'http://10.0.0.5/' } });
  await assert.rejects(readLink('http://93.184.216.34/', hop), /public web/);
  await assert.rejects(readLink('https://www.youtube.com/watch?v=x', hop), /Transcript/);
});

test('pictures are held to pictures', async () => {
  await assert.rejects(readImage('data:text/html;base64,AAAA'), /JPG/);
  const got = await readImage('data:image/png;base64,AAAA', async () => ({ text: SOURCE, paper: 'A Paper' }));
  assert.equal(got.name, 'A Paper');
});

test('names the source never used are pointed out', () => {
  const card = { headline: 'Minister Malkani opens a bridge', what: 'The bridge in Pune was opened by Rao. Officials said more will follow.', why: '' };
  assert.deepEqual(strangeNames(card, 'Minister Malcani and Mr Rao opened the bridge at Pune'), ['Malkani']);
  assert.match(check({ ...card, sources: [] }, { source: 'लोक सभा अध्यक्ष ने डाक टिकट जारी किया' }).look.join(), /Translated/);
});

test('a front page is refused, a story is read', async () => {
  const page = async () => new Response(`<title>T</title><article><p>${SOURCE}</p><p>${SOURCE}</p></article>`, { headers: { 'content-type': 'text/html' } });
  for (const p of ['', 'top-stories', 'news/india']) await assert.rejects(readLink(`http://93.184.216.34/${p}`, page), /front page/);
  for (const p of ['news/court-fills-many-judge-posts', 'story/123', 'page.aspx?id=4']) assert.ok((await readLink(`http://93.184.216.34/${p}`, page)).text);
});

test('a short AI limit tells the page how long to wait, a long one does not', async () => {
  for (const [wait, code] of [[12, 429], [3000, 502]]) {
    let out;
    const run = makeDesk({ store: {}, article, key: KEY, reader: { write: async () => { throw Object.assign(new Error('x'), { status: 429, wait }); } } });
    await run({ method: 'POST', headers: { 'x-desk-key': KEY }, body: add }, { status: (c) => ({ json: (d) => (out = { c, ...d }) }) });
    assert.equal(out.c, code);
    assert.equal(out.wait, code === 429 ? wait : undefined);
  }
});

test('one article makes one card, a pasted page can make several', async () => {
  const two = async () => ({ stories: [STORY, { ...STORY, headline: 'Another story altogether' }] });
  for (const most of [1, undefined]) assert.equal((await writeCards({ text: SOURCE, source: { name: 'P' }, most }, () => true, two)).cards.length, most ?? 2);
});

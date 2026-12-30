/** The editor's side: feed something in, look over the drafts, publish. Only a
 *  person's approval moves a card to where the app can read it. */
import { createHash, randomUUID, timingSafeEqual } from 'node:crypto';
import { CATEGORIES, check, Fixable, MAX_TEXT, readImage, readLink, shape, writeCards } from './feed.js';

const same = (a, b) => timingSafeEqual(...[a, b].map((s) => createHash('sha256').update(String(s)).digest()));
const today = (ms) => new Date(ms + 5.5 * 3600_000).toISOString().slice(0, 10); // India

export function makeDesk({ store, article, key, hasAi = true, now = Date.now, reader = {} }) {
  const read = { link: readLink, image: readImage, write: writeCards, ...reader };
  const hasArticle = (n) => !!article(n);

  const present = (d, others) => ({
    id: d.id, status: d.status, createdAt: d.createdAt, publishedAt: d.publishedAt ?? null, card: d.card,
    articleTitles: Object.fromEntries(d.card.articles.map((n) => [n, article(n)?.title ?? ''])),
    ...check(d.card, { source: d.source, others: others.filter((o) => o.id !== d.id).map((o) => o.card) }),
  });

  const actions = {
    async list() {
      const all = await store.list();
      return { categories: CATEGORIES, hasAi, items: all.map((d) => present(d, all)) };
    },

    async feed({ type, text, url, image, name }) {
      if (type !== 'blank' && !hasAi) throw new Fixable('The AI key is not set yet. Add AI_API_KEY, or write a card yourself.');
      const given = { name: String(name ?? '').trim().slice(0, 80), url: String(url ?? '').trim() };
      let got;
      if (type === 'blank') {
        got = null;
      } else if (type === 'link') {
        got = await read.link(given.url);
      } else if (type === 'image') {
        got = await read.image(image);
      } else if (type === 'text' || type === 'transcript') {
        const body = String(text ?? '').trim();
        if (body.length < 80) throw new Fixable('Paste a little more text.');
        if (body.length > MAX_TEXT) throw new Fixable('That is too long for one go.');
        got = { text: body, name: '' };
      } else throw new Fixable('Choose what you are adding.');

      const source = { name: given.name || got?.name || '', url: got?.url || given.url };
      const { cards, opinions } = got
        ? await read.write({ text: got.text, source, most: type === 'link' ? 1 : 8 }, hasArticle)
        : { cards: [shape({ sources: [source] }, hasArticle)], opinions: 0 };
      for (const card of cards) {
        await store.put({ id: randomUUID(), status: 'draft', createdAt: now(), card, source: got?.text.slice(0, MAX_TEXT) ?? '' });
      }
      return { added: cards.length, opinions };
    },

    async save({ id, card }) {
      const d = await find(id);
      const next = { ...d, card: shape(card, hasArticle) };
      await store.put(next);
      // A correction to something readers can already see must pass the same checks.
      if (d.status === 'published') await release(next);
      return { item: present(next, await store.list()) };
    },

    async publish({ id, card }) {
      const d = await find(id);
      await release({ ...d, card: shape(card ?? d.card, hasArticle) });
      return { ok: true };
    },

    /** Takes a published card out of the app, or throws a draft away. */
    async remove({ id }) {
      await find(id);
      await store.unpublish(id);
      await store.drop(id);
      return { ok: true };
    },
  };

  async function find(id) {
    const d = typeof id === 'string' && /^[0-9a-f-]{36}$/.test(id) && (await store.get(id));
    if (!d) throw new Fixable('That card is no longer here. Refresh the page.');
    return d;
  }

  async function release(d) {
    const { stop } = check(d.card, { source: d.source });
    if (stop.length) throw new Fixable(stop[0]);
    const publishedAt = d.publishedAt ?? now();
    const { headline, what, why, category, articles, sources, pairs = [] } = d.card;
    await store.publish(d.id, { headline, what, why, category, articles, sources, pairs, date: today(publishedAt), publishedAt });
    await store.put({ ...d, status: 'published', publishedAt });
  }

  return async function handler(req, res) {
    const send = (code, body) => res.status(code).json(body);
    if (req.method !== 'POST') return send(405, { error: 'POST only' });
    if (!key || key.length < 20) return send(503, { error: 'DESK_KEY must be set, with at least 20 characters.' });
    if (!same(req.headers['x-desk-key'] ?? '', key)) return send(401, { error: 'Wrong desk key.' });
    const { action, ...rest } = req.body ?? {};
    if (!Object.hasOwn(actions, action ?? '')) return send(400, { error: 'Unknown action.' });
    try {
      return send(200, await actions[action](rest));
    } catch (e) {
      if (e instanceof Fixable) return send(422, { error: e.message });
      console.error('desk', action, e.message);
      if (e.status === 401) return send(502, { error: 'The AI service refused the key. Check AI_API_KEY.' });
      if (e.status === 413) return send(422, { error: 'That is too long for your AI plan. Paste half of it at a time.' });
      if (e.status === 429) {
        // A short wait is the limit for a minute, and the page sits it out. A long one is the limit for the day.
        const wait = e.wait || 30;
        if (wait <= 90) return send(429, { error: 'The AI service is busy. Try again in a minute.', wait });
        return send(502, { error: `The AI limit is used up for now. Try again in about ${Math.ceil(wait / 60)} minutes.` });
      }
      return send(502, { error: 'That did not work. Try again in a moment.' });
    }
  };
}

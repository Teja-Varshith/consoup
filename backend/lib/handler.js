import { articleDoc, billDoc, billStage, debateDoc, parseBillKey } from './ids.js';

const LOCK_MS = 75_000;
const PER_READER = Number(process.env.DAILY_PER_READER || 25);
const PER_DAY = Number(process.env.DAILY_TOTAL || 800);

/** Finds what is being asked about. Clients send an id, never text: nobody can
 *  use this endpoint, or the key behind it, to ask the model something else. */
async function resolve(kind, id, sources) {
  if (kind === 'article') {
    const a = sources.article(id);
    return a && { doc: articleDoc(id), read: async () => ({ text: `Article ${id}. ${a.title}\n${a.description}` }) };
  }
  const parts = parseBillKey(id);
  if (!parts || !['bill', 'debate'].includes(kind)) return null;
  const r = await sources.bill(id, parts);
  if (!r) return null;
  return kind === 'bill'
    ? { doc: billDoc(id, billStage(r)), read: async () => { const text = await sources.billText(r); return text && { text }; } }
    : { doc: debateDoc(id), read: () => sources.debateText(r) };
}

/** Saved answer if there is one; otherwise writes it once, for everybody. */
export function makeHandler({ verify, store, sources, explain, model, now = Date.now }) {
  return async function handler(req, res) {
    const send = (code, body) => res.status(code).json(body);
    if (req.method !== 'POST') return send(405, { error: 'POST only' });
    const token = /^Bearer (.+)$/.exec(req.headers.authorization ?? '')?.[1];
    const uid = token && (await verify(token).catch(() => null));
    if (!uid) return send(401, { error: 'sign-in needed' });

    const { kind, id } = req.body ?? {};
    if (typeof kind !== 'string' || typeof id !== 'string' || id.length > 40) return send(400, { error: 'bad request' });

    let target;
    try {
      target = await resolve(kind, id, sources);
    } catch (e) {
      console.error('resolve', kind, id, e.message);
      return send(502, { error: 'source unavailable' });
    }
    if (!target) return send(404, { error: 'nothing by that id' });

    const day = new Date(now()).toISOString().slice(0, 10);
    const claim = await store.claim({ doc: target.doc, uid, day, now: now(), lockMs: LOCK_MS, perReader: PER_READER, perDay: PER_DAY });
    if (claim.state === 'ready') return send(200, claim.data);
    if (claim.state === 'working') return send(202, { status: 'working' });
    if (claim.state === 'limit') return send(429, { error: 'daily limit reached' });

    try {
      const source = await target.read();
      if (!source) {
        await store.release(target.doc);
        return send(422, { error: 'no readable source text' });
      }
      const data = { status: 'ready', kind, id, ...(await explain(kind, source.text)), model, createdAt: now() };
      if (source.url) data.sourceUrl = source.url;
      await store.save(target.doc, data);
      return send(200, data);
    } catch (e) {
      console.error('explain', target.doc, e.message);
      await store.release(target.doc).catch(() => {});
      return send(502, { error: 'could not write it just now' });
    }
  };
}

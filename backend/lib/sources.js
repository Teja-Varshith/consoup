import { readFileSync } from 'node:fs';
import { extractText, getDocumentProxy } from 'unpdf';
import { billKey } from './ids.js';

const SANSAD = 'https://sansad.in';
let corpus;

export function article(number) {
  corpus ??= new Map(
    JSON.parse(readFileSync(new URL('../data/constitution.json', import.meta.url), 'utf8')).map((a) => [a.article, a]),
  );
  const a = corpus.get(number);
  return a?.description ? a : null;
}

export async function bill(key, { number, year }) {
  const q = new URLSearchParams({ page: 1, size: 50, locale: 'en', billNumber: number, billYear: year });
  const res = await fetch(`${SANSAD}/api_rs/legislation/getBills?${q}`, { signal: AbortSignal.timeout(15_000) });
  if (!res.ok) throw new Error(`sansad answered ${res.status}`);
  const matches = (await res.json()).records.filter((r) => billKey(r) === key);
  // The register lists some Bills twice; the row with more filled in is newer.
  const filled = (r) => Object.values(r).filter((v) => v != null).length;
  return matches.sort((a, b) => filled(b) - filled(a))[0] ?? null;
}

async function pages(url) {
  // Only ever Parliament's own files, whatever the register says.
  const u = new URL(url);
  if (u.protocol !== 'https:' || u.hostname !== 'sansad.in') throw new Error('unexpected file host');
  const res = await fetch(u, { signal: AbortSignal.timeout(25_000) });
  if (!res.ok) throw new Error(`file answered ${res.status}`);
  const pdf = await getDocumentProxy(new Uint8Array(await res.arrayBuffer()));
  return (await extractText(pdf, { mergePages: false })).text;
}

/** The Bill's own statement of why, then as much of its text as fits. */
export function billExtract(text, limit = 16_000) {
  const flat = text.replace(/\s+/g, ' ');
  const at = flat.search(/STATEMENT OF OBJECTS AND REASONS/i);
  const why = at < 0 ? '' : flat.slice(at, at + 7_000);
  const body = at < 0 ? flat : flat.slice(0, at);
  return `${why}\n\nTEXT OF THE BILL:\n${body.slice(0, limit - why.length)}`;
}

export async function billText(r) {
  const file = r.billPassedInBothHousesFile || r.billIntroducedFile;
  if (!file) return null;
  let text = (await pages(file)).join('\n');
  // The text as passed leaves out why the Bill was brought; the first one says.
  if (r.billIntroducedFile && file !== r.billIntroducedFile) {
    const first = (await pages(r.billIntroducedFile).catch(() => [])).join(' ').replace(/\s+/g, ' ');
    const at = first.search(/STATEMENT OF OBJECTS AND REASONS/i);
    if (at >= 0) text += '\n' + first.slice(at);
  }
  return text.replace(/\s/g, '').length < 400 ? null : `${r.billName}\n${billExtract(text)}`;
}

const words = (s) =>
  s.toUpperCase().replace(/[^A-Z]+/g, ' ').replace(/\b(THE|AND|OF|BILL)\b/g, ' ').replace(/ +/g, ' ').trim();

/** Notices on local matters: "(xii) Need to set up a school in…". */
const isNotice = (page) => /\([ivxl]+\)\s+(Need|Regarding)\b/.test(page);

/** A page of somebody speaking in English: not a vote list, not the text of an
 *  amendment, not Hindi (which these files give back as broken glyphs). */
export function isSpeech(page) {
  const latin = page.match(/[A-Za-z ]/g)?.length ?? 0;
  if (page.length < 300 || latin < page.length * 0.8) return false;
  if (/Page \d+,\s*(for|after|line)/i.test(page)) return false;
  if (isNotice(page)) return false;
  return (page.match(/\b(the|that|to|is|we|this|have)\b/g)?.length ?? 0) > page.length / 90;
}

/** Samples evenly across the pages of a sitting on which a Bill was debated. */
export function debateExtract(all, name, limit = 20_000) {
  const title = words(name);
  // The first pages are the contents list, which names every Bill.
  const named = all.flatMap((t, i) => (i > 12 && words(t).includes(title) ? [i] : []));
  // A Bill may be introduced and then debated on the same day, with members'
  // written notices in between. The debate is what comes after those.
  const notices = all.flatMap((t, i) => (i > named[0] && i < named.at(-1) && isNotice(t) ? [i] : []));
  const hits = named.filter((i) => i > (notices.at(-1) ?? -1));
  if (!hits.length) return null;
  // A long debate can go dozens of pages without saying the full title.
  let last = hits[0];
  for (const h of hits) if (h - last <= 80) last = h;
  const speech = all.slice(hits[0], last + 1).map((t) => t.replace(/\s+/g, ' ').trim()).filter(isSpeech);
  if (speech.length < 2) return null;
  const count = Math.min(speech.length, Math.floor(limit / 900));
  const each = Math.floor(limit / count);
  return Array.from({ length: count }, (_, i) => speech[Math.floor((i * speech.length) / count)].slice(0, each)).join('\n…\n');
}

export async function debateText(r) {
  const [y, m, d] = (r.billPassedInLSDate ?? '').slice(0, 10).split('-').map(Number);
  if (!y || !d) return null;
  const lokSabha = y > 2024 || (y === 2024 && m >= 6) ? 18 : y > 2019 || (y === 2019 && m >= 6) ? 17 : 16;
  const res = await fetch(
    `${SANSAD}/api_ls/debate/text-of-debate?loksabha=${lokSabha}&sessionNo=&debateDate=${m}/${d}/${y}&locale=en`,
    { signal: AbortSignal.timeout(15_000) },
  );
  if (!res.ok) return null;
  const { pdfUrl } = await res.json();
  if (!pdfUrl) return null;
  const extract = debateExtract(await pages(pdfUrl), r.billName.replace(/,?\s*\d{4}\s*$/, ''));
  return extract && { text: `${r.billName}\n${extract}`, url: pdfUrl };
}

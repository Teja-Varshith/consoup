/** Bump when a prompt or the corpus changes enough to rewrite every summary.
 *  Must match `summaryVersion` in lib/ai/explanation.dart. */
export const VERSION = 'v1';

const BILL = /^(ls|rs)-(g|p)-(\d{4})-([0-9A-Za-z]{1,12})$/;

/** 'ls-g-2026-185' -> its parts, or null. */
export function parseBillKey(key) {
  const m = BILL.exec(key ?? '');
  return m && { house: m[1], type: m[2], year: Number(m[3]), number: m[4] };
}

export function billKey(r) {
  const house = /rajya/i.test(r.billIntroducedInHouse ?? '') ? 'rs' : 'ls';
  const type = /private/i.test(r.billType ?? '') ? 'p' : 'g';
  return `${house}-${type}-${r.billYear}-${String(r.billNumber).trim()}`;
}

/** The passed text differs from the introduced one, so each is its own summary. */
export function billStage(r) {
  return r.billPassedInBothHousesFile ? 'passed' : 'introduced';
}

export const articleDoc = (n) => `article-${n}-${VERSION}`;
export const billDoc = (key, stage) => `bill-${key}-${stage}-${VERSION}`;
export const debateDoc = (key) => `debate-${key}-${VERSION}`;

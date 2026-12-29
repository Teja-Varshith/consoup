import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';

/** Firestore: `desk` is private, `cards` is what the app reads. */
export function cloudDesk(db) {
  const desk = db.collection('desk');
  const cards = db.collection('cards');
  return {
    list: async () => (await desk.orderBy('createdAt', 'desc').limit(150).get()).docs.map((d) => d.data()),
    get: async (id) => (await desk.doc(id).get()).data(),
    put: (d) => desk.doc(d.id).set(d),
    drop: (id) => desk.doc(id).delete(),
    publish: (id, card) => cards.doc(id).set(card),
    unpublish: (id) => cards.doc(id).delete(),
  };
}

/** Two files on this computer, for trying it out before Firebase is set up.
 *  The second sits where the web preview of the app looks for it. */
export function fileDesk(deskFile, cardsFile) {
  const load = (f) => (existsSync(f) ? JSON.parse(readFileSync(f, 'utf8')) : {});
  const change = (f, edit) => {
    const all = load(f);
    edit(all);
    mkdirSync(dirname(f), { recursive: true });
    writeFileSync(`${f}.tmp`, JSON.stringify(all, null, 1));
    renameSync(`${f}.tmp`, f);
  };
  return {
    list: async () => Object.values(load(deskFile)).sort((a, b) => b.createdAt - a.createdAt),
    get: async (id) => load(deskFile)[id],
    put: async (d) => change(deskFile, (all) => { all[d.id] = d; }),
    drop: async (id) => change(deskFile, (all) => { delete all[id]; }),
    publish: async (id, card) => change(cardsFile, (all) => { all[id] = card; }),
    unpublish: async (id) => change(cardsFile, (all) => { delete all[id]; }),
  };
}

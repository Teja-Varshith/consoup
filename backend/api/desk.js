import { cloudDesk } from '../lib/desk-store.js';
import { makeDesk } from '../lib/desk.js';
import { article } from '../lib/sources.js';
import { database } from '../lib/store.js';

let desk;
export default function handler(req, res) {
  desk ??= makeDesk({ store: cloudDesk(database()), article, key: process.env.DESK_KEY, hasAi: !!process.env.AI_API_KEY });
  return desk(req, res);
}

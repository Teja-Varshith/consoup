/** The desk on this computer: `npm run desk`. Reads backend/.env if there is one. */
import { randomBytes } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { fileURLToPath } from 'node:url';

const at = (p) => fileURLToPath(new URL(p, import.meta.url));
if (existsSync(at('.env'))) process.loadEnvFile(at('.env'));

// Loaded after .env, which they read as they start.
const { makeDesk } = await import('./lib/desk.js');
const { cloudDesk, fileDesk } = await import('./lib/desk-store.js');
const { article } = await import('./lib/sources.js');

const live = process.argv.includes('--live');
if (live && !process.env.FIREBASE_SERVICE_ACCOUNT) {
  console.error('--live needs FIREBASE_SERVICE_ACCOUNT in backend/.env');
  process.exit(1);
}
const store = live
  ? cloudDesk((await import('./lib/store.js')).database())
  : fileDesk(at('data/desk.json'), at('../web/dev/cards.json'));

const port = Number(process.env.PORT || 8787);
const key = randomBytes(24).toString('hex');
const desk = makeDesk({ store, article, key, hasAi: !!process.env.AI_API_KEY });
const page = readFileSync(at('public/desk.html'));

createServer((req, res) => {
  // Only this computer, and only under its own name.
  if (![`localhost:${port}`, `127.0.0.1:${port}`].includes(req.headers.host)) return res.writeHead(403).end();
  if (req.url !== '/api/desk') return res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' }).end(page);
  const parts = [];
  let size = 0;
  req.on('data', (c) => ((size += c.length) > 6_000_000 ? req.destroy() : parts.push(c)));
  req.on('end', () => {
    let body = null;
    try { body = JSON.parse(Buffer.concat(parts).toString('utf8')); } catch { /* handled as an empty request */ }
    const reply = { status: (code) => ({ json: (data) => res.writeHead(code, { 'content-type': 'application/json' }).end(JSON.stringify(data)) }) };
    desk({ method: req.method, headers: req.headers, body }, reply);
  });
}).listen(port, '127.0.0.1', () => {
  console.log(`\nNews desk: http://localhost:${port}/#${key}\n`);
  console.log(live ? 'LIVE: what you approve goes to everyone using the app.' : 'Practice mode: approved cards are saved on this computer only (web/dev/cards.json).');
  if (!process.env.AI_API_KEY) console.log('No AI_API_KEY in backend/.env yet: you can write cards by hand, but not feed anything in.');
});

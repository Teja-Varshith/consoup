# ConSoup API

One endpoint, `POST /api/explain`, that writes the AI summary of an article, a
Bill or a debate the first time anyone opens it, saves it in Firestore
(`summaries/`), and returns the saved copy from then on. The app reads
Firestore first and only calls this when nothing is saved.

## Set up once

1. **Firestore rules**, from the project root:
   `firebase deploy --only firestore:rules --project indian-constitution-xt`
2. **Service account**: Firebase console > Project settings > Service accounts >
   Generate new private key. Keep the file out of this repository.
3. **Vercel**, from this folder: `vercel link`, then add for Production with
   `vercel env add`:
   - `AI_API_KEY`: the Groq key
   - `FIREBASE_SERVICE_ACCOUNT`: the whole JSON from step 2
   - for xAI's Grok instead of Groq, also `AI_BASE_URL` = `https://api.x.ai/v1`
     and `AI_MODEL`
4. `npm run deploy`
5. Build the app with the address it prints:
   `flutter build appbundle --dart-define=CONSOUP_API=https://YOUR-PROJECT.vercel.app`

Without step 5 the app hides every AI section; nothing looks broken.

## Limits

`DAILY_PER_READER` (25) and `DAILY_TOTAL` (800) cap new summaries a day. Saved
ones are not counted. To rewrite everything after a prompt or corpus change,
raise `VERSION` in `lib/ids.js` and `summaryVersion` in `lib/ai/explanation.dart`.

## The news desk

Feed in newspaper photos, links, transcripts or text; AI drafts cards; nothing
reaches the app until you approve it.

1. Put your key in `backend/.env`: `AI_API_KEY=...` (Git ignores the file).
2. `npm install`, once.
3. `npm run desk`, and open the address it prints.

This is practice mode: approved cards are saved in `web/dev/cards.json`, and the
app shows them under Today when run with `flutter run -d chrome`.

To publish to everyone, deploy the Firestore rules, add
`FIREBASE_SERVICE_ACCOUNT` to `.env` as one line of JSON, and run
`npm run desk -- --live`. To use it from a phone, deploy to Vercel, add
`DESK_KEY` there (a random password of 20 characters or more), and open
`/desk.html`.

Photos are read by `qwen/qwen3.8-27b` on Groq; `AI_VISION_MODEL` changes that.

Tests: `npm test`

## Lessons

A card can carry two to four match-up pairs. The desk drafts them with the card;
check them like the rest of it, one `term = meaning` a line. In the app, a story
with pairs offers a lesson: read, match, then the next story.

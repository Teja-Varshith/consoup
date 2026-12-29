import { cert, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

function app() {
  return getApps()[0] ?? initializeApp({ credential: cert(JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT)) });
}

export const verify = async (token) => (await getAuth(app()).verifyIdToken(token)).uid;

export const database = () => getFirestore(app());

const doc = (id) => getFirestore(app()).collection('summaries').doc(id);

export const store = {
  /** Decides, in one transaction, who writes a missing summary. Two readers
   *  opening the same article at once must not both be billed for it. */
  claim({ doc: id, uid, day, now, lockMs, perReader, perDay }) {
    const db = getFirestore(app());
    const usage = db.collection('ai_usage').doc(day);
    return db.runTransaction(async (tx) => {
      const [saved, used] = await tx.getAll(doc(id), usage);
      const data = saved.data();
      if (data?.status === 'ready') return { state: 'ready', data };
      if (data?.status === 'working' && now - data.startedAt < lockMs) return { state: 'working' };
      const u = used.data() ?? {};
      if ((u.total ?? 0) >= perDay || (u.readers?.[uid] ?? 0) >= perReader) return { state: 'limit' };
      tx.set(usage, { total: FieldValue.increment(1), readers: { [uid]: FieldValue.increment(1) } }, { merge: true });
      tx.set(doc(id), { status: 'working', startedAt: now });
      return { state: 'claimed' };
    });
  },
  save: (id, data) => doc(id).set(data),
  release: (id) => doc(id).delete(),
};

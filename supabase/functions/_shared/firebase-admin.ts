import { getApps, initializeApp, cert } from 'npm:firebase-admin@13.4.0/app';
import { getAuth } from 'npm:firebase-admin@13.4.0/auth';

export function firebaseAuth() {
 const app = getApps()[0] ?? initializeApp({
  credential: cert(JSON.parse(Deno.env.get('FIREBASE_SERVICE_ACCOUNT_JSON') || '{}')),
 });
 return getAuth(app);
}

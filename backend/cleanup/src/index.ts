import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { deleteExpired } from "./deleteExpired.ts";
import { deleteOrphanMemberships } from "./deleteOrphanMemberships.ts";

// Runs on GitHub Actions once a day (SPEC section 11.3). Credentials come from Workload Identity
// Federation through Application Default Credentials. Logs carry only counts, never IDs (BR-55).

const app = initializeApp({ projectId: process.env.FIREBASE_PROJECT_ID });
const db = getFirestore(app);

const expired = await deleteExpired(db, new Date());
for (const [collection, count] of Object.entries(expired)) {
  console.log(`Expired ${collection}: ${count} deleted`);
}

const orphans = await deleteOrphanMemberships(db);
console.log(`Orphan memberships: ${orphans} deleted`);

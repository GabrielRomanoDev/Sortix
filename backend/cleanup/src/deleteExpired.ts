import { Timestamp, type Firestore } from "firebase-admin/firestore";

/** Every collection whose documents carry `expiresAt` (BR-51). */
export const EXPIRING_COLLECTIONS = [
  "groups",
  "participants",
  "wishLists",
  "tokens",
  "assignments",
  "recoveryTokens",
  "memberships",
] as const;

/** Deletes every document with `expiresAt <= now` and returns how many went, per collection. */
export async function deleteExpired(db: Firestore, now: Date): Promise<Record<string, number>> {
  const counts: Record<string, number> = {};
  const writer = db.bulkWriter();
  for (const collection of EXPIRING_COLLECTIONS) {
    const snapshot = await db
      .collectionGroup(collection)
      .where("expiresAt", "<=", Timestamp.fromDate(now))
      .select()
      .get();
    snapshot.docs.forEach((document) => {
      void writer.delete(document.ref);
    });
    counts[collection] = snapshot.size;
  }
  await writer.close();
  return counts;
}

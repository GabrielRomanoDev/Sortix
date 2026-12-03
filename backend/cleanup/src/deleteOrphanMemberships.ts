import type { DocumentReference, Firestore } from "firebase-admin/firestore";

/** `getAll` accepts many references, but smaller chunks keep each request light. */
const CHUNK_SIZE = 100;

/**
 * Deletes memberships whose group no longer exists. This removes a deleted group from the
 * participants' lists on other devices (SPEC section 13.3.8). Returns how many went.
 */
export async function deleteOrphanMemberships(db: Firestore): Promise<number> {
  const memberships = await db.collectionGroup("memberships").select("groupId").get();
  const byGroup = new Map<string, DocumentReference[]>();
  memberships.docs.forEach((document) => {
    const groupId = document.get("groupId");
    if (typeof groupId !== "string" || groupId === "") {
      return;
    }
    byGroup.set(groupId, [...(byGroup.get(groupId) ?? []), document.ref]);
  });

  const missingGroupIds: string[] = [];
  const groupIds = [...byGroup.keys()];
  for (let start = 0; start < groupIds.length; start += CHUNK_SIZE) {
    const chunk = groupIds.slice(start, start + CHUNK_SIZE);
    const groups = await db.getAll(...chunk.map((groupId) => db.doc(`groups/${groupId}`)), { fieldMask: [] });
    groups.forEach((group, index) => {
      if (!group.exists) {
        missingGroupIds.push(chunk[index]);
      }
    });
  }

  const writer = db.bulkWriter();
  let count = 0;
  missingGroupIds.forEach((groupId) => {
    byGroup.get(groupId)?.forEach((reference) => {
      void writer.delete(reference);
      count += 1;
    });
  });
  await writer.close();
  return count;
}

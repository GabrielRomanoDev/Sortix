// Tests for backend/firestore.rules on the Firestore emulator. They cover the cases listed in
// section 12.3 of docs/SPEC.md. Run them with `npm test`, which starts the emulator.
import { readFileSync } from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  Timestamp,
  collection,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from "firebase/firestore";
import { afterAll, beforeAll, beforeEach, describe, it } from "vitest";

// MARK: - Fixture

const ORGANIZER = "organizer-uid";
const FRIEND = "friend-uid";
const NEW_DEVICE = "new-device-uid";
const STRANGER = "stranger-uid";

const GROUP_ID = "1fb36df6-9b66-4f1d-a487-327393ffc44d";
const RECOVERY_TOKEN = makeToken("recovery");
const EXPIRES_AT = Timestamp.fromMillis(Date.now() + 90 * 24 * 60 * 60 * 1000);

/** A 43-character token, like the base64url tokens the app generates (SPEC 13.3). */
function makeToken(label: string): string {
  return label.padEnd(43, "A");
}

function participantId(index: number): string {
  return `participant-${index}`;
}

function participantToken(index: number): string {
  return makeToken(`token${index}`);
}

function groupData(participantCount: number, createdAt: unknown = Timestamp.now()) {
  return {
    schemaVersion: 1,
    name: "Família 2026",
    creatorUid: ORGANIZER,
    organizerUid: ORGANIZER,
    recoveryToken: RECOVERY_TOKEN,
    rules: {},
    participantCount,
    createdAt,
    expiresAt: EXPIRES_AT,
  };
}

/** Index 0 is always the organizer. */
function participantData(index: number) {
  return {
    name: `Pessoa ${index}`,
    normalizedName: `pessoa ${index}`,
    isOrganizer: index === 0,
    token: participantToken(index),
    forbiddenGiverIds: [],
    creatorUid: ORGANIZER,
    linkSharedAt: null,
    revealedAt: null,
    expiresAt: EXPIRES_AT,
  };
}

function linkData(index: number, participantCount: number) {
  return {
    groupId: GROUP_ID,
    participantId: participantId(index),
    participantName: `Pessoa ${index}`,
    isOrganizer: index === 0,
    groupName: "Família 2026",
    rules: {},
    participantCount,
    revealedAt: null,
    wishesUpdatedAt: null,
    creatorUid: ORGANIZER,
    expiresAt: EXPIRES_AT,
  };
}

function assignmentData(index: number, participantCount: number) {
  const receiver = (index + 1) % participantCount;
  return {
    groupId: GROUP_ID,
    isOrganizer: index === 0,
    receiverId: participantId(receiver),
    receiverName: `Pessoa ${receiver}`,
    creatorUid: ORGANIZER,
    expiresAt: EXPIRES_AT,
  };
}

function recoveryData(participantCount: number, organizerUid = ORGANIZER) {
  return {
    groupId: GROUP_ID,
    groupName: "Família 2026",
    eventDate: null,
    participantCount,
    organizerUid,
    organizerToken: participantToken(0),
    creatorUid: ORGANIZER,
    expiresAt: EXPIRES_AT,
  };
}

function membershipData(role: "organizer" | "participant", token: string) {
  return {
    groupId: GROUP_ID,
    role,
    groupName: "Família 2026",
    eventDate: null,
    participantCount: 3,
    participantToken: token,
    ...(role === "organizer" ? { recoveryToken: RECOVERY_TOKEN } : {}),
    joinedAt: Timestamp.now(),
    expiresAt: EXPIRES_AT,
  };
}

function wishes(count: number, link = "https://www.example.com/produto") {
  const entries: Record<string, unknown> = {};
  for (let index = 0; index < count; index += 1) {
    entries[`wish-${index}`] = {
      description: `Sugestão ${index}`,
      link,
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    };
  }
  return entries;
}

// MARK: - Environment

let testEnv: RulesTestEnvironment;

function db(uid: string) {
  return testEnv.authenticatedContext(uid).firestore();
}

/** Writes a finished group with `participantCount` people, bypassing the rules. */
async function seedGroup(participantCount = 3) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const admin = context.firestore();
    const batch = writeBatch(admin);
    batch.set(doc(admin, "groups", GROUP_ID), groupData(participantCount));
    for (let index = 0; index < participantCount; index += 1) {
      batch.set(doc(admin, "groups", GROUP_ID, "participants", participantId(index)), participantData(index));
      batch.set(doc(admin, "tokens", participantToken(index)), linkData(index, participantCount));
      batch.set(doc(admin, "assignments", participantToken(index)), assignmentData(index, participantCount));
    }
    batch.set(doc(admin, "recoveryTokens", RECOVERY_TOKEN), recoveryData(participantCount));
    batch.set(
      doc(admin, "users", ORGANIZER, "memberships", GROUP_ID),
      membershipData("organizer", participantToken(0)),
    );
    await batch.commit();
  });
}

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-sortix",
    firestore: {
      rules: readFileSync(new URL("../firestore.rules", import.meta.url), "utf8"),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

afterAll(async () => {
  await testEnv.cleanup();
});

// MARK: - Groups and participants

describe("groups and participants", () => {
  it("lets the organizer read their own group and its participants", async () => {
    await seedGroup();
    const organizer = db(ORGANIZER);

    await assertSucceeds(getDoc(doc(organizer, "groups", GROUP_ID)));
    const participants = query(
      collection(organizer, "groups", GROUP_ID, "participants"),
      where("creatorUid", "==", ORGANIZER),
    );
    await assertSucceeds(getDocs(participants));
  });

  it("refuses the group and its participants to another user", async () => {
    await seedGroup();
    const stranger = db(STRANGER);

    await assertFails(getDoc(doc(stranger, "groups", GROUP_ID)));
    await assertFails(getDocs(collection(stranger, "groups", GROUP_ID, "participants")));
    await assertFails(getDoc(doc(stranger, "groups", GROUP_ID, "participants", participantId(1))));
  });

  it("refuses to list groups", async () => {
    await seedGroup();

    await assertFails(getDocs(collection(db(ORGANIZER), "groups")));
  });

  it("refuses a group outside the participant limits", async () => {
    const organizer = db(ORGANIZER);

    await assertFails(setDoc(doc(organizer, "groups", GROUP_ID), groupData(51, serverTimestamp())));
    await assertFails(setDoc(doc(organizer, "groups", GROUP_ID), groupData(2, serverTimestamp())));
  });
});

// MARK: - Links and results

describe("links and results", () => {
  it("lets whoever holds a token read its link and result", async () => {
    await seedGroup();
    const friend = db(FRIEND);

    await assertSucceeds(getDoc(doc(friend, "tokens", participantToken(1))));
    await assertSucceeds(getDoc(doc(friend, "assignments", participantToken(1))));
  });

  it("answers a missing link as not found, not as refused", async () => {
    await seedGroup();

    await assertSucceeds(getDoc(doc(db(FRIEND), "tokens", makeToken("unknown"))));
  });

  it("refuses to list links and results", async () => {
    await seedGroup();
    const friend = db(FRIEND);

    await assertFails(getDocs(collection(friend, "tokens")));
    await assertFails(getDocs(collection(friend, "assignments")));
  });

  it("refuses someone else's link and result to the organizer's device", async () => {
    await seedGroup();
    const organizer = db(ORGANIZER);

    await assertFails(getDoc(doc(organizer, "tokens", participantToken(1))));
    await assertFails(getDoc(doc(organizer, "assignments", participantToken(1))));
  });

  it("lets the organizer read their own link and result", async () => {
    await seedGroup();
    const organizer = db(ORGANIZER);

    await assertSucceeds(getDoc(doc(organizer, "tokens", participantToken(0))));
    await assertSucceeds(getDoc(doc(organizer, "assignments", participantToken(0))));
  });
});

// MARK: - Reveal

describe("reveal", () => {
  function revealBatch(uid: string) {
    const friend = db(uid);
    const batch = writeBatch(friend);
    batch.update(doc(friend, "tokens", participantToken(1)), { revealedAt: serverTimestamp() });
    batch.update(doc(friend, "groups", GROUP_ID, "participants", participantId(1)), {
      revealedAt: serverTimestamp(),
    });
    return batch;
  }

  it("sets revealedAt on the link and the participant together", async () => {
    await seedGroup();

    await assertSucceeds(revealBatch(FRIEND).commit());
  });

  it("refuses revealedAt on the participant without the link", async () => {
    await seedGroup();
    const friend = db(FRIEND);

    await assertFails(
      updateDoc(doc(friend, "groups", GROUP_ID, "participants", participantId(1)), {
        revealedAt: serverTimestamp(),
      }),
    );
  });

  it("never changes revealedAt once it is set", async () => {
    await seedGroup();
    await revealBatch(FRIEND).commit();

    await assertFails(revealBatch(FRIEND).commit());
    await assertFails(updateDoc(doc(db(FRIEND), "tokens", participantToken(1)), { revealedAt: serverTimestamp() }));
  });
});

// MARK: - Wish lists

describe("wish lists", () => {
  function saveWishes(entries: Record<string, unknown>, withTokenProof = true) {
    const friend = db(FRIEND);
    const batch = writeBatch(friend);
    batch.set(doc(friend, "groups", GROUP_ID, "wishLists", participantId(1)), {
      wishes: entries,
      updatedAt: serverTimestamp(),
      expiresAt: EXPIRES_AT,
    });
    if (withTokenProof) {
      batch.update(doc(friend, "tokens", participantToken(1)), { wishesUpdatedAt: serverTimestamp() });
    }
    return batch.commit();
  }

  it("accepts a save together with the token proof", async () => {
    await seedGroup();

    await assertSucceeds(saveWishes(wishes(5)));
  });

  it("refuses a save without the token proof", async () => {
    await seedGroup();

    await assertFails(saveWishes(wishes(1), false));
  });

  it("refuses a sixth suggestion", async () => {
    await seedGroup();

    await assertFails(saveWishes(wishes(6)));
  });

  it("refuses a link that is not http or https", async () => {
    await seedGroup();

    await assertFails(saveWishes(wishes(1, "ftp://example.com/produto")));
    await assertFails(saveWishes(wishes(1, "javascript:alert(1)")));
  });

  function removeWishAs(uid: string, remaining: Record<string, unknown>, changes: Record<string, unknown> = {}) {
    const firestore = db(uid);
    return updateDoc(doc(firestore, "groups", GROUP_ID, "wishLists", participantId(1)), {
      wishes: remaining,
      updatedAt: serverTimestamp(),
      ...changes,
    });
  }

  async function seedWishList(entries: Record<string, unknown>) {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), "groups", GROUP_ID, "wishLists", participantId(1)), {
        wishes: entries,
        updatedAt: Timestamp.now(),
        expiresAt: EXPIRES_AT,
      });
    });
  }

  it("lets the organizer remove one suggestion of someone else", async () => {
    await seedGroup();
    const entries = wishes(3);
    await seedWishList(entries);
    const { "wish-0": _removed, ...remaining } = entries;

    await assertSucceeds(removeWishAs(ORGANIZER, remaining));
  });

  it("refuses a removal by anyone but the organizer", async () => {
    await seedGroup();
    const entries = wishes(2);
    await seedWishList(entries);
    const { "wish-0": _removed, ...remaining } = entries;

    await assertFails(removeWishAs(STRANGER, remaining));
  });

  it("refuses an organizer change that is more than removing one suggestion", async () => {
    await seedGroup();
    const entries = wishes(3);
    await seedWishList(entries);
    const { "wish-0": _first, "wish-1": _second, ...lastOnly } = entries;
    const { "wish-0": _removed, ...remaining } = entries;
    const edited = { ...remaining, "wish-1": { ...(remaining["wish-1"] as object), description: "Outra coisa" } };
    const added = { ...remaining, "wish-9": entries["wish-0"] };

    await assertFails(removeWishAs(ORGANIZER, lastOnly));
    await assertFails(removeWishAs(ORGANIZER, edited));
    await assertFails(removeWishAs(ORGANIZER, added));
    await assertFails(removeWishAs(ORGANIZER, remaining, { expiresAt: Timestamp.fromMillis(Date.now() + 1000) }));
  });

  it("lets anyone signed in get a wish list by its path, but not list them", async () => {
    await seedGroup();
    await saveWishes(wishes(1));
    const giver = db(STRANGER);

    await assertSucceeds(getDoc(doc(giver, "groups", GROUP_ID, "wishLists", participantId(1))));
    await assertFails(getDocs(collection(giver, "groups", GROUP_ID, "wishLists")));
  });
});

// MARK: - Link sharing

describe("link sharing", () => {
  function markShared(uid: string, index: number) {
    const database = db(uid);
    return updateDoc(doc(database, "groups", GROUP_ID, "participants", participantId(index)), {
      linkSharedAt: serverTimestamp(),
    });
  }

  it("lets the organizer mark another participant's link as sent", async () => {
    await seedGroup();

    await assertSucceeds(markShared(ORGANIZER, 1));
  });

  it("refuses linkSharedAt on the organizer's own participant", async () => {
    await seedGroup();

    await assertFails(markShared(ORGANIZER, 0));
  });

  it("refuses linkSharedAt from anyone but the organizer", async () => {
    await seedGroup();

    await assertFails(markShared(FRIEND, 1));
  });
});

// MARK: - Recovery

describe("recovery", () => {
  it("accepts the batch that moves the recovery token and the group together", async () => {
    await seedGroup();
    const newDevice = db(NEW_DEVICE);
    const batch = writeBatch(newDevice);
    batch.update(doc(newDevice, "recoveryTokens", RECOVERY_TOKEN), { organizerUid: NEW_DEVICE });
    batch.update(doc(newDevice, "groups", GROUP_ID), { organizerUid: NEW_DEVICE });
    batch.set(
      doc(newDevice, "users", NEW_DEVICE, "memberships", GROUP_ID),
      membershipData("organizer", participantToken(0)),
    );
    batch.delete(doc(newDevice, "users", ORGANIZER, "memberships", GROUP_ID));

    await assertSucceeds(batch.commit());
  });

  it("refuses to change the group alone", async () => {
    await seedGroup();
    const newDevice = db(NEW_DEVICE);

    await assertFails(updateDoc(doc(newDevice, "groups", GROUP_ID), { organizerUid: NEW_DEVICE }));
  });
});

// MARK: - Memberships

describe("memberships", () => {
  it("lets a user write and read their own participant membership with a valid token", async () => {
    await seedGroup();
    const friend = db(FRIEND);
    const membership = doc(friend, "users", FRIEND, "memberships", GROUP_ID);

    await assertSucceeds(setDoc(membership, membershipData("participant", participantToken(1))));
    await assertSucceeds(getDoc(membership));
  });

  it("refuses another user's memberships", async () => {
    await seedGroup();
    const stranger = db(STRANGER);

    await assertFails(getDoc(doc(stranger, "users", ORGANIZER, "memberships", GROUP_ID)));
    await assertFails(
      setDoc(
        doc(stranger, "users", FRIEND, "memberships", GROUP_ID),
        membershipData("participant", participantToken(1)),
      ),
    );
  });

  it("refuses a participant membership without a valid token", async () => {
    await seedGroup();
    const friend = db(FRIEND);

    await assertFails(
      setDoc(
        doc(friend, "users", FRIEND, "memberships", GROUP_ID),
        membershipData("participant", makeToken("unknown")),
      ),
    );
  });

  it("refuses an organizer membership for someone who is not the organizer", async () => {
    await seedGroup();
    const friend = db(FRIEND);

    await assertFails(
      setDoc(
        doc(friend, "users", FRIEND, "memberships", GROUP_ID),
        membershipData("organizer", participantToken(1)),
      ),
    );
  });
});

// MARK: - Creation and deletion of a full group

describe("a 50-participant group", () => {
  const PARTICIPANT_COUNT = 50;
  const MAX_CONTENT_WRITES = 100;
  const MAX_DELETES_PER_BATCH = 10;

  type Write = { path: string[]; data?: Record<string, unknown> };

  function contentWrites(): Write[] {
    const writes: Write[] = [];
    for (let index = 0; index < PARTICIPANT_COUNT; index += 1) {
      writes.push({ path: ["groups", GROUP_ID, "participants", participantId(index)], data: participantData(index) });
      writes.push({ path: ["tokens", participantToken(index)], data: linkData(index, PARTICIPANT_COUNT) });
      writes.push({ path: ["assignments", participantToken(index)], data: assignmentData(index, PARTICIPANT_COUNT) });
    }
    return writes;
  }

  function chunks<T>(items: T[], size: number): T[][] {
    const result: T[][] = [];
    for (let start = 0; start < items.length; start += size) {
      result.push(items.slice(start, start + size));
    }
    return result;
  }

  /** Content batches, then the commit batch, as in SPEC 13.3.1. */
  async function createGroup() {
    const organizer = db(ORGANIZER);
    for (const writes of chunks(contentWrites(), MAX_CONTENT_WRITES)) {
      const batch = writeBatch(organizer);
      writes.forEach((write) => batch.set(doc(organizer, write.path.join("/")), write.data ?? {}));
      await assertSucceeds(batch.commit());
    }
    const commit = writeBatch(organizer);
    commit.set(doc(organizer, "groups", GROUP_ID), groupData(PARTICIPANT_COUNT, serverTimestamp()));
    commit.set(doc(organizer, "recoveryTokens", RECOVERY_TOKEN), recoveryData(PARTICIPANT_COUNT));
    commit.set(
      doc(organizer, "users", ORGANIZER, "memberships", GROUP_ID),
      membershipData("organizer", participantToken(0)),
    );
    await assertSucceeds(commit.commit());
  }

  it("is created in batches within the access-call limits", async () => {
    await createGroup();
  });

  it("accepts an identical retry of the content batches and refuses a changed one (BR-26)", async () => {
    await createGroup();
    const organizer = db(ORGANIZER);

    const retry = writeBatch(organizer);
    contentWrites()
      .slice(0, MAX_CONTENT_WRITES)
      .forEach((write) => retry.set(doc(organizer, write.path.join("/")), write.data ?? {}));
    await assertSucceeds(retry.commit());

    const changed = { ...participantData(1), name: "Outra pessoa" };
    await assertFails(setDoc(doc(organizer, "groups", GROUP_ID, "participants", participantId(1)), changed));
  });

  it("is deleted in batches of 10 within the access-call limits", async () => {
    await createGroup();
    const organizer = db(ORGANIZER);

    // Deleted documents, per participant, in the order of SPEC 13.3.8. Wish lists that were never
    // created are deleted too, which the rules accept.
    const deletes: string[][] = [];
    for (let index = 0; index < PARTICIPANT_COUNT; index += 1) {
      deletes.push(["groups", GROUP_ID, "wishLists", participantId(index)]);
      deletes.push(["assignments", participantToken(index)]);
      deletes.push(["tokens", participantToken(index)]);
      deletes.push(["groups", GROUP_ID, "participants", participantId(index)]);
    }
    for (const paths of chunks(deletes, MAX_DELETES_PER_BATCH)) {
      const batch = writeBatch(organizer);
      paths.forEach((path) => batch.delete(doc(organizer, path.join("/"))));
      await assertSucceeds(batch.commit());
    }

    const last = writeBatch(organizer);
    last.delete(doc(organizer, "recoveryTokens", RECOVERY_TOKEN));
    last.delete(doc(organizer, "users", ORGANIZER, "memberships", GROUP_ID));
    last.delete(doc(organizer, "groups", GROUP_ID));
    await assertSucceeds(last.commit());
  });
});

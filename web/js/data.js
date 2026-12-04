import { initializeApp } from "https://www.gstatic.com/firebasejs/12.19.0/firebase-app.js";
import { getAuth, signInAnonymously } from "https://www.gstatic.com/firebasejs/12.19.0/firebase-auth.js";
import {
  Timestamp,
  doc,
  getDoc,
  getFirestore,
  runTransaction,
  serverTimestamp,
  writeBatch,
} from "https://www.gstatic.com/firebasejs/12.19.0/firebase-firestore-lite.js";
import { Reason, ServiceError, toServiceError } from "./errors.js";
import { firebaseConfig } from "./firebase-config.js";
import { LIMITS, TOKEN_PATTERN } from "./limits.js";
import { paths } from "./paths.js";
import { hasErrors, normalizedWish, validateWish } from "./validation.js";

// Participant operations of section 13.3. Nothing here logs tokens, names or suggestions (BR-55).

const app = initializeApp(firebaseConfig);
const auth = getAuth(app);
const db = getFirestore(app);

let signInPromise = null;

async function ensureSignedIn() {
  signInPromise ??= (async () => {
    await auth.authStateReady();
    if (!auth.currentUser) {
      await signInAnonymously(auth);
    }
  })();
  try {
    await signInPromise;
  } catch (error) {
    signInPromise = null;
    throw error;
  }
}

async function run(token, operation, options) {
  if (!TOKEN_PATTERN.test(token)) {
    throw new ServiceError(Reason.INVALID_TOKEN);
  }
  try {
    await ensureSignedIn();
    return await operation();
  } catch (error) {
    throw toServiceError(error, options);
  }
}

/** The link document as the access section needs it. Missing or expired: `LINK_NOT_FOUND` (BR-51). */
function toLink(snapshot) {
  const data = snapshot.exists() ? snapshot.data() : null;
  if (!data || !(data.expiresAt?.toMillis() > Date.now())) {
    throw new ServiceError(Reason.LINK_NOT_FOUND);
  }
  return {
    groupId: data.groupId,
    participantId: data.participantId,
    participantName: data.participantName,
    isOrganizer: data.isOrganizer,
    groupName: data.groupName,
    rules: data.rules ?? {},
    participantCount: data.participantCount,
    revealedAt: data.revealedAt?.toDate() ?? null,
    // Missing on links created before the list existed.
    members: (data.members ?? []).map(({ id, name }) => ({ id, name })),
  };
}

/** Entries of the `wishes` map sorted by `createdAt`. */
function sortWishes(wishes = {}) {
  return Object.entries(wishes)
    .map(([wishId, wish]) => ({
      wishId,
      description: wish.description,
      size: wish.size ?? "",
      color: wish.color ?? "",
      notes: wish.notes ?? "",
      link: wish.link ?? "",
      createdAt: wish.createdAt,
    }))
    .sort((first, second) => millis(first.createdAt) - millis(second.createdAt));
}

function millis(timestamp) {
  return timestamp?.toMillis?.() ?? 0;
}

/** 13.3.2: reads the link document. */
export function resolveLink(token) {
  return run(token, async () => toLink(await getDoc(doc(db, paths.token(token)))), { deniedMeansBlocked: true });
}

/** 13.3.3: records the first reveal, then reads the result and the drawn person's suggestions. */
export function reveal(token) {
  return run(token, async () => {
    const tokenReference = doc(db, paths.token(token));
    const link = toLink(await getDoc(tokenReference));
    if (!link.revealedAt) {
      const batch = writeBatch(db);
      batch.update(tokenReference, { revealedAt: serverTimestamp() });
      batch.update(doc(db, paths.participant(link.groupId, link.participantId)), { revealedAt: serverTimestamp() });
      try {
        await batch.commit();
      } catch (error) {
        // Another device revealed first: the first reveal stays.
        if (error?.code !== "permission-denied") {
          throw error;
        }
      }
    }
    const assignment = await getDoc(doc(db, paths.assignment(token)));
    if (!assignment.exists()) {
      throw new ServiceError(Reason.LINK_NOT_FOUND);
    }
    const { receiverId, receiverName } = assignment.data();
    const list = await getDoc(doc(db, paths.wishList(link.groupId, receiverId)));
    return { groupId: link.groupId, receiverName, rules: link.rules, wishes: sortWishes(list.data()?.wishes) };
  }, { deniedMeansBlocked: true });
}

/** 13.3.4: the person's own suggestions. */
export function loadMyWishes(token) {
  return run(token, async () => {
    const link = toLink(await getDoc(doc(db, paths.token(token))));
    const list = await getDoc(doc(db, paths.wishList(link.groupId, link.participantId)));
    return sortWishes(list.data()?.wishes);
  }, { deniedMeansBlocked: true });
}

/** Anyone's suggestions in the group, read only (BR-57). */
export function loadMemberWishes(token, groupId, participantId) {
  return run(token, async () => {
    const list = await getDoc(doc(db, paths.wishList(groupId, participantId)));
    return sortWishes(list.data()?.wishes);
  });
}

// 13.3.5: add, edit and remove share one transaction and return the updated list.

export function addWish(token, input) {
  const fields = validFields(input);
  return changeWishes(token, (wishes, now) => {
    if (Object.keys(wishes).length >= LIMITS.maxWishes) {
      throw new ServiceError(Reason.WISH_LIMIT_REACHED);
    }
    wishes[crypto.randomUUID()] = { ...fields, createdAt: now, updatedAt: now };
  });
}

export function updateWish(token, wishId, input) {
  const fields = validFields(input);
  return changeWishes(token, (wishes, now) => {
    const existing = wishes[wishId];
    if (!existing) {
      throw new ServiceError(Reason.WISH_NOT_FOUND);
    }
    wishes[wishId] = { ...fields, createdAt: existing.createdAt ?? now, updatedAt: now };
  });
}

/** Removing a suggestion that no longer exists counts as success. */
export function removeWish(token, wishId) {
  return changeWishes(token, (wishes) => {
    delete wishes[wishId];
  });
}

/** The form checks the same rules first, so an invalid input here is a programming error. */
function validFields(input) {
  if (hasErrors(validateWish(input))) {
    throw new ServiceError(Reason.UNKNOWN);
  }
  return normalizedWish(input);
}

function changeWishes(token, apply) {
  return run(token, () => runTransaction(db, async (transaction) => {
    const tokenReference = doc(db, paths.token(token));
    const tokenSnapshot = await transaction.get(tokenReference);
    const link = toLink(tokenSnapshot);
    const listReference = doc(db, paths.wishList(link.groupId, link.participantId));
    const list = await transaction.get(listReference);
    const wishes = { ...(list.data()?.wishes ?? {}) };
    apply(wishes, Timestamp.now());
    transaction.set(listReference, {
      wishes,
      updatedAt: serverTimestamp(),
      // The stored value, so it matches the link exactly, as the rules require.
      expiresAt: tokenSnapshot.get("expiresAt"),
    });
    // Token proof for the rules.
    transaction.update(tokenReference, { wishesUpdatedAt: serverTimestamp() });
    return sortWishes(wishes);
  }));
}

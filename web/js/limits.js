// Size limits of every field. Must stay identical to `FieldLimits` in the app.
// Text limits count characters as people see them (grapheme clusters).
export const LIMITS = Object.freeze({
  wishDescription: 100,
  wishSize: 20,
  wishColor: 30,
  wishNotes: 280,
  wishLink: 2000,
  maxWishes: 5,
});

/** Access tokens: 32 random bytes in base64url without padding. */
export const TOKEN_PATTERN = /^[A-Za-z0-9_-]{43}$/;

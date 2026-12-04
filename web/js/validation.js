import { LIMITS } from "./limits.js";
import { containsOffensiveWord } from "./offensive-words.js";

// Suggestion validation (BR-38, BR-39 and BR-61), the same rules as `WishValidator` in the app.

const segmenter = new Intl.Segmenter(undefined, { granularity: "grapheme" });

/** Characters as people see them, so an emoji counts as one. */
export function countCharacters(text) {
  return [...segmenter.segment(text)].length;
}

/**
 * Returns the link as an `http` or `https` address, or `null` when it is not a web address.
 * A link without a scheme ("loja.com/x") gets `https://`; any other scheme is rejected.
 */
export function normalizeLink(text) {
  const trimmed = text.trim();
  if (!trimmed) {
    return null;
  }
  const link = hasScheme(trimmed) ? trimmed : `https://${trimmed}`;
  let url;
  try {
    url = new URL(link);
  } catch {
    return null;
  }
  if ((url.protocol !== "http:" && url.protocol !== "https:") || !url.hostname) {
    return null;
  }
  return link;
}

/** A colon after a dot or a slash ("loja.com:8080") is a port, not a scheme. */
function hasScheme(text) {
  const colonIndex = text.indexOf(":");
  return colonIndex > 0 && /^[\p{L}\p{N}+-]+$/u.test(text.slice(0, colonIndex));
}

function validateText(text, limit, isRequired) {
  const trimmed = text.trim();
  if (!trimmed) {
    return isRequired ? { reason: "empty" } : null;
  }
  if (countCharacters(trimmed) > limit) {
    return { reason: "tooLong", limit };
  }
  return containsOffensiveWord(trimmed) ? { reason: "offensiveContent" } : null;
}

function validateLink(text) {
  if (!text.trim()) {
    return null;
  }
  const link = normalizeLink(text);
  if (!link) {
    return { reason: "invalidLink" };
  }
  return countCharacters(link) > LIMITS.wishLink ? { reason: "tooLong", limit: LIMITS.wishLink } : null;
}

/** One error (or `null`) per field, so the form shows each next to its field. */
export function validateWish(input) {
  return {
    description: validateText(input.description, LIMITS.wishDescription, true),
    size: validateText(input.size, LIMITS.wishSize, false),
    color: validateText(input.color, LIMITS.wishColor, false),
    notes: validateText(input.notes, LIMITS.wishNotes, false),
    link: validateLink(input.link),
  };
}

export function hasErrors(errors) {
  return Object.values(errors).some((error) => error !== null);
}

/** Trimmed fields with the empty optional ones left out, as the rules expect. */
export function normalizedWish(input) {
  const wish = { description: input.description.trim() };
  for (const field of ["size", "color", "notes"]) {
    const value = input[field].trim();
    if (value) {
      wish[field] = value;
    }
  }
  const link = input.link.trim() ? normalizeLink(input.link) : null;
  if (link) {
    wish.link = link;
  }
  return wish;
}

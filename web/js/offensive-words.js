// Blocks offensive words in gift suggestions before they are saved (BR-61, App Store guideline 1.2).
// The list must stay identical to `OffensiveContentFilter` in the app.

/** Lowercase and without accents. */
export const BLOCKED_WORDS = new Set([
  // pt-BR
  "arrombada", "arrombado", "babaca", "boceta", "buceta", "caralho", "caralhos", "corno", "crl",
  "cu", "cuzao", "desgracada", "desgracado", "escrota", "escroto", "estuprador", "estuprar",
  "estupro", "fdp", "foda", "fodase", "foder", "fodida", "fodido", "krl", "merda", "merdas",
  "otaria", "otario", "piroca", "porra", "porras", "pqp", "punheta", "puta", "putaria", "putas",
  "puto", "retardada", "retardado", "sapatao", "siririca", "tnc", "traveco", "vagabunda",
  "vagabundo", "viadinho", "viado", "vsf", "xereca", "xoxota",
  // en
  "asshole", "bitch", "cunt", "fag", "faggot", "fuck", "fucker", "fucking", "motherfucker", "nigga",
  "nigger", "retard", "shit", "slut", "whore",
]);

/**
 * Checks word by word, after lowercasing and removing accents, so "Porra" and "pórra" match but
 * "Corporação" does not.
 */
export function containsOffensiveWord(text) {
  const words = text
    .normalize("NFD")
    .replace(/\p{M}/gu, "")
    .toLowerCase()
    .split(/[^\p{L}\p{N}]+/u);
  return words.some((word) => BLOCKED_WORDS.has(word));
}

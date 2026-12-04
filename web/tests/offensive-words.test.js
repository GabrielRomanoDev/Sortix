import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { BLOCKED_WORDS, containsOffensiveWord } from "../js/offensive-words.js";

const vectors = JSON.parse(readFileSync(new URL("../../shared/test-vectors/offensive-content.json", import.meta.url)));

describe("containsOffensiveWord", () => {
  test.each(vectors.offensive)("finds an offensive word in %j", (text) => {
    expect(containsOffensiveWord(text)).toBe(true);
  });

  test.each(vectors.allowed)("allows %j", (text) => {
    expect(containsOffensiveWord(text)).toBe(false);
  });

  test("every blocked word is lowercase without accents", () => {
    for (const word of BLOCKED_WORDS) {
      expect(word).toBe(word.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase());
    }
  });
});

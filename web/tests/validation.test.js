import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import { countCharacters, hasErrors, normalizeLink, normalizedWish, validateWish } from "../js/validation.js";

const vectors = JSON.parse(readFileSync(new URL("../../shared/test-vectors/normalization.json", import.meta.url)));

function wish(fields = {}) {
  return { description: "Livro", size: "", color: "", notes: "", link: "", ...fields };
}

describe("countCharacters", () => {
  test.each(vectors.graphemeCount)("counts $input as $expected", ({ input, expected }) => {
    expect(countCharacters(input)).toBe(expected);
  });
});

describe("normalizeLink", () => {
  test("adds https to a link without a scheme", () => {
    expect(normalizeLink("  loja.com/produto ")).toBe("https://loja.com/produto");
  });

  test("keeps http and https links", () => {
    expect(normalizeLink("http://loja.com")).toBe("http://loja.com");
    expect(normalizeLink("https://loja.com/x?y=1")).toBe("https://loja.com/x?y=1");
  });

  test("treats a port as part of the host", () => {
    expect(normalizeLink("loja.com:8080/x")).toBe("https://loja.com:8080/x");
  });

  test.each(["javascript:alert(1)", "mailto:ana@loja.com", "ftp://loja.com", "", "   ", "https://"])(
    "rejects %s",
    (text) => {
      expect(normalizeLink(text)).toBeNull();
    },
  );
});

describe("validateWish", () => {
  test("accepts a description alone", () => {
    expect(hasErrors(validateWish(wish()))).toBe(false);
  });

  test("rejects offensive words in the text fields", () => {
    expect(validateWish(wish({ description: "Presente de merda" })).description).toEqual({ reason: "offensiveContent" });
    expect(validateWish(wish({ notes: "Seu arrombado" })).notes).toEqual({ reason: "offensiveContent" });
  });

  test("requires a description", () => {
    expect(validateWish(wish({ description: "   " })).description).toEqual({ reason: "empty" });
  });

  test("limits each field by characters as people see them", () => {
    expect(validateWish(wish({ description: "🎄".repeat(100) })).description).toBeNull();
    expect(validateWish(wish({ description: "a".repeat(101) })).description).toEqual({ reason: "tooLong", limit: 100 });
    expect(validateWish(wish({ size: "a".repeat(21) })).size).toEqual({ reason: "tooLong", limit: 20 });
    expect(validateWish(wish({ color: "a".repeat(31) })).color).toEqual({ reason: "tooLong", limit: 30 });
    expect(validateWish(wish({ notes: "a".repeat(281) })).notes).toEqual({ reason: "tooLong", limit: 280 });
  });

  test("rejects a link that is not a web address", () => {
    expect(validateWish(wish({ link: "mailto:ana@loja.com" })).link).toEqual({ reason: "invalidLink" });
  });
});

describe("normalizedWish", () => {
  test("trims the fields and leaves out the empty ones", () => {
    const input = wish({ description: "  Tênis ", size: " 40 ", color: "  ", link: "loja.com/tenis" });
    expect(normalizedWish(input)).toEqual({ description: "Tênis", size: "40", link: "https://loja.com/tenis" });
  });
});

import { readFileSync } from "node:fs";
import { beforeEach, describe, expect, test } from "vitest";
import { formatDate, formatList, formatMoney, pickLanguage, setMessages, t, tPlural } from "../js/i18n.js";

const messages = JSON.parse(readFileSync(new URL("../locales/pt-BR.json", import.meta.url)));

beforeEach(() => {
  setMessages(messages, "pt-BR");
});

describe("pickLanguage", () => {
  test("falls back to pt-BR", () => {
    expect(pickLanguage(["en-US", "fr"])).toBe("pt-BR");
    expect(pickLanguage([])).toBe("pt-BR");
  });

  test("matches by language when the region differs", () => {
    expect(pickLanguage(["pt-PT"])).toBe("pt-BR");
  });
});

describe("t", () => {
  test("replaces named parameters", () => {
    expect(t("groupAccess.ownerNotice", { name: "Bruno" }))
      .toBe("Este link é de Bruno. Não é você? Não revele: o sorteio é secreto.");
  });

  test("returns the key when it is missing", () => {
    expect(t("missing.key")).toBe("missing.key");
  });
});

describe("tPlural", () => {
  test("picks the plural category", () => {
    expect(tPlural("groupAccess.subtitle", 1)).toBe("1 participante");
    expect(tPlural("groupAccess.subtitle", 5)).toBe("5 participantes");
  });
});

describe("formatters", () => {
  test("formats a date without shifting the day", () => {
    expect(formatDate("2026-12-24")).toBe("24 de dezembro de 2026");
    expect(formatDate("2026-12-24", { day: "2-digit", month: "2-digit" })).toBe("24/12");
  });

  test("formats money from cents", () => {
    expect(formatMoney({ amountMinor: 10000, currencyCode: "BRL" }).replace(/\s/g, " ")).toBe("R$ 100,00");
  });

  test("joins names", () => {
    expect(formatList(["Ana", "Bruno", "Carla"])).toBe("Ana, Bruno e Carla");
  });
});

describe("locale file", () => {
  test("every text is a string or a plural object", () => {
    const walk = (node) => Object.values(node).forEach((value) => {
      if (typeof value === "object") {
        walk(value);
      } else {
        expect(typeof value).toBe("string");
      }
    });
    walk(messages);
  });
});

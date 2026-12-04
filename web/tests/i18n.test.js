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
      .toBe("Não é Bruno? Não pressione: o sorteio é secreto.");
    expect(t("groupAccess.myWishes.message.partial", { count: 2, max: 5 }))
      .toBe("2 de 5 adicionadas. Que tal mais uma ideia?");
  });

  test("returns the key when it is missing", () => {
    expect(t("missing.key")).toBe("missing.key");
  });
});

describe("tPlural", () => {
  test("picks the plural category", () => {
    expect(tPlural("myWishes.limitReached", 1)).toBe("Você já tem 1 sugestão. Para incluir outra, edite ou remova uma.");
    expect(tPlural("myWishes.limitReached", 5)).toBe("Você já tem 5 sugestões. Para incluir outra, edite ou remova uma.");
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

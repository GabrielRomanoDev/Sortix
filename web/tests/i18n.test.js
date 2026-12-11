import { readFileSync } from "node:fs";
import { beforeEach, describe, expect, test } from "vitest";
import {
  formatDate,
  formatGiftValue,
  formatGiftValueInline,
  formatList,
  formatMemberStatus,
  formatMoney,
  pickLanguage,
  setMessages,
  t,
  tPlural,
} from "../js/i18n.js";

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
  test("counts the group members", () => {
    expect(tPlural("groupMembers.section.count", 1)).toBe("1 participante");
    expect(tPlural("groupMembers.section.count", 4)).toBe("4 participantes");
  });

  test("picks the plural category", () => {
    expect(tPlural("myWishes.limitReached", 1)).toBe("Você já tem 1 sugestão. Para incluir outra, edite ou remova uma.");
    expect(tPlural("myWishes.limitReached", 5)).toBe("Você já tem 5 sugestões. Para incluir outra, edite ou remova uma.");
  });
});

describe("formatMemberStatus", () => {
  test("has its own text when there are no suggestions", () => {
    expect(formatMemberStatus(0)).toBe("Ainda não adicionou sugestões");
  });

  test.each([
    [1, "1 sugestão"],
    [3, "3 sugestões"],
    [5, "5 sugestões"],
  ])("counts %i", (count, expected) => {
    expect(formatMemberStatus(count)).toBe(expected);
  });

  test("joins the name and the status for screen readers", () => {
    const params = { name: "Ana", status: formatMemberStatus(3) };
    expect(t("groupMembers.row.accessibilityLabel", params)).toBe("Ana, 3 sugestões");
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

describe("formatGiftValue", () => {
  const money = (amountMinor) => ({ amountMinor, currencyCode: "BRL" });
  const format = (rules) => formatGiftValue(rules)?.replace(/\s/g, " ");

  test("shows only the filled-in values", () => {
    expect(format({ maxGiftValue: money(20000) })).toBe("Até: R$ 200,00");
    expect(format({ minGiftValue: money(10000) })).toBe("A partir de: R$ 100,00");
    expect(format({ minGiftValue: money(10000), maxGiftValue: money(20000) })).toBe("Entre: R$ 100,00 e R$ 200,00");
  });

  test("shows a single amount when the minimum and the maximum match", () => {
    expect(format({ minGiftValue: money(8000), maxGiftValue: money(8000) })).toBe("Valor: R$ 80,00");
  });

  test("returns null without a gift value", () => {
    expect(formatGiftValue({})).toBeNull();
  });
});

describe("formatGiftValueInline", () => {
  const money = (amountMinor) => ({ amountMinor, currencyCode: "BRL" });
  const format = (rules) => formatGiftValueInline(rules)?.replace(/\s/g, " ");

  test("shows only the maximum", () => {
    expect(format({ maxGiftValue: money(20000) })).toBe("até R$ 200,00");
  });

  test("shows only the minimum", () => {
    expect(format({ minGiftValue: money(10000) })).toBe("a partir de R$ 100,00");
  });

  test("shows both values", () => {
    expect(format({ minGiftValue: money(10000), maxGiftValue: money(20000) })).toBe("entre R$ 100,00 e R$ 200,00");
  });

  test("shows a single amount when the minimum and the maximum match", () => {
    expect(format({ minGiftValue: money(8000), maxGiftValue: money(8000) })).toBe("R$ 80,00");
  });

  test("returns null without a gift value", () => {
    expect(formatGiftValueInline({})).toBeNull();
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

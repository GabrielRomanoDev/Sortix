// Website localization (section 8.10). All text enters the DOM with `textContent`.

const SUPPORTED_LANGUAGES = ["pt-BR"];
const DEFAULT_LANGUAGE = "pt-BR";

let messages = {};
let locale = DEFAULT_LANGUAGE;

/** The first supported language among the preferred ones, matching by language when the region differs. */
export function pickLanguage(preferred) {
  for (const tag of preferred) {
    const language = tag.toLowerCase().split("-")[0];
    const match = SUPPORTED_LANGUAGES.find((supported) => {
      return supported.toLowerCase() === tag.toLowerCase() || supported.toLowerCase().split("-")[0] === language;
    });
    if (match) {
      return match;
    }
  }
  return DEFAULT_LANGUAGE;
}

export async function loadMessages() {
  const language = pickLanguage(navigator.languages ?? []);
  const response = await fetch(`/locales/${language}.json`);
  if (!response.ok) {
    throw new Error(`Could not load the ${language} messages.`);
  }
  setMessages(await response.json(), language);
  document.documentElement.lang = language;
}

export function setMessages(newMessages, newLocale) {
  messages = newMessages;
  locale = newLocale;
}

function lookup(key) {
  return key.split(".").reduce((node, part) => node?.[part], messages);
}

function fill(text, params) {
  return text.replace(/\{(\w+)\}/g, (match, name) => (name in params ? String(params[name]) : match));
}

/** The text of the key with each `{param}` replaced. A missing key returns the key itself. */
export function t(key, params = {}) {
  const value = lookup(key);
  return typeof value === "string" ? fill(value, params) : key;
}

/** Picks the plural category with `Intl.PluralRules` and replaces `{count}` too. */
export function tPlural(key, count, params = {}) {
  const forms = lookup(key);
  if (!forms || typeof forms !== "object") {
    return key;
  }
  const category = new Intl.PluralRules(locale).select(count);
  return fill(forms[category] ?? forms.other, { ...params, count });
}

/** A "YYYY-MM-DD" date, formatted in UTC so it never shifts a day. */
export function formatDate(isoDate, options = { dateStyle: "long" }) {
  const [year, month, day] = isoDate.split("-").map(Number);
  return new Intl.DateTimeFormat(locale, { ...options, timeZone: "UTC" }).format(Date.UTC(year, month - 1, day));
}

/** Date and time of a moment, in the browser's time zone, for "{date} às {time}". */
export function formatDateTime(date) {
  return {
    date: new Intl.DateTimeFormat(locale, { dateStyle: "long" }).format(date),
    time: new Intl.DateTimeFormat(locale, { timeStyle: "short" }).format(date),
  };
}

export function formatMoney({ amountMinor, currencyCode }) {
  const formatter = new Intl.NumberFormat(locale, { style: "currency", currency: currencyCode });
  const digits = formatter.resolvedOptions().maximumFractionDigits;
  return formatter.format(amountMinor / 10 ** digits);
}

/**
 * The group's gift value (BR-02): "Até: R$ 200,00", "A partir de: R$ 100,00",
 * "Entre: R$ 100,00 e R$ 200,00" or "Valor: R$ 80,00" when both are the same. Pages show it after
 * the banknote symbol. `null` when the group has neither value. Groups from before 1.1 only have a
 * maximum.
 */
export function formatGiftValue({ minGiftValue, maxGiftValue }) {
  if (minGiftValue && maxGiftValue) {
    if (minGiftValue.amountMinor === maxGiftValue.amountMinor) {
      return t("giftValue.exact", { value: formatMoney(minGiftValue) });
    }
    return t("giftValue.between", { min: formatMoney(minGiftValue), max: formatMoney(maxGiftValue) });
  }
  if (minGiftValue) {
    return t("giftValue.minimum", { value: formatMoney(minGiftValue) });
  }
  return maxGiftValue ? t("giftValue.maximum", { value: formatMoney(maxGiftValue) }) : null;
}

/**
 * The gift value for use inside a sentence: "até R$ 200,00", "a partir de R$ 100,00",
 * "entre R$ 100,00 e R$ 200,00" or just "R$ 80,00". `null` when the group has neither value.
 */
export function formatGiftValueInline({ minGiftValue, maxGiftValue }) {
  if (minGiftValue && maxGiftValue) {
    if (minGiftValue.amountMinor === maxGiftValue.amountMinor) {
      return formatMoney(minGiftValue);
    }
    return t("giftValue.inline.between", { min: formatMoney(minGiftValue), max: formatMoney(maxGiftValue) });
  }
  if (minGiftValue) {
    return t("giftValue.inline.minimum", { value: formatMoney(minGiftValue) });
  }
  return maxGiftValue ? t("giftValue.inline.maximum", { value: formatMoney(maxGiftValue) }) : null;
}

/** How many suggestions a person added: "Ainda não adicionou sugestões", "1 sugestão" or "3 sugestões". */
export function formatMemberStatus(count) {
  // Portuguese uses the "one" form for zero, so it needs its own text.
  return count === 0 ? t("groupMembers.status.empty") : tPlural("groupMembers.status.count", count);
}

export function formatList(names) {
  return new Intl.ListFormat(locale, { type: "conjunction" }).format(names);
}

import { t } from "./i18n.js";

// DOM helpers. Text always goes in through `textContent` (section 8.10).

/** Creates an element with a class and text. */
export function element(tag, { className, text } = {}) {
  const node = document.createElement(tag);
  if (className) {
    node.className = className;
  }
  if (text !== undefined) {
    node.textContent = text;
  }
  return node;
}

export function byId(id) {
  return document.getElementById(id);
}

/** Fills every element marked with `data-i18n` (text) or `data-i18n-placeholder`. */
export function applyStaticTexts(root = document) {
  root.querySelectorAll("[data-i18n]").forEach((node) => {
    node.textContent = t(node.dataset.i18n);
  });
  root.querySelectorAll("[data-i18n-placeholder]").forEach((node) => {
    node.placeholder = t(node.dataset.i18nPlaceholder);
  });
}

const SVG_NAMESPACE = "http://www.w3.org/2000/svg";

/** Lucide icons built in JavaScript; the other ones are inline in the HTML. */
const ICON_PATHS = {
  "arrow-up-right": ["M7 7h10v10", "M7 17 17 7"],
  "chevron-right": ["m9 18 6-6-6-6"],
};

/** A decorative Lucide icon, as large as its CSS class says. */
export function icon(name, className) {
  const svg = document.createElementNS(SVG_NAMESPACE, "svg");
  const attributes = {
    class: className,
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "currentColor",
    "stroke-width": "2",
    "stroke-linecap": "round",
    "stroke-linejoin": "round",
    "aria-hidden": "true",
  };
  Object.entries(attributes).forEach(([key, value]) => svg.setAttribute(key, value));
  ICON_PATHS[name].forEach((data) => {
    const path = document.createElementNS(SVG_NAMESPACE, "path");
    path.setAttribute("d", data);
    svg.append(path);
  });
  return svg;
}

/** The first character of a name as a person reads it (a whole emoji or accented letter), in upper case. */
export function initial(name) {
  const trimmed = name.trim();
  if (!trimmed) {
    return "";
  }
  const [first] = typeof Intl.Segmenter === "function"
    ? [...new Intl.Segmenter(undefined, { granularity: "grapheme" }).segment(trimmed)].map((part) => part.segment)
    : [...trimmed];
  return first.toLocaleUpperCase();
}

/** A decorative circle with the initial, colored by position like the app's `avatarColors(at:)`. */
export function avatar(name, index) {
  const node = element("span", { className: `avatar avatar-medium avatar-${(index % 6) + 1}`, text: initial(name) });
  node.setAttribute("aria-hidden", "true");
  return node;
}

/** The host shown on a suggestion link, without "www.". */
function siteName(link) {
  try {
    return new URL(link).hostname.replace(/^www\./, "");
  } catch {
    return link;
  }
}

/**
 * A suggestion card, the same layout on the reveal and on "Minhas sugestões". Someone else's
 * suggestion gets `reportHref`, which adds the "Denunciar" link (BR-62).
 */
export function wishCard(wish, { reportHref } = {}) {
  const card = element("article", { className: "wish-card" });
  card.append(element("p", { className: "wish-title", text: wish.description }));

  const pills = [];
  if (wish.size) {
    pills.push(t("wish.size", { value: wish.size }));
  }
  if (wish.color) {
    pills.push(t("wish.color", { value: wish.color }));
  }
  if (pills.length > 0) {
    const row = element("p", { className: "pills" });
    pills.forEach((text) => row.append(element("span", { className: "pill", text })));
    card.append(row);
  }
  if (wish.notes) {
    card.append(element("p", { className: "wish-notes", text: wish.notes }));
  }
  if (wish.link) {
    const site = siteName(wish.link);
    const anchor = element("a", { className: "wish-link", text: site });
    anchor.href = wish.link;
    anchor.target = "_blank";
    anchor.rel = "noopener noreferrer";
    anchor.setAttribute("aria-label", t("wish.link.accessibilityLabel", { site }));
    anchor.append(icon("arrow-up-right", "wish-link-arrow"));
    card.append(anchor);
  }
  if (reportHref) {
    const report = element("a", { className: "wish-report small", text: t("wish.report.action") });
    report.href = reportHref;
    report.setAttribute("aria-label", t("wish.report.accessibilityLabel", { description: wish.description }));
    card.append(report);
  }
  return card;
}

/** Makes a screen reader read the text once. */
export function announce(text) {
  const announcer = byId("announcer");
  announcer.textContent = "";
  window.setTimeout(() => {
    announcer.textContent = text;
  }, 100);
}

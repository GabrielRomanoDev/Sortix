import { addWish, loadMemberWishes, loadMyWishes, removeWish, reveal, resolveLink, updateWish } from "./data.js";
import { Reason } from "./errors.js";
import { formatDate, formatDateTime, formatMoney, loadMessages, t, tPlural } from "./i18n.js";
import { LIMITS } from "./limits.js";
import { applyStaticTexts, byId, element, wishCard } from "./render.js";
import { reportHref } from "./report.js";
import { createWishesSection } from "./wishes.js";

// The participant page at /g/<token> (flows 4.6, 4.7 and 4.8): access, reveal and own suggestions.

const VIEWS = ["loading", "message-view", "access-view", "reveal-view", "wishes-view"];

const token = decodeURIComponent(window.location.pathname.split("/")[2] ?? "");

const wishes = createWishesSection({
  load: () => loadMyWishes(token),
  add: (input) => addWish(token, input),
  update: (wishId, input) => updateWish(token, wishId, input),
  remove: (wishId) => removeWish(token, wishId),
  onLinkLost: () => showError(Reason.LINK_NOT_FOUND),
});

function showOnly(...ids) {
  VIEWS.forEach((id) => {
    byId(id).hidden = !ids.includes(id);
  });
}

function focus(id) {
  byId(id).focus();
}

// MARK: - Errors

/** Invalid links have no retry; anything else offers "Tentar novamente". */
function showError(reason, retry) {
  const texts = {
    [Reason.INVALID_TOKEN]: ["common.invalidLink.title", "common.invalidLink.message"],
    [Reason.LINK_NOT_FOUND]: ["common.invalidLink.title", "common.invalidLink.message"],
    [Reason.ORGANIZER_LINK_BLOCKED]: ["groupAccess.organizerBlocked.title", "groupAccess.organizerBlocked.message"],
    [Reason.NETWORK]: ["common.error.network.title", "common.error.network.message"],
  };
  const [title, message] = texts[reason] ?? ["common.error.generic.title", "common.error.generic.message"];
  byId("message-title").textContent = t(title);
  byId("message-text").textContent = t(message);
  const retryButton = byId("message-retry");
  const canRetry = retry && reason !== Reason.INVALID_TOKEN && reason !== Reason.LINK_NOT_FOUND
    && reason !== Reason.ORGANIZER_LINK_BLOCKED;
  retryButton.hidden = !canRetry;
  retryButton.onclick = canRetry ? retry : null;
  showOnly("message-view");
  focus("message-title");
}

// MARK: - Access

async function openLink() {
  showOnly("loading");
  try {
    const link = await resolveLink(token);
    renderAccess(link);
    showOnly("access-view", "wishes-view");
    focus("group-name");
    wishes.load();
  } catch (error) {
    showError(error.reason, openLink);
  }
}

function renderAccess(link) {
  document.title = `${link.groupName} · Sortix`;
  byId("group-name").textContent = link.groupName;
  byId("group-subtitle").textContent = tPlural("groupAccess.subtitle", link.participantCount);
  byId("owner-notice").textContent = t("groupAccess.ownerNotice", { name: link.participantName });

  const titleKey = link.revealedAt ? "groupAccess.reveal.titleAgain" : "groupAccess.reveal.title";
  byId("reveal-title").textContent = t(titleKey);
  byId("reveal-message").textContent = t("groupAccess.reveal.message");
  const revealedAt = byId("revealed-at");
  revealedAt.hidden = !link.revealedAt;
  if (link.revealedAt) {
    revealedAt.textContent = t("groupAccess.revealedAt", formatDateTime(link.revealedAt));
  }
  renderRules(link.rules);
  renderMembers(link);
}

function renderRules(rules) {
  const items = [];
  if (rules.maxGiftValue) {
    items.push(["groupRules.maxValue.label", formatMoney(rules.maxGiftValue)]);
  }
  if (rules.eventDate) {
    items.push(["groupRules.eventDate.label", formatDate(rules.eventDate)]);
  }
  if (rules.location) {
    items.push(["groupRules.location.label", rules.location]);
  }
  const list = byId("rules-list");
  list.replaceChildren();
  items.forEach(([label, value]) => {
    const row = element("div", { className: "rule" });
    row.append(element("dt", { text: t(label) }), element("dd", { text: value }));
    list.append(row);
  });
  list.hidden = items.length === 0;

  const notes = byId("rules-notes");
  notes.textContent = rules.notes ?? "";
  notes.hidden = !rules.notes;
  byId("rules-empty").hidden = items.length > 0 || Boolean(rules.notes);
}

// MARK: - Group suggestions

/** Everyone else in the group, each opening their suggestions in place (BR-57). */
function renderMembers(link) {
  const members = link.members
    .filter((member) => member.id !== link.participantId)
    .sort((first, second) => first.name.localeCompare(second.name, document.documentElement.lang));
  const list = byId("members-list");
  list.replaceChildren(...members.map((member) => memberItem(member, link.groupId)));
  byId("members-card").hidden = members.length === 0;
}

function memberItem(member, groupId) {
  const item = element("li", { className: "member" });
  const panelId = `member-${member.id}`;
  const button = element("button", { className: "member-button", text: member.name });
  button.type = "button";
  button.setAttribute("aria-expanded", "false");
  button.setAttribute("aria-controls", panelId);
  const panel = element("div", { className: "member-panel" });
  panel.id = panelId;
  panel.hidden = true;
  button.addEventListener("click", () => {
    const isOpening = panel.hidden;
    panel.hidden = !isOpening;
    button.setAttribute("aria-expanded", String(isOpening));
    if (isOpening) {
      loadMember(member, groupId, panel);
    }
  });
  item.append(button, panel);
  return item;
}

async function loadMember(member, groupId, panel) {
  panel.replaceChildren(element("p", { className: "secondary", text: t("page.loading") }));
  try {
    const memberWishes = await loadMemberWishes(token, groupId, member.id);
    if (memberWishes.length === 0) {
      const empty = t("reveal.wishes.empty", { name: member.name });
      panel.replaceChildren(element("p", { className: "secondary", text: empty }));
      return;
    }
    const list = element("ul", { className: "wish-list" });
    memberWishes.forEach((wish) => {
      const item = element("li");
      const href = reportHref({ groupId, memberName: member.name, description: wish.description });
      item.append(wishCard(wish, { reportHref: href }));
      list.append(item);
    });
    panel.replaceChildren(list);
  } catch (error) {
    const message = error.reason === Reason.NETWORK
      ? `${t("common.error.network.title")}. ${t("common.error.network.message")}`
      : t("common.error.generic.message");
    const retry = element("button", { className: "button button-small", text: t("common.action.retry") });
    retry.type = "button";
    retry.addEventListener("click", () => loadMember(member, groupId, panel));
    panel.replaceChildren(element("p", { className: "feedback", text: message }), retry);
  }
}

// MARK: - Reveal

async function openReveal() {
  showOnly("loading");
  try {
    renderReveal(await reveal(token));
    showOnly("reveal-view");
    focus("receiver-name");
  } catch (error) {
    showError(error.reason, openReveal);
  }
}

function renderReveal(result) {
  byId("receiver-name").textContent = result.receiverName;

  const summary = rulesSummary(result.rules);
  const rulesLine = byId("reveal-rules");
  rulesLine.textContent = summary ?? "";
  rulesLine.hidden = !summary;

  byId("receiver-wishes-title").textContent = t("reveal.section.wishes", { name: result.receiverName });
  const count = byId("receiver-wishes-count");
  count.textContent = t("reveal.section.count", { count: result.wishes.length, max: LIMITS.maxWishes });
  count.hidden = result.wishes.length === 0;

  const list = byId("receiver-wishes");
  list.replaceChildren(...result.wishes.map((wish) => {
    const item = element("li");
    const href = reportHref({
      groupId: result.groupId,
      memberName: result.receiverName,
      description: wish.description,
    });
    item.append(wishCard(wish, { reportHref: href }));
    return item;
  }));
  const empty = byId("receiver-wishes-empty");
  empty.textContent = t("reveal.wishes.empty", { name: result.receiverName });
  empty.hidden = result.wishes.length > 0;
}

/** "Até R$ 100,00 · troca em 20/12", with only the filled-in rules. */
function rulesSummary(rules) {
  const value = rules.maxGiftValue ? formatMoney(rules.maxGiftValue) : null;
  const date = rules.eventDate ? formatDate(rules.eventDate, { day: "2-digit", month: "2-digit" }) : null;
  if (value && date) {
    return t("reveal.rulesSummary.both", { value, date });
  }
  if (value) {
    return t("reveal.rulesSummary.maxValue", { value });
  }
  return date ? t("reveal.rulesSummary.eventDate", { date }) : null;
}

// MARK: - Start

async function start() {
  try {
    await loadMessages();
  } catch {
    // Without the texts nothing can be shown; the static notice in the HTML stays.
    return;
  }
  document.title = t("page.title");
  applyStaticTexts();
  byId("reveal-button").addEventListener("click", openReveal);
  byId("reveal-back").addEventListener("click", openLink);
  openLink();
}

start();

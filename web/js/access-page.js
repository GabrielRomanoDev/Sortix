import { addWish, loadMemberWishes, loadMyWishes, removeWish, reveal, resolveLink, updateWish } from "./data.js";
import { Reason } from "./errors.js";
import {
  formatDate,
  formatDateTime,
  formatGiftValue,
  formatGiftValueInline,
  formatMemberStatus,
  loadMessages,
  t,
  tPlural,
} from "./i18n.js";
import { LIMITS } from "./limits.js";
import { applyStaticTexts, avatar, byId, element, icon, initial, wishCard } from "./render.js";
import { reportHref } from "./report.js";
import { createWishesSection } from "./wishes.js";

// The participant page at /g/<token> (flows 4.6, 4.7 and 4.8): access, the other participants'
// suggestions, reveal and own suggestions, each shown as its own screen, like the app.

const VIEWS = ["loading", "message-view", "access-view", "members-view", "reveal-view", "wishes-view"];

const token = decodeURIComponent(window.location.pathname.split("/")[2] ?? "");

let members = [];
let groupId = null;

const wishes = createWishesSection({
  load: () => loadMyWishes(token),
  add: (input) => addWish(token, input),
  update: (wishId, input) => updateWish(token, wishId, input),
  remove: (wishId) => removeWish(token, wishId),
  onLinkLost: () => showError(Reason.LINK_NOT_FOUND),
  onChange: (count) => renderWishesSummary(count),
});

function showOnly(...ids) {
  VIEWS.forEach((id) => {
    byId(id).hidden = !ids.includes(id);
  });
  window.scrollTo(0, 0);
}

function focus(id) {
  byId(id).focus();
}

// MARK: - Errors

/** Invalid links have no retry; anything else offers "Tentar novamente". */
function showError(reason, retry) {
  const texts = {
    [Reason.INVALID_TOKEN]: ["common.invalidLink.title", "common.invalidLink.message", "confused"],
    [Reason.LINK_NOT_FOUND]: ["common.invalidLink.title", "common.invalidLink.message", "confused"],
    [Reason.ORGANIZER_LINK_BLOCKED]: [
      "groupAccess.organizerBlocked.title",
      "groupAccess.organizerBlocked.message",
      "confused",
    ],
    [Reason.NETWORK]: ["common.error.network.title", "common.error.network.message", "offline"],
  };
  const [title, message, mascot] = texts[reason]
    ?? ["common.error.generic.title", "common.error.generic.message", "dizzy"];
  byId("message-mascot").src = `/images/mascot/${mascot}.webp`;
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
    showAccess();
    renderWishesSummary(0);
    wishes.load();
  } catch (error) {
    showError(error.reason, openLink);
  }
}

function showAccess(focusId = "group-name") {
  showOnly("access-view");
  focus(focusId);
}

function renderAccess(link) {
  document.title = `${link.groupName} · Sortix`;
  byId("group-name").textContent = link.groupName;
  renderDetails(link.rules);
  renderGiftValue(link.rules);

  byId("owner-initial").textContent = initial(link.participantName);
  byId("reveal-owner").textContent = t("groupAccess.reveal.owner", { name: link.participantName });
  byId("reveal-title").textContent = t("groupAccess.reveal.title");
  byId("owner-notice").textContent = t("groupAccess.ownerNotice", { name: link.participantName });
  const revealedAt = byId("revealed-at");
  revealedAt.hidden = !link.revealedAt;
  if (link.revealedAt) {
    revealedAt.textContent = t("groupAccess.revealedAt", formatDateTime(link.revealedAt));
  }
  renderMembersCard(link);
}

/** Location, date and notes, only the ones the organizer filled in (the value is on the reveal). */
function renderDetails(rules) {
  const location = rules.location ?? "";
  const date = rules.eventDate ? formatDate(rules.eventDate, { day: "numeric", month: "short", year: "numeric" }) : "";
  byId("group-location-value").textContent = location;
  byId("group-location").hidden = !location;
  byId("group-date-value").textContent = date;
  byId("group-date").hidden = !date;
  byId("group-details").hidden = !location && !date;

  const notes = rules.notes ?? "";
  byId("group-notes").textContent = notes;
  byId("group-notes").hidden = !notes;
  byId("group-notes-divider").hidden = !notes;
}

/** The gift value on the group card, above the suggestion form and in the empty suggestions message. */
function renderGiftValue(rules) {
  const giftValue = formatGiftValue(rules);
  showGiftValue("group-gift-value", giftValue);
  showGiftValue("wish-form-gift-value", giftValue);
  byId("wishes-empty-message").textContent = giftValue
    ? t("myWishes.empty.messageWithGiftValue", { value: formatGiftValueInline(rules) })
    : t("myWishes.empty.message");
}

/** Fills a banknote line (`<id>-text`) and hides it when the group has no gift value. */
function showGiftValue(id, giftValue) {
  byId(`${id}-text`).textContent = giftValue ?? "";
  byId(id).hidden = !giftValue;
}

// MARK: - Own suggestions summary

/** The "Suas sugestões de presente" card: a line, five segments and the button follow the count. */
function renderWishesSummary(count) {
  const max = LIMITS.maxWishes;
  let messageKey = "groupAccess.myWishes.message.partial";
  let actionKey = "groupAccess.myWishes.action.addMore";
  if (count === 0) {
    messageKey = "groupAccess.myWishes.message.empty";
    actionKey = "groupAccess.myWishes.action.add";
  } else if (count >= max) {
    messageKey = "groupAccess.myWishes.message.full";
    actionKey = "groupAccess.myWishes.action.view";
  }
  byId("my-wishes-message").textContent = t(messageKey, { count, max });
  byId("my-wishes-button").textContent = t(actionKey);

  const progress = byId("my-wishes-progress");
  progress.setAttribute("aria-label", t("groupAccess.myWishes.progress.accessibilityLabel", { count, max }));
  [...progress.children].forEach((segment, index) => {
    segment.classList.toggle("is-filled", index < count);
  });
}

function openWishes() {
  showOnly("wishes-view");
  focus("wishes-title");
}

// MARK: - Group suggestions

/** Everyone else in the group, sorted by name. The card is hidden when there is nobody. */
function renderMembersCard(link) {
  members = link.members
    .filter((member) => member.id !== link.participantId)
    .sort((first, second) => first.name.localeCompare(second.name, document.documentElement.lang));
  groupId = link.groupId;
  byId("members-button").hidden = members.length === 0;
}

function openMembers() {
  renderMembers();
  showOnly("members-view");
  focus("members-title");
}

/** Shows the names at once and reads everyone's suggestions in parallel (BR-57). */
function renderMembers() {
  byId("members-count").textContent = tPlural("groupMembers.section.count", members.length);
  const rows = members.map(createMemberRow);
  byId("members-list").replaceChildren(...rows.map((row) => row.item));
  rows.forEach(loadMember);
}

function createMemberRow(member, index) {
  const panel = element("div", { className: "member-panel" });
  panel.id = `member-${member.id}`;
  panel.hidden = true;

  const status = element("span", { className: "member-status" });
  status.hidden = true;
  const text = element("span", { className: "member-text" });
  text.append(element("span", { className: "member-name", text: member.name }), status);

  const button = element("button", { className: "member-button is-loading" });
  button.type = "button";
  button.setAttribute("aria-expanded", "false");
  button.setAttribute("aria-controls", panel.id);
  button.append(avatar(member.name, index), text, icon("chevron-right", "chevron"));

  const item = element("li", { className: "member" });
  item.append(button, panel);
  const row = { member, item, button, status, panel, hasFailed: false };
  button.addEventListener("click", () => toggleMember(row));
  return row;
}

function toggleMember(row) {
  if (row.button.getAttribute("aria-disabled") === "true") {
    return;
  }
  const isOpening = row.panel.hidden;
  row.panel.hidden = !isOpening;
  row.button.setAttribute("aria-expanded", String(isOpening));
  if (isOpening && row.hasFailed) {
    loadMember(row);
  }
}

/** A failed read leaves the row with the name alone; opening it tries again. */
async function loadMember(row) {
  row.hasFailed = false;
  row.panel.replaceChildren(element("p", { className: "secondary", text: t("page.loading") }));
  try {
    const memberWishes = await loadMemberWishes(token, groupId, row.member.id);
    renderMemberStatus(row, memberWishes.length);
    renderMemberWishes(row, memberWishes);
  } catch (error) {
    row.hasFailed = true;
    renderMemberError(row, error);
  } finally {
    row.button.classList.remove("is-loading");
  }
}

function renderMemberStatus(row, count) {
  const status = formatMemberStatus(count);
  row.status.textContent = status;
  row.status.hidden = false;
  row.button.setAttribute("aria-label", t("groupMembers.row.accessibilityLabel", { name: row.member.name, status }));
  if (count === 0) {
    disableMember(row);
  }
}

/** Nothing to open. `aria-disabled` instead of `disabled` keeps the focus and the row readable. */
function disableMember(row) {
  row.panel.hidden = true;
  row.button.removeAttribute("aria-expanded");
  row.button.removeAttribute("aria-controls");
  row.button.setAttribute("aria-disabled", "true");
}

function renderMemberWishes(row, memberWishes) {
  const list = element("ul", { className: "wish-list" });
  memberWishes.forEach((wish) => {
    const item = element("li");
    const href = reportHref({ groupId, memberName: row.member.name, description: wish.description });
    item.append(wishCard(wish, { reportHref: href }));
    list.append(item);
  });
  row.panel.replaceChildren(list);
}

function renderMemberError(row, error) {
  const message = error.reason === Reason.NETWORK
    ? `${t("common.error.network.title")}. ${t("common.error.network.message")}`
    : t("common.error.generic.message");
  const retry = element("button", { className: "button button-small", text: t("common.action.retry") });
  retry.type = "button";
  retry.addEventListener("click", () => loadMember(row));
  row.panel.replaceChildren(element("p", { className: "feedback", text: message }), retry);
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
  byId("receiver-wishes-title").textContent = t("reveal.section.wishes", { name: result.receiverName });
  showGiftValue("receiver-gift-value", formatGiftValue(result.rules));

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
  byId("receiver-wishes-empty-text").textContent = t("reveal.wishes.empty", { name: result.receiverName });
  byId("receiver-wishes-empty").hidden = result.wishes.length > 0;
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
  byId("my-wishes-button").addEventListener("click", openWishes);
  byId("wishes-back").addEventListener("click", () => showAccess("my-wishes-button"));
  byId("members-button").addEventListener("click", openMembers);
  byId("members-back").addEventListener("click", () => showAccess("members-button"));
  openLink();
}

start();

import { addWish, loadMemberWishes, loadMyWishes, removeWish, reveal, resolveLink, updateWish } from "./data.js";
import { Reason } from "./errors.js";
import { formatDate, formatDateTime, formatGiftValue, loadMessages, t } from "./i18n.js";
import { LIMITS } from "./limits.js";
import { applyStaticTexts, avatar, byId, element, initial, wishCard } from "./render.js";
import { reportHref } from "./report.js";
import { createWishesSection } from "./wishes.js";

// The participant page at /g/<token> (flows 4.6, 4.7 and 4.8): access, the other participants'
// suggestions, reveal and own suggestions, each shown as its own screen, like the app.

const VIEWS = ["loading", "message-view", "access-view", "members-view", "reveal-view", "wishes-view"];

const token = decodeURIComponent(window.location.pathname.split("/")[2] ?? "");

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
  renderMembers(link);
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

/**
 * The access screen leaves the gift value out, so the suggestion screens show it: it guides what
 * people suggest and what the others buy.
 */
function renderGiftValue(rules) {
  const giftValue = formatGiftValue(rules);
  const intro = giftValue ? t("myWishes.introWithGiftValue", { value: giftValue }) : t("myWishes.intro");
  document.querySelectorAll(".my-wishes-intro").forEach((paragraph) => {
    paragraph.textContent = intro;
  });
  const membersLine = byId("members-gift-value");
  membersLine.textContent = giftValue ? t("giftValue.summary", { value: giftValue }) : "";
  membersLine.hidden = !giftValue;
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

/** Everyone else in the group, each opening their suggestions in place (BR-57). */
function renderMembers(link) {
  const members = link.members
    .filter((member) => member.id !== link.participantId)
    .sort((first, second) => first.name.localeCompare(second.name, document.documentElement.lang));
  const list = byId("members-list");
  list.replaceChildren(...members.map((member, index) => memberItem(member, index, link.groupId)));
  byId("members-button").hidden = members.length === 0;
}

function memberItem(member, index, groupId) {
  const item = element("li", { className: "member" });
  const panelId = `member-${member.id}`;
  const button = element("button", { className: "member-button" });
  button.type = "button";
  button.setAttribute("aria-expanded", "false");
  button.setAttribute("aria-controls", panelId);
  button.append(avatar(member.name, index), element("span", { className: "member-name", text: member.name }));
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

/** "Valor: até R$ 100,00 · troca em 20/12", with only the filled-in rules. */
function rulesSummary(rules) {
  const value = formatGiftValue(rules);
  const date = rules.eventDate ? formatDate(rules.eventDate, { day: "2-digit", month: "2-digit" }) : null;
  if (value && date) {
    return t("reveal.rulesSummary.both", { value, date });
  }
  if (value) {
    return t("giftValue.summary", { value });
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
  byId("my-wishes-button").addEventListener("click", openWishes);
  byId("wishes-back").addEventListener("click", () => showAccess("my-wishes-button"));
  byId("members-button").addEventListener("click", () => {
    showOnly("members-view");
    focus("members-title");
  });
  byId("members-back").addEventListener("click", () => showAccess("members-button"));
  openLink();
}

start();

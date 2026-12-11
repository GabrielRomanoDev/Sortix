import { Reason } from "./errors.js";
import { t, tPlural } from "./i18n.js";
import { LIMITS } from "./limits.js";
import { announce, byId, element, wishCard } from "./render.js";
import { hasErrors, validateWish } from "./validation.js";

// The "Minhas sugestões" section: list, add, edit and remove (screens 8 and 8b, flow 4.8).

const FIELDS = ["description", "size", "color", "link", "notes"];

/**
 * `operations` has `load`, `add`, `update` and `remove`, each returning the updated list,
 * `onLinkLost`, called when the link stops being valid, and `onChange`, called with the number of
 * suggestions whenever the list is shown, for the summary card on the access screen.
 */
export function createWishesSection(operations) {
  let wishes = [];
  let editingId = null;

  const form = byId("wish-form");
  const fieldset = byId("wish-fields");
  const feedback = byId("wishes-feedback");

  form.addEventListener("submit", (event) => {
    event.preventDefault();
    save();
  });
  byId("wish-cancel").addEventListener("click", () => {
    resetForm();
    render();
  });
  byId("wishes-retry").addEventListener("click", () => load());

  function input(field) {
    return byId(`wish-${field}`);
  }

  function formValues() {
    return Object.fromEntries(FIELDS.map((field) => [field, input(field).value]));
  }

  // MARK: - Loading

  async function load() {
    byId("wishes-loading").hidden = false;
    byId("wishes-error").hidden = true;
    try {
      wishes = await operations.load();
      byId("wishes-loading").hidden = true;
      render();
    } catch (error) {
      byId("wishes-loading").hidden = true;
      if (error.reason === Reason.LINK_NOT_FOUND) {
        operations.onLinkLost();
        return;
      }
      byId("wishes-error-text").textContent = errorMessage(error.reason);
      byId("wishes-error").hidden = false;
      byId("wishes-list").replaceChildren();
      byId("wishes-empty").hidden = true;
      byId("wishes-limit").hidden = true;
      form.hidden = true;
    }
  }

  // MARK: - Rendering

  function render() {
    operations.onChange?.(wishes.length);
    byId("wishes-list").replaceChildren(...wishes.map(listItem));
    byId("wishes-intro").hidden = wishes.length === 0;
    byId("wishes-empty").hidden = wishes.length > 0;

    const isFull = wishes.length >= LIMITS.maxWishes;
    const limit = byId("wishes-limit");
    limit.textContent = tPlural("myWishes.limitReached", LIMITS.maxWishes);
    limit.hidden = !isFull || editingId !== null;
    form.hidden = isFull && editingId === null;
    byId("wish-form-title").textContent = t(editingId ? "wishForm.title.edit" : "wishForm.title.add");
    byId("wish-cancel").hidden = editingId === null;
  }

  function listItem(wish) {
    const item = element("li");
    const card = wishCard(wish);
    const actions = element("div", { className: "wish-actions" });
    const edit = element("button", { className: "button button-small", text: t("myWishes.action.edit") });
    edit.type = "button";
    edit.addEventListener("click", () => startEditing(wish));
    const remove = element("button", {
      className: "button button-small button-destructive",
      text: t("myWishes.action.remove"),
    });
    remove.type = "button";
    remove.addEventListener("click", () => confirmRemoval(wish));
    actions.append(edit, remove);
    card.append(actions);
    item.append(card);
    return item;
  }

  // MARK: - Form

  function startEditing(wish) {
    editingId = wish.wishId;
    FIELDS.forEach((field) => {
      input(field).value = wish[field] ?? "";
    });
    clearErrors();
    feedback.textContent = "";
    render();
    byId("wish-form-title").focus();
  }

  function resetForm() {
    editingId = null;
    form.reset();
    clearErrors();
  }

  function clearErrors() {
    FIELDS.forEach((field) => showFieldError(field, null));
  }

  function showFieldError(field, error) {
    const message = error ? fieldErrorMessage(field, error) : "";
    byId(`wish-${field}-error`).textContent = message;
    if (message) {
      input(field).setAttribute("aria-invalid", "true");
    } else {
      input(field).removeAttribute("aria-invalid");
    }
  }

  function fieldErrorMessage(field, error) {
    switch (error.reason) {
      case "empty":
        return t("wishForm.description.error.empty");
      case "invalidLink":
        return t("wishForm.link.error.invalid");
      case "offensiveContent":
        return t("wishForm.error.offensive");
      default:
        return tPlural("validation.tooLong", error.limit);
    }
  }

  async function save() {
    const values = formValues();
    const errors = validateWish(values);
    FIELDS.forEach((field) => showFieldError(field, errors[field]));
    if (hasErrors(errors)) {
      input(FIELDS.find((field) => errors[field])).focus();
      return;
    }
    feedback.textContent = "";
    fieldset.disabled = true;
    try {
      wishes = editingId ? await operations.update(editingId, values) : await operations.add(values);
      resetForm();
      render();
      announce(t("myWishes.announcement.saved"));
    } catch (error) {
      handleChangeError(error);
    } finally {
      fieldset.disabled = false;
    }
  }

  // MARK: - Removal

  async function confirmRemoval(wish) {
    const question = `${t("myWishes.remove.title")}\n\n${t("myWishes.remove.message", {
      description: wish.description,
    })}`;
    if (!window.confirm(question)) {
      return;
    }
    feedback.textContent = "";
    try {
      wishes = await operations.remove(wish.wishId);
      if (editingId === wish.wishId) {
        resetForm();
      }
      render();
      announce(t("myWishes.announcement.removed"));
    } catch (error) {
      handleChangeError(error);
    }
  }

  // MARK: - Errors

  /** The typed data is kept, except when the list changed elsewhere and is read again. */
  function handleChangeError(error) {
    switch (error.reason) {
      case Reason.LINK_NOT_FOUND:
        operations.onLinkLost();
        return;
      case Reason.WISH_LIMIT_REACHED:
        feedback.textContent = tPlural("myWishes.limitReached", LIMITS.maxWishes);
        load();
        return;
      case Reason.WISH_NOT_FOUND:
        feedback.textContent = t("wishForm.error.notFound");
        resetForm();
        load();
        return;
      default:
        feedback.textContent = errorMessage(error.reason);
    }
  }

  function errorMessage(reason) {
    if (reason === Reason.NETWORK) {
      return `${t("common.error.network.title")}. ${t("common.error.network.message")}`;
    }
    return t("common.error.generic.message");
  }

  return { load };
}

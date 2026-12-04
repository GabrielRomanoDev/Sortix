import { t } from "./i18n.js";

// Content reports (BR-62, App Store guideline 1.2), the same email as `SupportEmail` in the app.

export const SUPPORT_EMAIL = "sortixamigosecreto@gmail.com";

/**
 * A `mailto:` link with the report already filled in, so the person only sends it. It names the
 * group by its ID, never by the token, so the email does not open anyone's draw.
 */
export function reportHref({ groupId, memberName, description }) {
  const subject = encodeURIComponent(t("wishReport.subject"));
  const body = encodeURIComponent(t("wishReport.body", { name: memberName, description, group: groupId }));
  return `mailto:${SUPPORT_EMAIL}?subject=${subject}&body=${body}`;
}

// Reason codes of section 13.2. Firestore never returns user-facing text.
export const Reason = Object.freeze({
  INVALID_TOKEN: "INVALID_TOKEN",
  LINK_NOT_FOUND: "LINK_NOT_FOUND",
  ORGANIZER_LINK_BLOCKED: "ORGANIZER_LINK_BLOCKED",
  WISH_LIMIT_REACHED: "WISH_LIMIT_REACHED",
  WISH_NOT_FOUND: "WISH_NOT_FOUND",
  NETWORK: "NETWORK",
  QUOTA_EXCEEDED: "QUOTA_EXCEEDED",
  UNKNOWN: "UNKNOWN",
});

export class ServiceError extends Error {
  constructor(reason) {
    super(reason);
    this.name = "ServiceError";
    this.reason = reason;
  }
}

/**
 * Turns an SDK error into a `ServiceError`.
 * `permission-denied` on a link or a result means the organizer's device opened someone else's link.
 */
export function toServiceError(error, { deniedMeansBlocked = false } = {}) {
  if (error instanceof ServiceError) {
    return error;
  }
  switch (error?.code) {
    case "unavailable":
    case "deadline-exceeded":
    case "auth/network-request-failed":
      return new ServiceError(Reason.NETWORK);
    case "resource-exhausted":
      return new ServiceError(Reason.QUOTA_EXCEEDED);
    case "permission-denied":
      return new ServiceError(deniedMeansBlocked ? Reason.ORGANIZER_LINK_BLOCKED : Reason.UNKNOWN);
    default:
      return new ServiceError(isOffline() ? Reason.NETWORK : Reason.UNKNOWN);
  }
}

function isOffline() {
  return typeof navigator !== "undefined" && navigator.onLine === false;
}

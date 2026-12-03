/// Reads and changes the person's own gift suggestions through their link (sections 13.3.4 and
/// 13.3.5). Suggestions are personal: never log them (BR-55).
protocol WishServiceProtocol: Sendable {
    /// The suggestions of the link's owner, oldest first. Empty when there are none yet.
    func myWishes(token: AccessToken) async throws -> [Wish]

    /// Validated and normalized first (BR-38, BR-39). Fails with `.wishLimitReached` when there are
    /// already 5 suggestions.
    func addWish(_ draft: WishDraft, token: AccessToken) async throws -> Wish

    /// Replaces every field of `wish`. Fails with `.wishNotFound` when it no longer exists.
    func updateWish(_ wish: Wish, with draft: WishDraft, token: AccessToken) async throws -> Wish

    /// Removing a suggestion that no longer exists counts as success.
    func removeWish(_ wishID: WishID, token: AccessToken) async throws
}

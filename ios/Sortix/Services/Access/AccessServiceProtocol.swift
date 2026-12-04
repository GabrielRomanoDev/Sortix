/// Opens personal links and reveals the draw (section 13.3).
protocol AccessServiceProtocol: Sendable {
    /// Reads the link and adds the group to this device's list as a participant, unless it is
    /// already there (section 13.3.2). Fails with `.invalidToken`, `.linkNotFound`,
    /// `.organizerLinkBlocked` or `.network`.
    func groupAccess(token: AccessToken) async throws -> GroupAccess

    /// Records the first reveal (only when the person taps "Revelar", BR-33) and reads who the
    /// person drew with that person's suggestions (section 13.3.3). Calling it again reads the
    /// suggestions again without changing the first reveal.
    func reveal(token: AccessToken) async throws -> RevealResult
}

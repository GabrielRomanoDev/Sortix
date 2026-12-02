/// Opens personal links (section 13.3). The reveal joins this protocol with its stage.
protocol AccessServiceProtocol: Sendable {
    /// Reads the link and adds the group to this device's list as a participant, unless it is
    /// already there (section 13.3.2). Fails with `.invalidToken`, `.linkNotFound`,
    /// `.organizerLinkBlocked` or `.network`.
    func groupAccess(token: AccessToken) async throws -> GroupAccess
}

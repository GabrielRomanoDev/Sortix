/// Writes and reads the organizer's groups.
///
/// Only creation exists for now. Observing, sharing links, deletion and recovery join this
/// protocol as their stages land (section 6.5 of the specification).
protocol GroupServiceProtocol: Sendable {
    /// Writes the group, checking the draw first (BR-23). Calling it again with the same request
    /// after a failure is safe (BR-26).
    func createGroup(_ request: CreateGroupRequest) async throws -> CreatedGroup
}

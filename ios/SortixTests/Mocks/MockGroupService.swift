import os
@testable import Sortix

/// Records the calls and answers with the given results in order, so tests can simulate a failure
/// followed by a successful retry. The last result repeats.
///
/// `observeGroup` sends the given updates in order and then ends the stream (or fails with
/// `observeError`), so tests can await the whole observation.
final class MockGroupService: GroupServiceProtocol {
    struct MarkedLink: Equatable, Sendable {
        let groupID: GroupID
        let participantID: ParticipantID
    }

    private struct State {
        var results: [Result<Void, ServiceError>]
        var markResults: [Result<Void, ServiceError>]
        var deleteResults: [Result<Void, ServiceError>]
        var requests: [CreateGroupRequest] = []
        var markedLinks: [MarkedLink] = []
        var deletedGroupIDs: [GroupID] = []
        var claimedTokens: [RecoveryToken] = []
    }

    private let groupUpdates: [OrganizerGroup]
    private let observeError: ServiceError?
    private let previewResult: Result<RecoveryPreview, ServiceError>
    private let claimResult: Result<GroupID, ServiceError>
    // A lock keeps the mock `Sendable`, as the protocol requires, while it stores calls.
    private let lockedState: OSAllocatedUnfairLock<State>

    init(
        results: [Result<Void, ServiceError>] = [.success(())],
        groupUpdates: [OrganizerGroup] = [],
        observeError: ServiceError? = nil,
        markResults: [Result<Void, ServiceError>] = [.success(())],
        deleteResults: [Result<Void, ServiceError>] = [.success(())],
        previewResult: Result<RecoveryPreview, ServiceError> = .failure(.linkNotFound),
        claimResult: Result<GroupID, ServiceError> = .failure(.network)
    ) {
        self.groupUpdates = groupUpdates
        self.observeError = observeError
        self.previewResult = previewResult
        self.claimResult = claimResult
        lockedState = OSAllocatedUnfairLock(
            initialState: State(results: results, markResults: markResults, deleteResults: deleteResults)
        )
    }

    var requests: [CreateGroupRequest] {
        lockedState.withLock { $0.requests }
    }

    /// Every call to `markLinkShared`, including the failed ones.
    var markedLinks: [MarkedLink] {
        lockedState.withLock { $0.markedLinks }
    }

    /// Every call to `deleteGroup`, including the failed ones.
    var deletedGroupIDs: [GroupID] {
        lockedState.withLock { $0.deletedGroupIDs }
    }

    func createGroup(_ request: CreateGroupRequest) async throws -> CreatedGroup {
        let result = lockedState.withLock { state in
            state.requests.append(request)
            return Self.next(from: &state.results)
        }
        try result.get()
        return CreatedGroup(
            groupID: request.groupID,
            tokensByParticipant: Dictionary(uniqueKeysWithValues: request.participants.map { ($0.id, $0.token) }),
            recoveryToken: request.recoveryToken
        )
    }

    func observeGroup(_ groupID: GroupID) -> AsyncThrowingStream<OrganizerGroup, any Error> {
        AsyncThrowingStream { continuation in
            for update in groupUpdates {
                continuation.yield(update)
            }
            continuation.finish(throwing: observeError)
        }
    }

    func markLinkShared(groupID: GroupID, participantID: ParticipantID) async throws {
        let result = lockedState.withLock { state in
            state.markedLinks.append(MarkedLink(groupID: groupID, participantID: participantID))
            return Self.next(from: &state.markResults)
        }
        try result.get()
    }

    func deleteGroup(_ group: OrganizerGroup) async throws {
        let result = lockedState.withLock { state in
            state.deletedGroupIDs.append(group.id)
            return Self.next(from: &state.deleteResults)
        }
        try result.get()
    }

    /// Every call to `claimGroup`, including the failed ones.
    var claimedTokens: [RecoveryToken] {
        lockedState.withLock { $0.claimedTokens }
    }

    func previewRecovery(token: RecoveryToken) async throws -> RecoveryPreview {
        try previewResult.get()
    }

    func claimGroup(token: RecoveryToken) async throws -> GroupID {
        lockedState.withLock { $0.claimedTokens.append(token) }
        return try claimResult.get()
    }

    private static func next(from results: inout [Result<Void, ServiceError>]) -> Result<Void, ServiceError> {
        results.count > 1 ? results.removeFirst() : results.first ?? .success(())
    }
}

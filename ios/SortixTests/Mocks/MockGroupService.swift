import os
@testable import Sortix

/// Records the requests and answers with the given results in order, so tests can simulate a
/// failure followed by a successful retry. The last result repeats.
final class MockGroupService: GroupServiceProtocol {
    private struct State {
        var results: [Result<Void, ServiceError>]
        var requests: [CreateGroupRequest] = []
    }

    // A lock keeps the mock `Sendable`, as the protocol requires, while it stores calls.
    private let lockedState: OSAllocatedUnfairLock<State>

    init(results: [Result<Void, ServiceError>] = [.success(())]) {
        lockedState = OSAllocatedUnfairLock(initialState: State(results: results))
    }

    var requests: [CreateGroupRequest] {
        lockedState.withLock { $0.requests }
    }

    func createGroup(_ request: CreateGroupRequest) async throws -> CreatedGroup {
        let result = lockedState.withLock { state in
            state.requests.append(request)
            return state.results.count > 1 ? state.results.removeFirst() : state.results.first ?? .success(())
        }
        try result.get()
        return CreatedGroup(
            groupID: request.groupID,
            tokensByParticipant: Dictionary(uniqueKeysWithValues: request.participants.map { ($0.id, $0.token) }),
            recoveryToken: request.recoveryToken
        )
    }
}

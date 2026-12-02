import os
@testable import Sortix

/// Answers with the given results and records the calls. Reveal results are used in order and
/// the last one repeats, so tests can simulate a refresh that fails.
final class MockAccessService: AccessServiceProtocol {
    private struct State {
        var openedTokens: [AccessToken] = []
        var revealedTokens: [AccessToken] = []
        var revealResults: [Result<RevealResult, ServiceError>]
    }

    private let result: Result<GroupAccess, ServiceError>
    // A lock keeps the mock `Sendable`, as the protocol requires, while it stores calls.
    private let lockedState: OSAllocatedUnfairLock<State>

    init(
        result: Result<GroupAccess, ServiceError> = .failure(.linkNotFound),
        revealResults: [Result<RevealResult, ServiceError>] = [.failure(.linkNotFound)]
    ) {
        self.result = result
        lockedState = OSAllocatedUnfairLock(initialState: State(revealResults: revealResults))
    }

    var openedTokens: [AccessToken] {
        lockedState.withLock { $0.openedTokens }
    }

    var revealedTokens: [AccessToken] {
        lockedState.withLock { $0.revealedTokens }
    }

    func groupAccess(token: AccessToken) async throws -> GroupAccess {
        lockedState.withLock { $0.openedTokens.append(token) }
        return try result.get()
    }

    func reveal(token: AccessToken) async throws -> RevealResult {
        let result = lockedState.withLock { state in
            state.revealedTokens.append(token)
            return state.revealResults.count > 1 ? state.revealResults.removeFirst() : state.revealResults[0]
        }
        return try result.get()
    }
}

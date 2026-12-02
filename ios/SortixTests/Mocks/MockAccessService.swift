import os
@testable import Sortix

/// Answers with the given result and records the opened tokens.
final class MockAccessService: AccessServiceProtocol {
    private let result: Result<GroupAccess, ServiceError>
    // A lock keeps the mock `Sendable`, as the protocol requires, while it stores calls.
    private let lockedTokens = OSAllocatedUnfairLock(initialState: [AccessToken]())

    init(result: Result<GroupAccess, ServiceError> = .failure(.linkNotFound)) {
        self.result = result
    }

    var openedTokens: [AccessToken] {
        lockedTokens.withLock { $0 }
    }

    func groupAccess(token: AccessToken) async throws -> GroupAccess {
        lockedTokens.withLock { $0.append(token) }
        return try result.get()
    }
}

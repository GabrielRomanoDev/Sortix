import os
@testable import Sortix

/// Sends the given lists in order and then ends the stream (or fails with `error`), so tests can
/// await the whole observation. Records the removed groups.
final class MockMembershipService: MembershipServiceProtocol {
    private let updates: [[Membership]]
    private let error: ServiceError?
    // A lock keeps the mock `Sendable`, as the protocol requires, while it stores calls.
    private let lockedRemovedGroupIDs = OSAllocatedUnfairLock(initialState: [GroupID]())

    init(updates: [[Membership]] = [[]], error: ServiceError? = nil) {
        self.updates = updates
        self.error = error
    }

    var removedGroupIDs: [GroupID] {
        lockedRemovedGroupIDs.withLock { $0 }
    }

    func observeMemberships(of userID: UserID) -> AsyncThrowingStream<[Membership], any Error> {
        AsyncThrowingStream { continuation in
            for update in updates {
                continuation.yield(update)
            }
            continuation.finish(throwing: error)
        }
    }

    func removeMembership(groupID: GroupID, of userID: UserID) async throws {
        lockedRemovedGroupIDs.withLock { $0.append(groupID) }
    }
}

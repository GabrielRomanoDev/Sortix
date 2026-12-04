import Foundation
import os
@testable import Sortix

/// Answers with the given results and records the calls. Load results are used in order and the
/// last one repeats, so tests can simulate a reload that fails.
final class MockWishService: WishServiceProtocol {
    private struct State {
        var loadResults: [Result<[Wish], ServiceError>]
        var addResult: Result<Wish, ServiceError>
        var updateResult: Result<Wish, ServiceError>
        var removeResult: Result<Void, ServiceError>
        var addedDrafts: [WishDraft] = []
        var updatedWishes: [(wish: Wish, draft: WishDraft)] = []
        var removedIDs: [WishID] = []
        var removedMemberWishIDs: [WishID] = []
        var removeMemberWishResult: Result<Void, ServiceError> = .success(())
        var requestedMemberIDs: [ParticipantID] = []
    }

    // A lock keeps the mock `Sendable`, as the protocol requires, while it stores calls.
    private let lockedState: OSAllocatedUnfairLock<State>

    init(
        loadResults: [Result<[Wish], ServiceError>] = [.success([])],
        addResult: Result<Wish, ServiceError> = .failure(.network),
        updateResult: Result<Wish, ServiceError> = .failure(.network),
        removeResult: Result<Void, ServiceError> = .success(())
    ) {
        lockedState = OSAllocatedUnfairLock(initialState: State(
            loadResults: loadResults,
            addResult: addResult,
            updateResult: updateResult,
            removeResult: removeResult
        ))
    }

    var addedDrafts: [WishDraft] {
        lockedState.withLock { $0.addedDrafts }
    }

    var updatedWishIDs: [WishID] {
        lockedState.withLock { $0.updatedWishes.map(\.wish.id) }
    }

    var removedIDs: [WishID] {
        lockedState.withLock { $0.removedIDs }
    }

    var removedMemberWishIDs: [WishID] {
        lockedState.withLock { $0.removedMemberWishIDs }
    }

    func setRemoveMemberWishResult(_ result: Result<Void, ServiceError>) {
        lockedState.withLock { $0.removeMemberWishResult = result }
    }

    func myWishes(token: AccessToken) async throws -> [Wish] {
        let result = lockedState.withLock { state in
            state.loadResults.count > 1 ? state.loadResults.removeFirst() : state.loadResults[0]
        }
        return try result.get()
    }

    var requestedMemberIDs: [ParticipantID] {
        lockedState.withLock { $0.requestedMemberIDs }
    }

    /// Uses the same load results as `myWishes(token:)`.
    func memberWishes(of participantID: ParticipantID, in groupID: GroupID) async throws -> [Wish] {
        let result = lockedState.withLock { state in
            state.requestedMemberIDs.append(participantID)
            return state.loadResults.count > 1 ? state.loadResults.removeFirst() : state.loadResults[0]
        }
        return try result.get()
    }

    func addWish(_ draft: WishDraft, token: AccessToken) async throws -> Wish {
        let result = lockedState.withLock { state in
            state.addedDrafts.append(draft)
            return state.addResult
        }
        return try result.get()
    }

    func updateWish(_ wish: Wish, with draft: WishDraft, token: AccessToken) async throws -> Wish {
        let result = lockedState.withLock { state in
            state.updatedWishes.append((wish, draft))
            return state.updateResult
        }
        return try result.get()
    }

    func removeWish(_ wishID: WishID, token: AccessToken) async throws {
        let result = lockedState.withLock { state in
            state.removedIDs.append(wishID)
            return state.removeResult
        }
        try result.get()
    }

    func removeMemberWish(_ wishID: WishID, of participantID: ParticipantID, in groupID: GroupID) async throws {
        let result = lockedState.withLock { state in
            state.removedMemberWishIDs.append(wishID)
            return state.removeMemberWishResult
        }
        try result.get()
    }
}

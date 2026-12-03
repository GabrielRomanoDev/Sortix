@testable import Sortix

/// Keeps the preferences in memory, so tests never touch `UserDefaults`.
@MainActor
final class MockSettingsStore: LocalSettingsStoreProtocol {
    var lastOrganizerName: String?
    var hasSeenRestrictionsTip = false
    var shareMessageTemplate: String?
    private(set) var seenRecoveryLinkGroupIDs: Set<GroupID> = []

    func hasSeenRecoveryLink(for groupID: GroupID) -> Bool {
        seenRecoveryLinkGroupIDs.contains(groupID)
    }

    func markRecoveryLinkSeen(for groupID: GroupID) {
        seenRecoveryLinkGroupIDs.insert(groupID)
    }
}

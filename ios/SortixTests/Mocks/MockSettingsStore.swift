@testable import Sortix

/// Keeps the preferences in memory, so tests never touch `UserDefaults`.
@MainActor
final class MockSettingsStore: LocalSettingsStoreProtocol {
    var lastOrganizerName: String?
    var hasSeenRestrictionsTip = false
    var shareMessageTemplate: String?
    var hasRequestedAppReview = false
    var whatsAppNumbers: [ParticipantID: String] = [:]
    private(set) var seenRecoveryLinkGroupIDs: Set<GroupID> = []

    func hasSeenRecoveryLink(for groupID: GroupID) -> Bool {
        seenRecoveryLinkGroupIDs.contains(groupID)
    }

    func markRecoveryLinkSeen(for groupID: GroupID) {
        seenRecoveryLinkGroupIDs.insert(groupID)
    }

    func whatsAppNumber(for participantID: ParticipantID) -> String? {
        whatsAppNumbers[participantID]
    }

    func saveWhatsAppNumbers(_ numbers: [ParticipantID: String]) {
        whatsAppNumbers.merge(numbers) { _, new in new }
    }

    func removeWhatsAppNumbers(for participantIDs: [ParticipantID]) {
        participantIDs.forEach { whatsAppNumbers[$0] = nil }
    }
}

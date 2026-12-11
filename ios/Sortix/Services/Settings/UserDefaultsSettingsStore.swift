import Foundation

/// Stores the local preferences in `UserDefaults`.
///
/// Only the organizer's own name, the share text template, group IDs, seen tips, whether a rating
/// was requested and the WhatsApp numbers of contacts picked by the organizer are kept here, never
/// tokens (BR-55, BR-60).
@MainActor
final class UserDefaultsSettingsStore: LocalSettingsStoreProtocol {
    private enum Key {
        static let lastOrganizerName = "lastOrganizerName"
        static let savedRecoveryLinkGroupIDs = "savedRecoveryLinkGroupIDs"
        static let hasSeenRestrictionsTip = "hasSeenRestrictionsTip"
        static let shareMessageTemplate = "shareMessageTemplate"
        static let whatsAppNumbers = "whatsAppNumbers"
        static let hasRequestedAppReview = "hasRequestedAppReview"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    var lastOrganizerName: String? {
        get { defaults.string(forKey: Key.lastOrganizerName) }
        set { defaults.set(newValue, forKey: Key.lastOrganizerName) }
    }

    var hasSeenRestrictionsTip: Bool {
        get { defaults.bool(forKey: Key.hasSeenRestrictionsTip) }
        set { defaults.set(newValue, forKey: Key.hasSeenRestrictionsTip) }
    }

    /// Holds tokens such as `{link}`, never a real link (BR-55).
    var shareMessageTemplate: String? {
        get { defaults.string(forKey: Key.shareMessageTemplate) }
        set { defaults.set(newValue, forKey: Key.shareMessageTemplate) }
    }

    var hasRequestedAppReview: Bool {
        get { defaults.bool(forKey: Key.hasRequestedAppReview) }
        set { defaults.set(newValue, forKey: Key.hasRequestedAppReview) }
    }

    func hasSeenRecoveryLink(for groupID: GroupID) -> Bool {
        savedRecoveryLinkGroupIDs().contains(groupID.rawValue)
    }

    func markRecoveryLinkSeen(for groupID: GroupID) {
        var groupIDs = savedRecoveryLinkGroupIDs()
        guard !groupIDs.contains(groupID.rawValue) else { return }
        groupIDs.append(groupID.rawValue)
        defaults.set(groupIDs, forKey: Key.savedRecoveryLinkGroupIDs)
    }

    func whatsAppNumber(for participantID: ParticipantID) -> String? {
        savedWhatsAppNumbers()[participantID.rawValue]
    }

    func saveWhatsAppNumbers(_ numbers: [ParticipantID: String]) {
        guard !numbers.isEmpty else { return }
        var savedNumbers = savedWhatsAppNumbers()
        for (participantID, number) in numbers {
            savedNumbers[participantID.rawValue] = number
        }
        defaults.set(savedNumbers, forKey: Key.whatsAppNumbers)
    }

    func removeWhatsAppNumbers(for participantIDs: [ParticipantID]) {
        var savedNumbers = savedWhatsAppNumbers()
        let count = savedNumbers.count
        participantIDs.forEach { savedNumbers[$0.rawValue] = nil }
        guard savedNumbers.count != count else { return }
        defaults.set(savedNumbers, forKey: Key.whatsAppNumbers)
    }

    /// Keyed by participant ID.
    private func savedWhatsAppNumbers() -> [String: String] {
        defaults.dictionary(forKey: Key.whatsAppNumbers) as? [String: String] ?? [:]
    }

    private func savedRecoveryLinkGroupIDs() -> [String] {
        defaults.stringArray(forKey: Key.savedRecoveryLinkGroupIDs) ?? []
    }
}

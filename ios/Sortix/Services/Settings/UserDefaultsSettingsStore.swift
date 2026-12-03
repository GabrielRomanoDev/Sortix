import Foundation

/// Stores the local preferences in `UserDefaults`.
///
/// Only the organizer's own name, the share text template, group IDs and seen tips are kept here,
/// never tokens (BR-55).
@MainActor
final class UserDefaultsSettingsStore: LocalSettingsStoreProtocol {
    private enum Key {
        static let lastOrganizerName = "lastOrganizerName"
        static let savedRecoveryLinkGroupIDs = "savedRecoveryLinkGroupIDs"
        static let hasSeenRestrictionsTip = "hasSeenRestrictionsTip"
        static let shareMessageTemplate = "shareMessageTemplate"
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

    func hasSeenRecoveryLink(for groupID: GroupID) -> Bool {
        savedRecoveryLinkGroupIDs().contains(groupID.rawValue)
    }

    func markRecoveryLinkSeen(for groupID: GroupID) {
        var groupIDs = savedRecoveryLinkGroupIDs()
        guard !groupIDs.contains(groupID.rawValue) else { return }
        groupIDs.append(groupID.rawValue)
        defaults.set(groupIDs, forKey: Key.savedRecoveryLinkGroupIDs)
    }

    private func savedRecoveryLinkGroupIDs() -> [String] {
        defaults.stringArray(forKey: Key.savedRecoveryLinkGroupIDs) ?? []
    }
}

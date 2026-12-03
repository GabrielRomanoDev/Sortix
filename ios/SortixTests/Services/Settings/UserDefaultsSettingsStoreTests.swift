import Foundation
import Testing
@testable import Sortix

@MainActor
struct UserDefaultsSettingsStoreTests {
    /// A separate suite per test, so tests never read or change the app's real preferences.
    private func makeStore() throws -> UserDefaultsSettingsStore {
        let suiteName = "UserDefaultsSettingsStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return UserDefaultsSettingsStore(defaults: defaults)
    }

    @Test func remembersTheLastOrganizerName() throws {
        let store = try makeStore()

        #expect(store.lastOrganizerName == nil)
        store.lastOrganizerName = "Ana"
        #expect(store.lastOrganizerName == "Ana")
    }

    @Test func remembersTheRestrictionsTip() throws {
        let store = try makeStore()

        #expect(store.hasSeenRestrictionsTip == false)
        store.hasSeenRestrictionsTip = true
        #expect(store.hasSeenRestrictionsTip)
    }

    @Test func remembersTheShareMessageTemplate() throws {
        let store = try makeStore()

        #expect(store.shareMessageTemplate == nil)
        store.shareMessageTemplate = "Oi, {nome}! {link}"
        #expect(store.shareMessageTemplate == "Oi, {nome}! {link}")
        store.shareMessageTemplate = nil
        #expect(store.shareMessageTemplate == nil)
    }

    @Test func remembersSavedRecoveryLinksPerGroup() throws {
        let store = try makeStore()
        let group = GroupID(rawValue: "g1")

        #expect(store.hasSeenRecoveryLink(for: group) == false)
        store.markRecoveryLinkSeen(for: group)
        store.markRecoveryLinkSeen(for: group)

        #expect(store.hasSeenRecoveryLink(for: group))
        #expect(store.hasSeenRecoveryLink(for: GroupID(rawValue: "g2")) == false)
    }
}

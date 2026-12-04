import Foundation
@testable import Sortix

extension AppDependencies {
    /// Dependencies for coordinator tests, with a fixed locale so formatting is predictable.
    @MainActor
    static func mock(
        authService: any AuthServiceProtocol = MockAuthService(),
        membershipService: any MembershipServiceProtocol = MockMembershipService(),
        groupService: any GroupServiceProtocol = MockGroupService(),
        accessService: any AccessServiceProtocol = MockAccessService(),
        wishService: any WishServiceProtocol = MockWishService(),
        drawService: any DrawServiceProtocol = MockDrawService(),
        settingsStore: any LocalSettingsStoreProtocol = MockSettingsStore(),
        crashReporter: any CrashReporterProtocol = MockCrashReporter(),
        linkBuilder: LinkBuilder = LinkBuilder(domain: "sortixamigosecreto.com.br"),
        deepLinkParser: DeepLinkParser = DeepLinkParser(host: "sortixamigosecreto.com.br"),
        locale: Locale = Locale(identifier: "pt_BR")
    ) -> AppDependencies {
        AppDependencies(
            authService: authService,
            membershipService: membershipService,
            groupService: groupService,
            accessService: accessService,
            wishService: wishService,
            drawService: drawService,
            settingsStore: settingsStore,
            crashReporter: crashReporter,
            linkBuilder: linkBuilder,
            deepLinkParser: deepLinkParser,
            locale: locale
        )
    }
}

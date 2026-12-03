import Foundation

/// Everything coordinators need to build scenes, created once per scene and passed down through
/// initializers. Coordinators hand each ViewModel only the dependencies it uses.
///
/// Services join this type as their stages land (section 6.5 of the specification).
struct AppDependencies {
    let authService: any AuthServiceProtocol
    let membershipService: any MembershipServiceProtocol
    let groupService: any GroupServiceProtocol
    let accessService: any AccessServiceProtocol
    let wishService: any WishServiceProtocol
    let drawService: any DrawServiceProtocol
    let settingsStore: any LocalSettingsStoreProtocol
    let crashReporter: any CrashReporterProtocol
    let linkBuilder: LinkBuilder
    let deepLinkParser: DeepLinkParser
    let locale: Locale
}

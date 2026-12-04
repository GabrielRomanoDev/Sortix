import FirebaseAuth
import FirebaseCrashlytics
import FirebaseFirestore
import Foundation

extension AppDependencies {
    /// The production dependencies. The only place allowed to create concrete services and to
    /// obtain Firebase instances, which reach the services through their initializers.
    @MainActor
    static func live() -> AppDependencies {
        let authService = FirebaseAuthService(auth: Auth.auth())
        let firestore = Firestore.firestore()
        let domain = "sortixamigosecreto.com.br"
        return AppDependencies(
            authService: authService,
            membershipService: FirebaseMembershipService(firestore: firestore),
            groupService: FirebaseGroupService(firestore: firestore, authService: authService),
            accessService: FirebaseAccessService(firestore: firestore, authService: authService),
            wishService: FirebaseWishService(firestore: firestore, authService: authService),
            drawService: DrawService(engine: DrawEngine()),
            settingsStore: UserDefaultsSettingsStore(defaults: .standard),
            crashReporter: CrashlyticsReporter(crashlytics: Crashlytics.crashlytics()),
            linkBuilder: LinkBuilder(domain: domain),
            deepLinkParser: DeepLinkParser(host: domain),
            locale: .autoupdatingCurrent
        )
    }
}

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
        return AppDependencies(
            authService: authService,
            groupService: FirebaseGroupService(firestore: Firestore.firestore(), authService: authService),
            drawService: DrawService(engine: DrawEngine()),
            settingsStore: UserDefaultsSettingsStore(defaults: .standard),
            crashReporter: CrashlyticsReporter(crashlytics: Crashlytics.crashlytics()),
            locale: .autoupdatingCurrent
        )
    }
}

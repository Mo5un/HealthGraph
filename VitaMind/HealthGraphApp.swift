import SwiftUI

@main
struct HealthGraphApp: App {
    @StateObject private var appViewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            if appViewModel.hasCompletedOnboarding {
                if appViewModel.isAuthenticated {
                    MainTabView()
                        .environmentObject(appViewModel)
                } else {
                    AuthView()
                        .environmentObject(appViewModel)
                }
            } else {
                OnboardingView()
                    .environmentObject(appViewModel)
            }
        }
    }
}

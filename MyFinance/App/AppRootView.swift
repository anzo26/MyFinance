import SwiftUI

struct AppRootView: View {
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @AppStorage(AppStorageKeys.biometricsEnabled) private var biometricsEnabled = false
    @Environment(\.scenePhase) private var scenePhase

    @State private var isUnlocked = false
    private let biometricService = BiometricAuthService()

    var body: some View {
        Group {
            if !hasCompletedOnboarding {
                OnboardingView {
                    hasCompletedOnboarding = true
                    isUnlocked = true
                }
            } else if biometricsEnabled && !isUnlocked {
                LockView {
                    Task { await unlock() }
                }
            } else {
                MainTabView()
            }
        }
        .task {
            if biometricsEnabled {
                await unlock()
            } else {
                isUnlocked = true
            }
        }
        .onChange(of: biometricsEnabled) { _, enabled in
            if !enabled {
                isUnlocked = true
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background && biometricsEnabled {
                isUnlocked = false
            }
            if phase == .active && biometricsEnabled && !isUnlocked {
                Task { await unlock() }
            }
        }
    }

    @MainActor
    private func unlock() async {
        isUnlocked = await biometricService.authenticate()
    }
}

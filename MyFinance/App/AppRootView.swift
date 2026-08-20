import SwiftUI

struct AppRootView: View {
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @AppStorage(AppStorageKeys.biometricsEnabled) private var biometricsEnabled = false
    @Environment(\.scenePhase) private var scenePhase

    @State private var isUnlocked = false
    @State private var isAuthenticating = false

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
        .overlay {
            if shouldCoverAppSnapshot {
                privacyShield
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

    private var shouldCoverAppSnapshot: Bool {
        hasCompletedOnboarding && biometricsEnabled && scenePhase != .active
    }

    private var privacyShield: some View {
        ZStack {
            Rectangle()
                .fill(.background)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.tint)

                Text("My Finance")
                    .font(.headline)

                Text("Vsebina je zaščitena")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityHidden(true)
    }

    @MainActor
    private func unlock() async {
        guard biometricsEnabled, !isAuthenticating else {
            if !biometricsEnabled {
                isUnlocked = true
            }
            return
        }

        isAuthenticating = true
        let authenticated = await biometricService.authenticate()
        isAuthenticating = false

        guard biometricsEnabled else {
            isUnlocked = true
            return
        }

        isUnlocked = authenticated
    }
}

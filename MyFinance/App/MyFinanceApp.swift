import SwiftUI
import SwiftData

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system:
            return "Sistemsko"
        case .light:
            return "Svetlo"
        case .dark:
            return "Temno"
        }
    }

    var systemImage: String {
        switch self {
        case .system:
            return "iphone"
        case .light:
            return "sun.max.fill"
        case .dark:
            return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .light:
            return ColorScheme.light
        case .dark:
            return ColorScheme.dark
        }
    }
}

@main
struct MyFinanceApp: App {
    @AppStorage(AppStorageKeys.appearanceMode) private var appearanceMode = AppAppearance.system.rawValue

    let sharedModelContainer: ModelContainer

    init() {
        let schema = Schema([
            Account.self,
            Category.self,
            FinanceTransaction.self,
            BalanceSnapshot.self,
            RecurringTransaction.self,
            FinancialGoal.self
        ])

        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            sharedModelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("SwiftData ModelContainer ni bilo mogoče ustvariti: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .preferredColorScheme(
                    AppAppearance(rawValue: appearanceMode)?.colorScheme
                )
                .task {
                    await MainActor.run {
                        SeedService.seedIfNeeded(context: sharedModelContainer.mainContext)
                    }
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

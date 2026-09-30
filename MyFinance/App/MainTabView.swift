import SwiftData
import SwiftUI

private enum AppTab: Hashable {
    case dashboard
    case transactions
    case add
    case progress
    case settings
}

struct MainTabView: View {
    @Query(sort: \RecurringTransaction.nextDueDate)
    private var recurringTransactions: [RecurringTransaction]
    
    @State private var selectedTab: AppTab = .dashboard
    @State private var previousTab: AppTab = .dashboard
    @State private var showTransactionComposer = false
    @State private var transactionFilterRequest: TransactionFilterRequest?
    private var pendingRecurringCount: Int {
        RecurringTransactionService.dueRules(recurringTransactions).count
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView(
                    onShowAllTransactions: {
                        selectedTab = .transactions
                    },
                    onAddTransaction: {
                        showTransactionComposer = true
                    }
                )
                .tabItem {
                    Label("Pregled", systemImage: selectedTab == .dashboard ? "house.fill" : "house")
                }
                .tag(AppTab.dashboard)

                TransactionsView(
                    filterRequest: $transactionFilterRequest,
                    onAddTransaction: {
                        showTransactionComposer = true
                    }
                )
                    .badge(pendingRecurringCount)
                    .tabItem {
                        Label(
                            "Transakcije",
                            systemImage: selectedTab == .transactions
                                ? "list.bullet.rectangle.fill"
                                : "list.bullet.rectangle"
                        )
                    }
                    .tag(AppTab.transactions)

                Color.clear
                    .tabItem {
                        Label("", systemImage: "circle")
                    }
                    .tag(AppTab.add)

                ProgressView { request in
                    transactionFilterRequest = request
                    selectedTab = .transactions
                }
                    .tabItem {
                        Label(
                            "Napredek",
                            systemImage: "chart.xyaxis.line"
                        )
                    }
                    .tag(AppTab.progress)

                SettingsView()
                    .tabItem {
                        Label("Nastavitve", systemImage: selectedTab == .settings ? "gearshape.fill" : "gearshape")
                    }
                    .tag(AppTab.settings)
            }
            .onChange(of: selectedTab) { oldValue, newValue in
                if newValue == .add {
                    selectedTab = previousTab
                    showTransactionComposer = true
                } else {
                    previousTab = newValue
                }
            }

            addTransactionButton
        }
        .sheet(isPresented: $showTransactionComposer) {
            TransactionEditorView()
        }
    }

    private var addTransactionButton: some View {
        Button {
            showTransactionComposer = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(.tint, in: Circle())
                .overlay {
                    Circle()
                        .stroke(.background, lineWidth: 4)
                }
                .shadow(color: .black.opacity(0.14), radius: 7, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Dodaj transakcijo")
        .padding(.bottom, 4)
    }
}

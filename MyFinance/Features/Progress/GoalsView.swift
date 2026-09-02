import SwiftData
import SwiftUI

struct GoalsView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \FinancialGoal.sortOrder) private var goals: [FinancialGoal]
    @Query private var transactions: [FinanceTransaction]
    @Query private var investmentTransactions: [InvestmentTransaction]

    @State private var showNewGoal = false
    @State private var goalToDelete: FinancialGoal?
    @State private var persistenceErrorMessage: String?

    private var activeGoals: [FinancialGoal] {
        goals.filter {
            !$0.isArchived && !GoalService.snapshot(for: $0, transactions: transactions, investmentTransactions: investmentTransactions).isCompleted
        }
    }

    private var completedGoals: [FinancialGoal] {
        goals.filter {
            !$0.isArchived && GoalService.snapshot(for: $0, transactions: transactions, investmentTransactions: investmentTransactions).isCompleted
        }
    }

    private var archivedGoals: [FinancialGoal] {
        goals.filter(\.isArchived)
    }

    var body: some View {
        List {
            if goals.isEmpty {
                EmptyStateView(
                    systemImage: "target",
                    title: "Še nimaš finančnih ciljev",
                    message: "Dodaj cilj in spremljaj napredek do rezerve, dopusta, avtomobila ali drugega načrta."
                )
                .listRowSeparator(.hidden)
            } else {
                if !activeGoals.isEmpty {
                    Section("Aktivni") {
                        ForEach(activeGoals) { goal in
                            goalLink(goal)
                        }
                    }
                }

                if !completedGoals.isEmpty {
                    Section("Doseženi") {
                        ForEach(completedGoals) { goal in
                            goalLink(goal)
                        }
                    }
                }

                if !archivedGoals.isEmpty {
                    Section("Arhivirani") {
                        ForEach(archivedGoals) { goal in
                            goalLink(goal)
                                .opacity(0.68)
                        }
                    }
                }
            }
        }
        .navigationTitle("Cilji")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showNewGoal = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj finančni cilj")
            }
        }
        .sheet(isPresented: $showNewGoal) {
            GoalEditorView()
        }
        .confirmationDialog(
            "Izbriši finančni cilj?",
            isPresented: Binding(
                get: { goalToDelete != nil },
                set: { if !$0 { goalToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Izbriši", role: .destructive) {
                if let goalToDelete {
                    delete(goalToDelete)
                }
            }
            Button("Prekliči", role: .cancel) {
                goalToDelete = nil
            }
        } message: {
            Text("Transakcije in stanje računov se ne bodo spremenili.")
        }
        .alert(
            "Spremembe ni bilo mogoče shraniti",
            isPresented: Binding(
                get: { persistenceErrorMessage != nil },
                set: { if !$0 { persistenceErrorMessage = nil } }
            )
        ) {
            Button("V redu", role: .cancel) {
                persistenceErrorMessage = nil
            }
        } message: {
            Text(persistenceErrorMessage ?? "")
        }
    }

    private func goalLink(_ goal: FinancialGoal) -> some View {
        NavigationLink {
            GoalDetailView(goal: goal)
        } label: {
            GoalProgressCard(
                goal: goal,
                transactions: transactions,
                investmentTransactions: investmentTransactions,
                showsDetails: true
            )
            .padding(.vertical, 4)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                setArchived(!goal.isArchived, for: goal)
            } label: {
                Label(
                    goal.isArchived ? "Obnovi" : "Arhiviraj",
                    systemImage: goal.isArchived ? "arrow.uturn.backward" : "archivebox"
                )
            }
            .tint(goal.isArchived ? .green : .orange)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                goalToDelete = goal
            } label: {
                Label("Izbriši", systemImage: "trash")
            }
        }
    }

    private func setArchived(_ archived: Bool, for goal: FinancialGoal) {
        goal.isArchived = archived
        goal.updatedAt = .now

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Spremembe ni bilo mogoče shraniti: \(error.localizedDescription)"
        }
    }

    private func delete(_ goal: FinancialGoal) {
        modelContext.delete(goal)

        do {
            try modelContext.save()
            goalToDelete = nil
        } catch {
            modelContext.rollback()
            goalToDelete = nil
            persistenceErrorMessage = "Brisanje ni uspelo: \(error.localizedDescription)"
        }
    }
}

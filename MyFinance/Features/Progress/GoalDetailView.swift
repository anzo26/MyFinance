import SwiftData
import SwiftUI

struct GoalDetailView: View {
    @AppStorage(AppStorageKeys.amountsHidden) private var amountsHidden = false
    @Environment(\.modelContext) private var modelContext
    @Query private var transactions: [FinanceTransaction]
    @Query private var investmentTransactions: [InvestmentTransaction]

    let goal: FinancialGoal

    @State private var showEditor = false
    @State private var showProgressUpdate = false
    @State private var persistenceErrorMessage: String?

    private var snapshot: GoalProgressSnapshot {
        GoalService.snapshot(for: goal, transactions: transactions, investmentTransactions: investmentTransactions)
    }

    private var monthlyContribution: Decimal? {
        GoalService.requiredMonthlyContribution(for: goal, transactions: transactions, investmentTransactions: investmentTransactions)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroCard
                milestonesCard
                detailsCard

                if goal.trackingMode == .manual && !goal.isArchived {
                    Button {
                        showProgressUpdate = true
                    } label: {
                        Label("Posodobi napredek", systemImage: "slider.horizontal.3")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(goal.displayColor)
                }
            }
            .padding()
            .padding(.bottom, 28)
        }
        .navigationTitle(goal.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showEditor = true
                    } label: {
                        Label("Uredi", systemImage: "pencil")
                    }

                    Button {
                        setArchived(!goal.isArchived)
                    } label: {
                        Label(
                            goal.isArchived ? "Obnovi" : "Arhiviraj",
                            systemImage: goal.isArchived ? "arrow.uturn.backward" : "archivebox"
                        )
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Možnosti cilja")
            }
        }
        .sheet(isPresented: $showEditor) {
            GoalEditorView(goal: goal)
        }
        .sheet(isPresented: $showProgressUpdate) {
            GoalProgressUpdateView(goal: goal)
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

    private var heroCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                CategoryIconBadge(
                    systemImage: goal.icon,
                    color: goal.displayColor,
                    size: 54,
                    cornerRadius: 16,
                    font: .title3.weight(.semibold)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(snapshot.isCompleted ? "Cilj dosežen" : "Napredek")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(snapshot.isCompleted ? Color.green : goal.displayColor)

                    Text("\(snapshot.progressPercent) %")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                }

                Spacer()
            }

            SwiftUI.ProgressView(value: snapshot.progressFraction)
                .tint(goal.displayColor)
                .scaleEffect(x: 1, y: 1.35, anchor: .center)

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Prihranjeno")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(maskedAmount(snapshot.currentAmount))
                        .font(.headline)
                        .foregroundStyle(amountsHidden ? Color.secondary : Color.primary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text(snapshot.isCompleted ? "Cilj" : "Še manjka")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(
                        maskedAmount(
                            snapshot.isCompleted ? goal.targetAmount : snapshot.remainingAmount
                        )
                    )
                    .font(.headline)
                    .foregroundStyle(amountsHidden ? Color.secondary : Color.primary)
                }
            }
        }
        .progressCardStyle()
    }

    private var milestonesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProgressCardHeader(
                title: "Mejniki",
                subtitle: "25 %, 50 %, 75 % in dosežen cilj"
            )

            HStack(spacing: 8) {
                ForEach(GoalService.milestones(for: goal, transactions: transactions, investmentTransactions: investmentTransactions)) { milestone in
                    VStack(spacing: 6) {
                        Image(systemName: milestone.isReached ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(milestone.isReached ? goal.displayColor : Color.secondary.opacity(0.45))

                        Text("\(milestone.percent) %")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(milestone.isReached ? Color.primary : Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .progressCardStyle()
    }

    private var detailsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProgressCardHeader(
                title: "Podrobnosti",
                subtitle: "Kako se cilj spremlja"
            )

            detailRow(
                icon: goal.trackingMode.systemImage,
                title: "Sledenje",
                value: trackingValue
            )

            if let targetDate = goal.targetDate {
                Divider()

                detailRow(
                    icon: "calendar",
                    title: "Rok",
                    value: targetDate.formatted(date: .abbreviated, time: .omitted),
                    valueColor: snapshot.isOverdue ? .orange : .primary
                )
            }

            if let monthlyContribution, monthlyContribution > 0, !snapshot.isCompleted {
                Divider()

                detailRow(
                    icon: "calendar.badge.plus",
                    title: "Potrebno na mesec",
                    value: maskedAmount(monthlyContribution),
                    valueColor: amountsHidden ? .secondary : .primary
                )
            }

            if snapshot.isOverdue {
                Divider()

                Label(
                    "Rok je potekel. Cilj lahko urediš in določiš nov datum.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.caption)
                .foregroundStyle(.orange)
            }
        }
        .progressCardStyle()
    }

    private func maskedAmount(_ amount: Decimal) -> String {
        amountsHidden
            ? "••••••"
            : MoneyFormatter.string(amount, currencyCode: goal.currencyCode)
    }

    private var trackingValue: String {
        switch goal.trackingMode {
        case .manual:
            return "Ročno"
        case .accountBalance:
            return goal.linkedAccount?.name ?? "Račun ni na voljo"
        }
    }

    private func detailRow(
        icon: String,
        title: String,
        value: String,
        valueColor: Color = .primary
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(goal.displayColor)
                .frame(width: 22)

            Text(title)
                .foregroundStyle(.secondary)

            Spacer(minLength: 12)

            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }

    private func setArchived(_ archived: Bool) {
        goal.isArchived = archived
        goal.updatedAt = .now

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            persistenceErrorMessage = "Spremembe ni bilo mogoče shraniti: \(error.localizedDescription)"
        }
    }
}

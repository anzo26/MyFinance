import SwiftUI

struct OnboardingView: View {
    let complete: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Image(systemName: "chart.line.uptrend.xyaxis.circle.fill")
                .font(.system(size: 82))
                .foregroundStyle(.tint)

            VStack(spacing: 10) {
                Text("My Finance")
                    .font(.largeTitle.bold())
                Text("Tvoj lokalni pregled osebnih financ, napredka in premoženja.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 18) {
                OnboardingRow(icon: "wallet.bifold", title: "Računi in transakcije", text: "Spremljaj stanje, prihodke, odhodke in prenose med lastnimi računi.")
                OnboardingRow(icon: "chart.xyaxis.line", title: "Finančni napredek", text: "Poglej cashflow, porabo po kategorijah in razvoj neto premoženja.")
                OnboardingRow(icon: "iphone.gen3.radiowaves.left.and.right", title: "Local-first", text: "V1 podatke hrani lokalno na napravi in za osnovno uporabo ne potrebuje interneta.")
            }

            Spacer()

            Button(action: complete) {
                Text("Začni")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
    }
}

private struct OnboardingRow: View {
    let icon: String
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}

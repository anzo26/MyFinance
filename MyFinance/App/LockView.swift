import SwiftUI

struct LockView: View {
    let unlock: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "lock.shield")
                .font(.system(size: 58))
                .foregroundStyle(.tint)

            VStack(spacing: 8) {
                Text("My Finance je zaklenjen")
                    .font(.title2.bold())
                Text("Za dostop potrdi svojo identiteto z Face ID, Touch ID ali geslom naprave.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: unlock) {
                Label("Odkleni", systemImage: "faceid")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }
}

import SwiftUI

struct SummaryCard: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var accent: Color = .teal

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(accent)
                        .font(.headline)
                }
            }

            Text(value)
                .font(.title2.weight(.semibold))
                .minimumScaleFactor(0.75)

            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.thinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(accent.opacity(0.08))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(accent.opacity(0.14), lineWidth: 1)
        }
    }
}

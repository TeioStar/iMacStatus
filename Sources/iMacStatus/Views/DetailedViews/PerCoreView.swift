import SwiftUI

struct PerCoreView: View {
    let metrics: [PerCoreMetrics]

    private let columns = [
        GridItem(.adaptive(minimum: 92), spacing: 8),
    ]

    var body: some View {
        detailSection(title: "每核心 CPU", systemImage: "square.grid.2x2") {
            if metrics.isEmpty {
                Text("核心数据暂不可用")
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(metrics) { core in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 4) {
                                Text("核心 \(core.coreIndex + 1)")
                                Spacer(minLength: 4)
                                Text(coreLabel(core.type))
                                    .foregroundStyle(coreColor(core.type))
                            }
                            .font(.caption)

                            ProgressView(value: core.usage, total: 100)
                                .tint(coreColor(core.type))

                            Text("\(core.usage, specifier: "%.1f")%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(8)
                        .background(.quaternary.opacity(0.2), in: RoundedRectangle(cornerRadius: 7))
                    }
                }
            }
        }
    }

    private func coreLabel(_ type: CoreType) -> String {
        switch type {
        case .performance: return "P"
        case .efficiency: return "E"
        case .unknown: return "CPU"
        }
    }

    private func coreColor(_ type: CoreType) -> Color {
        switch type {
        case .performance: return .orange
        case .efficiency: return .green
        case .unknown: return .blue
        }
    }
}

@ViewBuilder
func detailSection<Content: View>(
    title: String,
    systemImage: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 9) {
        Label(title, systemImage: systemImage)
            .font(.headline)
        content()
    }
}

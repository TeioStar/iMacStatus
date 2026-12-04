import SwiftUI

struct MemoryCategoriesView: View {
    let metrics: MemoryMetrics

    var body: some View {
        detailSection(title: "内存分类", systemImage: "memorychip") {
            ForEach(Array(metrics.categories.enumerated()), id: \.offset) { _, category in
                HStack {
                    Text(category.name)
                    Spacer()
                    Text(FormatUtils.formatBytes(category.bytes))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }

            HStack {
                Text("Swap Used")
                Spacer()
                Text(FormatUtils.formatBytes(metrics.swapUsed))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
        }
    }
}

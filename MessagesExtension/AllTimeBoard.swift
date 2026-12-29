import SwiftUI

/// This chat's all-time table: total wins, games and weekly crowns. Never resets.
struct AllTimeBoard: View {
    let rows: [Club.AllTime]

    private func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    var body: some View {
        VStack(spacing: 6) {
            ForEach(Array(rows.enumerated()), id: \.element.name) { index, row in
                let top = row.wins > 0 && row.wins == rows.first?.wins
                HStack(spacing: 10) {
                    Text(top ? "🏆" : "\(index + 1)")
                        .font(rounded(17, .heavy)).foregroundStyle(Palette.softInk).frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.name).font(rounded(17, .bold)).lineLimit(1)
                        Text("👑 \(row.crowns) weekly win\(row.crowns == 1 ? "" : "s")")
                            .font(rounded(12, .medium)).foregroundStyle(Palette.softInk)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(row.wins)").font(rounded(22, .heavy))
                        Text("win\(row.wins == 1 ? "" : "s") · \(row.played) played")
                            .font(rounded(11, .medium)).foregroundStyle(Palette.softInk)
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(DoodleCard(fill: top ? Palette.butter.opacity(0.45) : .white.opacity(0.75), seed: Double(index), corner: 18))
            }
        }
    }
}

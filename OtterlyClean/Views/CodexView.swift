import SwiftUI

struct CodexView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var save: SaveStore

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                ScreenHeader(title: L10n.t("海洋图鉴", "Sea Codex")) {
                    router.pop()
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        Text(L10n.t(
                            "已救助 \(save.rescuedCount)/\(CreatureKind.allCases.count) 种海洋伙伴。每次通关都会救助该海域的一种伙伴。",
                            "Rescued \(save.rescuedCount)/\(CreatureKind.allCases.count) sea friends. Each cleared level rescues one friend from that area."
                        ))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)

                        ForEach(SeaArea.all) { area in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(Color(hex: area.colorHex))
                                        .frame(width: 12, height: 12)
                                    Text(area.name)
                                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                                        .foregroundStyle(Palette.navy)
                                }
                                LazyVGrid(columns: columns, spacing: 10) {
                                    ForEach(area.creatures, id: \.self) { kind in
                                        creatureCard(kind)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .card(padding: 14, corner: 20)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func creatureCard(_ kind: CreatureKind) -> some View {
        let rescued = save.hasRescued(kind)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(rescued ? Palette.seaHi.opacity(0.18) : Palette.creamDeep)
                        .frame(width: 34, height: 34)
                    Image(systemName: rescued ? "fish.fill" : "lock.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(rescued ? Palette.seaTop : Palette.navySoft.opacity(0.5))
                }
                Text(rescued ? kind.name : "???")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(rescued ? Palette.navy : Palette.navySoft.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            Text(rescued ? kind.story : L10n.t("尚未遇见，继续清理海域来救助它吧。", "Not met yet — keep cleaning to rescue this friend."))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(rescued ? Palette.navySoft : Palette.navySoft.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.creamDeep.opacity(rescued ? 0.65 : 0.35))
        )
    }
}

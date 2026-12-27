import SwiftUI

struct AreaMapView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var save: SaveStore
    @EnvironmentObject private var store: StoreManager

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                ScreenHeader(title: L10n.t("海域名录", "Sea Map")) {
                    router.pop()
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        ForEach(SeaArea.all) { area in
                            areaCard(area)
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

    private func areaCard(_ area: SeaArea) -> some View {
        let unlocked = save.isAreaUnlocked(area: area.index, fullUnlocked: store.fullUnlocked)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                Circle()
                    .fill(Color(hex: area.colorHex))
                    .frame(width: 34, height: 34)
                    .overlay(
                        Text("\(area.index + 1)")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(area.name)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                    Text(area.tagline)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                        .lineLimit(2)
                }
                Spacer(minLength: 6)
                if unlocked {
                    Text("★ \(save.starsInArea(area.index))/\(LevelCatalog.levelsPerArea * 3)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Palette.creamDeep))
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Palette.navySoft)
                }
            }
            if unlocked {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(LevelCatalog.levels(area: area.index)) { level in
                        levelTile(level)
                    }
                }
            } else {
                lockedBlock(area)
            }
        }
        .card(padding: 14, corner: 20)
    }

    private func levelTile(_ level: LevelDef) -> some View {
        let unlocked = save.isLevelUnlocked(level, fullUnlocked: store.fullUnlocked)
        let stars = save.stars(for: level.id)
        let background: Color = level.isChallenge ? Palette.yellow : Color(hex: 0x0E7EC3)
        let foreground: Color = level.isChallenge ? Palette.navy : .white
        let starOn: Color = level.isChallenge ? Palette.navy : Palette.yellow

        return Button {
            router.push(.level(level))
        } label: {
            VStack(spacing: 3) {
                Text(level.displayIndex)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(unlocked ? foreground : Palette.navySoft.opacity(0.5))
                Text(level.isChallenge ? L10n.t("大扫除", "Big Sweep") : level.mode.shortName)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(unlocked ? foreground.opacity(0.92) : Palette.navySoft.opacity(0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: "star.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(i < stars ? starOn : Palette.navy.opacity(0.15))
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(unlocked ? background : Palette.creamDeep)
            )
            .overlay(alignment: .topTrailing) {
                if !unlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Palette.navySoft.opacity(0.6))
                        .padding(6)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
    }

    private func lockedBlock(_ area: SeaArea) -> some View {
        let needed = area.index * 12
        return VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t(
                "集齐 \(needed) 颗星即可解锁本海域（当前 \(save.totalStars) 颗）。",
                "Collect \(needed) stars to unlock this area (you have \(save.totalStars))."
            ))
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(Palette.navySoft)
            HStack(spacing: 10) {
                Button {
                    router.push(.shop)
                } label: {
                    Text(store.iapAvailable ? L10n.t("查看完整版", "See Full Version") : L10n.t("了解完整版", "About Full Version"))
                }
                .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy, vertical: 10))
                if let product = store.product(id: StoreProductID.fullUnlock) {
                    Text(product.displayPrice)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.creamDeep))
                }
            }
        }
    }
}

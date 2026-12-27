import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var save: SaveStore
    @EnvironmentObject private var store: StoreManager
    @State private var showSettings = false

    private var continueLevel: LevelDef {
        let candidates = LevelCatalog.all.filter { save.stars(for: $0.id) == 0 && save.isLevelUnlocked($0, fullUnlocked: store.fullUnlocked) }
        if let next = candidates.first {
            return next
        }
        return LevelCatalog.all.first ?? LevelCatalog.makeLevel(area: 0, indexInArea: 1)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    topBar
                    OtterMascotView(skin: save.equippedSkin(skinsUnlocked: store.skinsUnlocked))
                        .frame(width: 152, height: 170)
                        .padding(.top, 2)
                    titleBlock
                    statRow
                    Button(L10n.t("开始整理", "Start Cleaning")) {
                        router.push(.level(continueLevel))
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy))
                    endlessCard
                    menuButtons
                    Text(L10n.t("零广告 · 不收集任何数据", "No ads · No data collected"))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.top, 2)
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Palette.navy)
                    .frame(width: 42, height: 42)
                    .background(
                        Circle()
                            .fill(Palette.cream)
                            .shadow(color: Palette.navy.opacity(0.18), radius: 6, x: 0, y: 3)
                    )
            }
            .accessibilityLabel(L10n.t("设置", "Settings"))
        }
        .padding(.top, 8)
    }

    private var titleBlock: some View {
        VStack(spacing: 4) {
            Text(L10n.t("拾光海獭", "Otterly Clean"))
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: Palette.navy.opacity(0.35), radius: 0, x: 0, y: 3)
            Text("OTTERLY CLEAN")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(4)
                .foregroundStyle(Palette.cream.opacity(0.9))
            Text(L10n.t("把海洋整理干净，让每一束光回来。", "Tidy the sea and bring every ray of light back."))
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
                .multilineTextAlignment(.center)
                .padding(.top, 6)
        }
    }

    private var statRow: some View {
        HStack(spacing: 10) {
            statChip(icon: "star.fill", tint: Palette.yellow, value: "\(save.totalStars)/\(save.maxStars)")
            statChip(icon: "circle.hexagongrid.fill", tint: Palette.limeDeep, value: "\(save.data.coins)")
            statChip(icon: "book.closed.fill", tint: Palette.seaTop, value: "\(save.rescuedCount)/\(CreatureKind.allCases.count)")
        }
    }

    private func statChip(icon: String, tint: Color, value: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(tint)
            Text(value)
                .font(.system(size: 14, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            Capsule()
                .fill(Palette.cream)
                .shadow(color: Palette.navy.opacity(0.15), radius: 5, x: 0, y: 2)
        )
    }

    private var endlessCard: some View {
        let unlocked = store.fullUnlocked
        let best = save.data.endlessBestScore
        let subtitle: String
        if unlocked {
            subtitle = best > 0
                ? L10n.t("最高分 \(best) · 潮水不停，挑战更高分", "Best \(best) · The tide never stops")
                : L10n.t("潮水不停，看你能坚持多久、拿多少分", "The tide never stops — how long can you last?")
        } else {
            subtitle = L10n.t("完整版解锁 · 潮水不停，挑战最高分", "Included in Full Version · Chase your best score")
        }
        return Button {
            if unlocked {
                router.push(.level(LevelCatalog.endless))
            } else {
                router.push(.shop)
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(unlocked ? Palette.yellow : Palette.navySoft.opacity(0.35))
                        .frame(width: 46, height: 46)
                    Image(systemName: unlocked ? "infinity" : "lock.fill")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(unlocked ? Palette.navy : Palette.cream)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("无尽模式", "Endless Mode"))
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                if unlocked {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Palette.navySoft.opacity(0.6))
                } else {
                    Text(lockedBadgeText)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Palette.creamDeep))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Palette.cream)
                    .shadow(color: Palette.navy.opacity(0.18), radius: 6, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
    }

    private var lockedBadgeText: String {
        if store.iapAvailable, let product = store.product(id: StoreProductID.fullUnlock) {
            return L10n.t("完整版 \(product.displayPrice)", "Full \(product.displayPrice)")
        }
        return L10n.t("完整版", "Full")
    }

    private var menuButtons: some View {
        VStack(spacing: 10) {
            menuButton(title: L10n.t("海域名录", "Sea Map"), icon: "map.fill", tag: "map")
            menuButton(title: L10n.t("海洋图鉴", "Sea Codex"), icon: "book.fill", tag: "codex")
            menuButton(title: L10n.t("外观小铺", "Boutique"), icon: "bag.fill", tag: "shop")
        }
    }

    private func menuButton(title: String, icon: String, tag: String) -> some View {
        Button {
            switch tag {
            case "map": router.push(.map)
            case "codex": router.push(.codex)
            default: router.push(.shop)
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.seaTop)
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Palette.navySoft.opacity(0.6))
            }
            .font(.system(size: 17, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.navy)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Palette.cream)
                    .shadow(color: Palette.navy.opacity(0.18), radius: 6, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
    }
}

struct OtterMascotView: View {
    var skin: OtterSkin = .classic

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 200.0, size.height / 240.0)
            context.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 240 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            OtterCanvas.draw(in: &context, skin: skin)
        }
        .accessibilityHidden(true)
    }
}

enum OtterCanvas {
    private static let leaf = Color(hex: 0x86962F)
    private static let leafHi = Color(hex: 0xCED461)
    private static let leafStem = Color(hex: 0x7A8B2C)
    private static let ink = Color(hex: 0x2B2118)
    private static let brow = Color(hex: 0x3A2A1C)
    private static let cream = Color(hex: 0xFFF6E3)

    static func draw(in ctx: inout GraphicsContext, skin: OtterSkin = .classic) {
        let palette = skin.palette
        let furLit = Color(hex: palette.furLit)
        let furMid = Color(hex: palette.furMid)
        let furShade = Color(hex: palette.furShade)
        let furDeep = Color(hex: palette.furDeep)
        let bellyLit = Color(hex: palette.bellyLit)
        let bellyMid = Color(hex: palette.bellyMid)
        let bellyShade = Color(hex: palette.bellyShade)
        let muzzle = Color(hex: palette.muzzle)
        let muzzleLit = Color(hex: palette.muzzleLit)
        let muzzleShade = Color(hex: palette.muzzleShade)

        var g = ctx
        g.translateBy(x: 100, y: 132)
        g.scaleBy(x: 1.32, y: -1.32)

        ellipse(cx: 0, cy: -76, w: 92, h: 16, color: ink.opacity(0.2), in: &g)

        ellipse(cx: 40, cy: -60, w: 58, h: 22, color: furShade, rotation: -0.35, in: &g)
        ellipse(cx: 60, cy: -70, w: 24, h: 18, color: furDeep, rotation: -0.35, in: &g)

        ellipse(cx: -33, cy: 50, w: 20, h: 20, color: furMid, in: &g)
        ellipse(cx: -32, cy: 51, w: 11, h: 11, color: furShade, in: &g)
        ellipse(cx: 33, cy: 50, w: 20, h: 20, color: furShade, in: &g)
        ellipse(cx: 32, cy: 51, w: 11, h: 11, color: furDeep, in: &g)

        ellipse(cx: 1, cy: -7, w: 104, h: 132, color: furDeep, in: &g)
        ellipse(cx: 0, cy: -6, w: 100, h: 128, color: furMid, in: &g)

        poly([CGPoint(x: -26, y: 49), CGPoint(x: 0, y: 57), CGPoint(x: 22, y: 50), CGPoint(x: 6, y: 38), CGPoint(x: -8, y: 34)], color: furLit, in: &g)
        poly([CGPoint(x: -46, y: 20), CGPoint(x: -26, y: 49), CGPoint(x: -8, y: 34), CGPoint(x: -24, y: 4), CGPoint(x: -42, y: 2)], color: furLit, in: &g)
        poly([CGPoint(x: -24, y: 4), CGPoint(x: -8, y: 34), CGPoint(x: 10, y: 34), CGPoint(x: 4, y: 14), CGPoint(x: -12, y: 0)], color: furLit, in: &g)
        poly([CGPoint(x: 22, y: 50), CGPoint(x: 44, y: 20), CGPoint(x: 40, y: -22), CGPoint(x: 28, y: -12), CGPoint(x: 30, y: 14), CGPoint(x: 10, y: 34)], color: furShade, in: &g)
        poly([CGPoint(x: 40, y: -22), CGPoint(x: 34, y: -44), CGPoint(x: 12, y: -64), CGPoint(x: 20, y: -36), CGPoint(x: 28, y: -12)], color: furShade, in: &g)
        poly([CGPoint(x: 34, y: -44), CGPoint(x: 24, y: -60), CGPoint(x: 12, y: -66), CGPoint(x: 18, y: -50)], color: furDeep, in: &g)
        poly([CGPoint(x: -44, y: -4), CGPoint(x: -36, y: -34), CGPoint(x: -26, y: -14), CGPoint(x: -34, y: 2)], color: furShade, in: &g)

        ellipse(cx: -43, cy: -14, w: 17, h: 36, color: furLit, rotation: -0.3, in: &g)
        ellipse(cx: 43, cy: -14, w: 17, h: 36, color: furShade, rotation: 0.3, in: &g)

        ellipse(cx: 0, cy: -34, w: 54, h: 62, color: bellyMid, in: &g)
        poly([CGPoint(x: -25, y: -22), CGPoint(x: -15, y: -4), CGPoint(x: -1, y: 0), CGPoint(x: -7, y: -18), CGPoint(x: -19, y: -30)], color: bellyLit, in: &g)
        poly([CGPoint(x: 17, y: -10), CGPoint(x: 26, y: -28), CGPoint(x: 17, y: -52), CGPoint(x: 9, y: -28)], color: bellyShade, in: &g)
        poly([CGPoint(x: 17, y: -52), CGPoint(x: 3, y: -64), CGPoint(x: -5, y: -63), CGPoint(x: 7, y: -48)], color: bellyShade, in: &g)

        drawAccessory(skin.accessory, in: &g)

        ellipse(cx: -20, cy: -66, w: 28, h: 14, color: furShade, in: &g)
        ellipse(cx: 20, cy: -66, w: 28, h: 14, color: furDeep, in: &g)

        ellipse(cx: -21, cy: 28, w: 10, h: 10, color: ink, in: &g)
        ellipse(cx: 21, cy: 28, w: 10, h: 10, color: ink, in: &g)
        ellipse(cx: -22.5, cy: 30, w: 3.6, h: 3.6, color: cream, in: &g)
        ellipse(cx: 19.5, cy: 30, w: 3.6, h: 3.6, color: cream, in: &g)

        ellipse(cx: -22, cy: 38.5, w: 15, h: 4.5, color: brow, rotation: -0.35, in: &g)
        ellipse(cx: 22, cy: 38.5, w: 15, h: 4.5, color: brow, rotation: 0.35, in: &g)

        ellipse(cx: 0, cy: 12, w: 38, h: 26, color: muzzle, in: &g)
        poly([CGPoint(x: -18, y: 12), CGPoint(x: -11, y: 24), CGPoint(x: 2, y: 24), CGPoint(x: -4, y: 14)], color: muzzleLit, in: &g)
        poly([CGPoint(x: 18, y: 8), CGPoint(x: 12, y: -1), CGPoint(x: 2, y: -1), CGPoint(x: 10, y: 9)], color: muzzleShade, in: &g)

        poly([CGPoint(x: -6.5, y: 21), CGPoint(x: 6.5, y: 21), CGPoint(x: 0, y: 12.5)], color: ink, in: &g)
        ellipse(cx: -2.2, cy: 19, w: 3, h: 3, color: cream, in: &g)

        var mouth = Path()
        mouth.move(to: CGPoint(x: -6.5, y: 10.5))
        mouth.addQuadCurve(to: CGPoint(x: 0, y: 10.5), control: CGPoint(x: -3.25, y: 3))
        mouth.move(to: CGPoint(x: 0, y: 10.5))
        mouth.addQuadCurve(to: CGPoint(x: 6.5, y: 10.5), control: CGPoint(x: 3.25, y: 3))
        g.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))

        strokeLine(from: CGPoint(x: -19, y: 15), to: CGPoint(x: -36, y: 19), width: 1.6, color: brow, in: &g)
        strokeLine(from: CGPoint(x: -19, y: 10), to: CGPoint(x: -36, y: 8), width: 1.6, color: brow, in: &g)
        strokeLine(from: CGPoint(x: 19, y: 15), to: CGPoint(x: 36, y: 19), width: 1.6, color: brow, in: &g)
        strokeLine(from: CGPoint(x: 19, y: 10), to: CGPoint(x: 36, y: 8), width: 1.6, color: brow, in: &g)

        strokeLine(from: CGPoint(x: 2, y: 56), to: CGPoint(x: 5, y: 72), width: 4, color: leafStem, in: &g)
        ellipse(cx: -4, cy: 73, w: 17, h: 9, color: leaf, rotation: 0.5, in: &g)
        ellipse(cx: 13, cy: 77, w: 20, h: 10, color: leaf, rotation: -0.5, in: &g)
        ellipse(cx: 14, cy: 78.5, w: 9, h: 4, color: leafHi, rotation: -0.5, in: &g)
    }

    // Mirrors BlockArt.otterAccessory geometry so the mascot and the in-game otter wear identical skins.
    private static func drawAccessory(_ accessory: OtterAccessory, in g: inout GraphicsContext) {
        switch accessory {
        case .none:
            break
        case .scarf:
            let red = Color(hex: 0xD94730)
            let deep = Color(hex: 0xA8321F)
            roundedRect(cx: 0, cy: -8, w: 92, h: 17, radius: 8.5, color: red, rotation: -0.06, in: &g)
            roundedRect(cx: 0, cy: -8, w: 92, h: 4.5, radius: 2.25, color: cream, rotation: -0.06, in: &g)
            ellipse(cx: -38, cy: -15, w: 16, h: 16, color: deep, in: &g)
            roundedRect(cx: -42, cy: -31, w: 13, h: 28, radius: 6, color: red, rotation: 0.16, in: &g)
            roundedRect(cx: -43.3, cy: -34, w: 13, h: 4, radius: 2, color: cream, rotation: 0.16, in: &g)
            roundedRect(cx: -45, cy: -44.5, w: 14, h: 4.5, radius: 2, color: deep, rotation: 0.16, in: &g)
        case .shellPendant:
            let cord = Color(hex: 0x8A5A2B)
            strokeLine(from: CGPoint(x: -21, y: 2), to: CGPoint(x: 0, y: -11), width: 2.2, color: cord, in: &g)
            strokeLine(from: CGPoint(x: 21, y: 2), to: CGPoint(x: 0, y: -11), width: 2.2, color: cord, in: &g)
            poly([
                CGPoint(x: -11, y: -12), CGPoint(x: -9, y: -20), CGPoint(x: -4, y: -26),
                CGPoint(x: 4, y: -26), CGPoint(x: 9, y: -20), CGPoint(x: 11, y: -12), CGPoint(x: 0, y: -8)
            ], color: Color(hex: 0xFFE2BF), in: &g)
            poly([
                CGPoint(x: -5, y: -12), CGPoint(x: -4, y: -19), CGPoint(x: 0, y: -23),
                CGPoint(x: 4, y: -19), CGPoint(x: 5, y: -12), CGPoint(x: 0, y: -10)
            ], color: Color(hex: 0xF6C79B), in: &g)
            let ridge = Color(hex: 0xD99B6C)
            strokeLine(from: CGPoint(x: 0, y: -10.5), to: CGPoint(x: 0, y: -23), width: 1.4, color: ridge, in: &g)
            strokeLine(from: CGPoint(x: -5.5, y: -12), to: CGPoint(x: -3.2, y: -20), width: 1.2, color: ridge, in: &g)
            strokeLine(from: CGPoint(x: 5.5, y: -12), to: CGPoint(x: 3.2, y: -20), width: 1.2, color: ridge, in: &g)
        }
    }

    private static func roundedRect(cx: CGFloat, cy: CGFloat, w: CGFloat, h: CGFloat, radius: CGFloat, color: Color, rotation: CGFloat = 0, in ctx: inout GraphicsContext) {
        var local = ctx
        local.translateBy(x: cx, y: cy)
        if rotation != 0 {
            local.rotate(by: Angle(radians: Double(rotation)))
        }
        let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
        local.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
    }

    private static func poly(_ points: [CGPoint], color: Color, in ctx: inout GraphicsContext) {
        guard let first = points.first else { return }
        var path = Path()
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.closeSubpath()
        ctx.fill(path, with: .color(color))
    }

    private static func ellipse(cx: CGFloat, cy: CGFloat, w: CGFloat, h: CGFloat, color: Color, rotation: CGFloat = 0, in ctx: inout GraphicsContext) {
        var local = ctx
        local.translateBy(x: cx, y: cy)
        if rotation != 0 {
            local.rotate(by: Angle(radians: Double(rotation)))
        }
        let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
        local.fill(Path(ellipseIn: rect), with: .color(color))
    }

    private static func strokeLine(from: CGPoint, to: CGPoint, width: CGFloat, color: Color, in ctx: inout GraphicsContext) {
        var path = Path()
        path.move(to: from)
        path.addLine(to: to)
        ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

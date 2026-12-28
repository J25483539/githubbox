import SwiftUI
import SpriteKit
import UIKit

struct GameScreenView: View {
    let level: LevelDef
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var save: SaveStore
    @EnvironmentObject private var store: StoreManager

    @StateObject private var session: GameSession
    @State private var scene: GameScene
    @State private var showPause = false
    @State private var recordedLevelID: String?
    @State private var endlessSummary: EndlessSummary?

    init(level: LevelDef) {
        self.level = level
        let session = GameSession(level: level)
        let scene = GameScene(size: GameScene.designSize)
        scene.scaleMode = .aspectFill
        scene.session = session
        session.onEvents = { [weak scene] events in
            scene?.handle(events: events)
        }
        session.onRestart = { [weak scene] in
            scene?.rebuild()
        }
        _session = StateObject(wrappedValue: session)
        _scene = State(initialValue: scene)
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                .ignoresSafeArea()
                .onAppear {
                    scene.setSkin(save.equippedSkin(skinsUnlocked: store.skinsUnlocked))
                }

            VStack(spacing: 0) {
                HudView(
                    level: level,
                    area: SeaArea.area(at: level.areaIndex),
                    snapshot: session.snapshot,
                    onPause: pauseGame,
                    onNet: { session.useNet() }
                )
                Spacer(minLength: 0)
            }

            if session.snapshot.phase == .won, let result = session.snapshot.result {
                ResultOverlay(level: level, result: result, session: session)
            } else if session.snapshot.phase == .lost {
                LostOverlay(level: level, remaining: session.snapshot.itemsLeft, endless: endlessSummary, session: session)
            }

            if showPause {
                PauseOverlay(
                    exitTitle: level.isEndless ? L10n.t("返回主页", "Back Home") : L10n.t("返回海域名录", "Back to Sea Map"),
                    onResume: resumeGame,
                    onRestart: restartFromPause,
                    onExit: exitLevel
                )
            }
        }
        .onChange(of: session.snapshot.phase) { newPhase in
            handlePhase(newPhase)
        }
        .onDisappear {
            scene.isPaused = true
        }
        .alert(L10n.t("提示", "Notice"), isPresented: bannerBinding) {
            Button("OK", role: .cancel) {
                store.banner = nil
            }
        } message: {
            Text(store.banner ?? "")
        }
    }

    private var bannerBinding: Binding<Bool> {
        Binding(
            get: { store.banner != nil },
            set: { newValue in
                if !newValue {
                    store.banner = nil
                }
            }
        )
    }

    private func handlePhase(_ phase: GamePhase) {
        switch phase {
        case .playing:
            recordedLevelID = nil
            endlessSummary = nil
        case .won:
            guard let result = session.snapshot.result else { return }
            guard recordedLevelID != result.levelID else { return }
            recordedLevelID = result.levelID
            let area = SeaArea.area(at: level.areaIndex)
            let count = max(1, area.creatures.count)
            let creature = area.creatures[(level.indexInArea - 1) % count]
            save.record(result: result, creature: creature)
        case .lost:
            guard level.isEndless, endlessSummary == nil else { return }
            let score = session.snapshot.score
            let isNewBest = save.recordEndless(score: score)
            endlessSummary = EndlessSummary(
                score: score,
                sorted: session.snapshot.sortedCount,
                best: save.data.endlessBestScore,
                isNewBest: isNewBest
            )
        }
    }

    private func pauseGame() {
        guard session.snapshot.phase == .playing else { return }
        scene.isPaused = true
        showPause = true
    }

    private func resumeGame() {
        showPause = false
        scene.isPaused = false
    }

    private func restartFromPause() {
        showPause = false
        scene.isPaused = false
        recordedLevelID = nil
        endlessSummary = nil
        session.restart()
    }

    private func exitLevel() {
        showPause = false
        scene.isPaused = false
        if level.isEndless {
            router.popToRoot()
        } else {
            router.popToMap()
        }
    }
}

// MARK: - HUD

struct HudView: View {
    let level: LevelDef
    let area: SeaArea
    let snapshot: GameSnapshot
    let onPause: () -> Void
    let onNet: () -> Void

    private var timeText: String {
        let total = snapshot.remainingSeconds
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private var urgent: Bool {
        snapshot.phase == .playing && snapshot.remainingSeconds <= 10
    }

    private var capsuleTag: String {
        if level.isEndless { return L10n.t("冲分挑战", "Score Rush") }
        return level.isChallenge ? L10n.t("大扫除", "Big Sweep") : level.mode.shortName
    }

    private var primaryStatTitle: String {
        level.isEndless ? L10n.t("已清理", "Sorted") : L10n.t("净化度", "Cleaned")
    }

    private var primaryStatValue: String {
        level.isEndless ? "\(snapshot.sortedCount)" : "\(snapshot.purificationPercent)%"
    }

    private var timeTitle: String {
        level.isEndless ? L10n.t("潮汐时间", "Tide Time") : L10n.t("剩余时间", "Time Left")
    }

    private var progressFill: Double {
        level.isEndless ? snapshot.tideFill : Double(snapshot.purificationPercent) / 100.0
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(level.isEndless ? Palette.yellow : Color(hex: area.colorHex))
                        .frame(width: 10, height: 10)
                    Text(level.isEndless ? L10n.t("无尽潮汐", "Endless Tide") : "\(area.name) \(level.displayIndex)")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                    Image(systemName: level.mode.symbol)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.limeDeep)
                    Text(capsuleTag)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Palette.cream)
                        .shadow(color: Palette.navy.opacity(0.18), radius: 6, x: 0, y: 3)
                )
                Spacer(minLength: 0)
                Button(action: onPause) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Palette.navy)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(Palette.cream)
                                .shadow(color: Palette.navy.opacity(0.18), radius: 6, x: 0, y: 3)
                        )
                }
                .accessibilityLabel(L10n.t("暂停", "Pause"))
            }
            statsCard
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
    }

    private var statsCard: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(primaryStatTitle)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                    Text(primaryStatValue)
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(timeTitle)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                    Text(timeText)
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(urgent ? Palette.red : Palette.navy)
                        .scaleEffect(urgent ? 1.06 : 1.0)
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.creamDeep)
                    Capsule()
                        .fill(LinearGradient(colors: [Palette.lime, Palette.seaHi], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, geo.size.width * CGFloat(progressFill)))
                }
            }
            .frame(height: 10)
            HStack(spacing: 8) {
                chip(icon: "star.fill", text: "\(snapshot.score)", tint: Palette.yellow, highlight: false)
                chip(icon: "flame.fill", text: "×\(snapshot.multiplier)", tint: Palette.yellow, highlight: snapshot.multiplier > 1)
                Spacer(minLength: 0)
                Button(action: onNet) {
                    HStack(spacing: 5) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 12, weight: .bold))
                        Text(L10n.t("渔网 \(snapshot.energyPercent)%", "Net \(snapshot.energyPercent)%"))
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(snapshot.canUseNet ? Palette.navy : Palette.cream.opacity(0.8))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(snapshot.canUseNet ? Palette.lime : Palette.navySoft.opacity(0.6)))
                }
                .disabled(!snapshot.canUseNet)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Palette.cream)
                .shadow(color: Palette.navy.opacity(0.2), radius: 8, x: 0, y: 4)
        )
    }

    private func chip(icon: String, text: String, tint: Color, highlight: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(highlight ? Palette.yellow.opacity(0.9) : Palette.creamDeep))
    }
}

// MARK: - Result

struct ResultOverlay: View {
    let level: LevelDef
    let result: GameResult
    @ObservedObject var session: GameSession

    @EnvironmentObject private var router: Router
    @EnvironmentObject private var save: SaveStore
    @EnvironmentObject private var store: StoreManager
    @State private var showUnlock = true
    @State private var showShareSheet = false

    private var area: SeaArea { SeaArea.area(at: level.areaIndex) }

    private var nextLevel: LevelDef? { LevelCatalog.next(after: level) }

    private var nextLocked: Bool {
        guard let next = nextLevel else { return false }
        return !save.isLevelUnlocked(next, fullUnlocked: store.fullUnlocked)
    }

    private var shareText: String {
        if L10n.isZH {
            return "《拾光海獭》\(area.name) \(level.displayIndex) 拿到 \(result.stars) 星，总分 \(result.score)！一起来把海洋整理干净吧。"
        }
        return "Otterly Clean — \(area.name) \(level.displayIndex): \(result.stars)-star clear with \(result.score) points! Come tidy the sea with me."
    }

    var body: some View {
        ZStack {
            Color(hex: 0x0B2B4C, opacity: 0.55)
                .ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    Text(level.isChallenge ? L10n.t("大扫除完成！", "Big Sweep Done!") : L10n.t("关卡完成！", "Level Clear!"))
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                    Text("\(area.name) · \(level.displayIndex) · \(level.isChallenge ? L10n.t("大扫除", "Big Sweep") : level.mode.shortName)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                    starsRow
                    comparisonPanel
                    breakdown
                    totalRow
                    if nextLocked && showUnlock {
                        unlockBanner
                    }
                    primaryButton
                    HStack(spacing: 10) {
                        Button {
                            showShareSheet = true
                        } label: {
                            Text(L10n.t("分享卡片", "Share"))
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundStyle(Palette.navy)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.creamDeep))
                        }
                        Button {
                            session.restart()
                        } label: {
                            Text(L10n.t("再玩一次", "Replay"))
                        }
                        .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy, vertical: 12))
                    }
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Palette.cream)
                        .shadow(color: Palette.navy.opacity(0.3), radius: 16, x: 0, y: 8)
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 24)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [shareText])
        }
    }

    private var starsRow: some View {
        HStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: "star.fill")
                    .font(.system(size: i == 1 ? 34 : 28, weight: .bold))
                    .foregroundStyle(i < result.stars ? Palette.yellow : Palette.creamDeep)
            }
        }
        .padding(.vertical, 2)
    }

    private var comparisonPanel: some View {
        HStack(spacing: 8) {
            beforeAfterCard(title: L10n.t("清理前", "Before"), cleaned: false)
            Image(systemName: "arrow.right")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Palette.navySoft)
            beforeAfterCard(title: L10n.t("清理后", "After"), cleaned: true)
        }
    }

    private func beforeAfterCard(title: String, cleaned: Bool) -> some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(cleaned ? Palette.seaHi : Palette.navySoft)
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(cleaned ? Palette.cream : Palette.cream.opacity(0.45))
                        .frame(width: 12, height: 12)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(cleaned ? Palette.lime : Palette.cream.opacity(0.45))
                        .frame(width: 12, height: 12)
                    if cleaned {
                        Circle()
                            .fill(Palette.yellow)
                            .frame(width: 10, height: 10)
                    } else {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Palette.cream.opacity(0.45))
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .frame(height: 44)
            Text(title)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(cleaned ? Palette.limeDeep : Palette.navySoft)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.creamDeep.opacity(0.7)))
    }

    private var breakdown: some View {
        VStack(spacing: 6) {
            breakdownRow(title: L10n.t("收获得分", "Sorting"), value: result.baseScore)
            breakdownRow(title: L10n.t("连击奖励", "Combo Bonus"), value: result.comboBonus)
            breakdownRow(title: L10n.t("生态加分", "Eco Bonus"), value: result.ecoBonus)
            breakdownRow(title: L10n.t("时间奖励", "Time Bonus"), value: result.timeBonus)
        }
    }

    private func breakdownRow(title: String, value: Int) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.navySoft)
            Spacer()
            Text("+\(value)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
        }
    }

    private var totalRow: some View {
        HStack {
            Text(L10n.t("总分", "Total"))
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
            Spacer()
            Text("\(result.score)")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
        }
        .padding(.top, 2)
    }

    private var unlockBanner: some View {
        VStack(spacing: 8) {
            Text(L10n.t("解锁完整版 · 全部 4 章与无尽模式", "Unlock Full Version · All 4 chapters & endless mode"))
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            if store.iapAvailable {
                HStack(spacing: 8) {
                    Button {
                        Task { await buyUnlock() }
                    } label: {
                        Text(unlockPriceText)
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy, vertical: 10))
                    .disabled(store.product(id: StoreProductID.fullUnlock) == nil)
                    Button {
                        Task {
                            await store.restore()
                            if store.fullUnlocked {
                                showUnlock = false
                            }
                        }
                    } label: {
                        Text(L10n.t("恢复购买", "Restore"))
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy, vertical: 10))
                }
                Button(L10n.t("先不", "Not now")) {
                    showUnlock = false
                }
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.navySoft)
            } else {
                Text(L10n.t("当前商店地区暂未开放内购。", "In-app purchases are not available in this storefront yet."))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.navySoft)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.creamDeep))
    }

    private var unlockPriceText: String {
        if let product = store.product(id: StoreProductID.fullUnlock) {
            return L10n.t("解锁 \(product.displayPrice)", "Unlock \(product.displayPrice)")
        }
        return L10n.t("解锁完整版", "Unlock Full")
    }

    private func buyUnlock() async {
        guard let product = store.product(id: StoreProductID.fullUnlock) else { return }
        let outcome = await store.purchase(product)
        switch outcome {
        case .success:
            showUnlock = false
        case .pending:
            store.banner = L10n.t("购买等待确认中。", "Purchase is pending approval.")
        case .failed(let message):
            store.banner = message
        case .cancelled:
            break
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        if let next = nextLevel, save.isLevelUnlocked(next, fullUnlocked: store.fullUnlocked) {
            Button {
                router.replaceTop(.level(next))
            } label: {
                Text(L10n.t("下一关", "Next Level"))
            }
            .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy))
        } else {
            Button {
                router.popToMap()
            } label: {
                Text(L10n.t("返回海域名录", "Back to Sea Map"))
            }
            .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy))
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct EndlessSummary: Equatable {
    let score: Int
    let sorted: Int
    let best: Int
    let isNewBest: Bool
}

// MARK: - Lost

struct LostOverlay: View {
    let level: LevelDef
    let remaining: Int
    let endless: EndlessSummary?
    @ObservedObject var session: GameSession
    @EnvironmentObject private var router: Router

    var body: some View {
        ZStack {
            Color(hex: 0x0B2B4C, opacity: 0.6)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                if level.isEndless {
                    endlessContent
                } else {
                    campaignContent
                }
            }
            .padding(20)
            .frame(maxWidth: 320)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Palette.cream)
                    .shadow(color: Palette.navy.opacity(0.3), radius: 14, x: 0, y: 8)
            )
            .padding(.horizontal, 32)
        }
    }

    @ViewBuilder
    private var endlessContent: some View {
        Text(L10n.t("潮水退去！", "Tide's Out!"))
            .font(.system(size: 26, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.navy)
        VStack(spacing: 2) {
            Text(L10n.t("本次得分", "Score"))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.navySoft)
            Text("\(endless?.score ?? session.snapshot.score)")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityIdentifier("endlessScore")
        }
        if let summary = endless {
            if summary.isNewBest {
                Text(L10n.t("新纪录！", "New Best!"))
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.navy)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Palette.yellow))
            } else {
                Text(L10n.t("最高分 \(summary.best)", "Best \(summary.best)"))
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.navySoft)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Palette.creamDeep))
            }
            Text(L10n.t("一共清理了 \(summary.sorted) 件海洋垃圾。", "You cleaned up \(summary.sorted) pieces of trash."))
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.navySoft)
                .multilineTextAlignment(.center)
        }
        Button {
            session.restart()
        } label: {
            Text(L10n.t("再来一次", "Try Again"))
        }
        .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy))
        Button {
            router.popToRoot()
        } label: {
            Text(L10n.t("返回主页", "Back Home"))
        }
        .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy))
    }

    @ViewBuilder
    private var campaignContent: some View {
        Text(L10n.t("时间到！", "Time's Up!"))
            .font(.system(size: 26, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.navy)
        Text(L10n.t("还剩 \(remaining) 件垃圾没收拾完，再试一次吧。", "\(remaining) pieces of trash left. Give it another go!"))
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(Palette.navySoft)
            .multilineTextAlignment(.center)
        Button {
            session.restart()
        } label: {
            Text(L10n.t("再来一次", "Try Again"))
        }
        .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy))
        Button {
            router.popToMap()
        } label: {
            Text(L10n.t("返回海域名录", "Back to Sea Map"))
        }
        .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy))
    }
}

// MARK: - Pause

struct PauseOverlay: View {
    let exitTitle: String
    let onResume: () -> Void
    let onRestart: () -> Void
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Color(hex: 0x0B2B4C, opacity: 0.6)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                Text(L10n.t("暂停中", "Paused"))
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.navy)
                    .padding(.bottom, 4)
                Button(L10n.t("继续", "Resume"), action: onResume)
                    .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy))
                Button(L10n.t("重新开始", "Restart"), action: onRestart)
                    .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy))
                Button(exitTitle, action: onExit)
                    .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy))
            }
            .padding(20)
            .frame(maxWidth: 300)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Palette.cream)
                    .shadow(color: Palette.navy.opacity(0.3), radius: 14, x: 0, y: 8)
            )
            .padding(.horizontal, 32)
        }
    }
}

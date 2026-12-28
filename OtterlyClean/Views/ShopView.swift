import SwiftUI
import StoreKit

struct ShopView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var save: SaveStore
    @EnvironmentObject private var store: StoreManager
    @State private var purchasingID: String?

    private var equippedSkin: OtterSkin {
        save.equippedSkin(skinsUnlocked: store.skinsUnlocked)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                ScreenHeader(title: L10n.t("外观小铺", "Boutique")) {
                    router.pop()
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        if !store.iapAvailable || (canSimulatePurchase && store.products.isEmpty) {
                            Text(storeNotice)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 8)
                        }

                        looksCard

                        productCard(
                            id: StoreProductID.fullUnlock,
                            title: L10n.t("完整版", "Full Version"),
                            subtitle: L10n.t("解锁全部 4 章海域、无尽模式与全部阿拾造型，一次购买永久拥有。", "Unlock all 4 areas, endless mode and every otter look. One-time purchase."),
                            icon: "sparkles",
                            owned: store.fullUnlocked
                        )

                        productCard(
                            id: StoreProductID.skinBundle,
                            title: L10n.t("外观皮肤包", "Skin Bundle"),
                            subtitle: L10n.t("解锁小红围巾、贝壳吊坠与雪团毛色三款新造型。", "Unlock three new looks: Cozy Scarf, Shell Pendant and Snow Coat."),
                            icon: "paintpalette.fill",
                            owned: store.skinsUnlocked
                        )

                        VStack(alignment: .leading, spacing: 10) {
                            Text(L10n.t("请阿拾喝杯热可可", "Buy Otter a Hot Cocoa"))
                                .font(.system(size: 17, weight: .heavy, design: .rounded))
                                .foregroundStyle(Palette.navy)
                            Text(L10n.t("纯属心意支持，不影响游戏进度。", "A pure tip — it does not affect progress."))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Palette.navySoft)
                            HStack(spacing: 8) {
                                tipButton(id: StoreProductID.tipSmall)
                                tipButton(id: StoreProductID.tipMedium)
                                tipButton(id: StoreProductID.tipLarge)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(padding: 14, corner: 20)

                        Button {
                            Task { await store.restore() }
                        } label: {
                            Text(L10n.t("恢复购买", "Restore Purchases"))
                        }
                        .buttonStyle(ChunkyButtonStyle(fill: Palette.creamDeep, foreground: Palette.navy))
                        .disabled(!store.iapAvailable)

                        Text(L10n.t("价格以 App Store 结算页面为准。", "Prices are shown by the App Store at checkout."))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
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

    // MARK: - Otter looks

    private var looksCard: some View {
        let equipped = equippedSkin
        return VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("阿拾的造型", "Otter Looks"))
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
            HStack(spacing: 12) {
                OtterMascotView(skin: equipped)
                    .frame(width: 92, height: 112)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(LinearGradient(
                                colors: [Palette.seaHi.opacity(0.3), Palette.seaTop.opacity(0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            ))
                    )
                VStack(alignment: .leading, spacing: 4) {
                    Text(equipped.name)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                    Text(equipped.tagline)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(skinsHint)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(store.skinsUnlocked ? Palette.limeDeep : Palette.seaTop)
                        .padding(.top, 2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(SkinCatalog.all) { skin in
                    skinTile(skin)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14, corner: 20)
    }

    private var skinsHint: String {
        if store.skinsUnlocked {
            return L10n.t("已解锁全部造型，点选即可换上。", "All looks unlocked — tap to wear.")
        }
        if store.iapAvailable {
            return L10n.t("购买皮肤包或完整版即可解锁全部造型。", "Get the Skin Bundle or Full Version to unlock every look.")
        }
        return L10n.t("更多造型将随皮肤包开放。", "More looks arrive with the Skin Bundle.")
    }

    private func skinTile(_ skin: OtterSkin) -> some View {
        let equipped = equippedSkin
        let owned = save.canEquip(skin, skinsUnlocked: store.skinsUnlocked)
        let isEquipped = equipped.id == skin.id
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                _ = save.equip(skinID: skin.id, skinsUnlocked: store.skinsUnlocked)
            }
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    OtterMascotView(skin: skin)
                        .frame(width: 54, height: 66)
                        .opacity(owned ? 1 : 0.45)
                    if !owned {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Palette.cream)
                            .frame(width: 18, height: 18)
                            .background(Circle().fill(Palette.navySoft.opacity(0.85)))
                            .offset(x: 2, y: -2)
                    }
                }
                Text(skin.name)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.navy)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                Text(stateLabel(isEquipped: isEquipped, owned: owned))
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundStyle(stateColor(isEquipped: isEquipped, owned: owned))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isEquipped ? Palette.cream : Palette.creamDeep.opacity(owned ? 0.9 : 0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isEquipped ? Palette.limeDeep : Color.clear, lineWidth: 2.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(!owned)
        .accessibilityLabel("\(skin.name) \(stateLabel(isEquipped: isEquipped, owned: owned))")
    }

    private func stateLabel(isEquipped: Bool, owned: Bool) -> String {
        if isEquipped { return L10n.t("使用中", "Wearing") }
        if owned { return L10n.t("点击换上", "Tap to wear") }
        return L10n.t("未解锁", "Locked")
    }

    private func stateColor(isEquipped: Bool, owned: Bool) -> Color {
        if isEquipped { return Palette.limeDeep }
        if owned { return Palette.navySoft }
        return Palette.navySoft.opacity(0.6)
    }

    // MARK: - Products

    private var canSimulatePurchase: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    private var storeNotice: String {
        #if DEBUG
        if !store.iapAvailable || store.products.isEmpty {
            return L10n.t(
                "调试构建：商店暂无可用商品，点下方「模拟购买（调试）」即可体验购买流程与全部内容。",
                "Debug build: StoreKit products are unavailable — tap “Simulate Purchase (Debug)” to try the shop flow and all content."
            )
        }
        #endif
        return L10n.t(
            "当前商店地区暂未开放内购，感谢游玩！",
            "In-app purchases are not available in your storefront yet. Thanks for playing!"
        )
    }

    private func productCard(id: String, title: String, subtitle: String, icon: String, owned: Bool) -> some View {
        let product = store.product(id: id)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Palette.seaTop.opacity(0.15))
                        .frame(width: 42, height: 42)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Palette.seaTop)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.navy)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.navySoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button {
                Task { await buy(id: id) }
            } label: {
                Text(buyButtonTitle(id: id, owned: owned, product: product))
            }
            .buttonStyle(ChunkyButtonStyle(
                fill: owned ? Palette.creamDeep : Palette.lime,
                foreground: owned ? Palette.navySoft : Palette.navy,
                vertical: 11
            ))
            .disabled(isBuyDisabled(owned: owned, product: product))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14, corner: 20)
    }

    private func buyButtonTitle(id: String, owned: Bool, product: Product?) -> String {
        if owned { return L10n.t("已拥有", "Owned") }
        if purchasingID == id { return L10n.t("处理中…", "Processing…") }
        #if DEBUG
        if !store.iapAvailable || product == nil {
            return L10n.t("模拟购买（调试）", "Simulate Purchase (Debug)")
        }
        #endif
        if !store.iapAvailable { return L10n.t("当前地区未开放", "Unavailable Here") }
        if let product = product { return L10n.t("购买 \(product.displayPrice)", "Buy \(product.displayPrice)") }
        return L10n.t("暂不可用", "Unavailable")
    }

    private func isBuyDisabled(owned: Bool, product: Product?) -> Bool {
        if owned || purchasingID != nil { return true }
        if canSimulatePurchase { return false }
        return !store.iapAvailable || product == nil
    }

    private func tipButton(id: String) -> some View {
        let product = store.product(id: id)
        return Button {
            Task { await buy(id: id) }
        } label: {
            Text(tipButtonTitle(product: product))
        }
        .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy, vertical: 10))
        .disabled(isBuyDisabled(owned: false, product: product))
    }

    private func tipButtonTitle(product: Product?) -> String {
        if store.iapAvailable, let product = product { return product.displayPrice }
        if canSimulatePurchase { return L10n.t("模拟打赏", "Sim Tip") }
        return product?.displayPrice ?? "—"
    }

    private func buy(id: String) async {
        guard purchasingID == nil else { return }
        #if DEBUG
        if !store.iapAvailable || store.product(id: id) == nil {
            handlePurchaseOutcome(store.debugSimulatePurchase(productID: id), id: id)
            return
        }
        #endif
        guard let product = store.product(id: id) else { return }
        purchasingID = id
        let outcome = await store.purchase(product)
        purchasingID = nil
        handlePurchaseOutcome(outcome, id: id)
    }

    private func handlePurchaseOutcome(_ outcome: PurchaseOutcome, id: String) {
        switch outcome {
        case .success:
            if id == StoreProductID.fullUnlock {
                store.banner = L10n.t("已解锁完整版，全部海域、无尽模式与造型都开放啦！", "Full Version unlocked — every area, endless mode and all looks are open!")
            } else if id == StoreProductID.skinBundle {
                store.banner = L10n.t("外观皮肤包已解锁，快给阿拾换上新造型吧！", "Skin Bundle unlocked — give Otter a new look!")
            } else {
                store.banner = L10n.t("谢谢你请阿拾喝热可可！", "Thank you for the cocoa!")
            }
        case .pending:
            store.banner = L10n.t("购买等待确认中。", "Purchase is pending approval.")
        case .failed(let message):
            store.banner = message
        case .cancelled:
            break
        }
    }
}

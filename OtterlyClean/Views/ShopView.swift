import SwiftUI
import StoreKit

struct ShopView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var store: StoreManager
    @State private var purchasingID: String?

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                ScreenHeader(title: L10n.t("外观小铺", "Boutique")) {
                    router.pop()
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        if !store.iapAvailable {
                            Text(L10n.t(
                                "当前商店地区暂未开放内购，感谢游玩！",
                                "In-app purchases are not available in your storefront yet. Thanks for playing!"
                            ))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                        }

                        productCard(
                            id: StoreProductID.fullUnlock,
                            title: L10n.t("完整版", "Full Version"),
                            subtitle: L10n.t("解锁全部 4 章海域与无尽模式，一次购买永久拥有。", "Unlock all 4 areas and endless mode. One-time purchase."),
                            icon: "sparkles",
                            owned: store.fullUnlocked
                        )

                        productCard(
                            id: StoreProductID.skinBundle,
                            title: L10n.t("外观皮肤包", "Skin Bundle"),
                            subtitle: L10n.t("给阿拾换上小围巾、贝壳吊坠等新造型。", "New looks for Otter: scarf, shell pendant and more."),
                            icon: "paintpalette.fill",
                            owned: store.purchasedIDs.contains(StoreProductID.skinBundle)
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
        .toolbar(.hidden, for: .navigationBar)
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
                Task { await buy(product) }
            } label: {
                if owned {
                    Text(L10n.t("已拥有", "Owned"))
                } else if purchasingID == id {
                    Text(L10n.t("处理中…", "Processing…"))
                } else if !store.iapAvailable {
                    Text(L10n.t("当前地区未开放", "Unavailable Here"))
                } else if let product = product {
                    Text(L10n.t("购买 \(product.displayPrice)", "Buy \(product.displayPrice)"))
                } else {
                    Text(L10n.t("暂不可用", "Unavailable"))
                }
            }
            .buttonStyle(ChunkyButtonStyle(
                fill: owned ? Palette.creamDeep : Palette.lime,
                foreground: owned ? Palette.navySoft : Palette.navy,
                vertical: 11
            ))
            .disabled(owned || !store.iapAvailable || product == nil || purchasingID != nil)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14, corner: 20)
    }

    private func tipButton(id: String) -> some View {
        let product = store.product(id: id)
        return Button {
            Task { await buy(product) }
        } label: {
            Text(product?.displayPrice ?? "—")
        }
        .buttonStyle(ChunkyButtonStyle(fill: Palette.lime, foreground: Palette.navy, vertical: 10))
        .disabled(product == nil || !store.iapAvailable || purchasingID != nil)
    }

    private func buy(_ product: Product?) async {
        guard let product = product, purchasingID == nil else { return }
        purchasingID = product.id
        let outcome = await store.purchase(product)
        purchasingID = nil
        switch outcome {
        case .success:
            if product.type == .consumable {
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

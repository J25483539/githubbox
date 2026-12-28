import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var save: SaveStore
    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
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

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        VStack(spacing: 0) {
                            Toggle(isOn: Binding(
                                get: { !save.data.muted },
                                set: { save.setMuted(!$0) }
                            )) {
                                settingLabel(icon: "speaker.wave.2.fill", title: L10n.t("音效", "Sound Effects"))
                            }
                            .tint(Palette.lime)
                            .padding(.vertical, 12)
                        }
                        .padding(.horizontal, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Palette.cream)
                                .shadow(color: Palette.navy.opacity(0.18), radius: 8, x: 0, y: 4)
                        )

                        #if DEBUG
                        VStack(alignment: .leading, spacing: 0) {
                            Toggle(isOn: $store.debugUnlockAll) {
                                settingLabel(icon: "wrench.and.screwdriver.fill", title: L10n.t("解锁全部内容（调试）", "Unlock Everything (Debug)"))
                            }
                            .tint(Palette.lime)
                            .padding(.vertical, 12)
                            Text(L10n.t(
                                "仅调试构建显示：开启后免内购体验完整版 4 章海域、无尽模式与全部阿拾造型；也可在外观小铺点「模拟购买（调试）」体验虚拟付费流程。",
                                "Debug builds only: try all 4 areas, endless mode and every otter look without purchasing. You can also tap “Simulate Purchase (Debug)” in the Boutique to try the shop flow."
                            ))
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Palette.navySoft)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.bottom, 8)
                            Button(L10n.t("重置虚拟购买", "Reset Simulated Purchases")) {
                                store.debugResetSimulatedPurchases()
                            }
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(Palette.red)
                            .padding(.vertical, 4)
                            .padding(.bottom, 10)
                        }
                        .padding(.horizontal, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Palette.cream)
                                .shadow(color: Palette.navy.opacity(0.18), radius: 8, x: 0, y: 4)
                        )
                        #endif

                        Button {
                            Task { await store.restore() }
                        } label: {
                            Text(L10n.t("恢复购买", "Restore Purchases"))
                        }
                        .buttonStyle(ChunkyButtonStyle(fill: Palette.cream, foreground: Palette.navy))
                        .disabled(!store.iapAvailable)

                        Button {
                            showResetConfirm = true
                        } label: {
                            Text(L10n.t("重置进度", "Reset Progress"))
                        }
                        .buttonStyle(ChunkyButtonStyle(fill: Palette.red, foreground: .white))

                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.t("隐私说明", "Privacy"))
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundStyle(Palette.navy)
                            Text(L10n.t(
                                "本游戏不收集、不上传任何个人数据；进度仅保存在本机。",
                                "This game collects and uploads no personal data. Progress is stored only on this device."
                            ))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(Palette.navySoft)
                            .fixedSize(horizontal: false, vertical: true)
                            Text(L10n.t("版本", "Version") + " \(appVersion)")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Palette.navySoft.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(padding: 14, corner: 20)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
        }
        .alert(L10n.t("重置进度？", "Reset Progress?"), isPresented: $showResetConfirm) {
            Button(L10n.t("取消", "Cancel"), role: .cancel) {}
            Button(L10n.t("重置", "Reset"), role: .destructive) {
                save.resetProgress()
            }
        } message: {
            Text(L10n.t("星级、金币与图鉴记录都会被清空，且无法恢复。", "Stars, coins and codex records will be erased permanently."))
        }
        .alert(L10n.t("提示", "Notice"), isPresented: bannerBinding) {
            Button("OK", role: .cancel) {
                store.banner = nil
            }
        } message: {
            Text(store.banner ?? "")
        }
    }

    private var header: some View {
        ZStack {
            Text(L10n.t("设置", "Settings"))
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            HStack {
                Spacer()
                Button(L10n.t("完成", "Done")) {
                    dismiss()
                }
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.vertical, 8)
            }
        }
        .frame(height: 44)
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private func settingLabel(icon: String, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Palette.seaTop)
            Text(title)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.navy)
        }
    }
}

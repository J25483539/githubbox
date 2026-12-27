import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

enum Palette {
    // UI
    static let cream = Color(hex: 0xFFF6E3)
    static let creamDeep = Color(hex: 0xF3E4C6)
    static let navy = Color(hex: 0x0B2B4C)
    static let navySoft = Color(hex: 0x36597A)
    static let lime = Color(hex: 0x8CC63F)
    static let limeDeep = Color(hex: 0x6FA22C)
    static let yellow = Color(hex: 0xF3AF19)
    static let red = Color(hex: 0xD94730)

    // Sea
    static let seaHi = Color(hex: 0x00A1D4)
    static let seaTop = Color(hex: 0x0E7EC3)
    static let seaMid = Color(hex: 0x004789)
    static let seaDeep = Color(hex: 0x01407A)
    static let sand = Color(hex: 0xE9C189)
    static let sandLit = Color(hex: 0xEFC58C)
    static let sandShade = Color(hex: 0xDEB580)

    // Otter
    static let furLit = Color(hex: 0xE3A564)
    static let furMid = Color(hex: 0xB88046)
    static let furShade = Color(hex: 0x81582D)
    static let furDeep = Color(hex: 0x5A3C1C)
    static let muzzle = Color(hex: 0xCC9A64)
    static let bellyLit = Color(hex: 0xE2B683)
    static let bellyMid = Color(hex: 0xD5AA7E)
    static let bellyShade = Color(hex: 0xC59B76)
    static let leaf = Color(hex: 0x86962F)
    static let leafHi = Color(hex: 0xCED461)
    static let leafStem = Color(hex: 0x7A8B2C)
    static let ink = Color(hex: 0x2B2118)
    static let brow = Color(hex: 0x3A2A1C)

    // Props
    static let binPlastic = Color(hex: 0x005FB6)
    static let binPlasticShade = Color(hex: 0x024077)
    static let binMetal = Color(hex: 0xD39608)
    static let binMetalShade = Color(hex: 0x9D6E01)
    static let binNet = Color(hex: 0x346B31)
    static let binNetShade = Color(hex: 0x0F4825)
    static let bottle = Color(hex: 0x86BFF6)
    static let canRed = Color(hex: 0xD94730)
    static let netBrown = Color(hex: 0xB05F36)
    static let bagGrey = Color(hex: 0xE2D5D4)
    static let bagShade = Color(hex: 0xB9C4CE)
    static let gullWhite = Color(hex: 0xF2E7E5)
    static let gullShade = Color(hex: 0xE7D8D7)
    static let beak = Color(hex: 0xF3AF19)
    static let wing = Color(hex: 0x1D2022)

    // Reef
    static let coralPink = Color(hex: 0xDF7169)
    static let coralOrange = Color(hex: 0xB9651E)
    static let coralPurple = Color(hex: 0x444483)
    static let kelp = Color(hex: 0x5F7C25)
    static let starOrange = Color(hex: 0xF19122)
}

enum L10n {
    static let isZH: Bool = {
        if let first = Locale.preferredLanguages.first {
            return first.hasPrefix("zh")
        }
        return true
    }()

    static func t(_ zh: String, _ en: String) -> String {
        isZH ? zh : en
    }
}

struct CardModifier: ViewModifier {
    var padding: CGFloat
    var corner: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(Palette.cream)
                    .shadow(color: Palette.navy.opacity(0.18), radius: 8, x: 0, y: 4)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16, corner: CGFloat = 20) -> some View {
        modifier(CardModifier(padding: padding, corner: corner))
    }
}

struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color
    var foreground: Color = .white
    var vertical: CGFloat = 13

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .heavy, design: .rounded))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, vertical)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(fill)
                    .shadow(color: Palette.navy.opacity(0.18), radius: 6, x: 0, y: 3)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct ScreenBackground: View {
    var body: some View {
        LinearGradient(
            colors: [Palette.seaTop, Palette.seaMid, Palette.seaDeep],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct ScreenHeader: View {
    let title: String
    var onBack: (() -> Void)? = nil

    var body: some View {
        ZStack {
            Text(title)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            if let onBack {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(Palette.navy)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Palette.cream))
                    }
                    .accessibilityLabel(L10n.t("返回", "Back"))
                    Spacer()
                }
            }
        }
        .frame(height: 44)
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}

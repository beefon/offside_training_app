import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

enum Theme {
    static let green = Color(hex: 0x0b7a3b)
    static let greenDark = Color(hex: 0x075f2e)
    static let red = Color(hex: 0xe0393f)
    static let blue = Color(hex: 0x2b6bd6)
    static let amber = Color(hex: 0xf5b81c)
    static let ink = Color(hex: 0x17211b)
    static let muted = Color(hex: 0x5c6b61)
    static let ok = Color(hex: 0x1f9d55)
    static let danger = Color(hex: 0xd0303f)
    static let okDark = Color(hex: 0x14532d)
    static let dangerDark = Color(hex: 0x7f1d1d)
    static let purple = Color(hex: 0x7a6bb0)
    static let nextBlue = Color(hex: 0x1f6fb0)
    static let lineColor = Color(hex: 0xf4f7f5)
    static let offsideLine = Color(hex: 0xffd23f)
}

/// Converts the simple `<b>…</b>` markup used in the data into an AttributedString.
func htmlText(_ s: String) -> AttributedString {
    let md = s
        .replacingOccurrences(of: "<b>", with: "**")
        .replacingOccurrences(of: "</b>", with: "**")
    let opts = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    if let a = try? AttributedString(markdown: md, options: opts) {
        return a
    }
    let plain = s
        .replacingOccurrences(of: "<b>", with: "")
        .replacingOccurrences(of: "</b>", with: "")
    return AttributedString(plain)
}

func fillTemplate(_ template: String, _ vars: [String: String]) -> String {
    var s = template
    for (k, v) in vars {
        s = s.replacingOccurrences(of: "{\(k)}", with: v)
    }
    return s
}

struct BigButtonStyle: ButtonStyle {
    var color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .foregroundStyle(.white)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

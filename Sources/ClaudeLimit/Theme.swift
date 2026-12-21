import AppKit
import ClaudeLimitCore
import SwiftUI

/// Colours of the Miarka design, shared with the website (`docs/style.css`), for light and dark mode.
enum Theme {
    static let panel = dynamic(light: 0xFAFBF6, dark: 0x173031)
    static let text = dynamic(light: 0x182622, dark: 0xF6FAF3)
    static let secondaryText = dynamic(light: 0x52605B, dark: 0xC6D6D5)
    static let track = dynamic(light: 0xDDE2DB, dark: 0x355154)
    static let divider = dynamic(light: 0xD7DDD6, dark: 0x3D5455)
    static let hover = dynamic(light: 0xE7ECE5, dark: 0x284244)
    static let accent = dynamic(light: 0x248369, dark: 0x76D8B8)
    static let warning = dynamic(light: 0xDA7815, dark: 0xFFB45C)
    static let critical = dynamic(light: 0xCE4035, dark: 0xFF8B79)
    /// Darker than `warning` in light mode, so small text stays readable.
    static let warningText = dynamic(light: 0x9A4F06, dark: 0xFFB45C)

    static func color(for level: UsageLevel) -> Color {
        switch level {
        case .normal: return accent
        case .warning: return warning
        case .critical: return critical
        }
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return rgb(isDark ? dark : light)
        })
    }

    private static func rgb(_ hex: UInt32) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

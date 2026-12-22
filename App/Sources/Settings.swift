import SpeechEngines
import SwiftUI

/// Presenter colors, the same five as the web app.
enum Theme: String, CaseIterable, Codable, Identifiable {
    case system, graphite, cosmic, ember, aurora, daylight

    var id: String { rawValue }
    var label: String { rawValue == "system" ? "Match system" : rawValue.capitalized }

    /// "Match system" presents in Graphite when the phone is dark and Daylight when it is light.
    func presenting(dark: Bool) -> Palette {
        switch self {
        case .system: (dark ? Theme.graphite : .daylight).presenting(dark: dark)
        case .graphite: Palette(bg: 0x000000, fg: 0xDCDCDC, spoken: 0x5E5E5E, tentative: 0x7A7A7A, accent: 0xEDEDED)
        case .cosmic: Palette(bg: 0x0A0A1A, fg: 0xE3E2F6, spoken: 0x605E88, tentative: 0x7F70BD, accent: 0xA78BFA)
        case .ember: Palette(bg: 0x0E0C0A, fg: 0xEBE4DB, spoken: 0x696157, tentative: 0x98754C, accent: 0xF5A64A)
        case .aurora: Palette(bg: 0x061416, fg: 0xDDEBEA, spoken: 0x4B6B6C, tentative: 0x51939D, accent: 0x5CCFE6)
        case .daylight: Palette(bg: 0xF4F6F9, fg: 0x0F1218, spoken: 0x858A94, tentative: 0x536CAA, accent: 0x2557D6)
        }
    }
}

struct Palette: Equatable {
    let bg, fg, spoken, tentative, accent: UIColor

    init(bg: UInt32, fg: UInt32, spoken: UInt32, tentative: UInt32, accent: UInt32) {
        func color(_ hex: UInt32) -> UIColor {
            UIColor(
                red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
        (self.bg, self.fg, self.spoken, self.tentative, self.accent) =
            (color(bg), color(fg), color(spoken), color(tentative), color(accent))
    }

    var isDark: Bool {
        var white: CGFloat = 0
        bg.getWhite(&white, alpha: nil)
        return white < 0.5
    }
}

enum Typeface: String, CaseIterable, Codable, Identifiable {
    case sans, serif
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

/// How the script looks while presenting. Ranges match the web app's.
struct DisplaySettings: Codable, Equatable {
    static let fontSizeRange = 18.0...120.0
    static let lineHeightRange = 1.1...2.2
    static let readingZoneRange = 0.1...0.7
    static let columnWidthRange = 18.0...60.0

    /// Sized for a phone at arm's length; tablets read larger from further away.
    @MainActor static let defaults =
        UIDevice.current.userInterfaceIdiom == .pad
        ? DisplaySettings(fontSize: 44, readingZone: 0.33)
        : DisplaySettings(fontSize: 30, readingZone: 0.25)

    var fontSize: Double
    var lineHeight = 1.5
    /// Where the next word sits, as a share of the screen height from the top.
    var readingZone: Double
    /// Longest line, in ems, so wide screens don't make lines too long to read.
    var columnWidth = 30.0
    var typeface = Typeface.sans
    var mirrored = false
    var theme = Theme.system

    func font(size: Double? = nil, bold: Bool = false, italic: Bool = false) -> UIFont {
        let size = size ?? fontSize
        var descriptor = UIFont.systemFont(ofSize: size, weight: bold ? .bold : .medium).fontDescriptor
        if typeface == .serif { descriptor = descriptor.withDesign(.serif) ?? descriptor }
        if italic { descriptor = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.traitItalic)) ?? descriptor }
        return UIFont(descriptor: descriptor, size: size)
    }
}

/// Everything the app remembers between launches, in UserDefaults.
@MainActor @Observable final class AppSettings {
    var display: DisplaySettings { didSet { save(display, "display") } }
    var engine: EngineKind { didSet { save(engine, "engine") } }
    var diagnostics: Bool { didSet { save(diagnostics, "diagnostics") } }

    init() {
        display = Self.load("display") ?? .defaults
        engine = Self.load("engine") ?? .appleSpeech
        diagnostics = Self.load("diagnostics") ?? false
    }

    private static func load<T: Decodable>(_ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
    }
}

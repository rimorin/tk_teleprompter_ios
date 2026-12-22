import UIKit

/// What a script keeps of pasted or imported formatting: bold, italic, underline and paragraph
/// indents. Fonts, sizes and colors are left to the editor and to the presenter's theme, so a
/// script pasted from a document reads the same as one typed here.
struct Formatting: Codable, Hashable {
    struct Run: Codable, Hashable {
        var location: Int
        var length: Int
        var style: Style
    }

    struct Style: Codable, Hashable {
        var bold = false
        var italic = false
        var underline = false
        /// Paragraph indents in ems, so they grow with the presenter's font size.
        var indent = 0.0
        var firstLineIndent = 0.0
    }

    /// Indents wider than this would leave too little of a phone-width line to read.
    private static let maxIndent = 3.0

    private(set) var runs: [Run] = []

    /// The formatting of `range` in styled text, with each indent measured against its own font.
    init(_ text: NSAttributedString, in range: NSRange? = nil) {
        text.enumerateAttributes(in: range ?? NSRange(location: 0, length: text.length)) { attributes, range, _ in
            let font = attributes[.font] as? UIFont
            let traits = font?.fontDescriptor.symbolicTraits ?? []
            let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle
            let size = font?.pointSize ?? UIFont.labelFontSize
            let style = Style(
                bold: traits.contains(.traitBold), italic: traits.contains(.traitItalic),
                underline: (attributes[.underlineStyle] as? Int ?? 0) != 0,
                indent: min(Self.maxIndent, (paragraph?.headIndent ?? 0) / size),
                firstLineIndent: min(Self.maxIndent, (paragraph?.firstLineHeadIndent ?? 0) / size))
            guard style != Style() else { return }
            if let last = runs.last, last.style == style, last.location + last.length == range.location {
                runs[runs.count - 1].length += range.length
            } else {
                runs.append(Run(location: range.location, length: range.length, style: style))
            }
        }
    }

    /// Sets each run's font, underline and indents on text that already has its plain look, with
    /// indents in units of `em` points.
    func apply(
        to text: NSMutableAttributedString, paragraph: NSParagraphStyle, em: CGFloat,
        font: (_ bold: Bool, _ italic: Bool) -> UIFont
    ) {
        let all = NSRange(location: 0, length: text.length)
        for run in runs {
            let range = NSIntersectionRange(NSRange(location: run.location, length: run.length), all)
            guard range.length > 0 else { continue }
            let style = run.style
            if style.bold || style.italic { text.addAttribute(.font, value: font(style.bold, style.italic), range: range) }
            if style.underline { text.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range) }
            if style.indent > 0 || style.firstLineIndent > 0 {
                let indented = paragraph.mutableCopy() as! NSMutableParagraphStyle
                indented.headIndent = style.indent * em
                indented.firstLineHeadIndent = style.firstLineIndent * em
                // A list item's marker is followed by a tab to where its wrapped lines start.
                if style.indent > style.firstLineIndent {
                    indented.tabStops = [NSTextTab(textAlignment: .natural, location: indented.headIndent)]
                }
                text.addAttribute(.paragraphStyle, value: indented, range: range)
            }
        }
    }
}

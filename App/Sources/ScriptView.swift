import SwiftUI
import TeleprompterCore
import UIKit

/// The script on stage. A TextKit 1 text view, because it gives what SwiftUI text does not: word
/// positions for the focus marker and taps, drawing-only colors that don't re-lay out 100,000
/// characters on every word, and scrolling the app drives itself.
struct ScriptView: UIViewRepresentable {
    let script: ParsedScript
    let formatting: Formatting?
    let sections: [ScriptSection]
    let snapshot: TrackingSnapshot
    /// Outline the marker: the place has been lost for a moment.
    let lost: Bool
    let jumpRange: ClosedRange<Int>?
    let display: DisplaySettings
    let palette: Palette
    /// Called with the tapped word, or nil when taps should do nothing.
    let onTap: ((Int) -> Void)?

    func makeUIView(context: Context) -> ScriptTextView { ScriptTextView() }

    func updateUIView(_ view: ScriptTextView, context: Context) {
        view.onTap = onTap
        view.show(script: script, formatting: formatting, display: display, palette: palette)
        view.highlight(snapshot: snapshot, lost: lost, sections: sections, jumpRange: jumpRange)
    }
}

final class ScriptTextView: UITextView {
    var onTap: ((Int) -> Void)?

    private let layout = NSLayoutManager()
    private let marker = UIView()
    private let underline = UIView()
    private var script = ParsedScript.empty
    private var formatting: Formatting?
    /// The script as styled before any highlight, to restore its own underlines under a jump target.
    private var styled = NSAttributedString()
    private var display: DisplaySettings?
    private var palette: Palette?
    private var focusRange: NSRange?
    private var bulletFocus = false
    private var lost = false
    private var scroller: CADisplayLink?
    private var scrollTarget: CGFloat = 0
    private var lastFrame: CFTimeInterval = 0
    private var laidOutWidth: CGFloat = 0

    init() {
        let storage = NSTextStorage()
        let container = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        layout.addTextContainer(container)
        layout.allowsNonContiguousLayout = true
        storage.addLayoutManager(layout)
        super.init(frame: .zero, textContainer: container)
        isEditable = false
        isSelectable = false
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        marker.isUserInteractionEnabled = false
        marker.addSubview(underline)
        insertSubview(marker, at: 0)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    // MARK: Text and look

    func show(script: ParsedScript, formatting: Formatting?, display: DisplaySettings, palette: Palette) {
        guard script.source != self.script.source || formatting != self.formatting || display != self.display
            || palette != self.palette
        else { return }
        let restyleOnly = script.source == self.script.source
        self.script = script
        self.formatting = formatting
        self.display = display
        self.palette = palette

        let paragraph = NSMutableParagraphStyle()
        paragraph.lineHeightMultiple = display.lineHeight
        paragraph.paragraphSpacing = display.fontSize * 0.6
        let text = NSMutableAttributedString(
            string: script.source,
            attributes: [.font: display.font(), .foregroundColor: palette.fg, .paragraphStyle: paragraph])
        // Half-width indents: a stage line holds far fewer words than a page's.
        formatting?.apply(to: text, paragraph: paragraph, em: display.fontSize / 2) {
            display.font(bold: $0, italic: $1)
        }
        styled = text
        attributedText = text
        backgroundColor = palette.bg
        indicatorStyle = palette.isDark ? .white : .black
        marker.backgroundColor = palette.accent.withAlphaComponent(0.26)
        underline.backgroundColor = palette.accent
        transform = display.mirrored ? CGAffineTransform(scaleX: -1, y: 1) : .identity
        painted = Paint()
        focusRange = nil
        laidOutWidth = 0
        setNeedsLayout()
        if !restyleOnly { contentOffset.y = -contentInset.top }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let display, bounds.width != laidOutWidth || contentInset.top != insetTop else { return }
        laidOutWidth = bounds.width
        let side = max(20, (bounds.width - display.columnWidth * display.fontSize) / 2)
        textContainerInset = UIEdgeInsets(top: 0, left: side, bottom: 0, right: side)
        // Room above the first line and below the last, so either can sit in the reading zone.
        contentInset = UIEdgeInsets(top: insetTop, left: 0, bottom: bounds.height - insetTop, right: 0)
        placeMarker(animated: false)
        follow(animated: false)
    }

    private var insetTop: CGFloat { bounds.height * (display?.readingZone ?? 0.3) }

    // MARK: Highlight

    /// What the text is colored as now: spoken up to one character offset, heard-but-not-final up to
    /// another, and an underlined jump target. Only text whose color changes is repainted, so a long
    /// script costs no more per word than a short one.
    private struct Paint: Equatable {
        var spokenEnd = 0
        var tentativeEnd = 0
        var jump: NSRange?
    }

    private var painted = Paint()

    func highlight(snapshot: TrackingSnapshot, lost: Bool, sections: [ScriptSection], jumpRange: ClosedRange<Int>?) {
        guard let palette, !script.tokens.isEmpty else { return }
        let spokenEnd = snapshot.confirmed.map { script.tokens[$0].endOffset } ?? 0
        let paint = Paint(
            spokenEnd: spokenEnd,
            tentativeEnd: max(spokenEnd, snapshot.tentative.map { script.tokens[$0].endOffset } ?? 0),
            jump: jumpRange.map { span($0.lowerBound, $0.upperBound) })
        if paint != painted {
            textStorage.beginEditing()
            let from = min(painted.spokenEnd, paint.spokenEnd)
            let to = max(painted.tentativeEnd, paint.tentativeEnd)
            if to > from {
                textStorage.addAttribute(.foregroundColor, value: palette.fg, range: NSRange(from..<to))
                if paint.spokenEnd > from {
                    textStorage.addAttribute(.foregroundColor, value: palette.spoken, range: NSRange(from..<paint.spokenEnd))
                }
                let heard = max(from, paint.spokenEnd)
                if paint.tentativeEnd > heard {
                    textStorage.addAttribute(.foregroundColor, value: palette.tentative, range: NSRange(heard..<paint.tentativeEnd))
                }
            }
            if paint.jump != painted.jump {
                if let old = painted.jump {
                    textStorage.removeAttribute(.underlineStyle, range: old)
                    textStorage.removeAttribute(.underlineColor, range: old)
                    styled.enumerateAttribute(.underlineStyle, in: old) { value, range, _ in
                        if let value { textStorage.addAttribute(.underlineStyle, value: value, range: range) }
                    }
                }
                if let new = paint.jump {
                    textStorage.addAttributes(
                        [.underlineStyle: NSUnderlineStyle([.single, .patternDash]).rawValue, .underlineColor: palette.accent],
                        range: new)
                }
            }
            textStorage.endEditing()
            painted = paint
        }

        let focus = script.focusTokenId(snapshot)!
        let section = sections.first { focus <= $0.lastTokenId }
        let range =
            if let section, section.bullet { span(section.firstTokenId, section.lastTokenId) } else { span(focus, focus) }
        guard range != focusRange || lost != self.lost else { return }
        self.lost = lost
        bulletFocus = section?.bullet ?? false
        let previous = focusRange.map(rect)
        focusRange = range
        let jumped = previous.map { abs($0.midY - rect(range).midY) > 3 * textFont.lineHeight } ?? true
        placeMarker(animated: !jumped)
        follow(animated: true)
    }

    private var textFont: UIFont { display?.font() ?? .systemFont(ofSize: 30) }

    private func span(_ first: Int, _ last: Int) -> NSRange {
        NSRange(location: script.tokens[first].startOffset, length: script.tokens[last].endOffset - script.tokens[first].startOffset)
    }

    /// Where a range of characters is drawn, in the text view's content coordinates.
    private func rect(_ range: NSRange) -> CGRect {
        let glyphs = layout.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        return layout.boundingRect(forGlyphRange: glyphs, in: textContainer)
            .offsetBy(dx: textContainerInset.left, dy: textContainerInset.top)
    }

    private func placeMarker(animated: Bool) {
        guard let focusRange else { return marker.isHidden = true }
        marker.isHidden = false
        let size = textFont.pointSize
        var frame = rect(focusRange)
        if bulletFocus {
            frame = frame.insetBy(dx: -0.4 * size, dy: -0.18 * size)
            frame.size.width = bounds.width - textContainerInset.right + 0.4 * size - frame.minX
        } else {
            // One line high, around the word's glyphs rather than the whole (taller) line.
            frame.origin.y = frame.maxY - textFont.lineHeight * 1.08
            frame.size.height = textFont.lineHeight * 1.08
            frame = frame.insetBy(dx: -0.14 * size, dy: 0)
        }
        let change = {
            self.marker.frame = frame
            self.marker.layer.cornerRadius = (self.bulletFocus ? 0.4 : 0.28) * size
            // Lost: an empty outline where the marker was, so the speaker sees it where they look.
            self.marker.backgroundColor = self.palette?.accent.withAlphaComponent(self.lost ? 0 : self.bulletFocus ? 0.14 : 0.26)
            self.marker.layer.borderWidth = self.lost ? 0.05 * size : 0
            self.marker.layer.borderColor = self.palette?.accent.withAlphaComponent(0.6).cgColor
            self.underline.isHidden = self.bulletFocus || self.lost
            self.underline.frame = CGRect(
                x: 0.14 * size, y: frame.height - 0.06 * size, width: frame.width - 0.28 * size, height: 0.1 * size)
            self.underline.layer.cornerRadius = 0.05 * size
        }
        // A spring keeps its speed when the next word arrives mid-move, so fast speech glides.
        // With Reduce Motion the marker steps from word to word.
        if animated && !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(.spring(duration: 0.2, bounce: 0), changes: change)
        } else {
            change()
        }
    }

    // MARK: Scrolling

    /// Keeps the focus in the reading zone with a smooth exponential ease (time constant 160 ms),
    /// ignoring moves under 0.6 of a line so the text doesn't twitch on every word. A move of most
    /// of a screen or more cross-fades instead, so the speaker never watches pages race past.
    private func follow(animated: Bool) {
        guard let focusRange, bounds.height > 0, !isDragging, !isDecelerating else { return }
        let lineHeight = textFont.lineHeight * (display?.lineHeight ?? 1.5)
        let target = rect(focusRange).minY + lineHeight / 2 - insetTop
        let maxOffset = max(-contentInset.top, contentSize.height + contentInset.bottom - bounds.height)
        let clamped = min(max(target, -contentInset.top), maxOffset)
        guard abs(clamped - contentOffset.y) > 0.6 * lineHeight || !animated else { return }
        scrollTarget = clamped
        let far = abs(clamped - contentOffset.y) > 0.8 * bounds.height
        guard animated, !far else {
            scroller?.invalidate()
            scroller = nil
            guard animated else { return contentOffset.y = clamped }
            return UIView.transition(with: self, duration: 0.25, options: .transitionCrossDissolve) {
                self.contentOffset.y = clamped
            }
        }
        if scroller == nil {
            lastFrame = CACurrentMediaTime()
            scroller = CADisplayLink(target: self, selector: #selector(stepScroll))
            scroller?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
            scroller?.add(to: .main, forMode: .common)
        }
    }

    @objc private func stepScroll(_ link: CADisplayLink) {
        let dt = link.timestamp - lastFrame
        lastFrame = link.timestamp
        let remaining = scrollTarget - contentOffset.y
        if isDragging || abs(remaining) < 0.5 {
            link.invalidate()
            scroller = nil
            if !isDragging { contentOffset.y = scrollTarget }
            return
        }
        contentOffset.y += remaining * (1 - exp(-dt / 0.16))
    }

    // MARK: Taps

    @objc private func tapped(_ gesture: UITapGestureRecognizer) {
        guard let onTap, !script.tokens.isEmpty else { return }
        var point = gesture.location(in: self)
        point.x -= textContainerInset.left
        point.y -= textContainerInset.top
        let index = layout.characterIndex(for: point, in: textContainer, fractionOfDistanceBetweenInsertionPoints: nil)
        // The word at the tap, or the next one when the tap lands between words.
        let token = script.tokens.firstIndex { $0.endOffset > index } ?? script.tokens.count - 1
        onTap(token)
    }
}

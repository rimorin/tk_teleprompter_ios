import SwiftUI
import UIKit

/// The script editor. A UIKit text view, because SwiftUI's plain editor drops the formatting of
/// pasted text and leaves the line being typed flush against the keyboard.
struct ScriptEditor: UIViewRepresentable {
    @Binding var script: Script
    @Binding var editing: Bool

    func makeUIView(context: Context) -> EditorTextView {
        let view = EditorTextView()
        view.allowsEditingTextAttributes = true
        view.textFormattingConfiguration = UITextFormattingViewController.Configuration(groups: [
            .group([
                UITextFormattingViewController.Component(componentKey: .fontAttributes, preferredSize: .regular),
                UITextFormattingViewController.Component(componentKey: .textIndentation, preferredSize: .regular),
            ])
        ])
        view.backgroundColor = .clear
        view.keyboardDismissMode = .interactive
        view.textContainerInset = UIEdgeInsets(top: 8, left: 12, bottom: 48, right: 12)
        let text = NSMutableAttributedString(string: script.text, attributes: Self.plain)
        script.formatting?.apply(to: text, paragraph: .default, em: Self.em, font: Self.font)
        view.attributedText = text
        view.typingAttributes = Self.plain
        view.textStorage.delegate = context.coordinator
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: EditorTextView, context: Context) {
        context.coordinator.parent = self
        if !editing, view.isFirstResponder { view.resignFirstResponder() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    static var plain: [NSAttributedString.Key: Any] {
        [.font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label]
    }

    static var em: CGFloat { UIFont.preferredFont(forTextStyle: .body).pointSize }

    static func font(bold: Bool, italic: Bool) -> UIFont {
        let body = UIFont.preferredFont(forTextStyle: .body)
        let traits = UIFontDescriptor.SymbolicTraits()
            .union(bold ? .traitBold : []).union(italic ? .traitItalic : [])
        return body.fontDescriptor.withSymbolicTraits(traits).map { UIFont(descriptor: $0, size: 0) } ?? body
    }

    final class Coordinator: NSObject, UITextViewDelegate, @preconcurrency NSTextStorageDelegate {
        var parent: ScriptEditor

        /// Pasted list items still to be given a marker, as (paragraph start, marker). A list's
        /// markers aren't part of its text, and the matcher reads "•" lines as outline points.
        private var markers: [(location: Int, marker: String)] = []

        init(parent: ScriptEditor) { self.parent = parent }

        /// Pasted text arrives with the fonts, sizes and colors of wherever it came from: keep only
        /// what a script keeps, in the editor's own look.
        func textStorage(
            _ storage: NSTextStorage, didProcessEditing actions: NSTextStorage.EditActions, range: NSRange,
            changeInLength: Int
        ) {
            let string = storage.string as NSString
            let paragraphs = string.paragraphRange(for: range)
            var numbers: [ObjectIdentifier: Int] = [:]
            string.enumerateSubstrings(in: paragraphs, options: [.byParagraphs, .substringNotRequired]) { _, paragraph, enclosing, _ in
                guard paragraph.length > 0,
                    let style = storage.attribute(.paragraphStyle, at: paragraph.location, effectiveRange: nil) as? NSParagraphStyle
                else { return }
                let marked = string.substring(with: paragraph).contains(/^[ \t]*(?:[-*•–]|\d{1,2}[.)])[ \t]/)
                let fixed = style.mutableCopy() as! NSMutableParagraphStyle
                if let list = style.textLists.last {
                    let number = numbers[ObjectIdentifier(list), default: list.startingItemNumber - 1] + 1
                    numbers[ObjectIdentifier(list)] = number
                    if !marked { self.markers.append((paragraph.location, list.isOrdered ? "\(number).\t" : "•\t")) }
                    // Without its list, an item needs its own hanging indent to wrap under its text.
                    let em = (storage.attribute(.font, at: paragraph.location, effectiveRange: nil) as? UIFont)?.pointSize ?? ScriptEditor.em
                    fixed.firstLineHeadIndent += CGFloat(style.textLists.count - 1) * 1.5 * em
                    fixed.headIndent = max(style.headIndent, fixed.firstLineHeadIndent + 1.5 * em)
                    fixed.textLists = []
                } else if style.firstLineHeadIndent < style.headIndent, !marked {
                    // An indented block (CSS margin-left) is read as a hanging indent.
                    fixed.firstLineHeadIndent = style.headIndent
                } else {
                    return
                }
                storage.addAttribute(.paragraphStyle, value: fixed, range: enclosing)
            }
            let kept = Formatting(storage, in: paragraphs)
            storage.setAttributes(ScriptEditor.plain, range: paragraphs)
            kept.apply(to: storage, paragraph: .default, em: ScriptEditor.em, font: ScriptEditor.font)
        }

        func textViewDidChange(_ view: UITextView) {
            if !markers.isEmpty {
                let caret = view.selectedRange.location
                let shift = markers.filter { $0.location <= caret }.reduce(0) { $0 + ($1.marker as NSString).length }
                for (location, marker) in markers.reversed() {
                    let attributes = view.textStorage.attributes(at: location, effectiveRange: nil)
                    view.textStorage.insert(NSAttributedString(string: marker, attributes: attributes), at: location)
                }
                markers = []
                view.selectedRange = NSRange(location: caret + shift, length: 0)
            }
            // The matcher reads Windows line breaks as one, so the formatting's offsets must too.
            if view.text.contains("\r") {
                let selection = view.selectedRange
                for (from, to) in [("\r\n", "\n"), ("\r", "\n")] {
                    view.textStorage.mutableString.replaceOccurrences(
                        of: from, with: to, range: NSRange(location: 0, length: view.textStorage.length))
                }
                view.selectedRange = NSRange(location: min(selection.location, view.textStorage.length), length: 0)
            }
            let formatting = Formatting(view.textStorage)
            parent.script.text = view.text
            parent.script.formatting = formatting.runs.isEmpty ? nil : formatting
        }

        func textViewDidBeginEditing(_ view: UITextView) { parent.editing = true }
        func textViewDidEndEditing(_ view: UITextView) { parent.editing = false }

        func textViewDidChangeSelection(_ view: UITextView) { (view as? EditorTextView)?.revealCaret() }
    }
}

final class EditorTextView: UITextView {
    private var revealedHeight: CGFloat = 0

    /// Keeps a line and a half clear below the caret, so the line being typed never sits under
    /// the keyboard's edge or its suggestions.
    func revealCaret() {
        guard isFirstResponder, let end = selectedTextRange?.end else { return }
        let line = UIFont.preferredFont(forTextStyle: .body).lineHeight
        var caret = caretRect(for: end)
        caret.size.height += 1.5 * line
        scrollRectToVisible(caret, animated: false)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The keyboard rising shrinks the editor: bring the caret back into view above it.
        guard bounds.height != revealedHeight else { return }
        revealedHeight = bounds.height
        revealCaret()
    }
}

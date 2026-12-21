/// What the presenter steps through: paragraphs, with each outline bullet its own section.
/// Ported from the web app's `presenter/cursor.ts`.
public struct ScriptSection: Sendable, Equatable {
    public let firstTokenId: Int
    public let lastTokenId: Int
    public let bullet: Bool
}

extension ParsedScript {
    /// The next token to read (the one the reading zone shows), or nil for an empty script.
    public func focusTokenId(_ snapshot: TrackingSnapshot) -> Int? {
        guard !tokens.isEmpty else { return nil }
        let last = snapshot.tentative ?? snapshot.confirmed ?? -1
        return min(last + 1, tokens.count - 1)
    }

    /// Paragraphs in order, split at outline bullets (which start at their marker).
    public func sections(bullets: [OutlineBullet]) -> [ScriptSection] {
        var out: [ScriptSection] = []
        var b = 0
        for p in paragraphs {
            var from = p.firstTokenId
            while b < bullets.count, bullets[b].startTokenId <= p.lastTokenId {
                let bullet = bullets[b]
                b += 1
                if bullet.startTokenId > from {
                    out.append(ScriptSection(firstTokenId: from, lastTokenId: bullet.startTokenId - 1, bullet: false))
                }
                out.append(ScriptSection(firstTokenId: bullet.startTokenId, lastTokenId: bullet.lastTokenId, bullet: true))
                from = bullet.lastTokenId + 1
            }
            if from <= p.lastTokenId {
                out.append(ScriptSection(firstTokenId: from, lastTokenId: p.lastTokenId, bullet: false))
            }
        }
        return out
    }

    /// Index of the section holding the focus, or nil for an empty script.
    public func currentSection(_ sections: [ScriptSection], _ snapshot: TrackingSnapshot) -> Int? {
        guard let focus = focusTokenId(snapshot), !sections.isEmpty else { return nil }
        return sections.firstIndex { focus <= $0.lastTokenId } ?? sections.count - 1
    }

    /// Token to reposition to when moving by sections, or nil if there is nowhere to go. Going
    /// back from the middle of a section returns to its start first.
    public func sectionStepTarget(_ sections: [ScriptSection], _ snapshot: TrackingSnapshot, delta: Int) -> Int? {
        guard let i = currentSection(sections, snapshot), let focus = focusTokenId(snapshot) else { return nil }
        if delta < 0, focus > sections[i].firstTokenId { return sections[i].firstTokenId }
        let next = i + delta
        return sections.indices.contains(next) ? sections[next].firstTokenId : nil
    }

    /// First token of the few words quoted for a jump suggestion (never before its paragraph).
    public func jumpSnippetStart(_ tokenId: Int) -> Int {
        max(paragraphs[tokens[tokenId].paragraphId].firstTokenId, tokenId - 4)
    }
}

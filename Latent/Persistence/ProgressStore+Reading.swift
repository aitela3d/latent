import Foundation
import SwiftData

/// Article and diagram progress (SPEC §5.6, §5.7).
extension ProgressStore {
    /// Read = 90 % scrolled after at least 30 s on the page.
    static let readFraction = 0.9
    static let minReadSeconds: TimeInterval = 30

    func articleProgress(_ articleId: String) -> ArticleProgress? {
        let descriptor = FetchDescriptor<ArticleProgress>(predicate: #Predicate { $0.articleId == articleId })
        return (try? context.fetch(descriptor))?.first
    }

    func allArticleProgress() -> [String: ArticleProgress] {
        let items = (try? context.fetch(FetchDescriptor<ArticleProgress>())) ?? []
        return Dictionary(items.map { ($0.articleId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Called when the reader opens; feeds «Продолжить чтение».
    func openArticle(_ articleId: String, now: Date = .now) {
        if let existing = articleProgress(articleId) {
            existing.lastOpened = now
        } else {
            context.insert(ArticleProgress(articleId: articleId, now: now))
        }
        save()
    }

    /// Keeps the furthest point reached; marks the article read once the rule is met.
    /// Returns true when this call completed it.
    @discardableResult
    func updateArticle(_ articleId: String, fraction: Double, secondsOpen: TimeInterval, now: Date = .now) -> Bool {
        let progress = articleProgress(articleId) ?? {
            let item = ArticleProgress(articleId: articleId, now: now)
            context.insert(item)
            return item
        }()
        let clamped = min(max(fraction, 0), 1)
        var changed = false
        if clamped > progress.readPercent + 0.05 || (clamped >= 1 && progress.readPercent < 1) {
            progress.readPercent = clamped
            changed = true
        }
        var completedNow = false
        if progress.completedAt == nil, clamped >= Self.readFraction, secondsOpen >= Self.minReadSeconds {
            progress.completedAt = now
            progress.readPercent = max(progress.readPercent, clamped)
            completedNow = true
            changed = true
            award(XPRules.article, now: now)
        }
        if changed { save() }
        if completedNow { afterActivity(now: now) }
        return completedNow
    }

    func diagramDone(_ diagramId: String) -> Bool {
        let descriptor = FetchDescriptor<DiagramProgress>(predicate: #Predicate { $0.diagramId == diagramId })
        return ((try? context.fetchCount(descriptor)) ?? 0) > 0
    }

    func completeDiagram(_ diagramId: String, now: Date = .now) {
        guard !diagramDone(diagramId) else { return }
        context.insert(DiagramProgress(diagramId: diagramId, completedAt: now))
        award(XPRules.diagram, now: now)
        save()
        afterActivity(now: now)
    }
}

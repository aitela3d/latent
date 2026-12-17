import Foundation
import SwiftData

/// The AI thread of each term (SPEC §5.13).
extension ProgressStore {
    func aiMessages(termId: String) -> [AIMessage] {
        let descriptor = FetchDescriptor<AIMessage>(
            predicate: #Predicate { $0.termId == termId }, sortBy: [SortDescriptor(\.createdAt)])
        return (try? context.fetch(descriptor)) ?? []
    }

    func addAIMessage(termId: String, role: String, text: String, cost: Double = 0, now: Date = .now) {
        context.insert(AIMessage(termId: termId, role: role, text: text, createdAt: now, costUSD: cost))
        save()
    }

    func clearAIThread(termId: String) {
        for message in aiMessages(termId: termId) { context.delete(message) }
        save()
    }

    /// Appends text to the term's note, separated by a blank line.
    func appendToNote(_ termId: String, _ text: String) {
        let current = card(termId)?.note ?? ""
        setNote(termId, current.isEmpty ? text : current + "\n\n" + text)
    }
}

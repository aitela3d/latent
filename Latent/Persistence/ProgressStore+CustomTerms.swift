import Foundation
import SwiftData

/// CRUD for the owner's own terms (SPEC §5.10). Ids never change once created.
extension ProgressStore {
    func customTermRecords() -> [CustomTerm] {
        (try? context.fetch(FetchDescriptor<CustomTerm>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    func customTermRecord(_ termId: String) -> CustomTerm? {
        let descriptor = FetchDescriptor<CustomTerm>(predicate: #Predicate { $0.termId == termId })
        return (try? context.fetch(descriptor))?.first
    }

    func customTerms() -> [Term] { customTermRecords().map(Term.init(custom:)) }

    /// Creates (termId nil) or updates a term; returns its id.
    @discardableResult
    func saveCustomTerm(_ draft: CustomTermDraft, termId: String?, now: Date = .now) -> String {
        let record: CustomTerm
        if let termId, let existing = customTermRecord(termId) {
            record = existing
            record.names = draft.nameList
            record.categoryId = draft.categoryId
        } else {
            let existing = Set(customTermRecords().map(\.termId))
            let id = CustomTerms.makeId(for: draft.nameList, existing: existing)
            record = CustomTerm(termId: id, categoryId: draft.categoryId, names: draft.nameList, now: now)
            context.insert(record)
        }
        record.level = min(max(draft.level, 1), 3)
        record.expansion = draft.expansion.nonBlank
        record.translation = draft.translation.nonBlank
        record.gistRU = draft.gistRU.trimmed
        record.deeperRU = draft.deeperRU.trimmed
        record.coreRU = draft.coreRU.nonBlank
        record.exampleRU = draft.exampleRU.trimmed
        record.gistEN = draft.gistEN.nonBlank
        record.deeperEN = draft.deeperEN.nonBlank
        record.coreEN = draft.coreEN.nonBlank
        record.exampleEN = draft.exampleEN.nonBlank
        record.updatedAt = now
        save()
        afterActivity(now: now)
        return record.termId
    }

    /// Removes the term and its study card; past answers stay in the statistics.
    func deleteCustomTerm(_ termId: String) {
        if let record = customTermRecord(termId) { context.delete(record) }
        if let card = card(termId) { context.delete(card) }
        save()
    }
}

extension CustomTermDraft {
    init(record: CustomTerm) {
        self.init(
            names: record.names.joined(separator: ", "), expansion: record.expansion ?? "",
            translation: record.translation ?? "", categoryId: record.categoryId, level: record.level,
            gistRU: record.gistRU, deeperRU: record.deeperRU, coreRU: record.coreRU ?? "", exampleRU: record.exampleRU,
            gistEN: record.gistEN ?? "", deeperEN: record.deeperEN ?? "", coreEN: record.coreEN ?? "",
            exampleEN: record.exampleEN ?? "")
    }
}

import Foundation

/// `categories.json`: `{"categories": [Category]}`.
struct CategoriesFile: Decodable, Sendable {
    let categories: [Category]
}

struct Category: Codable, Sendable, Hashable, Identifiable {
    let id: String
    let order: Int
    let sfSymbol: String
    let name: Bilingual
    let description: Bilingual
    let subcategories: [Subcategory]
}

struct Subcategory: Codable, Sendable, Hashable, Identifiable {
    let id: String
    let order: Int
    let name: Bilingual
    let description: Bilingual?
}

/// `meta.json`.
struct ContentMeta: Codable, Sendable, Hashable {
    /// "major.minor", compared numerically by `ContentVersion`.
    let contentVersion: String
    /// "YYYY-MM".
    let asOf: String
    let changelog: [ChangelogEntry]

    static let empty = ContentMeta(contentVersion: "0", asOf: "", changelog: [])
}

struct ChangelogEntry: Codable, Sendable, Hashable {
    let version: String
    /// "YYYY-MM-DD".
    let date: String
    let added: [String]
    let updated: [String]
    let notes: Bilingual?
}

enum ContentVersion {
    /// Numeric comparison of dotted versions: "1.10" > "1.9".
    static func isNewer(_ lhs: String, than rhs: String) -> Bool {
        let a = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let b = rhs.split(separator: ".").map { Int($0) ?? 0 }
        for index in 0..<max(a.count, b.count) {
            let x = index < a.count ? a[index] : 0
            let y = index < b.count ? b[index] : 0
            if x != y { return x > y }
        }
        return false
    }
}

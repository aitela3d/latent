import Foundation

/// `tracks.json`: `{"tracks": [LearningTrack]}`.
struct TracksFile: Decodable, Sendable {
    let tracks: [LearningTrack]
}

/// An ordered selection of terms for one goal, taken from any category («Подборка»).
/// While it is switched on, its terms lead the queue of new terms (SPEC §5.3).
struct LearningTrack: Codable, Sendable, Hashable, Identifiable {
    struct Section: Codable, Sendable, Hashable {
        let name: Bilingual
        let termIds: [String]
    }

    let id: String
    /// The category page that offers the track.
    let categoryId: String
    let sfSymbol: String
    let name: Bilingual
    let description: Bilingual
    let sections: [Section]

    var termIds: [String] { sections.flatMap(\.termIds) }
}

import Foundation

/// An animated diagram (CONTENT.md §8): `diagrams/<category>/<id>.json`, both languages inside.
/// One schema for all types; each type uses its own part:
/// flow → nodes + edges · stack → layers · compare → items (+ unit) · sequence → frames · matrix → rows, columns, cells.
struct Diagram: Decodable, Sendable, Hashable, Identifiable {
    enum Kind: String, Decodable, Sendable { case flow, stack, compare, sequence, matrix }

    let id: String
    let category: String
    let type: Kind
    let title: Bilingual
    let caption: Bilingual
    let nodes: [DiagramNode]?
    let edges: [DiagramEdge]?
    let layers: [DiagramLayer]?
    let unit: Bilingual?
    let items: [DiagramItem]?
    let frames: [DiagramFrame]?
    let rows: [DiagramAxis]?
    let columns: [DiagramAxis]?
    let cells: [DiagramCell]?
    /// Guided walk-through; for `sequence` the frames themselves are the steps.
    let steps: [DiagramStep]?
}

/// Colour role of a node, layer or item. Unknown values fall back to `process`.
enum DiagramRole: String, Sendable, Hashable, Decodable {
    case input, model, process, output, note

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = DiagramRole(rawValue: raw) ?? .process
    }
}

/// flow: a box placed on an integer grid (x → right, y → down).
struct DiagramNode: Decodable, Sendable, Hashable, Identifiable {
    let id: String
    let label: Bilingual
    let sublabel: Bilingual?
    let role: DiagramRole?
    let x: Int
    let y: Int
    let termId: String?
}

struct DiagramEdge: Decodable, Sendable, Hashable {
    let from: String
    let to: String
    let label: Bilingual?
    /// Pulses flowing along the edge.
    let animated: Bool?
}

/// stack: layers from top to bottom; `children` nest inside a layer.
struct DiagramLayer: Decodable, Sendable, Hashable, Identifiable {
    let id: String
    let label: Bilingual
    let sublabel: Bilingual?
    let role: DiagramRole?
    let termId: String?
    let children: [DiagramLayer]?
}

/// compare: a bar or block with a numeric value in the diagram's `unit`.
struct DiagramItem: Decodable, Sendable, Hashable, Identifiable {
    let id: String
    let label: Bilingual
    let value: Double
    /// Optional text instead of the plain number, e.g. "≈ 8,5".
    let valueLabel: Bilingual?
    let role: DiagramRole?
    let termId: String?
}

/// sequence: one frame, stepped with ← →.
struct DiagramFrame: Decodable, Sendable, Hashable, Identifiable {
    let id: String
    let label: Bilingual
    let text: Bilingual
    /// Small labelled blocks shown in the frame (tokens, stages…).
    let items: [DiagramFrameItem]?
    /// 0…1, e.g. the amount of noise or how far a process has gone.
    let progress: Double?
}

struct DiagramFrameItem: Decodable, Sendable, Hashable, Identifiable {
    let id: String
    let label: Bilingual
    let termId: String?
    let highlight: Bool?

    private enum CodingKeys: String, CodingKey { case id, label, termId, highlight }

    /// `id` is optional in the files (CONTENT.md §8); the Russian label stands in for it.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        label = try container.decode(Bilingual.self, forKey: .label)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? label.ru
        termId = try container.decodeIfPresent(String.self, forKey: .termId)
        highlight = try container.decodeIfPresent(Bool.self, forKey: .highlight)
    }
}

/// matrix: a row or a column header.
struct DiagramAxis: Decodable, Sendable, Hashable, Identifiable {
    let id: String
    let label: Bilingual
    let termId: String?
}

struct DiagramCell: Decodable, Sendable, Hashable {
    enum Mark: String, Decodable, Sendable { case yes, no, partial }

    let row: String
    let column: String
    let label: Bilingual?
    let termId: String?
    let mark: Mark?
}

struct DiagramStep: Decodable, Sendable, Hashable {
    /// Ids of nodes, layers, items, rows or columns to highlight.
    let highlight: [String]
    let text: Bilingual
}

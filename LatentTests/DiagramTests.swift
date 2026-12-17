import Foundation
import Testing

@testable import Latent

@Suite struct DiagramTests {
    private func decode(_ json: String) throws -> Diagram {
        try JSONDecoder().decode(Diagram.self, from: Data(json.utf8))
    }

    private let flowJSON = """
        {"id": "f", "category": "dev", "type": "flow",
         "title": {"ru": "Т", "en": "T"}, "caption": {"ru": "Подпись", "en": "Caption"},
         "nodes": [
           {"id": "a", "label": {"ru": "А"}, "x": 0, "y": 0},
           {"id": "b", "label": {"ru": "Б"}, "x": 1, "y": 0}],
         "edges": [{"from": "a", "to": "b"}, {"from": "b", "to": "a"}],
         "steps": [{"highlight": ["a"], "text": {"ru": "Шаг", "en": "Step"}}]}
        """

    @Test func flowStartsAtOverviewThenWalksSteps() throws {
        let diagram = try decode(flowJSON)
        #expect(DiagramSteps.first(diagram) == -1)
        #expect(DiagramSteps.count(diagram) == 1)
        #expect(DiagramSteps.text(diagram, index: -1, lang: .en) == "Caption")
        #expect(DiagramSteps.text(diagram, index: 0, lang: .ru) == "Шаг")
        #expect(DiagramSteps.highlight(diagram, index: -1).isEmpty)
        #expect(DiagramSteps.highlight(diagram, index: 0) == ["a"])
        #expect(DiagramSteps.highlight(diagram, index: 7).isEmpty)
    }

    @Test func sequenceStepsAreFramesAndItemIdsAreOptional() throws {
        let diagram = try decode(
            """
            {"id": "s", "category": "ai-basics", "type": "sequence",
             "title": {"ru": "Т"}, "caption": {"ru": "П"},
             "frames": [
               {"id": "one", "label": {"ru": "1"}, "text": {"ru": "Первый"},
                "items": [{"label": {"ru": "Токен"}, "highlight": true}]},
               {"id": "two", "label": {"ru": "2"}, "text": {"ru": "Второй"}}]}
            """)
        #expect(DiagramSteps.first(diagram) == 0)
        #expect(DiagramSteps.count(diagram) == 2)
        #expect(DiagramSteps.text(diagram, index: 1, lang: .ru) == "Второй")
        #expect(diagram.frames?.first?.items?.first?.id == "Токен")
    }

    @Test func edgesStopAtNodeBordersAndTwoWayPairsSeparate() throws {
        let diagram = try decode(flowJSON)
        let nodes = try #require(diagram.nodes)
        let edges = try #require(diagram.edges)
        let grid = FlowGrid(width: 600, columns: 2)
        let forward = FlowSegment(edge: edges[0], from: nodes[0], to: nodes[1], grid: grid, twoWay: true)
        let back = FlowSegment(edge: edges[1], from: nodes[1], to: nodes[0], grid: grid, twoWay: true)
        let halfBox = grid.nodeWidth / 2
        // Starts just outside box A (centre 150) and ends just outside box B (centre 450).
        #expect(forward.start.x > 150 + halfBox)
        #expect(forward.end.x < 450 - halfBox)
        #expect(forward.end.x > forward.start.x)
        // The return edge runs on its own line.
        #expect(abs(forward.start.y - back.start.y) > 10)
    }

    @Test func longLabelOnShortEdgeMovesAboveTheBoxes() throws {
        let diagram = try decode(flowJSON)
        let nodes = try #require(diagram.nodes)
        let edges = try #require(diagram.edges)
        let grid = FlowGrid(width: 600, columns: 2)
        let segment = FlowSegment(edge: edges[0], from: nodes[0], to: nodes[1], grid: grid, twoWay: false)
        let mid = segment.point(at: 0.5)
        // A short label fits on the line and stays at its midpoint.
        #expect(segment.labelPoint(forWidth: FlowSegment.labelWidth("LATENT")) == mid)
        // A label wider than the gap goes above the boxes instead of under them.
        let lifted = segment.labelPoint(forWidth: segment.length + 40)
        #expect(lifted.x == mid.x)
        #expect(lifted.y < mid.y - FlowMetrics.nodeHeight / 2)
    }

    @Test func bundledDiagramsAllHaveSteps() throws {
        let url = try #require(ContentLoader.bundledContentURL())
        let content = ContentLoader.load(from: url)
        #expect(!content.diagrams.isEmpty)
        for diagram in content.diagrams.values {
            #expect(DiagramSteps.count(diagram) > 0, "\(diagram.id) has no steps")
        }
    }
}

// SPDX-License-Identifier: Apache-2.0
import Foundation
import JSON
import Testing
@testable import DiagramProfiles

/// The optional members that contracts got after their first release: a request without them stays
/// valid, one with them is read, and a wrong one is refused at its place.
@Suite("Options of existing contracts")
struct OptionTests {
    struct Case: Sendable, CustomStringConvertible {
        var type: String
        var data: String
        var context = "{}"
        var parameters = "{}"
        /// The start of the place and the keyword of the violation. `nil`: a valid request.
        var refused: String?
        var description: String { "\(type) \(data) \(context) \(parameters)" }
    }

    private func violations(_ item: Case) throws -> [ContractViolation] {
        let type = try #require(DiagramType(item.type))
        let contract = try #require(CatalogueTests.shared.get().contracts[type])
        return try contract.validator().violations(data: JSON.parse(Data(item.data.utf8)), context: JSON.parse(Data(item.context.utf8)),
                                                   parameters: JSON.parse(Data(item.parameters.utf8)))
    }

    static let points = "role-structured/argument/equal-points", steps = "role-structured/argument/argument-steps"
    static let house = "role-structured/argument/strategy-house", groups = "role-structured/outline/grouped-points"
    static let flow = "graphs/workflow/control-flow", table = "indexed-grids/indexed-table/typed-data-table"
    static let heatmap = "indexed-grids/heatmap-records/categorical-heatmap", crossing = #"[{"row": "A", "column": "N", "value": 5}]"#
    static let twoSteps = #"[{"step": "One"}, {"step": "Two"}]"#, way = #"[{"source": "a", "target": "b"}]"#

    @Test(arguments: [
        Case(type: points, data: #"[{"point": "A"}, {"point": "B"}]"#),
        Case(type: steps, data: twoSteps),
        Case(type: house, data: #"[{"part": "goal", "title": "G"}, {"part": "pillar", "title": "P"}, {"part": "pillar", "title": "Q"}]"#),
        Case(type: groups, data: #"[{"group": "A", "point": "p"}, {"group": "B", "point": "q"}]"#),
        Case(type: flow, data: way),
        Case(type: flow, data: way, context: #"{"nodes": [{"node": "a"}, {"node": "b", "kind": "end"}]}"#),
        Case(type: table, data: #"[{"cells": [3]}]"#, context: #"{"columns": [{"name": "Rating", "type": "number"}]}"#),
        Case(type: heatmap, data: crossing, context: #"{"unit": "visitors"}"#, parameters: #"{"showLegend": true}"#),
    ])
    func requestsWithoutThemStayValid(item: Case) throws {
        #expect(try violations(item).isEmpty)
    }

    @Test(arguments: [
        Case(type: points, data: #"[{"point": "A", "figure": "42 %", "icon": "users"}, {"point": "B"}]"#, context: #"{"ranked": true}"#),
        Case(type: steps, data: #"[{"step": "One", "details": ["a"]}, {"step": "Two"}, {"step": "Three"}]"#,
             context: #"{"currentStep": "One", "targetStep": "Three", "turnStep": "Two"}"#, parameters: #"{"arrangement": "valley"}"#),
        Case(type: house, data: #"[{"part": "goal", "title": "G"}, {"part": "pillar", "title": "P", "details": ["a"]}, {"part": "pillar", "title": "Q"}]"#,
             parameters: #"{"arrangement": "layers"}"#),
        Case(type: groups, data: #"[{"group": "A", "point": "p", "stressed": true}, {"group": "B", "point": "q"}]"#, context: #"{"numbered": true}"#),
        Case(type: flow, data: way, context: #"{"nodes": [{"node": "a", "group": "In"}, {"node": "b"}], "groups": [{"group": "Out"}, {"group": "In", "parent": "Out", "label": "Inner"}]}"#),
        Case(type: heatmap, data: crossing, context: #"{"unit": "visitors"}"#, parameters: #"{"showCellLabels": true}"#),
    ])
    func requestsWithThemAreValid(item: Case) throws {
        #expect(try violations(item).isEmpty)
    }

    @Test(arguments: [
        Case(type: points, data: #"[{"point": "A", "figure": 42}, {"point": "B"}]"#, refused: "data/0/figure: type"),
        Case(type: points, data: #"[{"point": "A", "icon": "Not a name"}, {"point": "B"}]"#, refused: "data/0/icon: pattern"),
        Case(type: points, data: #"[{"point": "A"}, {"point": "B"}]"#, context: #"{"ranked": "yes"}"#, refused: "context/ranked: type"),
        Case(type: steps, data: #"[{"step": "One", "details": []}, {"step": "Two"}]"#, refused: "data/0/details: minItems"),
        Case(type: steps, data: twoSteps, parameters: #"{"arrangement": "spiral"}"#, refused: "parameters/arrangement: enum"),
        Case(type: house, data: #"[{"part": "goal", "title": "G"}, {"part": "pillar", "title": "P"}, {"part": "base", "title": "B"}]"#,
             parameters: #"{"arrangement": "tower"}"#, refused: "parameters/arrangement: enum"),
        Case(type: groups, data: #"[{"group": "A", "point": "p", "stressed": 1}, {"group": "B", "point": "q"}]"#, refused: "data/0/stressed: type"),
        Case(type: flow, data: way, context: #"{"groups": [{"label": "No name"}]}"#, refused: "context/groups/0: required"),
        Case(type: flow, data: way, context: #"{"groups": [{"group": "A", "colour": "red"}]}"#, refused: "context/groups/0"),
        Case(type: table, data: #"[{"cells": [3]}]"#, context: #"{"columns": [{"name": "Rating", "type": "number", "display": "star"}]}"#,
             refused: "context/columns/0/display: enum"),
        Case(type: heatmap, data: crossing, context: #"{"unit": "visitors"}"#, parameters: #"{"showCellLabels": "yes"}"#, refused: "parameters/showCellLabels: type"),
    ])
    func wrongOnesAreRefusedAtTheirPlace(item: Case) throws {
        let found = try violations(item).map(\.description), expected = try #require(item.refused)
        #expect(found.contains { $0.hasPrefix(expected) }, "\(found)")
    }
}

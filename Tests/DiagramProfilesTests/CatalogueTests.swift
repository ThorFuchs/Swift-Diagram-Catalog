// SPDX-License-Identifier: Apache-2.0
import Foundation
import JSON
import Testing
@testable import DiagramProfiles

@Suite("Bundled catalogue")
struct CatalogueTests {
    static let shared = Result { try DiagramCatalogue.bundled() }
    let catalogue: DiagramCatalogue

    init() throws { catalogue = try Self.shared.get() }

    /// The files below a folder of the catalogue, as type keys.
    private func files(_ folder: String) throws -> Set<String> {
        let root = try #require(Bundle.module.url(forResource: "Catalog", withExtension: nil)).appending(path: folder)
        let paths = try #require(FileManager.default.enumerator(atPath: root.path)).compactMap { $0 as? String }
        return Set(paths.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) })
    }

    @Test func typesAreUnique() {
        let types = catalogue.types
        #expect(types.count >= 342)
        #expect(Set(types).count == types.count)
        #expect(types.allSatisfy { catalogue.profile($0)?.purpose.isEmpty == false })
    }

    /// A file for a type that doesn't exist would never be loaded.
    @Test func everyFileBelongsToAType() throws {
        #expect(try files("contracts") == Set(catalogue.contracts.keys.map(\.description)))
        #expect(try files("cards") == Set(catalogue.cards.keys.map(\.description)))
        #expect(catalogue.contracts.allSatisfy { $0 == $1.type })
        #expect(catalogue.cards.allSatisfy { $0 == $1.type })
        #expect(Set(catalogue.types).subtracting(catalogue.contracts.keys).isEmpty, "types without a contract")
        #expect(Set(catalogue.preparations.keys) == Set(catalogue.contracts.keys))
    }

    /// One case per contract, so that they run in parallel.
    @Test(arguments: (try? shared.get().contracts.keys.map(\.description).sorted()) ?? [])
    func exampleMeetsItsContract(type: String) throws {
        let contract = try #require(DiagramType(type).flatMap { catalogue.contracts[$0] })
        let example = contract.example
        let found = try contract.validator().violations(data: example.data, context: example.context, parameters: example.parameters)
        #expect(found.isEmpty, "\(found)")
    }

    /// An example says something about the world: no words that only name a test value.
    @Test func examplesAreMeaningful() {
        func texts(_ value: JSON) -> [String] {
            if let text = value.stringValue { return [text] }
            return (value.arrayValue ?? value.objectValue.map { $0.map(\.value) } ?? []).flatMap(texts)
        }
        for contract in catalogue.contracts.values {
            let example = contract.example
            for text in [example.data, example.context, example.parameters].compactMap(\.self).flatMap(texts) {
                let filler = ["synthetic", "fixture", "declared-common", "placeholder", "lorem"].filter { text.lowercased().contains($0) }
                #expect(filler.isEmpty, "\(contract.type): \(text)")
            }
        }
    }

    @Test func rolesAndOptionsExist() {
        for contract in catalogue.contracts.values {
            // A schema can offer its parameters in several variants.
            let variants = [contract.parameterSchema] + (contract.parameterSchema["anyOf"]?.arrayValue ?? [])
            for name in contract.options + contract.presentation.values {
                #expect(variants.contains { $0["properties"]?[name] != nil }, "\(contract.type): \(name)")
            }
            #expect(Set(contract.roles.map(\.name)).count == contract.roles.count)
        }
    }

    /// An order that isn't called after its field, such as `sectorOrder` for `category`, can only be found through the role.
    @Test func everyOrderNamesItsField() {
        for contract in catalogue.contracts.values {
            let properties = contract.contextSchema?["properties"]?.objectValue.map { $0.map(\.key.string) } ?? []
            let known = Set(contract.roles.compactMap(\.order) + contract.roles.map { $0.name + "Order" })
            // The things of a network stand in two fields, source and target.
            let open = properties.filter { $0 == "order" || $0.hasSuffix("Order") }.filter { $0 != "nodeOrder" && !known.contains($0) }
            #expect(open.isEmpty, "\(contract.type): \(open)")
        }
    }

    @Test func violationsNameTheSpot() throws {
        let type = try #require(DiagramType("keyed-measures/bar/grouped-column"))
        let validator = try #require(catalogue.contracts[type]).validator()
        let context: JSON = ["unit": "EUR", "categoryOrder": ["North"], "segmentOrder": ["Direct"]]
        let good: JSON = [["category": "North", "segment": "Direct", "value": 55]]
        #expect(try validator.violations(data: good, context: context).isEmpty)
        let bad: JSON = [["category": "North", "segment": "Direct", "value": "55"]]
        let found = try validator.violations(data: bad, context: context)
        #expect(found.contains { $0.part == .data && $0.pointer == "/0/value" && $0.keyword == "type" }, "\(found)")
        #expect(try validator.violations(data: good).contains { $0.part == .context })
    }

    @Test func cardsAreCompleteAndPointToOtherTypes() {
        let types = Set(catalogue.types)
        #expect(types.subtracting(catalogue.cards.keys).isEmpty, "types without a card")
        for card in catalogue.cards.values {
            #expect(!card.answers.isEmpty && !card.notFor.isEmpty && !card.emphasizes.isEmpty && !card.hides.isEmpty
                && !card.misuse.isEmpty && !card.related.isEmpty, "\(card.type)")
            #expect(card.answers.allSatisfy { $0.hasSuffix("?") }, "\(card.type)")
            let others = card.related + card.notFor.compactMap(\.instead)
            #expect(others.allSatisfy { types.contains($0) && $0 != card.type }, "\(card.type)")
            #expect(Set(card.related).count == card.related.count, "\(card.type)")
            #expect(!card.reading.isEmpty && !card.example.isEmpty && card.caption.contains("{"), "\(card.type)")
        }
    }

    /// The same bars, different diagrams.
    @Test func histogramAndColumnsAreDifferentDiagrams() throws {
        let histogram = try #require(DiagramType("sample-populations/histogram/sample-frequency-histogram"))
        let columns = try #require(DiagramType("keyed-measures/bar/vertical-category-column"))
        #expect(catalogue.preparations[histogram] == Preparation(kind: .tabular, by: .drawing, operations: ["bin", "count"]))
        #expect(catalogue.preparations[columns] == Preparation(kind: .none))
        #expect(catalogue.cards[histogram]?.notFor.contains { $0.instead == columns } == true)
        #expect(catalogue.cards[columns]?.notFor.contains { $0.instead == histogram } == true)
    }

    @Test func operationsBelongToComputedKinds() {
        for (type, preparation) in catalogue.preparations {
            #expect(preparation.operations.isEmpty != [.tabular, .statistical].contains(preparation.kind), "\(type)")
            #expect((preparation.by == nil) == (preparation.kind == .none), "\(type)")
        }
    }

    @Test func purposesAreTheSameInTaxonomyAndContract() {
        for model in catalogue.models {
            for family in model.families {
                for profile in family.profiles {
                    let type = "\(model.id)/\(family.id)/\(profile.id)"
                    #expect(DiagramType(type).flatMap { catalogue.contracts[$0] }?.semantics.purpose == profile.purpose, "\(type)")
                }
            }
        }
    }

    /// A request saved with an earlier version still finds its diagram.
    @Test func earlierKeysLeadToTypes() throws {
        let types = Set(catalogue.types)
        #expect(types.isDisjoint(with: catalogue.forwards.keys), "a type that leads elsewhere")
        #expect(catalogue.forwards.values.allSatisfy { types.contains($0.to) && $0.change?.isEmpty != true })
        let bubbles = try #require(DiagramType("indexed-grids/scatter/ordinal-bubble-matrix"))
        let moved = try #require(DiagramType("indexed-grids/heatmap-records/ordinal-bubble-matrix"))
        #expect(catalogue.current(bubbles) == moved)
        #expect(catalogue.current(moved) == moved)
        #expect(DiagramType("no/such/type").flatMap(catalogue.current) == nil)
    }

    @Test func questionsBelongToTypes() {
        let ids = catalogue.questions.map(\.id)
        #expect(Set(ids).count == ids.count)
        #expect(catalogue.questions.allSatisfy { !$0.name.isEmpty && $0.asks.hasSuffix("?") })
        #expect(Set(catalogue.questionsByType.keys).isSubset(of: catalogue.types))
        for (type, asked) in catalogue.questionsByType {
            #expect((1...3).contains(asked.count) && Set(asked).count == asked.count && Set(asked).isSubset(of: ids), "\(type)")
        }
        for id in ids {
            #expect(catalogue.questionsByType.values.contains { $0.first == id }, "no type has \(id) as its main question")
        }
    }

    /// Only these models hold types that show something for its own sake. Tables are for looking up.
    @Test func everyOtherTypeAnswersAQuestion() {
        let exempt: Set = ["civil-temporal-structure", "color-design", "type-design", "composition"]
        let open = catalogue.types.filter {
            catalogue.questionsByType[$0] == nil && !exempt.contains($0.model) && $0.family != "indexed-table"
        }
        #expect(open.isEmpty, "\(open.map(\.description))")
    }

    @Test func aQuestionFindsTypesOfSeveralModels() {
        let shares = catalogue.types(answering: "share")
        let main = shares.prefix { catalogue.questionsByType[$0]?.first == "share" }
        #expect(shares.dropFirst(main.count).allSatisfy { catalogue.questionsByType[$0]?.first != "share" })
        #expect(Set(shares.map(\.model)).isSuperset(of: ["keyed-measures", "indexed-series", "trees"]))
        #expect(catalogue.types(answering: "nothing").isEmpty)
    }

    @Test func commonNamesAddToTheName() {
        #expect(Set(catalogue.commonNames.keys).isSubset(of: catalogue.types))
        for (type, names) in catalogue.commonNames {
            let known = names.map { $0.lowercased() } + [catalogue.profile(type)?.name.lowercased()].compactMap(\.self)
            #expect(!names.isEmpty && Set(known).count == known.count, "\(type)")
            #expect(names.allSatisfy { !$0.isEmpty && $0 == $0.trimmingCharacters(in: .whitespaces) }, "\(type)")
        }
    }

    @Test(arguments: [("pie chart", "radial-part-to-whole"), ("donut chart", "radial-part-to-whole"), ("bar chart", "horizontal-ranked-bar"),
                      ("line chart", "numeric-line"), ("fan chart", "forecast-interval-bands"), ("org chart", "tidy-tree")])
    func commonNameLeadsToItsType(name: String, profile: String) {
        #expect(catalogue.commonNames.contains { $0.key.profile == profile && $0.value.contains(name) })
    }

    @Test func typeKeys() {
        #expect(DiagramType("a/b/c")?.description == "a/b/c")
        for text in ["a/b", "a/b/c/d", "a//c", ""] { #expect(DiagramType(text) == nil) }
    }
}

@Suite struct AdditionTests {
    @Test func onlyTypesWithLengthsFromZeroTakeABreak() throws {
        let contracts = try DiagramCatalogue.bundled().contracts
        let breaks = contracts.values.filter { $0.accepts?.contains(.valueBreak) == true }
        #expect(!breaks.isEmpty)
        for contract in breaks {
            #expect(contract.accepts?.contains(.change) == true, "\(contract.type)")
            #expect(contract.roles.contains { $0.kind == .measure }, "\(contract.type)")
            #expect(!contract.type.description.contains("proportion") && !contract.type.description.contains("/line/"), "\(contract.type)")
        }
        // An addition is stated once, never as nothing.
        #expect(contracts.values.allSatisfy { $0.accepts.map { !$0.isEmpty && Set($0).count == $0.count } ?? true })
    }

    @Test func aStepOfAWaterfallCanHaveParts() throws {
        let type = try #require(DiagramType("indexed-series/waterfall/waterfall-contributions"))
        let contract = try #require(DiagramCatalogue.bundled().contracts[type])
        #expect(contract.roles.first { $0.name == "part" }?.required == false)
        let validator = try contract.validator()
        func violations(_ row: String) throws -> Int { try validator.violations(data: JSON.parse("[\(row)]"), context: JSON.parse(#"{"unit": "EUR"}"#)).count }
        #expect(try violations(#"{"step": "2024", "kind": "total", "part": "North", "value": 3}"#) == 0)
        #expect(try violations(#"{"step": "2024", "kind": "total", "value": 3}"#) == 0)
        #expect(try violations(#"{"step": "2024", "kind": "total", "part": 1, "value": 3}"#) > 0)
    }

    @Test func onlyATableHasATotal() throws {
        let contracts = try DiagramCatalogue.bundled().contracts
        let tables = contracts.values.filter { $0.accepts?.contains(.dataTable) == true }
        #expect(!tables.isEmpty)
        // An index, an interval or a quartile is no part of a whole.
        for contract in contracts.values where contract.accepts?.contains(.dataTableTotal) == true {
            #expect(contract.accepts?.contains(.dataTable) == true, "\(contract.type)")
            #expect(!["/index/", "interval", "/box/", "waterfall"].contains { contract.type.description.contains($0) }, "\(contract.type)")
        }
    }

    @Test func whatIsGatheredHasNamesAndAddsUp() throws {
        let types = try DiagramCatalogue.bundled().contracts.values.filter { $0.others != nil }
        #expect(!types.isEmpty)
        for contract in types {
            let others = try #require(contract.others)
            #expect(!others.isEmpty && Set(others.map(\.role)).count == others.count, "\(contract.type)")
            // One measure, so that there is one size to rank by.
            #expect(contract.roles.filter { $0.kind == .measure }.count == 1, "\(contract.type)")
            for other in others {
                let role = try #require(contract.roles.first { $0.name == other.role }, "\(contract.type)")
                // A place on a scale or in a sequence can't move to the end.
                #expect(role.kind == .dimension && role.scale == .nominal && role.required, "\(contract.type)")
                // The gathered one and at least one more.
                #expect(other.limit >= 2, "\(contract.type)")
            }
        }
        let stack = try #require(types.first { $0.type.description == "keyed-measures/bar/stacked-absolute-column" })
        #expect(stack.others == [Others(role: "segment", limit: 6), Others(role: "category", limit: 12)])
    }

    @Test func aTableColumnCanBeFilledCircles() throws {
        let type = try #require(DiagramType("indexed-grids/indexed-table/typed-data-table"))
        let validator = try #require(DiagramCatalogue.bundled().contracts[type]).validator()
        func violations(_ column: String) throws -> Int {
            try validator.violations(data: JSON.parse(#"[{"cells": [3]}]"#), context: JSON.parse(#"{"columns": [\#(column)]}"#)).count
        }
        #expect(try violations(#"{"name": "Speed", "type": "number", "display": "filledCircle", "maximum": 5}"#) == 0)
        #expect(try violations(#"{"name": "Speed", "type": "number", "display": "pie"}"#) > 0)
        #expect(try violations(#"{"name": "Speed", "type": "number", "display": "filledCircle", "maximum": 1}"#) > 0)
    }
}

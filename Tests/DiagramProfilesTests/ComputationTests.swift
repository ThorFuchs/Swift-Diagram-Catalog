// SPDX-License-Identifier: Apache-2.0
import JSON
import Pivot
import PivotStatistics
import Testing
@testable import DiagramProfiles

@Suite("Computations")
struct ComputationTests {
    let catalogue: DiagramCatalogue

    init() throws { catalogue = try CatalogueTests.shared.get() }

    static let types = (try? CatalogueTests.shared.get().computations.keys.map(\.description).sorted()) ?? []

    /// The types whose rows a caller computes, but no pipeline can yet: it would
    /// have to repeat a step for each of any number of sets.
    static let withoutComputation: Set<String> = ["role-structured/set-intersections/upset-intersections"]

    @Test func everyComputedTypeHasOne() {
        let expected = catalogue.preparations.filter { $1.by == .caller && [.tabular, .statistical].contains($1.kind) }.keys
        #expect(Set(expected.map(\.description)).subtracting(Self.withoutComputation) == Set(Self.types))
        #expect(catalogue.computations.allSatisfy { $0 == $1.type })
    }

    /// The raw rows of every example become rows that meet the contract, with
    /// a context that is complete.
    @Test(arguments: types)
    func exampleBecomesTheRowsOfTheContract(type: String) throws {
        let key = try #require(DiagramType(type))
        let computation = try #require(catalogue.computations[key]), contract = try #require(catalogue.contracts[key])
        let bound = try computation.bound(to: computation.example.columns, settings: computation.example.settings ?? [:])
        var pipeline = try PivotPipeline(json: bound.pipeline)
        pipeline.digits = PivotDefinition.doubleDigits
        let table = try pipeline.evaluate(PivotSource(json: .array(computation.example.rows))).table
        #expect(!table.rows.isEmpty)

        let roles = Set(contract.roles.map(\.name))
        #expect(Set(table.columns.map(\.name)).isSubset(of: roles), "Every computed column is a role.")
        let declared = computation.example.context ?? [:]
        #expect(Set(declared.keys).isDisjoint(with: bound.context.keys), "The example repeats what the computation knows.")
        let context = try JSON.object(JSONObject(members: declared.merging(bound.context) { a, _ in a }.map { JSONMember($0.key, value: $0.value) }))
        let found = try contract.validator().violations(data: .array(table.objects().map(JSON.object)), context: context)
        #expect(found.isEmpty, "\(found)")
    }

    /// An input or setting that nothing reads would be asked for in vain.
    @Test(arguments: types)
    func everyInputAndSettingIsUsed(type: String) throws {
        let computation = try #require(DiagramType(type).flatMap { catalogue.computations[$0] })
        var inputs: Set<String> = [], settings: Set<String> = []
        func collect(_ json: JSON) {
            if let name = json["$input"]?.stringValue { inputs.insert(name) }
            if let name = (json["$setting"] ?? json["$text"])?.stringValue { settings.insert(name) }
            json.arrayValue?.forEach(collect)
            json.objectValue?.forEach { collect($0.value) }
        }
        collect(computation.pipeline)
        computation.context.values.forEach(collect)
        #expect(inputs == Set(computation.inputs.map(\.name)))
        #expect(settings == Set(computation.settings.map(\.name)))
        #expect(!computation.title.isEmpty && computation.inputs.allSatisfy { !$0.title.isEmpty })
    }

    /// An app offers the values of a column, or a field for a number.
    @Test(arguments: types)
    func everySettingSaysWhatItTakes(type: String) throws {
        let computation = try #require(DiagramType(type).flatMap { catalogue.computations[$0] }), example = computation.example
        for setting in computation.settings {
            let value = try #require(example.settings?[setting.name] ?? setting.default)
            let takesSeveral = setting.kind == .numbers || setting.kind == .values
            let given = try #require(takesSeveral ? value.arrayValue : [value], "\(setting.name)")
            switch setting.kind {
            case .number, .numbers:
                #expect(setting.inputs.isEmpty && given.allSatisfy { $0.numberValue != nil }, "\(setting.name)")
            case .value, .values:
                let columns = setting.inputs.flatMap { example.columns[$0] ?? [] }
                let known = Set(example.rows.flatMap { row in columns.compactMap { row[$0] } })
                #expect(!columns.isEmpty && known.isSuperset(of: given), "\(setting.name)")
            }
        }
    }

    @Test func columnsAndValuesReplaceThePlaceholders() throws {
        let histogram = try #require(catalogue.computations[DiagramType("sample-populations/histogram/overlapping-frequency-histogram")!])
        let bound = try histogram.bound(to: ["value": ["Dauer"], "group": ["Linie"]], settings: ["width": 5])
        #expect(!bound.pipeline.description.contains("$"))
        #expect(bound.pipeline["steps"]?[0]?["pivot"]?["groupBy"] == ["Linie", "_bin"])
        let radar = try #require(catalogue.computations[DiagramType("multivariate-observations/radar/radar-profile")!])
        #expect(try radar.bound(to: ["series": ["car"], "axes": ["b", "a"]]).context["axisOrder"] == ["b", "a"])
    }

    @Test func whatIsMissingIsNamed() throws {
        let histogram = try #require(catalogue.computations[DiagramType("sample-populations/histogram/overlapping-frequency-histogram")!])
        let columns = ["value": ["a"], "group": ["b"]]
        #expect(throws: DiagramComputation.BindingError.missingSetting("width")) { try histogram.bound(to: columns) }
        #expect(throws: DiagramComputation.BindingError.columns(input: "group")) { try histogram.bound(to: ["value": ["a"]], settings: ["width": 5]) }
        #expect(throws: DiagramComputation.BindingError.columns(input: "value")) {
            try histogram.bound(to: ["value": ["a", "c"], "group": ["b"]], settings: ["width": 5])
        }
        #expect(throws: DiagramComputation.BindingError.unknown("size")) { try histogram.bound(to: columns, settings: ["size": 5]) }
    }
}

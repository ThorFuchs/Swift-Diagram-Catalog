// SPDX-License-Identifier: Apache-2.0
import Foundation
import JSON

/// Every diagram type with what is known about it. It names no engine, recipe
/// or style.
public struct DiagramCatalogue: Sendable {
    public var models: [DiagramModel]
    public var contracts: [DiagramType: DiagramContract]
    public var cards: [DiagramType: DiagramCard]
    public var preparations: [DiagramType: Preparation]
    /// How raw rows become the rows of a type's contract, for the types whose
    /// preparation the caller does and Swift-Pivot can.
    public var computations: [DiagramType: DiagramComputation]
    /// The keys of earlier versions, with the type each of them leads to.
    public var forwards: [DiagramType: Forward]
    /// What people want to show, in the order to offer it.
    public var questions: [DiagramQuestion]
    /// The questions each type answers, by id, the main one first. A calendar
    /// sheet, a color table or a type specimen has none: its model says it all.
    public var questionsByType: [DiagramType: [DiagramQuestion.ID]]
    /// What people call a type besides its own name, such as "pie chart". One
    /// name can stand for several types.
    public var commonNames: [DiagramType: [String]]

    public init(models: [DiagramModel], contracts: [DiagramType: DiagramContract] = [:],
                cards: [DiagramType: DiagramCard] = [:], preparations: [DiagramType: Preparation] = [:],
                computations: [DiagramType: DiagramComputation] = [:],
                forwards: [DiagramType: Forward] = [:], questions: [DiagramQuestion] = [],
                questionsByType: [DiagramType: [DiagramQuestion.ID]] = [:], commonNames: [DiagramType: [String]] = [:]) {
        self.models = models
        self.contracts = contracts
        self.cards = cards
        self.preparations = preparations
        self.computations = computations
        self.forwards = forwards
        self.questions = questions
        self.questionsByType = questionsByType
        self.commonNames = commonNames
    }

    /// Every type in the catalogue's order.
    public var types: [DiagramType] {
        models.flatMap { model in
            model.families.flatMap { family in
                family.profiles.map { DiagramType(model: model.id, family: family.id, profile: $0.id) }
            }
        }
    }

    public func profile(_ type: DiagramType) -> DiagramProfile? {
        models.first { $0.id == type.model }?.families.first { $0.id == type.family }?.profiles.first { $0.id == type.profile }
    }

    /// The types that answer a question: first those whose main question it
    /// is, then the others, each in the catalogue's order.
    public func types(answering question: DiagramQuestion.ID) -> [DiagramType] {
        let found = types.filter { questionsByType[$0]?.contains(question) == true }
        return found.filter { questionsByType[$0]?.first == question } + found.filter { questionsByType[$0]?.first != question }
    }

    /// The type a key stands for today: itself, or the one an earlier key
    /// leads to. Nil for a key that never was a type.
    ///
    /// `forwards[type]?.change` says what else has to change in its input.
    public func current(_ type: DiagramType) -> DiagramType? {
        forwards[type]?.to ?? (profile(type) == nil ? nil : type)
    }
}

// MARK: Loading

extension DiagramCatalogue {
    public struct LoadingError: Error, Hashable, Sendable, CustomStringConvertible {
        public var file: String
        public var message: String
        public var description: String { "\(file): \(message)" }
    }

    /// Reads the catalogue that ships with this package. Keep the result: it
    /// reads several hundred small files.
    public static func bundled() throws -> DiagramCatalogue {
        guard let folder = Bundle.module.url(forResource: "Catalog", withExtension: nil) else {
            throw LoadingError(file: "Catalog", message: "The resource is missing.")
        }
        let models = try decode(TaxonomyFile.self, folder.appending(path: "taxonomy.json")).models
        var catalogue = DiagramCatalogue(models: models)
        for type in catalogue.types {
            let contract = folder.appending(path: "contracts/\(type).json")
            if FileManager.default.fileExists(atPath: contract.path) {
                catalogue.contracts[type] = try decode(DiagramContract.self, contract)
            }
            let card = folder.appending(path: "cards/\(type).json")
            if FileManager.default.fileExists(atPath: card.path) {
                catalogue.cards[type] = try decode(DiagramCard.self, card)
            }
            let computation = folder.appending(path: "computations/\(type).json")
            if FileManager.default.fileExists(atPath: computation.path) {
                catalogue.computations[type] = try decode(DiagramComputation.self, computation)
            }
        }
        for (key, preparation) in try decode(PreparationFile.self, folder.appending(path: "preparations.json")).preparations {
            guard let type = DiagramType(key) else {
                throw LoadingError(file: "preparations.json", message: "\(key) isn't a diagram type.")
            }
            catalogue.preparations[type] = preparation
        }
        for (key, forward) in try decode(ForwardFile.self, folder.appending(path: "forwards.json")).forwards {
            guard let type = DiagramType(key) else {
                throw LoadingError(file: "forwards.json", message: "\(key) isn't a diagram type.")
            }
            catalogue.forwards[type] = forward
        }
        let questions = try decode(QuestionFile.self, folder.appending(path: "questions.json"))
        catalogue.questions = questions.questions
        for (key, ids) in questions.types {
            guard let type = DiagramType(key) else {
                throw LoadingError(file: "questions.json", message: "\(key) isn't a diagram type.")
            }
            catalogue.questionsByType[type] = ids
        }
        for (key, names) in try decode(NameFile.self, folder.appending(path: "names.json")).names {
            guard let type = DiagramType(key) else {
                throw LoadingError(file: "names.json", message: "\(key) isn't a diagram type.")
            }
            catalogue.commonNames[type] = names
        }
        return catalogue
    }

    private struct TaxonomyFile: Decodable { var models: [DiagramModel] }
    private struct PreparationFile: Decodable { var preparations: [String: Preparation] }
    private struct ForwardFile: Decodable { var forwards: [String: Forward] }
    private struct QuestionFile: Decodable {
        var questions: [DiagramQuestion]
        var types: [String: [DiagramQuestion.ID]]
    }
    private struct NameFile: Decodable { var names: [String: [String]] }

    /// Swift-JSON keeps the numbers in schemas and examples exact.
    private static func decode<Value: Decodable>(_ type: Value.Type, _ file: URL) throws -> Value {
        do {
            return try JSON.parse(Data(contentsOf: file)).decode(type)
        } catch {
            throw LoadingError(file: file.lastPathComponent, message: "\(error)")
        }
    }
}

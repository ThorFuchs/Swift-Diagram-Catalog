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
    /// The keys of earlier versions, with the type each of them leads to.
    public var forwards: [DiagramType: Forward]

    public init(models: [DiagramModel], contracts: [DiagramType: DiagramContract] = [:],
                cards: [DiagramType: DiagramCard] = [:], preparations: [DiagramType: Preparation] = [:],
                forwards: [DiagramType: Forward] = [:]) {
        self.models = models
        self.contracts = contracts
        self.cards = cards
        self.preparations = preparations
        self.forwards = forwards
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
        return catalogue
    }

    private struct TaxonomyFile: Decodable { var models: [DiagramModel] }
    private struct PreparationFile: Decodable { var preparations: [String: Preparation] }
    private struct ForwardFile: Decodable { var forwards: [String: Forward] }

    /// Swift-JSON keeps the numbers in schemas and examples exact.
    private static func decode<Value: Decodable>(_ type: Value.Type, _ file: URL) throws -> Value {
        do {
            return try JSON.parse(Data(contentsOf: file)).decode(type)
        } catch {
            throw LoadingError(file: file.lastPathComponent, message: "\(error)")
        }
    }
}

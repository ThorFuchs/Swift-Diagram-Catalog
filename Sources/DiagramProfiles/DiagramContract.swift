// SPDX-License-Identifier: Apache-2.0
import JSON
import JSONSchema

/// The data, context and parameters that a diagram type takes.
public struct DiagramContract: Codable, Sendable {
    public struct Semantics: Codable, Hashable, Sendable {
        public var purpose: String
        public var relations: [String]
        public var recommendWhen: [String]
        public var avoidWhen: [String]
    }

    public struct Example: Codable, Sendable {
        public var data: JSON
        public var context: JSON?
        public var parameters: JSON?
    }

    public var type: DiagramType
    /// The package the contract was written in.
    public var origin: String
    public var status: String
    public var semantics: Semantics
    /// Conditions the schemas can't express, in words.
    public var constraints: [String]
    /// What each data field means. Empty: nobody has described them yet.
    public var roles: [DataRole]
    /// Parameters that change what is computed, selected or stated about the data.
    public var options: [String]
    /// Parameters that change only the drawing: the general name, such as
    /// `legend`, and the parameter it sets, such as `showLegend`.
    public var presentation: [String: String]
    /// What can be added to the drawing, whatever its parameters. `nil`: nothing.
    public var accepts: [Addition]?
    /// Whose smallest members can be gathered into one, such as “Other”. The first is meant if nobody names one. `nil`: none.
    public var others: [Others]?
    /// Which computation the diagram expects to have happened, in words.
    public var derivationBoundary: String?
    public var dataSchema: JSON
    public var contextSchema: JSON?
    public var parameterSchema: JSON
    public var example: Example
}

/// Something that a drawing takes besides its parameters, because it means the same for every type.
public enum Addition: String, Codable, Hashable, Sendable, CaseIterable {
    /// An arrow between two marks with the change from one to the other, calculated from the data.
    case change
    /// A line across the plot at the mean, the median or a number of the caller, such as a target.
    case valueLine
    /// A stretch of the value axis that is left out for an outlier, with a sign on every mark that goes through it.
    case valueBreak
    /// The numbers as a table whose columns or rows stand at the marks: below columns, lines and areas, beside bars and dots.
    case dataTable
    /// The sum in that table, where the values of one place can belong together. The data still has to say that they add up.
    case dataTableTotal
}

/// A role whose smallest members can be gathered into one, because the values of the type add up.
public struct Others: Codable, Hashable, Sendable {
    /// The name of a ``DataRole``.
    public var role: String
    /// The recommended largest number of members, the gathered one included.
    public var limit: Int
}

/// What one data field means.
public struct DataRole: Codable, Hashable, Sendable, Identifiable {
    public enum Kind: String, Codable, Hashable, Sendable, CaseIterable {
        /// Identifies, groups or positions the rows.
        case dimension
        /// A measured quantity.
        case measure
        /// A place or shape on a map.
        case geometry
        /// A position that whoever prepared the data computed.
        case layout
        /// A reference to a font or picture.
        case asset
        /// A colour that is drawn as itself, in every theme.
        case color
    }

    public enum Scale: String, Codable, Hashable, Sendable, CaseIterable {
        case nominal, ordinal, quantitative, temporal
    }

    public var name: String
    public var kind: Kind
    /// `nil` for shapes, assets and colours.
    public var scale: Scale?
    /// Whether every row needs the field.
    public var required: Bool
    /// The context member that names the field's unit.
    public var unit: String?
    /// The context member that lists the field's values in order.
    public var order: String?

    public var id: String { name }
}

/// A place where a payload breaks its contract.
public struct ContractViolation: Hashable, Sendable, CustomStringConvertible {
    public enum Part: String, Hashable, Sendable {
        case data, context, parameters
    }

    public var part: Part
    /// The JSON Pointer within the part, such as `/3/value`. Empty: the part itself.
    public var pointer: String
    /// The schema keyword that failed, such as `required`.
    public var keyword: String

    public var description: String { "\(part.rawValue)\(pointer): \(keyword)" }
}

/// The compiled schemas of one contract. Compiling takes far longer than
/// checking, so keep it while a person edits the same diagram.
public struct ContractValidator: Sendable {
    private let schemas: [(part: ContractViolation.Part, schema: CompiledJSONSchema)]

    init(_ contract: DiagramContract) throws {
        let parts: [(ContractViolation.Part, JSON?)] = [
            (.data, contract.dataSchema), (.context, contract.contextSchema), (.parameters, contract.parameterSchema),
        ]
        schemas = try parts.compactMap { part, schema in
            try schema.map { try (part, JSONSchemaCompiler().compile(JSONSchemaDocument($0))) }
        }
    }

    /// An empty result means that the payload conforms to the schemas. The
    /// contract's ``DiagramContract/constraints`` still need checking by other means.
    public func violations(data: JSON, context: JSON? = nil, parameters: JSON? = nil) throws -> [ContractViolation] {
        try schemas.flatMap { part, schema -> [ContractViolation] in
            let value = switch part {
            case .data: data
            case .context: context ?? [:]
            case .parameters: parameters ?? [:]
            }
            let result = try schema.validate(value)
            guard !result.isValid else { return [] }
            return result.issues.map {
                ContractViolation(part: part, pointer: $0.instanceLocation.description, keyword: $0.keyword.string)
            }
        }
    }
}

extension DiagramContract {
    public func validator() throws -> ContractValidator { try ContractValidator(self) }
}

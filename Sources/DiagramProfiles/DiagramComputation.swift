// SPDX-License-Identifier: Apache-2.0
import JSON

/// How the rows a diagram type asks for come from raw rows: a pipeline of
/// Swift-Pivot, written for inputs instead of columns.
///
/// ``bound(to:settings:)`` puts the columns of a table in place of the
/// inputs. Evaluated, the pipeline returns columns with the names of the
/// type's data roles. This package only holds the pipeline as JSON and
/// doesn't evaluate it.
public struct DiagramComputation: Codable, Sendable {
    /// A column, or several, that the raw table has to have.
    public struct Input: Codable, Hashable, Sendable, Identifiable {
        public var name: String
        /// What it holds, to ask a person for the column.
        public var title: String
        public var kind: DataRole.Kind
        /// Given where not every scale will do.
        public var scale: DataRole.Scale?
        /// Whether it takes one column or a list of them.
        public var takesSeveral: Bool

        public var id: String { name }

        public init(name: String, title: String, kind: DataRole.Kind, scale: DataRole.Scale? = nil, takesSeveral: Bool = false) {
            self.name = name
            self.title = title
            self.kind = kind
            self.scale = scale
            self.takesSeveral = takesSeveral
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            try self.init(name: container.decode(String.self, forKey: .name), title: container.decode(String.self, forKey: .title),
                          kind: container.decode(DataRole.Kind.self, forKey: .kind),
                          scale: container.decodeIfPresent(DataRole.Scale.self, forKey: .scale),
                          takesSeveral: container.decodeIfPresent(Bool.self, forKey: .takesSeveral) ?? false)
        }

        private enum CodingKeys: String, CodingKey {
            case name, title, kind, scale
            case takesSeveral = "many"
        }
    }

    /// A choice the computation needs, such as the width of an interval.
    public struct Setting: Codable, Hashable, Sendable, Identifiable {
        public enum Kind: String, Codable, Sendable {
            case number
            /// A list of numbers, such as the edges of intervals.
            case numbers
            /// One of the values in the columns of ``Setting/inputs``, such as the group to compare with.
            case value
            /// Several of these values, in the order that counts.
            case values
        }

        public var name: String
        public var title: String
        public var kind: Kind
        /// Whose columns hold the values to choose from. Empty for numbers.
        public var inputs: [String]
        /// `nil`: only the data can tell, so somebody has to choose.
        public var `default`: JSON?

        public var id: String { name }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            title = try container.decode(String.self, forKey: .title)
            kind = try container.decode(Kind.self, forKey: .kind)
            inputs = try container.decodeIfPresent([String].self, forKey: .inputs) ?? []
            self.default = try container.decodeIfPresent(JSON.self, forKey: .default)
        }

        private enum CodingKeys: String, CodingKey {
            case name, title, kind, `default`
            case inputs = "of"
        }
    }

    /// Raw rows with everything that is needed to compute and draw them.
    public struct Example: Codable, Sendable {
        public var columns: [String: [String]]
        public var settings: [String: JSON]?
        /// What the contract wants to know and no computation can tell, such as a unit.
        public var context: [String: JSON]?
        public var rows: [JSON]
    }

    /// A computation for the columns of one table.
    public struct Bound: Hashable, Sendable {
        /// The JSON form of a `PivotPipeline`, for the part `prepare` of a diagram document.
        public var pipeline: JSON
        /// Members of the contract's context that follow from the settings.
        public var context: [String: JSON]
    }

    public var type: DiagramType
    /// What it computes, in a few words.
    public var title: String
    public var inputs: [Input]
    /// Empty: nothing is left to choose.
    public var settings: [Setting]
    /// `{"$input": name}` stands for a column and, within a list, for all
    /// columns of an input. `{"$setting": name}` stands for the value of a
    /// setting and `{"$text": name}` for that value as text.
    public var pipeline: JSON
    /// Members of the contract's context, with the same placeholders.
    public var context: [String: JSON]
    public var example: Example

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(DiagramType.self, forKey: .type)
        title = try container.decode(String.self, forKey: .title)
        inputs = try container.decode([Input].self, forKey: .inputs)
        settings = try container.decodeIfPresent([Setting].self, forKey: .settings) ?? []
        pipeline = try container.decode(JSON.self, forKey: .pipeline)
        context = try container.decodeIfPresent([String: JSON].self, forKey: .context) ?? [:]
        example = try container.decode(Example.self, forKey: .example)
    }
}

extension DiagramComputation {
    public enum BindingError: Error, Hashable, Sendable, CustomStringConvertible {
        /// The input has no column, or several where it takes one.
        case columns(input: String)
        /// The setting has no value and no default.
        case missingSetting(String)
        /// The computation has no input or setting with this name.
        case unknown(String)

        public var description: String {
            switch self {
            case .columns(let input): "The input \(input) needs a column."
            case .missingSetting(let name): "The setting \(name) needs a value."
            case .unknown(let name): "There is no input or setting \(name)."
            }
        }
    }

    /// Puts columns and values in place of the inputs and settings.
    ///
    /// - Parameters:
    ///   - columns: the columns for each input, by its name.
    ///   - settings: values for the settings; the others take their default.
    public func bound(to columns: [String: [String]], settings values: [String: JSON] = [:]) throws -> Bound {
        if let name = columns.keys.sorted().first(where: { name in !inputs.contains { $0.name == name } })
            ?? values.keys.sorted().first(where: { name in !settings.contains { $0.name == name } }) {
            throw BindingError.unknown(name)
        }
        for input in inputs {
            let count = columns[input.name]?.count ?? 0
            guard input.takesSeveral ? count > 0 : count == 1 else { throw BindingError.columns(input: input.name) }
        }
        var chosen: [String: JSON] = [:]
        for setting in settings {
            guard let value = values[setting.name] ?? setting.default else { throw BindingError.missingSetting(setting.name) }
            chosen[setting.name] = value
        }
        return try Bound(pipeline: Self.fill(pipeline, columns, chosen), context: context.mapValues { try Self.fill($0, columns, chosen) })
    }

    private static func fill(_ json: JSON, _ columns: [String: [String]], _ settings: [String: JSON]) throws -> JSON {
        if let list = json.arrayValue {
            return try .array(list.flatMap { item in
                if let name = item["$input"]?.stringValue {
                    guard let names = columns[name] else { throw BindingError.unknown(name) }
                    return names.map(JSON.string)
                }
                return try [fill(item, columns, settings)]
            })
        }
        guard let object = json.objectValue else { return json }
        if let name = object["$input"]?.stringValue {
            guard let column = columns[name]?.first else { throw BindingError.unknown(name) }
            return .string(column)
        }
        if let name = (object["$setting"] ?? object["$text"])?.stringValue {
            guard let value = settings[name] else { throw BindingError.unknown(name) }
            return object["$text"] == nil || value.stringValue != nil ? value : .string(value.description)
        }
        return try .object(JSONObject(members: object.map { try JSONMember($0.key, value: fill($0.value, columns, settings)) }))
    }
}

// SPDX-License-Identifier: Apache-2.0

/// What has to be computed from raw rows before a diagram type can draw them.
///
/// The catalogue only names the work and who does it. Where the caller does
/// it, Swift-Pivot has the tabular and statistical operations.
public struct Preparation: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable, CaseIterable {
        /// Nothing beyond choosing columns, although grouping raw rows first is often useful.
        case none
        /// Counting, binning, shares, ranks and the like.
        case tabular
        /// Quantiles, densities, regressions: a named method on floating-point numbers.
        case statistical
        /// Positions, such as stacking or a tree layout.
        case geometric
        /// Knowledge of a subject, such as map projections or colour spaces.
        case domain
    }

    public enum Performer: String, Codable, Hashable, Sendable, CaseIterable {
        /// The rows that the contract asks for hold the result already.
        case caller
        /// The contract asks for the raw rows. Whoever does the work before as well does it twice.
        case drawing
    }

    public var kind: Kind
    /// Who does the work. `nil` where there is none.
    public var by: Performer?
    /// For tabular and statistical work, in the order it is done.
    public var operations: [String]
    public var note: String?

    public init(kind: Kind, by: Performer? = nil, operations: [String] = [], note: String? = nil) {
        self.kind = kind
        self.by = by
        self.operations = operations
        self.note = note
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(Kind.self, forKey: .kind)
        by = try container.decodeIfPresent(Performer.self, forKey: .by)
        operations = try container.decodeIfPresent([String].self, forKey: .operations) ?? []
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}

// SPDX-License-Identifier: Apache-2.0

/// What has to be computed from raw rows before a diagram type can draw them.
///
/// The catalogue only names the work. It is done elsewhere, once for all
/// diagrams: tabular operations by Swift-Pivot.
public struct Preparation: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable, CaseIterable {
        /// Nothing beyond choosing columns, although grouping raw rows first is often useful.
        case none
        /// Counting, binning, shares, ranks and the like.
        case tabular
        /// Quantiles, densities, regressions: a named method on floating-point numbers.
        case statistical
        /// Positions, such as stacking or a tree layout. The renderer's work.
        case geometric
        /// Knowledge of a subject, such as map projections or colour spaces.
        case domain
    }

    public var kind: Kind
    /// For tabular and statistical work, in the order it is done.
    public var operations: [String]
    public var note: String?

    public init(kind: Kind, operations: [String] = [], note: String? = nil) {
        self.kind = kind
        self.operations = operations
        self.note = note
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(Kind.self, forKey: .kind)
        operations = try container.decodeIfPresent([String].self, forKey: .operations) ?? []
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}

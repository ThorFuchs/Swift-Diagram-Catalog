// SPDX-License-Identifier: Apache-2.0

/// A shape of data, such as measures with keys, a sample or a tree.
public struct DiagramModel: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var purpose: String
    /// The relation between the data's parts that the model stands for.
    public var relations: String?
    /// When to choose this model over a similar one.
    public var selectionBoundary: String?
    public var families: [DiagramFamily]
}

/// Diagrams of one model that serve the same purpose.
public struct DiagramFamily: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var purpose: String
    public var profiles: [DiagramProfile]
}

/// One diagram with a meaning of its own.
public struct DiagramProfile: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var purpose: String
}

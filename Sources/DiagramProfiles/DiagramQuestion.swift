// SPDX-License-Identifier: Apache-2.0

/// What someone wants to show, whatever shape the data has.
///
/// A model says what the data is, a question what the diagram is for. The two
/// cross: a share can be shown with columns, a tree or areas over time. A type
/// belongs to one model, but can answer several questions.
///
/// The questions are data, so a later version can add one.
public struct DiagramQuestion: Codable, Hashable, Sendable, Identifiable {
    /// Such as `share`.
    public var id: String
    /// Such as "Share".
    public var name: String
    /// The question itself, such as "What is the whole made of?"
    public var asks: String

    public init(id: String, name: String, asks: String) {
        self.id = id
        self.name = name
        self.asks = asks
    }
}

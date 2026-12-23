// SPDX-License-Identifier: Apache-2.0

/// What a diagram says, for people who choose or read one.
///
/// Two diagrams can draw the same shapes and still have different cards: a
/// histogram and a column chart both draw bars, but answer different questions.
public struct DiagramCard: Codable, Hashable, Sendable {
    /// Something the diagram is the wrong choice for.
    public struct Mismatch: Codable, Hashable, Sendable {
        /// What the person wants, such as "Compare named categories".
        public var need: String
        /// The type that serves it better.
        public var instead: DiagramType?
    }

    public var type: DiagramType
    /// The questions the diagram answers.
    public var answers: [String]
    public var notFor: [Mismatch]
    /// How to read it.
    public var reading: String
    public var emphasizes: [String]
    public var hides: [String]
    /// Common ways to mislead with it.
    public var misuse: [String]
    /// Types to consider beside it.
    public var related: [DiagramType]
    /// A pattern for a caption, with the parts to fill in braces.
    public var caption: String
    /// A typical use.
    public var example: String
}

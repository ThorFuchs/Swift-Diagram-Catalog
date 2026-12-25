// SPDX-License-Identifier: Apache-2.0

/// Where a type went that had another key in an earlier version.
public struct Forward: Hashable, Sendable, Codable {
    /// The key of the type today.
    public var to: DiagramType
    /// What else changes in the input. Without it, only the key does.
    public var change: String?

    public init(to: DiagramType, change: String? = nil) {
        self.to = to
        self.change = change
    }
}

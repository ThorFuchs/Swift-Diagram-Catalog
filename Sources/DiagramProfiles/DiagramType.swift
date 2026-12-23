// SPDX-License-Identifier: Apache-2.0

/// The key of a diagram type: `model/family/profile`.
///
/// The model names the shape of the data, the family what the diagram is for,
/// and the profile the diagram itself. Only the whole key is unique; a profile
/// name such as `point-interval-estimate` occurs under more than one model.
public struct DiagramType: Hashable, Sendable, Codable, CustomStringConvertible {
    public var model: String
    public var family: String
    public var profile: String

    public init(model: String, family: String, profile: String) {
        self.model = model
        self.family = family
        self.profile = profile
    }

    /// Reads `model/family/profile`; nil for any other form.
    public init?(_ text: String) {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3, !parts.contains("") else { return nil }
        self.init(model: parts[0], family: parts[1], profile: parts[2])
    }

    public var description: String { "\(model)/\(family)/\(profile)" }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let type = DiagramType(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected model/family/profile, got \(text)")
        }
        self = type
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

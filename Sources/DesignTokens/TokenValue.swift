// SPDX-License-Identifier: Apache-2.0
import ColorKit
import Paint
import Typography

/// A dot-separated DTCG token path, for example `color.accent` or `font.body`.
public struct TokenPath: Hashable, Sendable, Codable, CustomStringConvertible, ExpressibleByStringLiteral {
    public var components: [String]

    public init(_ string: String) {
        components = string.split(separator: ".").map(String.init)
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }

    public var description: String { components.joined(separator: ".") }

    public init(from decoder: any Decoder) throws {
        self.init(try decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

/// A resolved token value, mapped onto the foundation packages' types.
public enum TokenValue: Hashable, Sendable, Codable {
    case color(RGBColor)
    /// A length in points.
    case dimension(Double)
    case number(Double)
    case font(FontReference)
    case paint(Paint)
}

/// A theme: resolved values by token path.
public struct Theme: Hashable, Sendable, Codable {
    public var name: String
    public var values: [TokenPath: TokenValue]

    public init(name: String, values: [TokenPath: TokenValue] = [:]) {
        self.name = name
        self.values = values
    }

    public subscript(path: TokenPath) -> TokenValue? { values[path] }
}

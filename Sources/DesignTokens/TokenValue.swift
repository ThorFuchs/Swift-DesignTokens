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

/// The DTCG `strokeStyle` keywords the resolver accepts.
public enum StrokeStyle: String, Hashable, Sendable, Codable, CaseIterable {
    case solid, dashed, dotted
}

/// A resolved DTCG `typography` composite.
public struct TypographyStyle: Hashable, Sendable, Codable {
    /// The family name as the token gives it, for example `Liberation Sans`.
    public var fontFamily: String
    /// Font size in CSS pixels.
    public var fontSize: Double
    /// CSS weight, 1–1000.
    public var fontWeight: Int
    /// Letter spacing in CSS pixels.
    public var letterSpacing: Double
    /// Line height as a multiple of the font size.
    public var lineHeight: Double

    public init(fontFamily: String, fontSize: Double, fontWeight: Int, letterSpacing: Double = 0, lineHeight: Double) {
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.fontWeight = fontWeight
        self.letterSpacing = letterSpacing
        self.lineHeight = lineHeight
    }
}

/// A resolved token value, mapped onto the foundation packages' types.
public enum TokenValue: Hashable, Sendable, Codable {
    case color(RGBColor)
    /// A length in CSS pixels (DTCG `px`).
    case dimension(Double)
    case number(Double)
    /// A font by its Swift-Fonts family id.
    case font(FontReference)
    case paint(Paint)
    /// A DTCG `fontFamily` value: the family name as written in the token.
    case fontFamily(String)
    case fontWeight(Int)
    case strokeStyle(StrokeStyle)
    case typography(TypographyStyle)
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

    public func color(_ path: TokenPath) -> RGBColor? {
        if case .color(let value) = values[path] { return value }
        return nil
    }

    public func dimension(_ path: TokenPath) -> Double? {
        if case .dimension(let value) = values[path] { return value }
        return nil
    }

    public func number(_ path: TokenPath) -> Double? {
        if case .number(let value) = values[path] { return value }
        return nil
    }

    public func typography(_ path: TokenPath) -> TypographyStyle? {
        if case .typography(let value) = values[path] { return value }
        return nil
    }
}

// SPDX-License-Identifier: Apache-2.0
import ColorKit
import Testing
import Typography
@testable import DesignTokens

@Test func themeLooksUpByPath() {
    let theme = Theme(name: "editorial", values: [
        "color.accent": .color(RGBColor(hex: "#c0392b")!),
        "font.body": .font(FontReference(family: "inter")),
    ])
    #expect(theme["color.accent"] == .color(RGBColor(hex: "#c0392b")!))
    #expect(theme["font.body"] == .font(FontReference(family: "inter")))
    #expect(theme["space.unknown"] == nil)
    #expect(TokenPath("a.b.c").components == ["a", "b", "c"])
}

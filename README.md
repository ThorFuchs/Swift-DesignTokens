# Swift-DesignTokens

The semantic bridge of the Swift diagram family: W3C design tokens
([DTCG](https://www.designtokens.org/)), themes and the resolver. A token
such as `font.body`, `color.accent` or `fill.hatch` refers by id to a font
family in [Swift-Fonts](https://github.com/ThorFuchs/Swift-Fonts) (through
[Swift-Typography](https://github.com/ThorFuchs/Swift-Typography)) or to a
colour, gradient or pattern in
[Swift-Color](https://github.com/ThorFuchs/Swift-Color). This package holds
no assets.

The engines read resolved tokens for their style mode through
[Swift-DiagramKit](https://github.com/ThorFuchs/Swift-DiagramKit).
[Swift-Graphics-Design](https://github.com/ThorFuchs/Swift-Graphics-Design)
is the specimen engine that shows the tokens.

## Place in the dependency graph

```
Swift-Fonts ─→ Swift-Typography ─┐
               Swift-Color ──────┴→ Swift-DesignTokens → Swift-DiagramKit → engines → Swift-Diagrams
```

## Resolver

```swift
import DesignTokens

let theme = try DTCGResolver.candidate().resolve(context: ["theme": "midnight"])
let roles = try StyleBindings.candidate()
theme.color(roles.roleBindings["background"]!)   // #222D36
roles.categoricalPalette(in: theme)               // three colours, in order
```

| Type | Purpose |
|---|---|
| `DTCGResolver` | Bounded DTCG 2025.10 resolver: sets, modifiers, aliases, type checks |
| `Theme` | Resolved values by `TokenPath` |
| `TokenValue` | Colour, dimension, number, font, paint, font family, weight, stroke style, typography |
| `StyleBindings` | Style roles shared by all engines and the categorical palette order |
| `JSONValue` | Open JSON for token documents, also used by the catalogue in Swift-Diagrams |

The resolver supports local `#/sets/…` and `#/modifiers/…` references,
explicit `$type` on every token, type-preserving overrides and `{alias}`
values with cycle and type checks. It rejects anything else rather than
approximating it.

The bundled candidate themes (`editorial`, `midnight`) come from the X07B
style spike of the VizDocs catalogue. They are candidates, not a curated
release.

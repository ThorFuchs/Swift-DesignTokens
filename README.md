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

## Status

Scaffold: `TokenPath`, `TokenValue` (colour, dimension, number, font, paint)
and `Theme`. The DTCG resolver follows.

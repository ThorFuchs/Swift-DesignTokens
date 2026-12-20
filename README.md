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

## Font bindings (CT-D01 candidate)

A typography token keeps its DTCG `fontFamily` display label as written. Which
font a role uses is a separate, typed binding in a sidecar next to the resolver
document: token path → Swift-Fonts selector or family ID plus the true slope.
Weight and size come from the token. Resolution goes through Swift-Typography's
public `FaceResolver`, which validates against the Swift-Fonts runtime projection;
this package holds no font list, path or platform family lookup.

```swift
import DesignTokens
import Typography

let theme = try DTCGResolver.typographyCandidate().resolve()
let body = try theme.resolveTypography("font.body", bindings: .candidate(), resolver: .bundled())
body.face.faceID      // "source-sans-3/regular", exact SHA-256 in body.face.sha256
body.sizePoints       // 12: 16 CSS px converted once by Typography
body.lineHeightPoints // 15: token line height × size
```

`ct-d01-font-bindings.json` binds `font.body` and `font.emphasis` (italic) to
`sans.source` and `font.code` to `mono.default`. Unbound roles, unknown,
catalogue-only or source-only families, missing styles and wrong resource kinds
are distinct `TypographyResolutionError`s; no other face is tried. The historical
X07B resolver (`Liberation Sans`) is unchanged and has no binding. Candidate
only: the default theme is not switched, and Typography is pinned by revision
until the Fonts → Typography release train.

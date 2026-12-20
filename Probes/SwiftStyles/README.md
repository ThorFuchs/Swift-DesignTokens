# Swift-Styles product cut: SwiftPM probe

This is a disposable experiment for issue #7. It models a portable token reader, a `DesignTokens` compatibility facade behind a default-off trait `FontResolution`, `DocumentStyles` and the `DocumentStyleTokens` adapter. It then builds four isolated client graphs against that package. Nothing here changes the root `Package.swift`, its pins, the published `DesignTokens` product or any tools floor.

Recorded on Linux x86_64 with Swift 6.4.2, using `-j 2`. Every client starts from a fresh `.build`, a fresh resolution and `--disable-dependency-cache`. Raw outputs are in [`results/`](results).

```sh
./run.sh                      # everything (about 5 min on 2 jobs)
./run.sh 2-TokenReader        # one client
```

## Layout

| Path | What it is |
|---|---|
| `Styles/` | The probe package, at swift-tools **6.1**. It has products `DesignTokensCore`, `DesignTokens`, `DocumentStyles` and `DocumentStyleTokens`, and the trait `FontResolution` (default off). |
| `Styles/Sources/DesignTokensCore` | The portable DTCG reader. It holds the **one** resolver. `TokenPath`, `TypographyStyle`, `StrokeStyle`, `JSONValue` and `StyleBindings` moved here from main c8b2f10 unchanged. The resolver yields `PortableTokenValue`/`PortableTheme`, which have no `.font` case. Its only dependency is Swift-Color. |
| `Styles/Sources/DesignTokens` | The facade. It always does `@_exported import DesignTokensCore`. With `FontResolution` it also gets main's `TokenValue` and `Theme` verbatim (same cases, same order, synthesized `Codable`) and `resolve(context:) -> Theme`, implemented as `Theme(resolvePortable(context:))`. It also gets PR #6's `FontBindings`/`resolveTypography`: a typed `FontQuery` plus slope, with weight and size taken from the token. |
| `Styles/Sources/DocumentStyles` | The **real** DocumentStyles sources and tests, unchanged from public Swift-DocStudio 4b0fbc6. `fetch-document-styles.sh` fetches them and `document-styles.sha256` pins them. They are not committed. |
| `Styles/Sources/DocumentStyleTokens` | The only place where token paths meet `DocumentStyleRole`. It turns portable typography tokens into a `DocumentStyleOverrides` patch (family display name, px size) and returns typed errors on conflicts. |
| `Baseline/` | The control client at tools **6.0**. It uses the published `DesignTokens` at main c8b2f10 and writes `Golden/main-c8b2f10.txt`. |
| `Golden/GoldenSamples.swift` | One sample file, compiled unchanged against main (Baseline) and against the facade (Styles tests, client 3). |
| `Clients/1-4` | The client graphs described below. `5-Tagged` builds scratch Git repos inside `run.sh`. |

Stubs and stand-ins: none in the compiled graphs. Swift-Color 0.1.1, Swift-Typography 65d86b5 (the PR #6 pin), Swift-Fonts 3c2d246 and swift-crypto 5.4.0 are real remote dependencies. The only stand-in is the resolution-only `mixed-semver` case in `5-Tagged`, where Typography is required as `from: "0.1.1"` and nothing is compiled.

## Results

"Fetched" means the entries of `.build/checkouts` and `.build/repositories`. "Built" means the build intermediates `*-t.build`, excluding test bundles. "Loaded modules" comes from the compiler's `*-primary-emit-module.d` and excludes the standard library and Foundation.

| Client | Manifest | Fetched | Built targets | Tests | Build |
|---|---|---|---|---|---|
| 0 Baseline: published DesignTokens at main | 6.0 | Swift-DesignTokens, Swift-Color, Swift-Typography 0.1.1, Swift-Fonts 0.2.0 | 5 (DesignTokens, ColorKit, Paint, Typography, Fonts) | golden written, `cmp` equal | 8 s |
| 1 DocumentStyles only | 6.0 | **Swift-Color** (fetched, not built) | 2: DocumentStyles, ModelClient | 2 passed | 9 s |
| 2 DesignTokensCore + DocumentStyleTokens | 6.0 | Swift-Color | 6: DocumentStyles, DesignTokensCore, DocumentStyleTokens, ColorKit, Paint, client | 3 passed | 11 s |
| 3 DesignTokens with `FontResolution` | 6.1 | Swift-Color, Swift-Typography, Swift-Fonts, swift-crypto, swift-asn1 | 14 (adds Typography ×3, Fonts, swift-crypto ×5) | 5 passed, including byte-identical golden | 60 s |
| 4 Mixed: root with default traits, a dependency with `FontResolution` | 6.1 | as client 3 | 17: as client 3 plus DocumentStyles, ModelOnly, Renderer, FontIntegration | 2 passed, after the root restated the trait (see below) | 63 s |
| Styles package itself | 6.1 | default: Swift-Color. FontResolution: as client 3 | n/a | default **49**. FontResolution **57** (41 DocumentStyles, 5 core, 3 adapter, 3 golden, 5 PR #6 font bindings) | |

Loaded modules per Styles target (`results/*/module-imports.txt`):

- `DocumentStyles`: none, in every graph including client 4, where Typography, Fonts and Crypto are in the same build.
- `DocumentStyleTokens`: DocumentStyles, DesignTokensCore, ColorKit and Paint.
- `DesignTokensCore`: ColorKit and Paint.
- `DesignTokens` (trait on): DesignTokensCore, ColorKit, Paint, Typography, TypographyDigest, TypographyOpenTypeCore, Fonts, Crypto and CryptoBoringWrapper.
- `ModelOnly` (client 4): DocumentStyles only.

The assertions in `run.sh` fail the run in two cases. Clients 1 and 2 fail if they fetch `swift-fonts`, `swift-typography`, `swift-crypto`, `swift-asn1`, a DiagramKit package or a UI package. Client 4 fails if `DocumentStyles` or `ModelOnly` loads any of those modules.

### Golden encoding

`Golden/main-c8b2f10.txt` has 120 lines covering:

- every `TokenValue` case, including `.font(FontReference)` with default and explicit weight/italic, and three `Paint` cases;
- a `Theme`;
- a `TokenPath`;
- all 104 resolved values of the X07B candidate (52 per context).

The facade reproduces the file byte for byte, both in the Styles tests and in client 3. Example:

```json
{"name":"editorial","values":["font.body",{"font":{"_0":{"family":"inter","italic":false,"weight":400}}}]}
```

The comparison uses `.sortedKeys`. Unsorted `JSONEncoder` output on Linux changes key order between runs, already on main. Three runs of Baseline gave three different hashes, so unsorted bytes are not a usable contract. `Paint.tile` is not sampled.

### Trait unification and resolution (SwiftPM 6.4.2)

| Graph | Result |
|---|---|
| Styles as a path dependency, default traits | Typography/Fonts not fetched |
| Styles as a path dependency, root enables `FontResolution` | resolves, builds, tests pass (client 3) |
| Path dependency. Root depends on Styles with default traits, and a dependency enables `FontResolution` (**transitive only**) | **fails**: `exhausted attempts to resolve the dependencies graph … 'swift-typography' unresolved` |
| Same, but only via the dependency (root has no direct Styles edge) | resolves |
| Same failure with Styles on a Git `branch:`, and with Typography required by version | fails, so the failure is not caused by the revision pin |
| Styles tagged `1.0.0` (Git), default traits | resolves; fetches Styles and Swift-Color (`5-Tagged`) |
| Styles tagged `1.0.0`, `FontResolution` on | **fails**: `package 'styles' is required using a stable-version but 'styles' depends on an unstable-version package 'swift-typography'` |
| Styles tagged `1.0.0` with Typography by version, transitive mixed graph | resolves. Unification works and fetches Typography and Fonts (`mixed-semver`, resolution only) |

Client 4 therefore records the failing transitive attempt in `results/4-Mixed/transitive.txt`. It is then built with `PROBE_ROOT_ENABLES_FONTRESOLUTION=1`, so the root restates the trait.

### Other findings

- **Unconditional package dependencies are fetched for every client.** SwiftPM fetches Swift-Color even for client 1, which uses only `DocumentStyles`. It is not built. Only trait-gated edges stay unfetched.
  - The ADR allows Color for model clients.
  - If a pure DocumentStyles client must fetch nothing, the Color edge needs its own trait. With a default-on trait, such clients would then have to declare `traits: []`.
- **Tools floor.** `Styles` needs swift-tools 6.1, because `traits:` and `.when(traits:)` are PackageDescription 6.1.
  - Clients that only use default traits can keep a 6.0 manifest (clients 1 and 2), but they need a ≥ 6.1 toolchain to read the Styles manifest.
  - Enabling a trait needs a 6.1 client manifest (clients 3 and 4).
  - The Baseline control (6.0 manifest) keeps working against the published package.
- **Linux backend.** The `FontResolution` graphs build swift-crypto (BoringSSL, 5 targets) for `TypographyDigest`. They also need `pkg-config`, `libharfbuzz-dev` and `libfreetype-dev`. The portable graphs need none of these.
- **Source compatibility of the facade (trait on).**
  - Main's `ThemeTests` and `DTCGResolverTests` spellings compile unchanged.
  - Module-qualified names such as `DesignTokens.TokenPath` and `DesignTokens.DTCGResolver` still resolve through the re-export.
  - PR #6's `FontBindingTests` pass unchanged.
- **Breaks to plan for.**
  - Without the trait, `import DesignTokens` has no `TokenValue`, `Theme` or `resolve(context:)`. This is a compile error, never a different meaning.
  - `@testable import DesignTokens` no longer reaches the resolver internals.
  - The X07B resources move to the `DesignTokensCore` bundle. The public loaders are unchanged.
  - `StyleBindings.value(of:in:)` now has a portable overload next to the `Theme` one.
- **Adapter.** `DocumentStyleTokens` refuses to pick a value when two roles share one theme resource with different token values. For example, built-in themes size body and code blocks from `scale/body`, while the candidate tokens give 16 px and 14 px. The adapter then throws `conflictingResource("scale/body")`.

## Migration recommendation

1. **Keep the published line as is.** The `Swift-DesignTokens` tags, the tools 6.0 floor and the current pins stay. 6.0 consumers stay there until their own switch is tested. The Baseline control shows that this line keeps resolving.
2. **Release Swift-Typography with `FaceResolver` under a semver tag first.** Without one, a tagged Styles release cannot offer `FontResolution` to version-based consumers (`5-Tagged`).
3. **Create the Styles line with a 6.1 floor** and this cut:
   - `DesignTokensCore` holds the one resolver;
   - the `DesignTokens` facade keeps the published API behind `FontResolution` (default off);
   - `DocumentStyles` has no dependencies;
   - `DocumentStyleTokens` is the adapter.

   CI should run `swift test` with default traits and with `--traits FontResolution`, the golden comparison, and the portable-client fetch assertions from `run.sh`.
4. **Migrate consumers by graph.**
   - Model and reader consumers move to `DocumentStyles`, `DesignTokensCore` or `DocumentStyleTokens` without traits. They can keep 6.0 manifests on a ≥ 6.1 toolchain.
   - Consumers of `TokenValue.font`, `Theme` or `resolve(context:)` raise their manifest to 6.1 and enable `FontResolution` explicitly.
   - Root packages (apps) that also depend on Styles directly should restate `FontResolution` themselves, until the transitive case resolves on the oldest supported SwiftPM with the released tags.
5. **Switch package identities together.** No build may contain the old and the new provider of a module named `DesignTokens`. Change the facade API only after the published types have been migrated.

## Open (HOLD)

- A Swift-Typography semver release containing `FaceResolver` (blocks step 2). PR #6 is not merged. The probe uses its content at 9ab3771.
- The transitive trait failure with unversioned Styles on SwiftPM 6.4.2 needs a minimal upstream reproduction, and re-checking with the real tags once they exist.
- Only Swift 6.4.2 on Linux was tested. Still untested:
  - Swift 6.1–6.3 toolchains;
  - Xcode floors: Swift 6.1 corresponds to Xcode 16.3, and enabling a trait for a package from an Xcode project was not checked;
  - Apple-platform builds;
  - Windows and WASI.
- DocumentStyles is at tools 6.2 in Swift-DocStudio. Here it compiled under a 6.1 manifest with the 6.4.2 compiler only.
- Whether Swift-Color should get its own trait so a pure DocumentStyles client fetches nothing.

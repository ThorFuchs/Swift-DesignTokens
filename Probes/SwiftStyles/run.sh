#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Reproduces the Swift-Styles probe: every client from a fresh .build, a fresh
# resolution and no shared dependency cache. Writes results/<client>/.
#   ./run.sh                 all clients
#   ./run.sh 2-TokenReader   one client
# Needs Swift >= 6.1 (6.4.2 recorded) and network access to github.com.
# On Linux the FontResolution clients need pkg-config, libfreetype-dev, libharfbuzz-dev.
set -euo pipefail
cd "$(dirname "$0")"
PROBE="$PWD"
./fetch-document-styles.sh
JOBS="${JOBS:-2}"
CLIENTS=("${@:-S-Styles 0-Baseline 1-DocumentStyles 2-TokenReader 3-FontResolution 4-Mixed 5-Tagged}")
read -r -a CLIENTS <<< "${CLIENTS[*]}"
FORBIDDEN_MODEL='swift-fonts|swift-typography|swift-diagramkit|swift-crypto|swift-asn1|ui'
SWIFTPM_FLAGS=(--disable-dependency-cache)

dir_of() { case "$1" in 0-Baseline) echo "$PROBE/Baseline" ;; *) echo "$PROBE/Clients/$1" ;; esac; }

# 5-Tagged: Styles as a version-tagged Git dependency (1.0.0 in a scratch repo), as a
# release would be consumed. Default traits must resolve; FontResolution is expected to
# fail while Swift-Typography is only reachable through a revision pin.
tagged() {
    local out="$PROBE/results/5-Tagged" work; work="$(mktemp -d)"
    rm -rf "$out"; mkdir -p "$out"
    cp -R "$PROBE/Styles" "$work/Styles"; rm -rf "$work/Styles/.build"
    (cd "$work/Styles" && git init -q && git add -A && git -c user.name=probe -c user.email=probe@invalid commit -qm probe && git tag 1.0.0)
    for variant in default FontResolution; do
        mkdir -p "$work/$variant/Sources/C"; echo "import DocumentStyles" > "$work/$variant/Sources/C/C.swift"
        local traits="" product="DocumentStyles"
        [ "$variant" = FontResolution ] && traits=', traits: ["FontResolution"]' && product="DesignTokens" \
            && echo "import DesignTokens" > "$work/$variant/Sources/C/C.swift"
        cat > "$work/$variant/Package.swift" <<MANIFEST
// swift-tools-version: 6.1
import PackageDescription
let package = Package(name: "C", platforms: [.macOS(.v15)],
    dependencies: [.package(url: "$work/Styles", from: "1.0.0"$traits)],
    targets: [.target(name: "C", dependencies: [.product(name: "$product", package: "Styles")])])
MANIFEST
        if (cd "$work/$variant" && swift package "${SWIFTPM_FLAGS[@]}" resolve > "$out/$variant.log" 2>&1); then
            echo "$variant: resolved; checkouts: $(ls "$work/$variant/.build/checkouts" | tr '\n' ' ')" >> "$out/summary.txt"
        else
            echo "$variant: FAILED: $(grep -o "package 'styles' is required using a stable-version.*" "$out/$variant.log")" >> "$out/summary.txt"
        fi
        sed -i.bak "s#$work#<scratch>#g" "$out/$variant.log" && rm "$out/$variant.log.bak"
    done
    # Mixed transitive graph on tagged Styles. Resolution only: Swift-Typography is required
    # by version (0.1.1, the newest tag) as a stand-in for a future FaceResolver release, so
    # the FontResolution sources would not compile against it.
    cp -R "$work/Styles" "$work/StylesSemver"; rm -rf "$work/StylesSemver/.git"
    sed -i.bak 's#revision: "65d86b515fd4461f658757a0da6f73ff8c0497b3"#from: "0.1.1"#' "$work/StylesSemver/Package.swift"
    rm "$work/StylesSemver/Package.swift.bak"
    (cd "$work/StylesSemver" && git init -q && git add -A && git -c user.name=probe -c user.email=probe@invalid commit -qm probe && git tag 1.0.0)
    mkdir -p "$work/mixed/Integ/Sources/Integ" "$work/mixed/Sources/C"
    echo "import DesignTokens" > "$work/mixed/Integ/Sources/Integ/Integ.swift"; echo "import DocumentStyles" > "$work/mixed/Sources/C/C.swift"
    cat > "$work/mixed/Integ/Package.swift" <<MANIFEST
// swift-tools-version: 6.1
import PackageDescription
let package = Package(name: "Integ", platforms: [.macOS(.v15)], products: [.library(name: "Integ", targets: ["Integ"])],
    dependencies: [.package(url: "$work/StylesSemver", from: "1.0.0", traits: ["FontResolution"])],
    targets: [.target(name: "Integ", dependencies: [.product(name: "DesignTokens", package: "StylesSemver")])])
MANIFEST
    cat > "$work/mixed/Package.swift" <<MANIFEST
// swift-tools-version: 6.1
import PackageDescription
let package = Package(name: "C", platforms: [.macOS(.v15)],
    dependencies: [.package(url: "$work/StylesSemver", from: "1.0.0"), .package(path: "Integ")],
    targets: [.target(name: "C", dependencies: [.product(name: "DocumentStyles", package: "StylesSemver"),
                                                .product(name: "Integ", package: "Integ")])])
MANIFEST
    if (cd "$work/mixed" && swift package "${SWIFTPM_FLAGS[@]}" resolve > "$out/mixed-semver.log" 2>&1); then
        echo "mixed-semver: resolved; checkouts: $(ls "$work/mixed/.build/checkouts" | tr '\n' ' ')" >> "$out/summary.txt"
    else
        echo "mixed-semver: FAILED" >> "$out/summary.txt"
    fi
    sed -i.bak "s#$work#<scratch>#g" "$out/mixed-semver.log" && rm "$out/mixed-semver.log.bak"
    cat "$out/summary.txt"
    grep -q "^default: resolved" "$out/summary.txt" || { echo "FAIL tagged default"; exit 1; }
}

# S-Styles: the probe package's own tests, default traits and FontResolution.
styles() {
    local out="$PROBE/results/S-Styles"
    rm -rf "$out" "$PROBE/Styles/.build" "$PROBE/Styles/Package.resolved"; mkdir -p "$out"
    (cd "$PROBE/Styles"
     for traits in default FontResolution; do
         local flags=(); [ "$traits" = FontResolution ] && flags=(--traits FontResolution)
         swift test "${SWIFTPM_FLAGS[@]}" -j "$JOBS" "${flags[@]}" > "$TMPDIR/test-styles-$traits.log" 2>&1 \
             || { tail -40 "$TMPDIR/test-styles-$traits.log"; exit 1; }
         echo "$traits: $(grep -o 'Test run with [0-9]* tests' "$TMPDIR/test-styles-$traits.log" | awk '{s+=$4} END {print s+0}') tests;" \
              "checkouts: $(ls .build/checkouts | tr '\n' ' ')" >> "$out/summary.txt"
     done)
    cat "$out/summary.txt"
}

for client in "${CLIENTS[@]}"; do
    if [ "$client" = 5-Tagged ]; then echo "== $client"; tagged; continue; fi
    if [ "$client" = S-Styles ]; then echo "== $client"; styles; continue; fi
    src="$(dir_of "$client")"; out="$PROBE/results/$client"
    echo "== $client"
    rm -rf "$src/.build" "$src/Package.resolved" "$src/FontIntegration/.build" "$out"
    mkdir -p "$out"
    (cd "$src"
     swift --version 2>&1 | head -1 > "$out/toolchain.txt"
     head -1 Package.swift >> "$out/toolchain.txt"
     if [ "$client" = 4-Mixed ]; then
         # Transitive only: the root keeps default traits, FontIntegration enables FontResolution.
         if PROBE_ROOT_ENABLES_FONTRESOLUTION=0 swift package "${SWIFTPM_FLAGS[@]}" resolve > "$out/transitive-resolve.log" 2>&1
         then echo "transitive: resolved" > "$out/transitive.txt"
         else echo "transitive: FAILED: $(grep -A1 'error:' "$out/transitive-resolve.log" | tr '\n' ' ')" > "$out/transitive.txt"; fi
         echo "checkouts after transitive attempt: $(ls .build/checkouts 2>/dev/null | tr '\n' ' ')" >> "$out/transitive.txt"
         rm -rf .build Package.resolved FontIntegration/.build
         export PROBE_ROOT_ENABLES_FONTRESOLUTION=1
     fi
     swift package "${SWIFTPM_FLAGS[@]}" resolve > "$out/resolve.log" 2>&1
     swift package "${SWIFTPM_FLAGS[@]}" show-dependencies --format json > "$out/show-dependencies.json"
     ls .build/checkouts > "$out/checkouts.txt" 2>/dev/null || true
     ls .build/repositories | sed 's/-[0-9a-f]\{8\}$//' > "$out/repositories.txt" 2>/dev/null || true
     cp Package.resolved "$out/Package.resolved" 2>/dev/null || echo "(no remote pins)" > "$out/Package.resolved"
     start=$(date +%s)
     swift build "${SWIFTPM_FLAGS[@]}" --build-tests -v -j "$JOBS" > "$TMPDIR/build-$client.log" 2>&1 \
         || { tail -40 "$TMPDIR/build-$client.log"; exit 1; }
     echo "build seconds: $(( $(date +%s) - start ))" > "$out/build-time.txt"
     # Built targets, per package, from the build system's intermediates.
     (cd .build/out/Intermediates.noindex
      for pkg in *.build; do
          for t in "$pkg"/Debug-*/*-t.build; do [ -d "$t" ] && echo "${pkg%.build}: $(basename "$t" -t.build)"; done
      done) | sort > "$out/built-targets.txt"
     # Which modules each source module of the Styles package actually imported.
     for target in DocumentStyles DocumentStyleTokens DesignTokensCore DesignTokens ModelOnly; do
         d=$(find .build/out/Intermediates.noindex -path "*/$target-t.build/*" -name "$target-primary-emit-module.d" | head -1)
         [ -n "$d" ] || continue
         echo "$target: $(grep -oE '/[A-Za-z_][A-Za-z0-9_]*\.swiftmodule' "$d" | sed 's#^/##; s/\.swiftmodule$//' | sort -u \
             | grep -Ev '^(Swift|_.*|Concurrency|Dispatch|Foundation.*|Glibc|Observation|StringProcessing|SwiftOnoneSupport|Synchronization|Distributed|RegexBuilder|Android|Musl|Darwin|Testing|CoreFoundation|SwiftGlibc|SwiftShims|libc|XCTest)$' \
             | grep -vx "$target" | tr '\n' ' ')" >> "$out/module-imports.txt"
     done
     if [ -d Tests ]; then
         swift test "${SWIFTPM_FLAGS[@]}" --skip-build -j "$JOBS" > "$TMPDIR/test-$client.log" 2>&1 \
             || { tail -40 "$TMPDIR/test-$client.log"; exit 1; }
     else : > "$TMPDIR/test-$client.log"; fi
     grep -E "Test run with|✘|identity prefixes" "$TMPDIR/test-$client.log" > "$out/tests.txt" || true
     [ -x .build/debug/BaselineGolden ] && .build/debug/BaselineGolden > "$out/golden.txt" || true)
    # Assertions.
    case "$client" in
        1-DocumentStyles|2-TokenReader)
            if grep -Eiq "^($FORBIDDEN_MODEL)$" "$out/checkouts.txt" "$out/repositories.txt"; then
                echo "FAIL $client fetched a font, typography or UI package"; exit 1; fi ;;
        4-Mixed)
            grep -q "^DocumentStyles: *$" "$out/module-imports.txt" || { echo "FAIL DocumentStyles imported a module"; exit 1; }
            grep -q "^ModelOnly: DocumentStyles *$" "$out/module-imports.txt" || { echo "FAIL ModelOnly imports"; exit 1; } ;;
    esac
    # Keep machine paths out of the recorded results.
    for f in "$out"/*; do sed -i.bak "s#$PROBE#<probe>#g" "$f" && rm "$f.bak"; done
    if [ "$client" = 0-Baseline ]; then cmp "$out/golden.txt" "$PROBE/Golden/main-c8b2f10.txt"; fi
    echo "   checkouts: $(tr '\n' ' ' < "$out/checkouts.txt")"
    echo "   tests: $(grep -c . "$out/tests.txt") lines; $(grep -o 'Test run with [0-9]* tests' "$out/tests.txt" | awk '{s+=$4} END {print s+0}') tests"
done

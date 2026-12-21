# Reusing the TypeScript matcher in a native iOS (then Android) app

Scope: how a SwiftUI iOS app, and later a Kotlin Android app, should get the matcher in `packages/shared/src/` (tokenizer, normalize, numberWords, transcriptBuffer, outline, types, matcher/*). Researched 2026-12-21.

**Own benchmark (not from a source).** I bundled the real matcher with esbuild and ran it from Swift through JavaScriptCore on this Mac (Apple M4, macOS 26.7.3, Swift 6.4.4). The run fed it seeded simulator sessions (`simulateReading`, 8% misrecognized words, 5% fillers) one event per call. The sources are in `research_notes/Native iOS teleprompter speech app/matcher_bench/` (`entry.ts`, `bench.swift`, `node_bench.mjs`, `jitcheck.swift`). These are desktop numbers, not iPhone numbers.

## Q1. Option 1: run the TypeScript bundle in JavaScriptCore (iOS) or a JS engine (Android). Cost per call, startup, memory, bridging, debugging, App Store

### Takeaway
JavaScriptCore inside an iOS app runs without a JIT. Even so, the matcher is light: the measured bridge cost is about 1 µs per call, and one `update` costs about 0.2–0.3 ms on a talk-length script. That is well inside the 100–300 ms gap between events. The weak spot is rare spikes on very long scripts: up to about 25 ms at 2,570 words and up to about 200 ms at 10,280 words. On Android, the Jetpack engine runs out of process and is async only, so it is a weaker fit.

### Cited Findings
- JSC uses a JIT on macOS and in iOS browsers, but "for security reasons that's disabled when we use JSC inside iOS apps". On a desktop JS benchmark, turning the JIT off cost 7.5x (10.95 → 1.47 runs/s), compared with 3.6x for V8 `--jitless`. The same post says QuickJS ran at "slightly less than half" the speed of JIT-less JSC, and that JSC adds 0 MB to an app because it ships with the OS — [To JSC or not to JSC (2020)](https://dev.to/alastaircoote/to-jsc-or-not-to-jsc-running-javascript-on-ios-in-2020-44ba)
- Lucid shipped shared JS core logic (merging documents) through JavaScriptCore on iOS. Large merges took 10–30 s because JSC runs in the app process without a JIT. They moved the work to WKWebView, which runs out of process with a JIT, and got a 10–15x speed-up. In exchange they lost JSValue's rich type bridging and had to use async callbacks — [Lucid: JavaScriptCore 10 months later](https://lucid.co/techblog/2019/01/03/javascriptcore-10-months-later)
- Another production team got around JSC speed limits by spreading work over several workers, each with its own JSContext — [Using JavaScriptCore in a Production iOS App](https://medium.com/social-tables-tech/f09cfcd91fd6)
- Creating a JSContext took about 12–16 ms on an iPhone X running iOS 11.2, which is why WebKit caches one — [WebKit bug 184015](https://bugs.webkit.org/show_bug.cgi?id=184015)
- Debugging: a JSContext can be opened in Safari Web Inspector, including on a device, once `isInspectable = true` is set. This works for apps built with the iOS 16.4 SDK or later, and the default is `false` — [WebKit blog: Enabling the inspection of web content in apps](https://webkit.org/blog/13936/enabling-the-inspection-of-web-content-in-apps/)
- App Store: guideline 2.5.2 bans downloading or running code "which introduces or changes features or functionality of the app". JS that ships inside the reviewed bundle is not downloaded code, and JavaScriptCore is a public framework. Guideline 4.7.2 bans exposing native APIs to software that is not embedded in the binary — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/). The fetch tool's summary interpreted this as "bundled JSC is allowed". The guidelines do not name JavaScriptCore.
- Android `androidx.javascriptengine`: stable 1.1.1 (Sep 23, 2026) and 1.2.0-alpha01 (Nov 18, 2026). 1.1.0-alpha02 added message ports, described as "symmetric, flexible, and low-overhead communication" for strings and ArrayBuffers — [JavaScriptEngine releases](https://developer.android.com/jetpack/androidx/releases/javascriptengine)
- `androidx.javascriptengine` runs all JS "in a separate sandboxed process". It needs API 26+ and a WebView that supports it (`isSupported()` must be checked). Evaluation is async (`ListenableFuture<String>`), results must be JS strings, data otherwise goes over Binder with its transaction size limits, the sandbox is "fairly expensive" to allocate, and only one is allowed per app — [JavaScript evaluation guide](https://developer.android.com/develop/ui/views/layout/webapps/jsengine)
- For size: J2V8 (V8 on Android) adds about 7.5 MB and QuickJS about 200 KB — [To JSC or not to JSC](https://dev.to/alastaircoote/to-jsc-or-not-to-jsc-running-javascript-on-ios-in-2020-44ba)

### Own measurements (estimates for iPhone, measured on M4 Mac)
- **The run was JIT-less, which matches the iOS app setting.** A 30M-iteration hot loop took 660 ms in JSContext, 638 ms with `JSC_useJIT=false`, 94 ms in Node with its JIT, and 250 ms in Node `--jitless`. This standalone binary therefore ran JSC without a JIT either way. I did not find out why macOS denied it the JIT.
- **Bundle:** esbuild IIFE, minified, 24 KB (9.5 KB gzipped). zod is not included, because the entry imports only the matcher modules and not `protocol.ts`.
- **Startup:** 2 ms to create the context and evaluate the bundle when warm. The first cold run took 53 ms, mostly loading the framework. The context added about 3.6 MB RSS. Parsing the script and building the context (`load`) took 2–7 ms at 257 words, 8 ms at 2,570 words and 40 ms at 10,280 words.
- **Bridge cost:** a no-op `invokeMethod` with a string in and a string out took about 0.001 ms per call (mean of 10,000 calls).
- **`update` per event through the bridge, JIT-less JSC:**

| Script | Events | Mean | p50 | p95 | Max |
|---|---|---|---|---|---|
| 257 words | 141 | 0.25 ms | 0.22 | 0.30 | 2.4 |
| 2,570 words | 1,429 | 0.27 ms | 0.20 | 0.26 | 26 |
| 10,280 words | 5,692 | 0.56 ms | 0.20 | 0.64 | 203 |

- **Same events in Node:** with the JIT, mean 0.030 ms and max 3.2 ms (2,570 words), and mean 0.046 ms and max 21 ms (10,280 words). With `--jitless`, mean 0.24 ms and max 23 ms, and mean 0.42 ms and max 95 ms. So JIT-less JSC is about the speed of jitless V8. A compiled port should land near the JIT numbers, or better (estimate).
- Passing events as a JSON string or as a Swift dictionary turned into a JSValue made no measurable difference (0.27 vs 0.29 ms mean).
- All three runs ended on the last token with `status: tracking`, so the bundled matcher behaves the same under JSC as under Node.

### Inferences
- The Lucid failure mode (heavy compute without a JIT) does not apply to normal scripts. A 10–20 minute talk (about 1,500–3,000 words) costs about 0.3 ms per event, which is under 0.3% of one core at 100–300 ms cadence. The 25–200 ms spikes on long scripts (probably the whole-script far search) mean `update` should run on one serial background queue or actor, not the main thread. Interims should be coalesced (latest wins), but every final must be delivered, because the transcript buffer needs all of them.
- The Swift surface is small: `load(script) → tokens/paragraphs/bullets`, `update(event) → {confirmed, tentative, status, jumpSuggestion, decision}`, `reposition`, `start`, `pause`, `stop`, `markDisconnected`. That is about 8 calls with Codable mirror types on the Swift side. The cost is that the typed boundary is hand-written and only checked at runtime.
- On Android, `androidx.javascriptengine` adds an IPC hop and a future per event. That is probably fine at 3–10 events per second, but it has not been measured. An in-process QuickJS binding would match the iOS model more closely, but it is a third-party dependency.

### Gaps
- No public measurement of `JSContext` per-call overhead on an iPhone. The only numbers are my M4 runs. The iPhone 18 Pro Max chip is likely in the same class for single-thread speed, but that is an estimate and should be re-run on the device.
- No measured latency per call for `androidx.javascriptengine` or the newer message ports.
- I did not find a 2026 source confirming that JSContext in third-party iOS apps is still JIT-less. The 2020 and 2019 sources say so, and my own Mac run was JIT-less as well.

## Q2. Option 2: hand-port to Swift (later Kotlin), with the TS as reference and shared JSON golden fixtures

### Takeaway
About 1,860 lines of non-test TS need porting. The code is easy to port: plain functions, immutable state, no sorting, and no dependence on Map iteration order. The real traps are string semantics. JS offsets and lengths count UTF-16 code units, while Swift counts grapheme clusters. JS `\s` and `\p{L}` regex classes also need care. With golden fixtures generated from the TS, drift is caught automatically, but every future matcher change must be made twice (three times once Android exists).

### Cited Findings
- No external source covers this specific port. The findings below come from reading the repo.

### Inferences (estimates from reading the code)
- **Size:** tracker 596, config 216, align 214, outline (matcher) 213, transcriptBuffer 140, numberWords 129, context 103, tokenizer 73, outline 62, normalize 58, types 53. Total about 1,857 lines. The simulator (200 lines) and `protocol.ts`, the only zod user, do not need porting. The simulator's output becomes fixtures instead.
- **Effort estimate:** 1–2 days for an AI-assisted first port. Add 2–3 days to build the fixture exporter and Swift test runner and to chase small divergences. After that, each matcher change costs one extra port and one fixture regeneration.
- **Language fit:** state updates use `{...state, x}` spreads, which map directly onto Swift structs (value types) and Kotlin `data class.copy()`. The `kind` unions and `const enum Op` map to Swift enums. `ctx.fuzzyCache` is the only mutable piece; in Swift it fits a class-owned cache or `inout`.
- **Pitfalls specific to this code:**
  1. **UTF-16 offsets.** `ScriptToken.startOffset/endOffset` and `source.slice(...)` count UTF-16 units. Swift must use `String.utf16` or NSString ranges, or the offsets the UI uses for highlighting will drift on emoji and accented text. Kotlin `String` is UTF-16, so it matches JS natively.
  2. **Lengths that feed scores.** `levenshtein` and `isFuzzy` use `a.length` and compare `a[i]` per UTF-16 unit, and the fuzzy thresholds depend on those lengths. A Swift port must run over `Array(s.utf16)` to give identical results on non-ASCII words.
  3. **Regex classes.** `EDGE_PUNCTUATION` uses `\p{L}\p{N}` with the `u` flag, and `split(/\s+/)`, `trimEnd()` and `\S+` use JS's own definition of whitespace (which includes U+00A0, U+FEFF and U+2028). Swift Regex, NSRegularExpression and `Character.isWhitespace` differ at the edges. The safest port uses explicit scalar sets.
  4. **Swift `String ==` uses canonical equivalence**, while JS compares code units. Input is NFC-normalized first, so this should not matter, but fixtures should include a decomposed-accent case.
  5. **Floating point.** `Math.log`, `exp` and `sqrt` feed the IDF and outline evidence scores. `sqrt` is exact everywhere, but `log` and `exp` can differ in the last bit between libms. Fixtures should assert decisions and cursors exactly, and scores only within a tolerance.
  6. **Numbers.** `Number(intPart)` and `Number.isSafeInteger` with a maximum of 999,999,999,999 fit in Int64. `toLocaleLowerCase('en')` maps to `lowercased()` in Swift and `lowercase()` in Kotlin.
- **Golden fixture design (estimate):** a Node script (or Vitest test) writes JSON into `packages/shared/fixtures/`:
  - (a) `parseScript` output for a set of tricky scripts (numbers, dashes, curly quotes, emoji, outlines);
  - (b) `normalizeSpokenText` cases;
  - (c) for every simulator scenario, the event list plus the expected `{confirmedTokenId, tentativeTokenId, status, jumpSuggestion, lastDecision.kind}` after each event.

  The Swift (and later Kotlin) tests replay the same files. CI regenerates the fixtures and fails if `git diff` is not clean, so the TS stays the single reference.

### Gaps
- No measurement of a Swift port's speed. It is expected to be near Node-with-JIT numbers or faster, but that is an unmeasured estimate.

## Q3. Option 3: Kotlin Multiplatform shared module used from Swift and Android

### Takeaway
Kotlin's Swift export reached Beta (Kotlin 2.5.0, docs updated 2 Dec 2026) and needs iOS 18+. It now covers sealed types, suspend functions and Flow. But KMP does not give one source of truth here: the web app stays TypeScript, so the project would have two matchers (TS and Kotlin) on day one, the same as a Swift port. KMP also puts a Kotlin toolchain in front of the iOS-first build.

### Cited Findings
- Swift export "is currently in Beta". It needs Kotlin 2.5.0+, Xcode 16+ and iOS 18+. It supports sealed hierarchies (via `sealedType()` for exhaustive switches), SwiftPM output, primitive nullability without boxing, suspend functions, and Flow → AsyncSequence. It cannot be called from Objective-C. Linking both Swift export and Objective-C interop into one target embeds two Kotlin runtimes. The page was last updated 2 Dec 2026 — [Kotlin docs: Swift export](https://kotlinlang.org/docs/native-swift-export.html)
- A July 2026 third-party post described Swift export as Alpha in Kotlin 2.4.0 and "not production-ready" — [youngju.dev](https://www.youngju.dev/blog/2026-07-16-kotlin-swift-export-alpha.en). This is superseded by the Beta label in the December official docs.
- JetBrains' 2025 roadmap aimed for a stable Swift export in 2026 — [KMP roadmap Aug 2025](https://blog.jetbrains.com/kotlin/2025/08/kmp-roadmap-aug-2025/). The official docs above still say Beta as of December 2026.
- JetBrains is dropping Swift language IDE support from the KMP plugin. Swift export is not affected — [JetBrains blog, Oct 2026](https://blog.jetbrains.com/kotlin/2026/10/discontinuing-swift-language-ide-support-in-the-kotlin-multiplatform-plugin/)
- SKIE, the Objective-C-path alternative, lags Kotlin releases. In September 2026 users were still asking when Kotlin 2.4.20 would be supported — [kotlinlang Slack](https://slack-chats.kotlinlang.org/t/34424949/any-word-on-when-skie-will-add-support-for-kotlin-2-4-20-off). Touchlab's stated policy is to support at least two Kotlin feature releases — [SKIE](https://skie.touchlab.co)
- Unicode regex classes such as `\p{L}` on Kotlin/Native are only confirmed by third parties. One Slack report says Unicode-aware classes failed on Native — [kregex feature table](https://klibs.io/project/bedshanty/kregex); [kotlinlang Slack](https://slack-chats.kotlinlang.org/t/526267/i-recently-found-that-regex-on-multiplatfrom-appears-to-be-u?t=v2)

### Inferences
- KMP pays off only when the Android app exists. It saves one port (Kotlin once instead of Swift plus Kotlin), but it costs Gradle and Kotlin/Native in the iOS build, a Beta interop layer, and iOS 18+. For an iOS-first app built by one developer, that cost arrives before the benefit does.
- The same golden fixtures would still be needed, because the TS web matcher stays the reference.
- A KMP port should avoid regex for letter and digit tests and use `Char.isLetterOrDigit()`. It also needs an `expect/actual` for NFC normalization, since I believe common Kotlin has no Normalizer (unverified, see Gaps).

### Gaps
- I could not confirm whether common Kotlin or Kotlin/Native offers Unicode NFC normalization in 2026.
- I found no SKIE release note for Kotlin 2.5.

## Q4. Option 4: other routes (TS-to-Swift transpilers, Static Hermes, WebAssembly in Swift)

### Takeaway
None of these is mature enough to bet a core feature on in December 2026. Static Hermes compiles typed JS to native code but turns TypeScript into Flow first, and its maintainers have not published a "ready" status. WasmKit is a real, maintained Wasm runtime in Swift (iOS 18+), but the matcher would first need compiling to Wasm, and TS has no direct, mature Wasm compiler.

### Cited Findings
- Static Hermes (`shermes`) compiles untyped and typed JS to native code, and typed code gives much better output. TypeScript is currently turned into Flow by an AST pass, which the maintainers call an implementation detail that may change — [Hermes static_h README](https://raw.githubusercontent.com/meta/hermes/static_h/README.md). The 2023 announcement said it was "not ready for general usage" — [Static Hermes announcement deck](https://speakerdeck.com/tmikov2023/static-hermes-react-native-eu-2023-announcement). I found no 2026 primary source that changes that status.
- WasmKit is a standalone Wasm runtime written in Swift, version 0.5.x. It supports iOS 18+ and Android API 30, has no Foundation dependency, and describes itself as "reasonably fast". Its README names no production users — [swiftwasm/WasmKit](https://github.com/swiftwasm/WasmKit)
- `androidx.javascriptengine` can also run Wasm passed in through `provideNamedData` — [JavaScript evaluation guide](https://developer.android.com/develop/ui/views/layout/webapps/jsengine)

### Inferences
- Running JS through Wasm (for example QuickJS compiled to Wasm inside WasmKit) would just be a slower Option 1. Compiling TS straight to Wasm (AssemblyScript is a different language) would mean rewriting the matcher anyway.
- I found no maintained TS-to-Swift transpiler worth considering. An AI-assisted hand port with golden fixtures is the practical version of transpiling.

### Gaps
- No 2026 primary source on Static Hermes production readiness or on standalone (non-React-Native) iOS embedding.
- No search done on specific TS→Swift transpiler projects.

## Q5. Keeping the matcher pure with one source of truth and shared tests; recommendation for iOS first, Android later, one developer with AI help

### Takeaway
**Pick: #1, ship the esbuild bundle in JavaScriptCore on iOS, and add golden fixtures from day one.** It is the only option that keeps exactly one matcher, and the measured cost (about 1 µs bridge, about 0.3 ms per update on talk-length scripts) is negligible. The runner-up is #2, a hand-port to Swift, which I rejected for now because it doubles the maintenance of the code that changes most. The same fixtures make #2 a safe fallback if on-device numbers or debugging disappoint. KMP (#3) and the others (#4) do not remove the TS copy the web needs.

### Cited Findings
- JSC: bundled JS is fine under guideline 2.5.2 as long as it ships in the reviewed binary — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- JSC: can be debugged in Safari Web Inspector on a device via `isInspectable` — [WebKit blog](https://webkit.org/blog/13936/enabling-the-inspection-of-web-content-in-apps/)
- Known JSC failure mode (heavy compute without a JIT) — [Lucid](https://lucid.co/techblog/2019/01/03/javascriptcore-10-months-later)
- Android's Jetpack JS engine is out of process and async only — [Android guide](https://developer.android.com/develop/ui/views/layout/webapps/jsengine)

### How each option keeps the project rules (my analysis)

| | One source of truth | Matcher stays pure | Tests shared | Main risk |
|---|---|---|---|---|
| #1 JSC bundle | Yes: the same TS, bundled | Yes: the bundle has no I/O, and the Swift wrapper only does transport | Vitest stays the suite; Swift adds a thin smoke test plus fixture replay | Long-script spikes (up to about 200 ms at 10k words, M4); untyped bridge |
| #2 Swift port | No: TS plus Swift (plus Kotlin later) | Yes, if ported as pure functions on structs | Golden JSON fixtures from TS; native suites replay them | Drift; each change done 2–3 times |
| #3 KMP | No: TS plus Kotlin | Yes | Same fixtures | Beta interop, Gradle in the iOS build, iOS 18+ |
| #4 Static Hermes / Wasm | Partly | Yes | Same fixtures | Immature toolchains |

### Inferences (my recommendation, with suggested steps)
1. Add a `pnpm` script that bundles `packages/shared` matcher entry points into one IIFE (24 KB). The iOS project copies this file as a resource at build time, which keeps web and app in sync on every build.
2. Add a fixture exporter (Vitest or a Node script) for tokenizer, normalize and simulator scenarios, and make CI fail if the fixtures change without being committed. Replay the fixtures in Swift tests against the JSC bundle now, and against any native port later.
3. In Swift, put one `JSContext` behind an `actor` with Codable mirror types. Coalesce interims and never drop finals. Set `isInspectable` in debug builds.
4. Re-run `matcher_bench/bench.swift` (adapted into an app target) on the iPhone 18 Pro Max. If p95 goes above about 5 ms, or max spikes on real scripts exceed one event interval, port the hot paths (`alignPhrase`, `bestFar`) or the whole matcher to Swift against the same fixtures.
5. Android later: try the same bundle first, through an in-process engine or `androidx.javascriptengine` with message ports, and measure. If IPC latency or async handling is a problem, hand-port to Kotlin, whose UTF-16 strings match JS, against the same fixtures. Choose KMP only if a Kotlin port is happening anyway and a shared Kotlin core for iOS then looks worth it.

### Gaps
- All performance numbers come from an M4 Mac, not an iPhone. On-device confirmation is the first task.
- The bench did not test outline-mode scripts or ad-lib-heavy sessions (the cost test's case). Those may show more far-search spikes.

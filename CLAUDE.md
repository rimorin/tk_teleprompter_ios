# CLAUDE.md

Guidance for coding agents working in this repository. The general guidelines are adapted from
[andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills/blob/main/CLAUDE.md);
the project section below takes precedence where they overlap. They favour care over speed; use
judgment for trivial tasks.

## How to work

### 1. Think before coding

Don't assume, don't hide confusion, and surface tradeoffs.

- State assumptions. If something is unclear, stop, name it, and ask.
- If a request has several readings, lay them out instead of picking one silently.
- If there's a simpler approach, say so, and push back when it's warranted.

### 2. Keep it simple

Write the minimum code that solves the problem, and nothing speculative.

- No features, abstractions, options or configurability beyond what was asked.
- No error handling for situations that can't happen.
- If 200 lines could be 50, rewrite it. Would a senior engineer call it overcomplicated?

### 3. Make surgical changes

Touch only what the task needs, and clean up only your own mess.

- Don't reformat, re-comment or refactor adjacent code that isn't broken. Match the existing style.
- Remove imports, variables and functions that your change made unused. Mention other dead code
  you notice rather than deleting it.
- Every changed line should trace back to the request.

### 4. Work toward verifiable goals

Define what success looks like, then iterate until it's checked.

- "Add validation" → write tests for invalid input, then make them pass.
- "Fix the bug" → write a test that reproduces it, then make it pass.
- "Refactor X" → tests pass before and after.
- For multi-step work, state a short plan with a check per step.

## This project

A native SwiftUI teleprompter for iPhone that follows the speaker's voice with on-device speech
recognition. It is the iOS sibling of the web app in `../talk_teleprompter`, whose TypeScript
matcher it runs unchanged in JavaScriptCore. User-facing docs: [README.md](README.md). Plan and
research: `docs/research/reports/Native iOS teleprompter speech app.md`.

### Commands

```sh
xcodegen generate                                # regenerate the Xcode project after editing project.yml
(cd Packages/TeleprompterKit && swift test)      # core, golden-fixture and engine-helper tests, on the Mac
xcodebuild -project Teleprompter.xcodeproj -scheme Teleprompter \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' build   # or `test` for the UI smoke test
scripts/sync-core.sh                             # rebuild the core in ../talk_teleprompter and vendor it here
(cd Packages/TeleprompterKit && swift run -c release tpbench all script.txt audio.wav --realtime)
ASC_KEY_ID=… ASC_ISSUER_ID=… scripts/upload.sh   # archive and upload to TestFlight; bump CURRENT_PROJECT_VERSION first
```

Before calling work done: `swift test`, the app build, and the UI test all pass.

### Shipping a build

Build, commit, push and upload only when the user asks: "don't build first" means change and
check the code, then stop. When they say ship:

1. Matcher changes first, in `../talk_teleprompter` on `main` (its `pnpm verify` must pass; the
   bundle's entry is `packages/shared/src/native.ts`). Commit there, then `scripts/sync-core.sh`.
   `SOURCE` must name that commit, never one ending in `-dirty`. Then `swift test`.
2. Raise `CURRENT_PROJECT_VERSION` in `project.yml` by one.
3. Commit as `Build 1.0 (N): <what a tester will notice>`, with a few lines of detail.
4. Before every push run
   `! git diff --cached | grep -E "BEGIN [A-Z ]*PRIVATE KEY|$ASC_KEY_ID|$ASC_ISSUER_ID|<user's work email domain>"`.
5. `scripts/upload.sh` with the key and issuer IDs as environment variables only. Never write
   them, the `.p8` key or the user's email into a repo file, a commit or a log.
6. Wait until the build's `processingState` is `VALID`, then attach it to the version being
   prepared (PATCH the `appStoreVersions` build relationship), replacing the old one.

Submitting for review, releasing, and the release type are the user's calls: confirm each one.
Fields that are personal or legal (reviewer contact, App Privacy answers, EU trader status) are
filled in by the user; report only whether they are set, never their values. App Store Connect
is driven through its API with a JWT from the same key.

### Store listing and website

The app is parked: 1.0 was withdrawn from App Review on 22 December 2026 and the website now
covers the web app. Before resubmitting, restore the iPhone privacy and support pages (gh-pages
74b0d96 has them) and drop Moonshine from the store description and review notes.

The listing, screenshots and review notes live in App Store Connect; the privacy and support
pages are the `gh-pages` branch of `rimorin/tk_teleprompter`. They quote the app, so when a
visible label or behavior changes (a button renamed, a new download), check and update the
description, review notes, the pages and any screenshot that shows it. Screenshots are
1320×2868 (`APP_IPHONE_67`), taken from a Release simulator build so no debug UI shows, and
framed with captions. Support is GitHub Issues; no personal email anywhere.

### Layout

- `App/Sources`: the SwiftUI app. `PresenterModel` owns the core session, mic, engine and safety
  stops; `ScriptView` is a TextKit 1 `UITextView` (word rects, cheap recoloring, own scrolling).
  `ScriptEditor` is a `UITextView` too: it keeps pasted bold, italic, underline, indents and list
  bullets as `Formatting` runs beside the plain text the matcher reads, so offsets must stay equal.
- `App/UITests`: the smoke test. `App/Resources`: privacy manifest, bench recording, and the app
  icon `AppIcon.icon` (Icon Composer format: hand-written `icon.json` plus flat white SVG layers on
  a 1024 canvas). Preview every appearance with
  `"$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool" <abs path>/AppIcon.icon --export-image --output-file out.png --platform iOS --rendition Default|Dark|TintedDark|ClearDark --width 1024 --height 1024 --scale 1`.
- `Packages/TeleprompterKit`:
  - `TeleprompterCore`: `CoreSession` runs `Resources/teleprompter-core.js` in JavaScriptCore;
    `Cursor.swift` ports the web presenter's section helpers.
  - `SpeechEngines`: `AudioCapture`, the `SpeechEngine` protocol and its four engines.
  - `TeleprompterBench` and `tpbench`: score engines on a recording.
- `project.yml` is the source of truth. `Teleprompter.xcodeproj` and `App/Info.plist` are
  generated and git-ignored: change `project.yml`, never the project in Xcode.

### Rules that must hold

- **The matcher is not ported.** Change it in the web repo (and follow that repo's rules), then
  run `scripts/sync-core.sh`. Never hand-edit `teleprompter-core.js`, `fixtures.json` or `SOURCE`.
  The golden fixtures must keep passing.
- **Engines know nothing about the matcher.** An engine only emits `UtteranceHypothesis` values
  (its whole guess for the current utterance); the core's stable-words rule decides what is final.
  Set `stableAfterWords` to 1 only for decoders that never revise earlier words.
- **Interim words move only the tentative cursor.** The confirmed cursor never moves back on its
  own; only a tap or a dock button can move it back. A stray tap while following must do nothing.
- **Nothing leaves the phone.** Never write or send audio, never log transcripts or scripts. The
  only network use is model downloads. The session log holds numbers only.
- **Manual mode must work without a microphone, a model or a network.**
- **Foreground only.** Leaving the app, an audio interruption or critical heat stops listening
  with a notice; the buttons keep working.
- **Swift 6 strict concurrency.** Engines are actors; the app's models are `@MainActor`. No
  `@unchecked Sendable` beyond the existing audio-buffer handoff without a reason in a comment.
- **Tap targets are 44 pt or more**, and the presenter stays usable in portrait and landscape.
- **Engine changes are measured.** Run `tpbench` before and after on the same recording and report
  the numbers. Mac results are a guide only; the user's iPhone 18 Pro Max decides.

### Checking UI changes

Run the app in the iPhone 18 Pro Max simulator and read screenshots in portrait and landscape.
`axe` (Homebrew) taps by accessibility label and takes screenshots; it can't rotate a simulator,
so use the UI test for landscape. There is no Simulator.app here: simulators run headless. Shut
down any simulator you boot. Diagnostics UI is `#if DEBUG`; for store screenshots build Release
with `CODE_SIGNING_ALLOWED=NO`.

The simulator can't check everything: Apple Speech and Dictation are unavailable there, and model
downloads, speed, heat and battery differ on the phone. When a change depends on these, say what
is untested and give the user a short TestFlight check to run on their iPhone 18 Pro Max.

Review UI from the speaker's seat mid-talk: what they see, what breaks their flow, what a stray
tap does. Prefer system components (Liquid Glass bars, `.glassProminent`, system lists) over
custom chrome, and keep copy short and plain.

### Gotchas

- Behind the corporate TLS-inspecting proxy, SwiftPM hangs on "Downloading binary artifact"
  (FluidAudio's text processing). Fetch the zips with curl into
  `~/Library/Caches/org.swift.swiftpm/artifacts/`, named as SwiftPM's lock files show.
- This Mac runs macOS 26, so macOS-27-only Speech APIs (such as `AnalyzerInputConverter`) break
  `swift test` and `tpbench`. Keep the package building for macOS 26.
- Signing uses a local Apple Distribution certificate and the "Spoken App Store" profile (manual
  export, `scripts/ExportOptions.plist`). Cloud signing needs an Admin API key, which we don't use.
- A new third-party library may call required-reason APIs; add them to `PrivacyInfo.xcprivacy`.
- iOS gives an in-app JSContext no JIT, so the matcher runs interpreted. Measure matcher cost
  with `/System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc --useJIT=false`
  on the bundled core, not with Node.
- Streaming decoders need trailing audio to finish the last word; `FluidStreamingEngine` feeds
  silence after the stream ends. Keep that if you change how audio ends.

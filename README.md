# Spoken: Voice Teleprompter (iOS)

A native SwiftUI iPhone app that follows the speaker's voice with on-device speech recognition. It
is the iOS version of [talk_teleprompter](https://github.com/rimorin/tk_teleprompter), which uses a
cloud provider. Audio, transcripts and scripts never leave the phone. Android may come later.

- **Store pages:** [home](https://rimorin.github.io/tk_teleprompter/),
  [privacy policy](https://rimorin.github.io/tk_teleprompter/privacy/) and
  [support](https://rimorin.github.io/tk_teleprompter/support/), served by GitHub Pages from the
  `gh-pages` branch of the web repo.
- **Status:** in TestFlight; App Store listing filled in, not yet submitted for review.

## What the speaker sees

- The next word to say is marked on a fixed reading line. Confirmed words fade to the theme's
  "said" colour; words heard but not yet final take a slightly brighter tone.
- When the matcher is unsure, the marker becomes an empty outline and the status pill reads
  "Finding your place". A tap on a word moves the place there.
- While the mic is on, every dock button acts on a 0.6 s hold. A stray tap only shows a hint.
- Themes: Graphite, Cosmic, Ember, Aurora and Daylight. "Match system" uses Graphite when the
  phone is dark and Daylight when it is light; an external display always stays dark.
- Scripts can be pasted or imported as plain text, Markdown or RTF. Bullet outlines are followed
  point by point. Mirror text suits beam-splitter glass.
- Practice runs (Settings in the presenter) play a simulated speaker, so the app can be tried
  without a microphone.

## Build

Needs Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate          # writes Teleprompter.xcodeproj from project.yml
open Teleprompter.xcodeproj
```

The team (`JA345AYK29`) is set in `project.yml`; pick your own to run on a phone. Package tests run on the Mac:
`cd Packages/TeleprompterKit && swift test`. The UI smoke test (`TeleprompterUITests`) presents the
sample script, practises with a simulated speaker in portrait and landscape, and keeps screenshots.

If SwiftPM hangs on "Downloading binary artifact" behind a TLS-inspecting proxy, fetch the two
zips with curl into `~/Library/Caches/org.swift.swiftpm/artifacts/` under the names SwiftPM's lock
files show; it checks their checksums.

## Release

`ASC_KEY_ID=… ASC_ISSUER_ID=… scripts/upload.sh` archives, signs and uploads a build to App Store
Connect. It needs an App Store Connect API key at
`~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8`, an Apple Distribution certificate in the
login keychain, and the "Spoken App Store" provisioning profile; export uses manual signing
(`scripts/ExportOptions.plist`). Bump `CURRENT_PROJECT_VERSION` in `project.yml` for every upload.

The app icon is `App/Resources/AppIcon.icon`, an Icon Composer file of SVG layers with light,
dark and tinted variants. Store decisions (category, keywords, privacy answers) and their sources
are in `docs/research/reports/App Store launch and icon design.md`.

## Layout

- `App/`: the SwiftUI app. Script library and editor, the presenter (`ScriptView` is a TextKit 1
  text view for word positions, cheap recoloring and its own scrolling), settings, the engine bench,
  heat and battery logs, and an external-display scene that mirrors the script.
- `Packages/TeleprompterKit/`:
  - `TeleprompterCore`: the web repo's TypeScript core run in JavaScriptCore (`CoreSession`), so
    both apps share one matcher. Golden fixtures prove it behaves as under Node.
  - `SpeechEngines`: microphone capture and five engines behind one protocol. Apple Speech
    (`SpeechTranscriber`), Apple Dictation (`DictationTranscriber`, biased to the script's rare
    words), Parakeet EOU 120M and Nemotron 0.6B (FluidAudio, Core ML), and Moonshine v2 Small.
  - `TeleprompterBench` and the `tpbench` CLI: run engines over a recording and score them.
- `scripts/sync-core.sh`: rebuilds the core in `../talk_teleprompter` and copies the bundle and
  fixtures into the package.

## How words reach the matcher

Each engine reports its whole guess for the current utterance. The core's stable-words rule (shared
with the web app's Flux adapter) confirms a word once enough newer words follow it: one for Parakeet
and Nemotron, whose greedy decoders never revise earlier words, and two for the others. Until then
a word only moves the tentative cursor.

## Engines on the Mac (84 s synthetic talk, `say` voice, speaking speed)

| Engine          | WER   | Script followed | First word |
| --------------- | ----- | --------------- | ---------- |
| Parakeet        | 1.9%  | 100%            | 0.90 s     |
| Nemotron        | 2.3%  | 100%            | 0.56 s     |
| Apple Speech    | 6.6%  | 100%            | 1.05 s     |
| Apple Dictation | 9.3%  | 100%            | 0.53 s     |
| Moonshine       | 10.1% | 100%            | 0.56 s     |

```sh
cd Packages/TeleprompterKit
swift run -c release tpbench all talk.txt talk.wav --realtime
```

A synthetic voice is far easier than a person in a room; run Settings › Engine bench on the phone,
then a real talk, before picking a default.

The plan, the engine shortlist and the benchmark design are in
`docs/research/reports/Native iOS teleprompter speech app.md`.

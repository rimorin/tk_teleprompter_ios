# Talk Teleprompter for iOS

A native SwiftUI version of [talk_teleprompter](../talk_teleprompter) that follows the speaker's
voice with on-device speech recognition instead of a cloud provider. iPhone first; Android later.
Audio, transcripts and scripts never leave the phone.

## Build

Needs Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate          # writes Teleprompter.xcodeproj from project.yml
open Teleprompter.xcodeproj
```

Set your team under Signing & Capabilities to run on a phone. Package tests run on the Mac:
`cd Packages/TeleprompterKit && swift test`. The UI smoke test (`TeleprompterUITests`) presents the
sample script, practises with a simulated speaker in portrait and landscape, and keeps screenshots.

If SwiftPM hangs on "Downloading binary artifact" behind a TLS-inspecting proxy, fetch the two
zips with curl into `~/Library/Caches/org.swift.swiftpm/artifacts/` under the names SwiftPM's lock
files show; it checks their checksums.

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

| Engine          | WER  | Script followed | First word |
| --------------- | ---- | --------------- | ---------- |
| Parakeet        | 1.9% | 100%            | 0.90 s     |
| Nemotron        | 2.3% | 100%            | 0.56 s     |
| Apple Speech    | 6.6% | 100%            | 1.05 s     |
| Apple Dictation | 9.3% | 100%            | 0.53 s     |
| Moonshine       | 10.1%| 100%            | 0.56 s     |

```sh
cd Packages/TeleprompterKit
swift run -c release tpbench all talk.txt talk.wav --realtime
```

A synthetic voice is far easier than a person in a room; run Settings › Engine bench on the phone,
then a real talk, before picking a default.

The plan, the engine shortlist and the benchmark design are in
`docs/research/reports/Native iOS teleprompter speech app.md`.

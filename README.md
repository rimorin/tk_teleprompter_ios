<p align="center">
  <img src="docs/images/icon.png" width="112" alt="Spoken app icon">
</p>

<h1 align="center">Spoken</h1>

<p align="center">
  <b>A voice teleprompter for iPhone.</b><br>
  Speak and the script scrolls. Pause and it waits. Nothing leaves the phone.
</p>

<p align="center">
  <a href="https://rimorin.github.io/tk_teleprompter/">Website</a> ·
  <a href="https://rimorin.github.io/tk_teleprompter/privacy/">Privacy</a> ·
  <a href="https://rimorin.github.io/tk_teleprompter/support/">Support</a>
</p>

<p align="center">
  <img src="docs/images/screen-1.jpg" width="19%" alt="The script following the speaker">
  <img src="docs/images/screen-2.jpg" width="19%" alt="The Daylight theme">
  <img src="docs/images/screen-3.jpg" width="19%" alt="Finding your place after an ad-lib">
  <img src="docs/images/screen-4.jpg" width="19%" alt="A stray tap shows a hint instead of acting">
  <img src="docs/images/screen-5.jpg" width="19%" alt="Display settings">
</p>

> [!WARNING]
> **Archived on 27 December 2026. This app is no longer developed or supported.** Use the
> [web app](https://github.com/rimorin/tk_teleprompter) instead.

## Why it's archived

Speech models that run on the phone are not accurate enough yet to follow a live talk reliably.
When they mishear too many words, the app loses the speaker's place, and a teleprompter that does
that on stage can't be trusted. So the project went back to the web app, which uses a cloud speech
service.

### Why a cloud service is the better choice, even though it is slower

A cloud service adds a delay: every word travels to a server and back before the script can move.
The phone has no such trip. For a teleprompter that delay is a small price, because a late word
and a wrong word cost very different things.

```mermaid
flowchart TB
  subgraph phone["On the phone (this app)"]
    direction LR
    m1[Microphone] --> e1["Small model<br/>120M to 600M parameters"] --> w1["Words with no network delay,<br/>but more of them wrong"]
  end
  subgraph cloud["Cloud service (the web app)"]
    direction LR
    m2[Microphone] -- "audio out" --> e2["Large model<br/>on server hardware"] -- "words back" --> w2["Words a little later,<br/>but more of them right"]
  end
  phone ~~~ cloud
```

**A late word only delays the scroll. A wrong word can lose the speaker's place.**

```mermaid
flowchart LR
  late["Word arrives<br/>a little late"] --> l2["Script moves<br/>a moment later"] --> l3["Speaker keeps reading:<br/>the next words are<br/>already on screen"]
  wrong["Several words<br/>misheard in a row"] --> w2["Nothing matches<br/>the script"] --> w3["Script stops while<br/>the speaker reads on"] --> w4["Place lost<br/>mid-talk"]
```

Think of a page-turner for a pianist. One who turns half a beat late is fine, because the pianist
has already read ahead. One who loses the place in the score stops the music.

|                        | On the phone                                      | Cloud service                                                               |
| ---------------------- | ------------------------------------------------- | --------------------------------------------------------------------------- |
| **Delay**              | No network trip                                   | A network trip. The web app locks a word in about a second after it is said |
| **Accuracy in a room** | Not enough to hold the place through a whole talk | Holds the place, which is why the project uses it                           |
| **Model size**         | Must fit a phone: a 250–700 MB download           | Not limited by the phone                                                    |
| **Network**            | Not needed                                        | Needed for the whole talk                                                   |
| **Audio**              | Never leaves the phone                            | Streamed to the speech service                                              |
| **Cost**               | Free                                              | About $0.15–0.50 per hour of talking                                        |

Why the phone models fall short:

- **They have to be small.** A phone model must fit in memory and run for a whole talk without
  draining the battery or overheating. A cloud model runs on server hardware with none of those
  limits, so it can be much larger and cope better with accents, room echo and noise.
- **The benchmark further down is the easy case.** It plays a clean synthetic voice into a Mac,
  where the best engine mishears about 2% of words. A real voice in a real room is harder, and
  that is where the place was lost.
- **Limits of this comparison.** The phone engines and the cloud service were never scored on the
  same recording, so there is no side-by-side accuracy figure here.

### Other facts

- **It never reached the App Store.** Version 1.0 was withdrawn from App Review on 22 December
  2026. It was only ever shared as TestFlight builds.
- **The web app no longer builds the matcher for it.** The bundle in this repo comes from web
  commit `cd9e141`. The web repo removed that build on 27 December 2026, so `scripts/sync-core.sh`
  no longer works against its `main`, and matcher changes made there since are not in this app.

The code stays here as a reference: a SwiftUI teleprompter, four on-device speech engines behind
one protocol, and a TypeScript matcher running in JavaScriptCore. The rest of this page describes
the app as it was when work stopped.

Spoken is the iPhone version of [talk_teleprompter](https://github.com/rimorin/tk_teleprompter).
The web app streams audio to a cloud speech service. Spoken recognizes speech on the phone instead,
and runs the web app's matcher unchanged, so both follow a speaker the same way.

## What the speaker gets

- **It follows the voice.** The next word sits on a fixed reading line. Words fade as they're
  confirmed, and the script moves only when the speaker does.
- **It copes with real speech.** Ad-libs, stumbles, fillers, numbers said out loud ("$3.5 million"
  as "three and a half million") and unspoken stage directions don't lose the place.
- **It finds them again.** Skip ahead and it follows after about ten words. Go back to re-read and
  a **Jump to** button offers the spot. It never runs ahead, and it never moves back unless the
  speaker taps.
- **Stray taps do nothing.** While the mic is on, the dock's buttons act only on a 0.6 s hold.
- **Scripts or outlines.** Paste or import plain text, Markdown or RTF. Bold, italics, underlines,
  indents and bullets carry over to the stage. Bullet outlines are followed point by point.
- **Made for the stage.** Five themes (Graphite, Cosmic, Ember, Aurora, Daylight) or match the
  system, mirrored text for beam-splitter glass, and the script on an external display.
- **Try it without a mic.** A practice run plays a simulated speaker through the script.

## How it works

```mermaid
flowchart LR
  mic[Microphone] --> engine["Speech engine<br/>on the phone"]
  engine -- "whole guess for<br/>the current utterance" --> rule[Stable-words rule]
  rule -- "confirmed and<br/>tentative words" --> matcher["Matcher<br/>TypeScript in JavaScriptCore"]
  matcher --> view[Script view]
```

An engine reports its whole guess for what the speaker is saying and revises it as audio arrives.
A word counts as heard once enough newer words follow it: one for Parakeet and Nemotron, whose
decoders never revise earlier words, and two for the others. Until then it only moves a tentative
highlight. The matcher aligns the confirmed words with the script. It is the web app's pure
function, bundled from `../talk_teleprompter` with golden fixtures that prove it behaves the same
in JavaScriptCore as under Node.

## Speech engines

The speaker picks one in Settings › Voice. iOS fetches Apple's models the first time they're
needed; the others download once inside the app after a tap on **Get**.

| Engine          | Model                          | Runs on       | Download | Misheard | First word |
| --------------- | ------------------------------ | ------------- | -------- | -------: | ---------: |
| Parakeet        | NVIDIA Parakeet EOU 120M       | Neural Engine | 250 MB   |     2.3% |     0.84 s |
| Nemotron        | NVIDIA Nemotron Streaming 0.6B | Neural Engine | 700 MB   |     2.7% |     0.58 s |
| Apple Speech    | `SpeechTranscriber`            | iOS           | by iOS   |     6.6% |     1.04 s |
| Apple Dictation | `DictationTranscriber`         | iOS           | by iOS   |     9.7% |     0.53 s |

Apple Dictation is biased toward the script's rare words. The NVIDIA models run through FluidAudio
(Core ML). Accuracy and speed come from `tpbench` on a Mac, playing the app's 84 s sample talk (a
synthetic `say` voice) in real time; all four reach the end of the script. A person in a room is harder, so the phone has the final word.

```sh
cd Packages/TeleprompterKit
swift run -c release tpbench all ../../App/Resources/bench.txt ../../App/Resources/bench.m4a --realtime
```

## Build and test

Needs Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The speech engines need an
iPhone on iOS 27; Apple's aren't available in the simulator.

```sh
xcodegen generate                                # Teleprompter.xcodeproj from project.yml
(cd Packages/TeleprompterKit && swift test)      # core, golden fixtures and engine helpers, on the Mac
xcodebuild -project Teleprompter.xcodeproj -scheme Teleprompter \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' test   # UI smoke test
scripts/sync-core.sh                             # rebuild the matcher in ../talk_teleprompter and vendor it
```

`project.yml` is the source of truth: the Xcode project and `Info.plist` are generated. To run on
your own phone, set your team there. The UI smoke test practises with a simulated speaker in
portrait and landscape and keeps its screenshots. Debug builds add a diagnostics overlay, an engine
bench and per-session heat and battery logs under Settings.

## Release

```sh
ASC_KEY_ID=… ASC_ISSUER_ID=… scripts/upload.sh   # archive, sign and upload to App Store Connect
```

Raise `CURRENT_PROJECT_VERSION` in `project.yml` for every upload. Signing is manual: an Apple
Distribution certificate in the login keychain, the "Spoken App Store" profile, and an App Store
Connect API key at `~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8`.

The icon is `App/Resources/AppIcon.icon`, an Icon Composer file of SVG layers with light, dark and
tinted appearances. Store decisions and their sources are in
`docs/research/reports/App Store launch and icon design.md`.

## Layout

| Path                                          | What's there                                                                |
| --------------------------------------------- | --------------------------------------------------------------------------- |
| `App/`                                        | The SwiftUI app: library, editor, presenter, settings and external display. |
| `Packages/TeleprompterKit/…/TeleprompterCore` | `CoreSession` runs the bundled matcher in JavaScriptCore.                   |
| `Packages/TeleprompterKit/…/SpeechEngines`    | Microphone capture and the four engines behind one protocol.                |
| `Packages/TeleprompterKit/…/tpbench`          | Scores engines on a recording.                                              |
| `scripts/`                                    | `sync-core.sh` and `upload.sh`.                                             |
| `docs/research/`                              | The plan, the engine shortlist and the store research.                      |

Rules for changing the code, for people and coding agents alike, are in [CLAUDE.md](CLAUDE.md).

## License

[MIT](LICENSE). Third-party notices are in `App/Resources/Acknowledgements.txt`.

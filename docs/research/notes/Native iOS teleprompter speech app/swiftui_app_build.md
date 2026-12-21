# Building the native SwiftUI teleprompter app around on-device speech (iOS 26/27, Dec 2026)

Scope: the app around the speech engine (rendering, audio session, keeping the presenter alive, external display, distribution/policy, reference projects, project structure and CI). Speech engine choice is covered elsewhere (see `research_notes/On device mobile speech recognition/ios_native_apis.md`).

Research date: 2026-12-21. Web search was limited to ~20 calls; Apple's developer forums rate-limited some fetches (HTTP 429). Several items are developer-forum reports, not Apple statements, and are flagged that way. Lines marked **(judgement)** are my own reasoning, not sourced facts.

## 0. Features in today's web app that must carry over

### Takeaway
The native app has to match a fairly rich presenter: per-word tentative/confirmed highlight, voice-following auto-scroll to a movable reading line, tap-to-jump, paragraph/outline-point stepping, outline (bullet) mode, mic level ring, mirrored text, five themes + Auto, typography controls, wake lock, talk timer, practice simulator, and a manual mode that works offline. The pure matcher lives in TypeScript and would need porting.

### Cited Findings
- Display: adjustable text size, line spacing, column width and font; five themes (Graphite, Cosmic Night, Ember, Aurora, Daylight) or Auto; mirrored text for teleprompter glass; movable reading line (default near the top, close to the camera); smooth scrolling that ignores tiny moves and respects "reduce motion". — [README.md, Features](../../README.md) (lines 181–232)
- Voice: follows voice with a status (_Listening_, _Waiting for script_, _Paused_); talk timer that starts when you speak; tap any word or paragraph to jump; previous/next buttons step by paragraph or outline point; mic ring that moves with your voice; keyboard shortcuts and presenter clickers (Page Up / Page Down). — [README.md](../../README.md)
- Phone: big buttons within thumb reach; keeps the screen on; portrait and landscape; practice mode simulating a speaker (clean, noisy, skips, stories); manual mode fully offline. — [README.md](../../README.md)
- Settings and limits in code: font size 18–120 px, line height 1.1–2.2, reading zone 0.1–0.7 of screen height, column width 18–60 em, typeface sans/serif, mirrored on/off; phone-sized first-run defaults (30 px, reading zone 0.25). — `apps/web/src/settings.ts`
- Script import: `.txt` and `.docx` today; PDF not supported. Scripts stay on the device. — [README.md](../../README.md) (lines 262, 479)
- Matcher rules: pure `update(ctx, state, event) → state`; interim results move only the tentative cursor; confirmed cursor never jumps back automatically; thresholds in `packages/shared/src/matcher/config.ts`; outline mode is lexical bullet tracking. — [CLAUDE.md](../../CLAUDE.md), [README.md "How the matcher finds your place"](../../README.md)
- Known web limit the native app should fix: "On iPhone and iPad, switching apps or locking the screen stops the microphone." — [README.md](../../README.md) (line 475)
- Presenter source files to mirror: `PresenterView.tsx`, `ScriptDisplay.tsx`, `cursor.ts`, `DisplayPanel.tsx`, `VoicePanel.tsx`, `DiagnosticsPanel.tsx`, `SessionTimer.tsx`, `StatusPill.tsx`, `ShortcutsDialog.tsx`, `useWakeLock.ts`, `useIdle.ts`; plus `scroll/scrollController.ts`, `audio/voiceLevel.ts`, `setup/importFile.ts`, `sim/`. — `apps/web/src/`

### Inferences
- **(judgement)** The matcher (`packages/shared/src/matcher/`) and tokenizer are the crown jewels. Two options: (#1) port to a Swift package with the same test scenarios ported from `tracker.test.ts`; (#2) run the existing JS in JavaScriptCore. #1 is cleaner for a fully native app and keeps it testable with Swift Testing; #2 avoids drift but adds a JS bridge per transcript event. Porting plus a shared JSON fixture file of simulator scenarios (run by both Vitest and Swift Testing) keeps the two implementations honest.
- **(judgement)** Server-side pieces (Fastify relay, Deepgram adapters, access codes, rate limits) are not needed in a fully on-device app.

### Gaps
- None for this section; it is read from the repo.

## 1. Rendering a long script with per-word highlight and smooth programmatic scrolling

### Takeaway
No Apple-blessed recipe exists for "highlight one word and keep it at a reading line" in a 5k–10k-word script. Developer reports show all three paths have rough edges: SwiftUI `ScrollView` + `LazyVStack` + `scrollPosition` misses targets with variable-height rows (and iOS 27 changed `scrollTo` reach for unrealized rows); `UITextView` `scrollRangeToVisible` lands short over long distances; TextKit 2 viewport relocation is fiddly. **(judgement)** The most predictable design is paragraph-sized rows in a SwiftUI `ScrollView` + `LazyVStack` (or a non-lazy `VStack`, since 10k words is only a few hundred paragraphs), each row a `Text(AttributedString)` that re-renders only when the cursor is inside it, with the scroll offset driven directly from measured row frames rather than `scrollTo(id:)`.

### Cited Findings
- A developer building "a very long, vertically scrolling text view split into sections" tried four approaches, all flawed: (1) SwiftUI `ScrollView` + `LazyVStack` + `.scrollPosition()` bound to `Int?` "completely misses" sections that were off-screen but not far; (2) `UITextView.scrollRangeToVisible()` left the target just below the viewport over long distances; (3) TextKit 2 `textViewportLayoutController.relocateViewport()` didn't jump fully until the next scroll; (4) adding `layoutViewport()` fixed the glitch but landed slightly forward. Their working hack: compute `caretRect(for:)` and call `setContentOffset` twice. No Apple reply. — [Apple Developer Forums 793987](https://developer.apple.com/forums/thread/793987)
- Apple's `ScrollPosition` docs pair a `ScrollPosition` binding with `.scrollTargetLayout()` on a `LazyVStack` and an anchor on `.scrollPosition`. — [Apple docs: ScrollPosition](https://developer.apple.com/documentation/swiftui/scrollposition)
- `ScrollPosition.scrollTo(id:anchor:)` can choose different rows than the view-level anchor; workaround is to make the `.scrollPosition` anchor match the call's anchor. — [Forums 783896](https://developer.apple.com/forums/thread/783896)
- Open question whether `scrollTo(id:anchor:)` is ignored while the scroll view is still moving. — [Forums 838588](https://developer.apple.com/forums/thread/838588)
- iOS 27 report: `ScrollViewProxy.scrollTo` "no longer reaches unrealized LazyVStack rows". — [Forums 848608](https://developer.apple.com/forums/thread/848608)
- `ScrollView` + `LazyVStack` + dynamic-height rows glitch on iOS 26 (reported as working on iOS 18). — [Forums 805306](https://developer.apple.com/forums/thread/805306); initial-position problems with variable heights — [Forums 800875](https://developer.apple.com/forums/thread/800875)
- TextKit 2 large-text scrolling: a poster reports a ~1M-character `UITextView` scrolled less smoothly under TextKit 2 than TextKit 1, worst with multi-paragraph text. — [Forums 729491](https://developer.apple.com/forums/thread/729491)
- A forum reply says TextKit 2 lays out only fragments in the visible viewport plus a small margin (secondhand, not Apple docs). For scrolling to a range, the suggested flow is: compute the target range, ensure its layout, then scroll. — [Forums 761364](https://developer.apple.com/forums/thread/761364?answerId=799739022)
- Highlighting via TextKit 2 rendering attributes inside a SwiftUI representable "don't reliably draw/update"; a reply notes highlights that change without a text edit (Dark Mode, Dynamic Type, selection-driven highlight) can go stale because nothing re-vends the paragraph. — [Forums 817471](https://developer.apple.com/forums/thread/817471)
- WWDC26 has a session (370) touching text/TextKit; only the link was found, content not reviewed. — [WWDC26 session 370](https://developer.apple.com/videos/play/wwdc2026/370/?time=625)
- ProMotion: on iPhone, the Info.plist key `CADisableMinimumFrameDurationOnPhone` enables the full refresh-rate range for `CADisplayLink` callbacks and `CAAnimation`; ProMotion iPhones can present at 120 Hz. — [AppleInsider on Apple's docs](https://appleinsider.com/articles/21/09/25/apple-tells-developers-how-to-use-120hz-promotion-for-iphone-13-pro); [iClarified](https://www.iclarified.com/82663/apple-posts-developer-documentation-for-promotion-on-iphone-13-pro-12-refresh-rates-used)
- A DTS-answered thread: a `CADisplayLink` running at low frame rate was caused by the key missing from the built Info.plist. — [Forums 761616](https://developer.apple.com/forums/thread/761616); related [Forums 792011](https://www.developer.apple.com/forums/thread/792011)
- The "Limit Frame Rate" accessibility setting caps display at 60 fps and (per a third-party guide) cannot be detected by API; Low Power Mode reportedly caps ProMotion at 60 Hz (anecdotal; users disagree). — [Axiom display-performance guide](https://lobehub.com/skills/charleswiltgen-axiom-axiom-display-performance); [MacRumors forum](https://forums.macrumors.com/threads/promotion-is-off-when-you-choose-low-power-mode.2313697/)
- Textream (open-source, MIT) ships word-tracking highlight with tap-any-word-to-jump on macOS and an iOS 26 iPhone/iPad companion — a working reference for the same UI problem. — [github.com/f/textream](https://github.com/f/textream)

### Inferences
- **(judgement) Recommended rendering design.** Split the script into paragraph (or outline-point) rows. Each row is one `Text` built from an `AttributedString` with three runs: spoken (dim), tentative/confirmed current word (accent background), upcoming (full colour). Only the one or two rows touching the cursor change per update, so SwiftUI diffing stays cheap even at 10k words. A 10k-word script at ~60 words per paragraph is ~170 rows — small enough that a plain `VStack` (no laziness) is viable, which sidesteps the LazyVStack realization and variable-height bugs above.
- **(judgement) Scrolling.** Read each row's frame with `onGeometryChange` / `GeometryReader`, compute the current word's y-position (from the row's frame plus a line estimate, or by laying out the row with `Text.Layout` via `TextRenderer` on iOS 18+), then animate the scroll offset to put that line on the reading line. Rejected: `scrollTo(id:)` alone, because it only targets rows and has the reported misses. This mirrors how the web app's `scrollController.ts` works (offset-driven, with a dead-zone that ignores tiny moves).
- **(judgement) Word-level hit-testing for tap-to-jump.** SwiftUI `Text` has no per-word tap API. Options: (#1) one `Text` per word inside a flow layout (`Layout` protocol) — easy taps, but 10k views; (#2) a `UITextView`/TextKit 2 representable with `characterIndex(for:)`-style hit testing; (#3) `Text.Layout` (iOS 18 `TextRenderer`) gives run/line geometry to map a tap point to a character offset. #2 is the most proven for taps; #1 is simplest if per-row laziness keeps view counts down. Needs a spike.
- **(judgement) Mirroring.** `.scaleEffect(x: -1, y: 1)` on the whole prompter view flips text for beam-splitter glass without changing layout; taps must be mapped back (SwiftUI handles hit-testing through transforms). Apply it per-window so an external display can be mirrored while the phone stays readable.
- **(judgement) Dynamic Type** conflicts with the app's own font-size slider (18–120 px). Use the slider as the source of truth for the prompter and respect Dynamic Type only in setup/settings screens.
- **(judgement)** Add `CADisableMinimumFrameDurationOnPhone = YES` so scroll animations can reach 120 Hz on the iPhone 18 Pro Max, and measure with Instruments' Animation Hitches template.

### Gaps
- No benchmark found for SwiftUI `Text`/`AttributedString` vs TextKit 2 at 5k–10k words with per-word highlight updates at 3–10 Hz.
- Could not confirm whether SwiftUI `ScrollView` scrolling honours 120 Hz without the Info.plist key (results cover `CADisplayLink`/`CAAnimation` only).
- WWDC26 text/scroll sessions not reviewed in detail; possible new iOS 27 scroll APIs not checked.
- Dynamic Type interaction with a custom size slider: no source.

## 2. Audio session, mic routes, interruptions and level meter

### Takeaway
Use `AVAudioSession` with a record-capable category, opt into `.allowBluetoothHFP` plus iOS 26's `.bluetoothHighQualityRecording` (AirPods record at near-lavalier quality, HFP as fallback), and offer Apple's iOS 26 `AVInputPickerInteraction` mic picker. Voice processing ducks other audio by design and Apple gives no ASR accuracy comparison vs `.measurement`; this must be measured. Apple's own SpeechAnalyzer guidance uses `.playAndRecord` + `.spokenAudio`.

### Cited Findings
- iOS 26 `AVAudioSessionCategoryOptions.bluetoothHighQualityRecording`: opt-in category option; if the app already uses `AllowBluetoothHFP`, adding it makes high quality the default, with HFP as fallback when the route doesn't support it. With `AVCaptureSession`, set `configuresApplicationAudioSessionForBluetoothHighQualityRecording = true`. Described as "media tuning designed specifically for content creators" that balances voice and background, with "a more reliable Bluetooth link"; quality compared to a lavalier mic. — [WWDC25 session 251](https://developer.apple.com/videos/play/wwdc2025/251/); [Apple docs: bluetoothHighQualityRecording](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/bluetoothhighqualityrecording)
- The session does not list supported categories or AirPods models; a third-party article lists `.playAndRecord` and `.record` as accepted categories (secondary source). — [WWDC25 251](https://developer.apple.com/videos/play/wwdc2025/251/); [Zenn article](https://zenn.dev/nobu_y/articles/d3165cbd667918?locale=en)
- A developer asks how to replicate the Camera app's "Studio Quality" AirPods Pro 3 recording in a third-party app. — [Forums 802775](https://developer.apple.com/forums/thread/802775)
- Known issue: capturing the AirPods mic with this option stops AirPods Transparency on the receiving AirPod (iOS 26.x). — [Forums 842699](https://developer.apple.com/forums/thread/842699)
- iOS 26 `AVInputPickerInteraction` (AVKit) presents a system mic picker with live level metering and a microphone-mode selection view; the audio stack remembers the chosen device next time the app goes active. Configure the `AVAudioSession` first. — [WWDC25 session 251](https://developer.apple.com/videos/play/wwdc2025/251/)
- iOS 26 bug report: `AVInputPickerInteraction` selection immediately reverts. — [Forums 802404](https://developer.apple.com/forums/thread/802404)
- Apple's SpeechAnalyzer session: on iOS configure `AVAudioSession` (`.playAndRecord`, `.spokenAudio`). — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/) (via sibling notes `ios_native_apis.md`)
- Voice processing: Apple-accepted forum answer says other audio is ducked by design when voice processing is on, to improve intelligibility; ducking amount is configurable via `AVAudioInputNode`'s voice-processing other-audio ducking configuration. Output levels in voice-processing mode differ from non-voice-processing mode "by design". — [Forums 829753](https://developer.apple.com/forums/thread/829753); [Forums tag avaudiosession](https://developer.apple.com/forums/tags/avaudiosession?page=2)
- Unity Vivox docs: Apple recommends `AVAudioSessionModeVoiceChat` with the voice-processing unit; using `.default` while it is active "might cause unpredictable behavior". — [Unity Vivox docs](https://docs.unity.com/en-us/vivox-core/developer-guide/ios/avaudiosessionmodevoicechat)
- `.record` + `.measurement` with voice processing disabled gave poor pickup of a distant speaker in a visionOS captioning app (anecdote). — [Forums 760911](https://developer.apple.com/forums/thread/760911)
- Media may not resume reliably after short `.record`/`.measurement` capture (CarPlay thread). — [Forums 858810](https://developer.apple.com/forums/thread/858810)
- SpeechAnalyzer silently returns nothing if mic buffers (often 48 kHz) don't match `bestAvailableAudioFormat`; convert with `AVAudioConverter`, or use the June 2026 `AnalyzerInputConverter` / `CaptureInputSequenceProvider`. — [dev.to simple_memo](https://dev.to/simple_memo/ios-26s-speechanalyzer-on-a-live-mic-the-5-things-the-docs-dont-tell-you-2ng5); [Apple: Speech updates](https://developer.apple.com/documentation/updates/speech)

### Inferences
- **(judgement) Starting config to A/B on the iPhone 18 Pro Max:** category `.playAndRecord` (lets the app keep `.mixWithOthers`-free control and route to speaker if ever needed) or `.record`; mode `.spokenAudio` (Apple's sample) vs `.measurement` (raw, no AGC) vs voice processing on. Options `[.allowBluetoothHFP, .bluetoothHighQualityRecording]`. Measure word error rate on the same read script per config using the practice-mode scripts.
- **(judgement) Voice processing for a teleprompter** brings echo cancellation and noise suppression (good in noisy rooms) but ducks other audio and is tuned for calls; the app plays no audio, so echo cancellation adds little. Default it off, keep it as a "noisy room" toggle.
- **(judgement) Interruptions and route changes:** observe `AVAudioSession.interruptionNotification` (calls, Siri, alarms) → set status to _Paused_ and keep the confirmed cursor; on `.ended` with `.shouldResume`, restart the engine. Observe `routeChangeNotification` (AirPods in/out) → restart the tap with the new format. Not sourced this session; standard AVFAudio APIs to verify in docs.
- **(judgement) Mic level ring:** install a tap on `AVAudioEngine.inputNode`, compute RMS over each buffer (vDSP `vDSP_rmsqv`), convert to dB, smooth with attack/release like `audio/voiceLevel.ts`, and publish at display rate. Reuse the same tap that feeds SpeechAnalyzer.

### Gaps
- No Apple or third-party measurement of ASR accuracy under `.measurement` vs `.spokenAudio` vs voice processing.
- Which AirPods models support `bluetoothHighQualityRecording` is not published in the sources found.
- Interruption/route-change behaviour specific to SpeechAnalyzer sessions: no source found.

## 3. Keeping the presenter running (idle timer, screen lock, background audio, Low Power Mode, thermal)

### Takeaway
Keep the app in the foreground with the idle timer disabled; that is the normal teleprompter case and needs no background entitlement. Background mic capture under screen lock is possible only with the `audio` background mode, and App Review (guideline 2.5.4) rejects it unless a user-visible feature clearly needs it; one 2026 report says background recording was killed after ~50 s on iOS 26.5. Watch `thermalState` and Low Power Mode and degrade gracefully.

### Cited Findings
- App Review 2.5.4: background modes are for their intended purpose (VoIP, audio playback, location, task completion, local notifications, etc.); recording-only use is not listed explicitly. Developers report rejections when reviewers can't find the feature that needs background audio; advice is to describe the feature and attach a screen recording in App Review notes. — [Forums 826849](https://developer.apple.com/forums/thread/826849); [Forums 91872](https://developer.apple.com/forums/thread/91872)
- 2026 report: an audio-recording app was killed ~50 s into background recording on iOS 26.5 despite the `audio` background mode; no Apple answer found. — [Forums 853069](https://developer.apple.com/forums/thread/853069)
- Community claim: iOS ends background audio when the user force-quits from the app switcher, by design. — [Forums 776949](https://developer.apple.com/forums/thread/776949)
- Low Power Mode: observe `NSProcessInfoPowerStateDidChange` and read `ProcessInfo.processInfo.isLowPowerModeEnabled`; Apple advises lowering frame rates and work in Low Power Mode. — [Apple: Responding to power notifications](https://developer.apple.com/documentation/xcode/responding-to-power-notifications); [Apple docs: isLowPowerModeEnabled](https://developer.apple.com/documentation/foundation/processinfo/islowpowermodeenabled); [Energy Guide (archive)](https://developer.apple.com/library/prerelease/ios/documentation/Performance/Conceptual/EnergyGuide-iOS/LowPowerMode.html)
- Use the shared `ProcessInfo.processInfo`; creating a new `ProcessInfo()` instance reportedly corrupts the Low Power result. — [Forums 725003](https://developer.apple.com/forums/thread/725003)
- Thermal: `ProcessInfo.ThermalState` (`nominal`, `fair`, `serious`, `critical`) with a change notification; Apple's guidance is to re-query `thermalState` on notification and cut work at `serious`/`critical`. — [Apple docs: ThermalState](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum); [Apple archive: Respond to thermal state changes](https://developer.apple.com/library/mac/documentation/Performance/Conceptual/power_efficiency_guidelines_osx/RespondToThermalStateChanges.html)
- Sibling research: no battery/thermal measurement exists for a 20–45 min live SpeechAnalyzer session on any iPhone. — `research_notes/On device mobile speech recognition/ios_native_apis.md` §3

### Inferences
- **(judgement)** Set `UIApplication.shared.isIdleTimerDisabled = true` only while the presenter view is visible (the native equivalent of `useWakeLock.ts`), and reset it on exit. Standard UIKit API; not re-verified this session.
- **(judgement)** Do not ship the `audio` background mode in v1. The presenter is a foreground, screen-on use. If the screen locks or the user switches apps, pause, keep the confirmed cursor and resume on return — this already beats the web app, which loses the mic entirely. Revisit background capture only if the user wants "lock screen while presenting".
- **(judgement)** Thermal policy: at `.serious`, drop volatile/fast results and lower scroll animation rate; at `.critical`, stop the mic and fall back to manual mode with a clear banner. Show Low Power Mode in the diagnostics panel since it may cap ProMotion at 60 Hz.

### Gaps
- No Apple statement on whether SpeechAnalyzer keeps running in the background with the `audio` mode.
- Exact ProMotion cap in Low Power Mode is anecdotal.
- No measured battery drain or thermal curve for a 45-minute session on iPhone 18 Pro Max.

## 4. External display / AirPlay / mirrored output for beam-splitter rigs

### Takeaway
An iPhone app can show its own (e.g., mirrored) content on a USB-C/HDMI or AirPlay display, but the API changed in iOS 27: apps built with the iOS 27 SDK reportedly no longer get the external non-interactive scene automatically and must register a `UISceneAccessory` (`externalNonInteractive`) from a view controller (SwiftUI has a `sceneAccessory` counterpart). Keep the old Info.plist scene role for iOS 26. Textream already ships "Off / Teleprompter / Mirror" external display modes.

### Cited Findings
- Info.plist role `UIWindowSceneSessionRoleExternalDisplayNonInteractive` is for scenes that "display noninteractive content on an externally connected display". — [Apple docs](https://developer.apple.com/documentation/bundleresources/information-property-list/uiapplicationscenemanifest/uisceneconfigurations/uiwindowscenesessionroleexternaldisplaynoninteractive)
- iOS 27 / Xcode 27 (Oct 2026 report): `application(_:configurationForConnecting:options:)` is no longer called when an external display connects; the phone only mirrors. Fix: in `viewDidLoad`, `if #available(iOS 27)`, create a `UISceneConfiguration` with your window-scene delegate, wrap it in `UISceneAccessory.externalNonInteractive(sceneConfiguration:)`, and call `registerSceneAccessory(_:)`; keep the old AppDelegate config for earlier iOS. Developer report, not confirmed by Apple in-thread. — [Forums 850825](https://developer.apple.com/forums/thread/850825); [Apple docs: UISceneAccessory.externalNonInteractive](https://developer.apple.com/documentation/uikit/uisceneaccessory/externalnoninteractive(sceneconfiguration:userinfo:)); [Forums 836437](https://developer.apple.com/forums/thread/836437)
- Same change reported in Chinese write-up, which recommends keeping the Info.plist role for iOS 26 and branching with `#available(iOS 27.0, *)`; a forum reply mentions SwiftUI `sceneAccessory(content:)` with an external non-interactive accessory type. — [juejin.cn](https://juejin.cn/post/7686949251356164146); search summary of [Forums 836437](https://developer.apple.com/forums/thread/836437)
- Apple article "Presenting content on a connected display" covers this (body not retrievable by fetch). — [Apple docs](https://developer.apple.com/documentation/uikit/presenting-content-on-a-connected-display)
- Older SwiftUI threads on showing a separate window when mirroring/AirPlaying. — [Forums 722476](https://developer.apple.com/forums/thread/722476); [Forums 719762](https://developer.apple.com/forums/thread/719762); tutorial for the iOS 26-style setup — [Cindori](https://cindori.com/developer/swiftui-external-display-ios)
- Textream: external display modes Off / Teleprompter / Mirror; mirror flips horizontally, vertically or both for prompter glass. — [github.com/f/textream](https://github.com/f/textream)

### Inferences
- **(judgement)** Two rig setups to support: (#1) phone itself under a beam splitter → mirror the phone's own view (setting already exists); (#2) phone as controller, external monitor under the glass → external scene shows the mirrored prompter only, while the phone shows the normal (unmirrored) view plus controls. Both scenes read the same `@Observable` presenter state, so the cursor stays in sync for free.
- **(judgement)** "Stage Manager on iPhone" is not a thing as far as the sources show; external-display extended desktops are iPad-only. Treat the iPhone case as a non-interactive second scene.

### Gaps
- Could not read Apple's "Presenting content on a connected display" article body, so the iOS 27 change is confirmed only by developer reports.
- AirPlay-to-Apple-TV latency for a live prompter not found.

## 5. Distribution and policy

### Takeaway
Personal use needs the US$99/yr Apple Developer Program for TestFlight and stable installs (it also includes 25 Xcode Cloud hours/month). Add `NSMicrophoneUsageDescription` and, to be safe, `NSSpeechRecognitionUsageDescription` (sources consistently say to request speech authorization for SpeechAnalyzer, but no Apple page states it is mandatory). Apple's own SpeechTranscriber model comes via `AssetInventory`, not the app. If a third-party model is bundled later, Apple-Hosted Background Assets (iOS 26) can host up to 200 GB, though 2026 reports show download failures on iOS 26.4–26.6.

### Cited Findings
- Apple Developer Program: US$99 per membership year; fee waivers for nonprofits, education, government. — [Apple: Membership details](https://developer.apple.com/programs/whats-included/); [Apple: Compare memberships](https://developer.apple.com/support/compare-memberships)
- Membership includes 25 Xcode Cloud compute hours/month since January 2024; unused hours don't roll over. — [Apple news](https://developer.apple.com/news?id=ik9z4ll6); [Xcode Cloud get started](https://developer.apple.com/xcode-cloud/get-started)
- Usage strings: guides for iOS 26 SpeechAnalyzer say to add both `NSSpeechRecognitionUsageDescription` and `NSMicrophoneUsageDescription` and request both permissions before live transcription; a forum poster saw the speech authorization alert when initializing `SFSpeechRecognizer` alongside `SpeechTranscriber`. Missing keys can make an app fail without warning (older SFSpeechRecognizer docs). — [swift-ios-skills speech-recognition](https://tessl.io/registry/dpearson2699/swift-ios-skills/3.9.0/files/skills/speech-recognition/SKILL.md); [levelup.gitconnected.com](https://levelup.gitconnected.com/bring-advanced-speech-to-text-to-your-app-with-speechanalyzer-6ed25a84586c); [Forums tag speech](https://developer.apple.com/forums/tags/speech?page=2); [Microsoft Xamarin docs](https://learn.microsoft.com/en-sg/xamarin/ios/platform/speech)
- SpeechTranscriber models are fetched by the system via `AssetInventory.assetInstallationRequest(supporting:)` → `downloadAndInstall()`; shared system-wide. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- Apple-Hosted Background Assets: host assets (including ML models) outside the app build, up to 200 GB compressed, for TestFlight/App Store apps using Managed Background Assets; updatable independently of app builds; must be used only to download assets and not to collect identifying data or for ads. — [App Store Connect Help: Apple-hosted asset packs](https://developer.apple.com/help/app-store-connect/manage-asset-packs/overview-of-apple-hosted-asset-packs); [Apple docs: Downloading Apple-hosted asset packs](https://developer.apple.com/documentation/backgroundassets/downloading-apple-hosted-asset-packs); [WWDC25 session 325](https://developer.apple.com/videos/play/wwdc2025/325/?time=495)
- Guideline 2.5.2 (no downloaded code that changes features) vs ML models: a DTS engineer reportedly said updating ML models after install is not known to conflict with guidelines and existing apps rely on it (informal; seen via search summary, thread rate-limited on fetch). — [Forums 793131](https://developer.apple.com/forums/thread/793131)
- Managed asset pack downloads failing in production on iOS 26.4–26.6 (NSURLError -3007, XPC 4097, packs "available" with missing files); Apple DTS: "this all sounds very bugworthy" (Sep 2026, FB24785997). — [Forums 845723](https://developer.apple.com/forums/thread/845723); also [Forums 824673](https://developer.apple.com/forums/thread/824673)
- On-Demand Resources is deprecated in favour of Background Assets. — [blakecrosley.com](https://blakecrosley.com/es/blog/on-demand-resources-deprecated-background-assets)
- SwiftData iCloud sync needs the iCloud and Background Modes capabilities; `unique` attributes and `deny` delete rules aren't supported with CloudKit. — [Apple docs: Syncing model data across a person's devices](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices)
- SwiftData + CloudKit sync problems reported on iOS 26 (stalls, Development-vs-Production schema, Query not updating). — [Forums 811675](https://developer.apple.com/forums/thread/811675); [Forums 803764](https://developer.apple.com/forums/thread/803764); [Forums 798951](https://developer.apple.com/forums/thread/798951)
- Open Prompter (MIT, iPhone) reads Markdown scripts directly from iCloud Drive, Obsidian vaults or Files, so edits appear without import; no account, no network calls. — [App Store: Open Prompter](https://apps.apple.com/us/app/id6763611915)

### Inferences
- **(judgement) Storage:** scripts are small text. Simplest: SwiftData (local only) for the script list and settings, no CloudKit in v1, which matches the "scripts never leave the device" rule. Rejected for v1: SwiftData + CloudKit, because of the iOS 26 sync bug reports and the extra capability. A later "open from Files/iCloud Drive" (Open Prompter style, `fileImporter` + security-scoped bookmarks) gives sync without owning a sync stack.
- **(judgement) Import:** paste, `.fileImporter` for `.txt`/`.md`/`.docx`, and a Share Extension or "Open in" (`CFBundleDocumentTypes`) for sending from other apps. `.docx` needs a parser (no built-in iOS API; `NSAttributedString` can read some document types but `.docx` support on iOS is not confirmed here).
- **(judgement) Privacy manifest:** an Xcode privacy manifest (`PrivacyInfo.xcprivacy`) is required for App Store submission; this app would declare no tracking and no collected data, plus required-reason entries for any APIs used (e.g., `UserDefaults` → reason CA92.1). Not verified against Apple's current list this session.
- **(judgement) Personal-only path:** a free Apple ID can run the app on the user's own phone from Xcode, but the paid program is needed for TestFlight and long-lived installs. The free-provisioning expiry (commonly cited as 7 days) was not verified.
- **(judgement)** Using Apple's SpeechTranscriber avoids App Review questions about model downloads entirely, since the OS owns the model.

### Gaps
- No Apple page states whether `NSSpeechRecognitionUsageDescription` / speech authorization is mandatory for SpeechAnalyzer (vs only SFSpeechRecognizer). Must test on device.
- Guideline 2.5.2 text not fetched; DTS comment on model downloads seen only via search summary.
- Privacy manifest required-reason list and free-provisioning profile lifetime not verified.
- `.docx` parsing options on iOS not researched.

## 6. Open-source native teleprompter apps and SpeechAnalyzer samples

### Takeaway
Two open-source Swift teleprompters with voice tracking exist and are worth reading: **Textream** (MIT, 4.6k stars, macOS + iOS 26 companion, word-tracking highlight, tap-to-jump, external display mirror modes) and **Open Prompter** (MIT, iPhone, on-device voice tracking, Markdown from Files/iCloud). For the speech layer, **AuralKit** wraps SpeechAnalyzer/SpeechTranscriber.

### Cited Findings
- Textream: free, MIT, "A free teleprompter for Mac, iPhone, and iPad"; macOS 15+; iOS 26 iPhone/iPad companion (portrait/landscape, mirror mode, optional camera behind prompt, selfie recording without the prompt in the file); builds with Xcode 26; Word Tracking highlights each word as you speak, tap any word to jump, configurable highlight colour; Classic (0.5–8 words/s) and Voice-Activated scroll modes; external display Off/Teleprompter/Mirror with H/V/both flip; Sidecar; browser Remote Connection and Director Mode; 4.6k stars, 345 forks, 204 commits. Its README says Word Tracking uses "macOS speech recognition", which can send audio to Apple; which API (SFSpeechRecognizer vs SpeechAnalyzer) is not stated. — [github.com/f/textream](https://github.com/f/textream)
- Open Prompter: MIT, "every line of code" on GitHub; on-device voice tracking and camera; reads Markdown from iCloud Drive/Obsidian/Files; holds scroll after ~1.5 s of silence; front-camera recording; iOS 17+ with iOS 27 enhancements; repo reported as `github.com/lelanddutcher/open-prompter`, built with xcodegen; ~28–33 stars (directories disagree). — [App Store: Open Prompter](https://apps.apple.com/us/app/id6763611915); [AlternativeTo](https://alternativeto.net/software/open-prompter/about/); [opensourcealternatives.to](https://www.opensourcealternatives.to/item/open-prompter)
- AuralKit (`github.com/rryam/AuralKit`): Swift package for real-time transcription with SpeechAnalyzer/SpeechTranscriber on iOS 26 / macOS 26 (from search summary; repo not fetched). — [search result referencing AuralKit](https://levelup.gitconnected.com/swift-speech-to-text-with-speechanalyzer-11b07e5693a0)
- Closed-source commercial voice-tracking prompters on the App Store: SpeakSync, VoicePrompter AI, Prompter Voice Tracking, Lilt. — [SpeakSync](https://apps.apple.com/us/app/speaksync/id6761032745); [VoicePrompter](https://apps.apple.com/app/id6756851576); [Prompter Voice Tracking](https://apps.apple.com/app/prompter/id6762259685); [Lilt](https://apps.apple.com/app/apple-store/id6772260434)
- A SpeechAnalyzer + ScreenCaptureKit real-time voice input write-up (macOS 26). — [Forums 819555](https://developer.apple.com/forums/thread/819555)

### Inferences
- **(judgement)** Read Textream's iOS target for highlight/scroll/tap-to-jump and external display code; read Open Prompter for on-device speech wiring on iPhone and the Files/iCloud script model. Neither has this project's matcher (tentative vs confirmed cursor, far-jump guard, outline mode) — that remains the differentiator.
- **(judgement)** Apple's own sample code for WWDC25 session 277 (SpeechAnalyzer live transcription sample) is the canonical reference; link not re-fetched this session.

### Gaps
- Did not open the Open Prompter or AuralKit repos to confirm the speech API used, iOS deployment target, or code quality.
- Textream's speech API (SFSpeechRecognizer vs SpeechAnalyzer) unconfirmed.

## 7. Project structure, testing and CI

### Takeaway
**(judgement, lightly sourced)** One Xcode app target plus a local Swift package (`TeleprompterCore`: tokenizer, matcher, outline tracker, simulator, scroll math) tested with Swift Testing on macOS/simulator; speech and audio need a physical device because SpeechTranscriber does not run in the Simulator. CI: Xcode Cloud (25 free hours/month with the program) or GitHub Actions macOS runners for `swift test` and simulator UI tests.

### Cited Findings
- SpeechTranscriber does not run in the iOS Simulator; testing needs a physical device. — [Forums 802863](https://developer.apple.com/forums/thread/802863); [Forums 807739](https://developer.apple.com/forums/thread/807739)
- Xcode Cloud: 25 compute hours/month included with the Apple Developer Program; extra hours by subscription. — [Apple news](https://developer.apple.com/news?id=ik9z4ll6)
- Open Prompter uses xcodegen to generate its Xcode project (keeps `.xcodeproj` out of diffs). — [opensourcealternatives.to](https://www.opensourcealternatives.to/item/open-prompter)
- Textream builds with Xcode 26; camera/recording need a physical device. — [github.com/f/textream](https://github.com/f/textream)

### Inferences
- **(judgement) Layout:**
  - `Packages/TeleprompterCore` (pure Swift, no UIKit/AVFoundation): tokenizer, matcher, outline tracker, config thresholds, speaker simulator. Port `packages/shared` tests and simulator scenarios; keep the "no scenario runs ahead of the speaker" check.
  - `Packages/SpeechEngine`: protocol `TranscriptSource` emitting provider-neutral interim/final word events (the native version of today's server-side normalization), with a SpeechAnalyzer implementation and a simulator implementation for tests and practice mode.
  - `App/`: SwiftUI views (Setup, Presenter, Settings, Diagnostics), `@Observable` presenter model, audio session manager, external display scene.
- **(judgement) Tests:** Swift Testing for Core (fast, runs on macOS via `swift test`); XCUITest for setup → presenter flow driven by the simulator transcript source (no mic needed); manual on-device checklist for mic, AirPods, interruptions, lock/unlock, thermal. This keeps the repo rule "manual mode works without mic/network" testable in CI.
- **(judgement) CI:** GitHub Actions `macos` runner for `swift test` + `xcodebuild test` on a simulator fits the repo's existing single "verify" workflow; Xcode Cloud is the easier route to TestFlight uploads. Both are viable; GitHub Actions keeps CI in one place.
- **(judgement)** Running on the user's own iPhone 18 Pro Max from Xcode needs Developer Mode enabled on the phone and a signing team.

### Gaps
- GitHub Actions macOS runner images with Xcode 26/27 and their cost/minutes multiplier not checked.
- No source checked for Swift Testing vs XCTest status in Xcode 27.
- Device note: the user now says they present from an iPhone 18 Pro Max, while project memory says iPhone 12. Hardware specifics of the iPhone 18 Pro Max (refresh rate range, mic array) were not researched; the claims above assume a ProMotion Pro model.

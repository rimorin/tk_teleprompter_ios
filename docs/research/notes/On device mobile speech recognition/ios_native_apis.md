# Apple on-device speech-to-text APIs for a live voice-following teleprompter (iOS, as of Dec 2026)

Scope: can Apple's built-in Speech framework (SpeechAnalyzer / SpeechTranscriber / DictationTranscriber, and the older SFSpeechRecognizer) follow a speaker word by word for a 20–45 minute talk, fully on device, on an iPhone 12 (A14, 4 GB RAM)?

Research date: 2026-12-21. Release status: SpeechAnalyzer shipped in iOS 26.0 (Sept 2025). iOS 27 shipped 14 Sept 2026. Items from iOS 26 betas are flagged.

## 1. SpeechAnalyzer: SpeechTranscriber vs DictationTranscriber, and does it run on iPhone 12?

### Takeaway
SpeechTranscriber (Apple's new long-form model) needs iOS 26+ and "certain hardware". Apple publishes no device list, but developers report it works on iPhone 12 (A14) and fails on A13 devices (iPhone 11, SE 2nd gen). DictationTranscriber is the fallback: it uses the older dictation model and runs on every device that ran on-device SFSpeechRecognizer. WWDC26 / iOS 27 added only audio-input helpers, not a new public model.

### Cited Findings
- SpeechAnalyzer is a new API in iOS 26 for all platforms; it replaces SFSpeechRecognizer (introduced iOS 10). A session holds modules; adding a transcriber module makes it a transcription session. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- SpeechTranscriber "is available for all platforms but watchOS with certain hardware requirements"; it targets "long-form and distant audio, such as lectures, meetings, and conversations." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- DictationTranscriber "supports the same languages, speech-to-text model, and devices as iOS 10's on-device SFSpeechRecognizer", and users no longer need to enable Siri/keyboard dictation in Settings. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- Apple docs: SpeechTranscriber availability iOS/iPadOS/macOS/tvOS/visionOS/Mac Catalyst 26.0+. Use `isAvailable` ("whether this module is available given the device's hardware and capabilities") or `supportedLocales`; if unsupported, "consider disabling the feature or using DictationTranscriber instead." — [Apple docs: SpeechTranscriber](https://developer.apple.com/documentation/speech/speechtranscriber)
- DictationTranscriber: iOS/iPadOS/macOS/visionOS/Mac Catalyst 26.0+ (no tvOS). "Uses the same speech-to-text machine learning models as system dictation features do, or as SFSpeechRecognizer does when it is configured for on-device operation"; it does not support locales that SFSpeechRecognizer only supports via network. — [Apple docs: DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber)
- Apple DTS (accepted answer, Oct 2025): "We typically do not publish such lists. Instead, we recommend that you use the isAvailable check at runtime, and design a fallback experience if not available." — [Apple Developer Forums 802863](https://developer.apple.com/forums/thread/802863)
- Developer report (Nov 2025): SpeechTranscriber "works on iPhone 12, SE 3rd Gen, iPhone 14 Pro, 15 Pro" and "doesn't work on a SE 2nd Gen". The poster's code also hard-codes iPhone 11 / 11 Pro / 11 Pro Max as unsupported (assumption, not tested in the post). — [Apple Developer Forums 807739](https://developer.apple.com/forums/thread/807739)
- Search summaries of other forum threads report `SpeechTranscriber.isAvailable` = false on iPhone 11 Pro, and another developer running it "from iPhone 12 series ~ iPhone 17 series without problems" (threads not fetched in full; treat as secondhand). — [Forums 806765](https://developer.apple.com/forums/thread/806765), [Forums 801197](https://developer.apple.com/forums/thread/801197)
- SpeechTranscriber does not run in the iOS Simulator (Xcode 26.1 / iOS 26.1 Simulator complaint); testing needs a physical device. — [Forums 802863](https://developer.apple.com/forums/thread/802863); [Forums 807739](https://developer.apple.com/forums/thread/807739)
- Argmax: SpeechAnalyzer runs on "Neural Engine plus CPU (hardcoded)"; iOS 26+/macOS 26+; ~10 languages at launch. — [Argmax blog, June 2025](https://www.argmaxinc.com/blog/apple-and-argmax)
- Apple's "Speech updates" page lists only one post-WWDC25 change, dated June 2026: `AssetInputSequenceProvider` / `CaptureInputSequenceProvider` (feed audio from a file, asset, or mic) and `AnalyzerInputConverter` (convert AVAudioBuffer to supported formats). No new transcriber or model. — [Apple docs: Speech updates](https://developer.apple.com/documentation/updates/speech)
- iOS 27 "Advanced Dictation" runs on Apple's AFM 3 model (English only, iPhone 17 Pro / Pro Max / Air or later) and is not exposed to third-party apps; reportedly no WWDC26 session covered speech recognition. (Community summary, Dec 2026; cites Apple ML research and Apple Support pages.) — [voice2text issue #250](https://github.com/lucharo/voice2text/issues/250), citing [Apple ML research AFM 3](https://machinelearning.apple.com/research/introducing-third-generation-of-apple-foundation-models)
- iOS 27 (released 14 Sept 2026) runs on every iPhone that runs iOS 26, iPhone 11 / SE 2nd gen onward, so iPhone 12 gets iOS 27. — [Forasoft, citing MacRumors](https://www.forasoft.com/blog/article/speech-recognition-with-neural-networks-on-ios-1621)

### Inferences
- iPhone 12 most likely gets SpeechTranscriber (two independent developer reports), and A14 looks like the cut-off. But this is not an Apple guarantee; the app must check `isAvailable` at runtime and fall back to DictationTranscriber.
- A forum theory (unconfirmed) says A13's Neural Engine can run the model but not fast enough for streaming — consistent with the A14 cut-off. Treat as speculation.
- No newer/better on-device model is available to apps in iOS 27; the AFM 3 dictation upgrade is system-only and would not reach iPhone 12 anyway.

### Gaps
- No official Apple hardware list; no report found of SpeechTranscriber on iPhone 12 with measured latency or accuracy.
- Did not find whether Apple updated the SpeechTranscriber model weights silently in iOS 26.x/27 (Apple says the system "will automatically install updates as they become available" — [WWDC25 277](https://developer.apple.com/videos/play/wwdc2025/277/)).

## 2. Streaming behaviour: volatile vs finalized results, latency, word timestamps

### Takeaway
SpeechTranscriber streams two kinds of results: fast "volatile" guesses that get replaced, and "finalized" results that never change. That maps directly onto this project's matcher rule (interim → tentative cursor, final → confirmed cursor). Word-level timing is available via `audioTimeRange`. The only real-world live-mic latency number found is ~0.3–0.5 s to first volatile result on an iPhone 16e (iOS 26.5); nothing measured on iPhone 12.

### Cited Findings
- `reportingOptions: [.volatileResults]` enables immediate, iterative results; without it "the transcriber only delivers finalized results, and none of them replace earlier results." Volatile results "are delivered almost as soon as they're spoken but they are less accurate guesses"; eventually the transcriber delivers one finalized result for that audio range and "won't deliver any more results for this range of audio." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- ReportingOption cases: `volatileResults` ("tentative results for an audio range in addition to the finalized result"), `fastResults` ("biases the transcriber towards responsiveness, yielding faster but also less accurate results"), `alternativeTranscriptions`. — [Apple docs: SpeechTranscriber.ReportingOption](https://developer.apple.com/documentation/speech/speechtranscriber/reportingoption)
- `attributeOptions: [.audioTimeRange]` gives each text run a `CMTimeRange`; timecodes are "precise down to an individual audio sample." Presets: `.offlineTranscription` and `.progressiveLiveTranscription` (live, without timestamps). — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- At end of input, call `finalizeAndFinishThroughEndOfInput()` so any volatile results get finalized. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- Apple gives no numeric latency or accuracy figures for SpeechAnalyzer; only claims it is "faster and more flexible" than SFSpeechRecognizer's model, for "live transcription experiences that demand low latency." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- Live-mic measurement: ~0.3–0.5 s to first volatile result on iPhone 16e, iOS 26.5, warm start (model installed, locale allocated). A beta-era forum report cited "~14s+" on iPhone 16 Pro, iOS 26.0 beta / Xcode beta 5 (beta behaviour, not shipping). Author calls it "not a controlled head-to-head." — [dev.to simple_memo](https://dev.to/simple_memo/ios-26s-speechanalyzer-on-a-live-mic-the-5-things-the-docs-dont-tell-you-2ng5)
- Same source: a silent failure if the mic format (often 48 kHz) does not match `bestAvailableAudioFormat(compatibleWith:)` — no error, no text; fix by converting every buffer with AVAudioConverter. — [dev.to simple_memo](https://dev.to/simple_memo/ios-26s-speechanalyzer-on-a-live-mic-the-5-things-the-docs-dont-tell-you-2ng5). The June 2026 `AnalyzerInputConverter` / `CaptureInputSequenceProvider` APIs address this. — [Apple docs: Speech updates](https://developer.apple.com/documentation/updates/speech)
- Mac benchmark (vendor IraVoice, 40 clips, clean English): SpeechAnalyzer progressive path median post-speech latency 125–132 ms, p95 194–201 ms, vs whisper.cpp small.en 122–125 ms / p95 152–161 ms (different test paths per engine; seen via search summary, not fetched in full). — [dev.to iravoice](https://dev.to/iravoice/apple-speechanalyzer-vs-whispercpp-a-40-speaker-mac-benchmark-40i4)

### Inferences
- Volatile → tentative cursor and finalized → confirmed cursor is a clean fit for the existing pure matcher; `audioTimeRange` could replace provider word timestamps.
- `fastResults` + `volatileResults` is the likely config for a teleprompter; accuracy cost of `fastResults` is unmeasured.
- iPhone 12 latency will likely be worse than iPhone 16e's 0.3–0.5 s (older Neural Engine), but this is unmeasured — must benchmark on the user's iPhone 12.

### Gaps
- No published volatile-result update cadence (how many updates per second) or time from word spoken to finalization.
- No iPhone 12 latency numbers anywhere.

## 3. Long sessions (20–45 min): duration limits, battery, thermal, memory

### Takeaway
SpeechAnalyzer has no documented duration limit and Apple pitches it for lectures and meetings. Its model runs outside the app's memory, which matters on a 4 GB iPhone 12. The old SFSpeechRecognizer docs still say "plan for a one-minute limit"; WWDC19 said on-device mode lifts limits, but developer reports conflict. No battery or thermal measurements for long live sessions exist for Apple's stack.

### Cited Findings
- SpeechTranscriber is built for "long-form and distant audio, such as lectures, meetings, and conversations." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- "The model is retained in system storage and does not increase the download or storage size of your application, nor does it increase the run-time memory size. It operates outside of your application's memory space." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- SFSpeechRecognizer docs (current, 2026): "Plan for a one-minute limit on audio duration… the framework stops speech recognition tasks that last longer than one minute." Also: per-device daily and per-app limits because it is "a network-based service." — [Apple docs: SFSpeechRecognizer](https://developer.apple.com/documentation/speech/sfspeechrecognizer)
- WWDC19: "A server-based recognition support has limits on number of requests and audio duration. With on-device recognition, these limits do not apply." — [WWDC19 session 256](https://developer.apple.com/videos/play/wwdc2019/256)
- Conflicting developer reports: one says an on-device task still quit after one minute; another transcribed 8-minute files reliably on macOS Catalina (search summary of forum threads). — [Forums 697188](https://developer.apple.com/forums/thread/697188); [Forums 131940](https://developer.apple.com/forums/thread/131940)
- A forum report says SFSpeechRecognitionResult discards previous transcripts when the on-device option is set (title only seen). — [Forums 731761](https://developer.apple.com/forums/thread/731761)
- Third-party claims that SpeechAnalyzer "removes the session time limit" and a "90-minute lecture transcribed in one pass" are uncited. — [Picovoice blog](https://picovoice.ai/blog/ios-speech-recognition/); [Forasoft](https://www.forasoft.com/blog/article/speech-recognition-with-neural-networks-on-ios-1621)
- No Apple-specific battery figure found; Forasoft's "<4% extra drain over 60 min on iPhone 15" is a WhisperKit case study, not Apple's stack. — [Forasoft](https://www.forasoft.com/blog/article/speech-recognition-with-neural-networks-on-ios-1621)

### Inferences
- SpeechAnalyzer is the right API for a 45-minute talk; SFSpeechRecognizer would need restart-every-minute logic (gaps at seams, lost context) even on device.
- Out-of-process model means the app's own memory stays small, reducing jetsam risk on 4 GB iPhone 12 — but total system memory and thermals still matter.

### Gaps
- No measured 30–45 minute live session on any iPhone: battery %, thermal state, or accuracy drift. Must be measured on the user's iPhone 12.
- No Apple statement on a maximum SpeechAnalyzer session length.

## 4. Model assets, languages and English accuracy vs Whisper

### Takeaway
The model downloads once via AssetInventory (size unpublished) and is shared system-wide. English accuracy is roughly Whisper-base to Whisper-small class on hard conversational audio (Argmax: 14.0% WER on earnings calls) and better than Whisper-small on clean read speech (2.1% on LibriSpeech clean). It is much faster than Whisper on Mac. All numbers are on Macs, none on iPhone 12.

### Cited Findings
- "Transcription is entirely on device but the models need to be fetched." Use `AssetInventory.assetInstallationRequest(supporting:)` → `downloadAndInstall()` with a progress object; an app can hold "a limited number of languages at a time" and can `deallocate` locales. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- Model size is not published by Apple. — [voice2text issue #250](https://github.com/lucharo/voice2text/issues/250); WWDC25 gives "no download-size figures" — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- Without network on first use, the model cannot download; check `installedLocales` first. — [dev.to simple_memo](https://dev.to/simple_memo/ios-26s-speechanalyzer-on-a-live-mic-the-5-things-the-docs-dont-tell-you-2ng5)
- Argmax (competitor; M4 Mac mini, macOS 26 Beta Seed 1; earnings22 10% subset, ~12 h English earnings calls): WhisperKit whisper-base.en 15.2% WER / 111× speed; **Apple SpeechTranscriber 14.0% / 70×**; whisper-small.en 12.8% / 35×; parakeet-v2 11.7% / 359×. Apple supports ~10 languages vs 100 for Argmax. — [Argmax blog, 20 June 2025](https://www.argmaxinc.com/blog/apple-and-argmax)
- LoroNote (Aug 2026, reported secondhand): SpeechTranscriber 2.12% WER LibriSpeech test-clean, 4.56% test-other, vs Whisper small 3.74% / 7.95%. — [Forasoft](https://www.forasoft.com/blog/article/speech-recognition-with-neural-networks-on-ios-1621); also [BigGo](https://finance.biggo.com/news/cd1c4c76-2545-435d-9c05-9e6b9ec88f5d)
- IraVoice (vendor, Mac, 40 clips clean English): SpeechAnalyzer 1.98% WER vs whisper.cpp small.en 4.28% (search summary). — [dev.to iravoice](https://dev.to/iravoice/apple-speechanalyzer-vs-whispercpp-a-40-speaker-mac-benchmark-40i4)
- MacStories (macOS Tahoe beta, June 2025): 34-min, 7 GB video transcribed in 0:45 with SpeechAnalyzer (Yap) vs 1:41 MacWhisper Large V3 Turbo (2.2× faster); "no noticeable difference in transcription quality"; all tools struggled with last names and the show name. — [MacStories](https://www.macstories.net/stories/hands-on-how-apples-new-speech-apis-outpace-whisper-for-lightning-fast-transcription/)

### Inferences
- For a teleprompter, the matcher tolerates moderate WER (it aligns to a known script), so Whisper-small-class accuracy is likely enough; proper nouns and jargon are the weak spot (see section 5).
- The Argmax and LoroNote numbers differ mainly because of dataset difficulty (noisy calls vs clean reading), not a real contradiction. Argmax tested a beta OS.

### Gaps
- No WER or speed measured on iPhone (any model) for SpeechTranscriber; no comparison to Deepgram Nova-3/Flux (what the app uses today).
- No published download size or exact language list (use `supportedLocales` at runtime).

## 5. Custom vocabulary / biasing

### Takeaway
SpeechTranscriber ignores custom vocabulary. `AnalysisContext.contextualStrings` and `SFSpeechLanguageModel` only work with DictationTranscriber (the older model). So the app must choose: better long-form model without biasing, or older model with script-word biasing. The project's fuzzy script matcher already covers much of what biasing would.

### Cited Findings
- DictationTranscriber "Improve accuracy": bias with `AnalysisContext.contextualStrings` set on the SpeechAnalyzer; custom vocabulary via `SFSpeechLanguageModel` + `customizedLanguage(modelConfiguration:)` content hint; `farField` hint for distant speech. — [Apple docs: DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber)
- Accepted forum answer (account "Apple_Agent", Jan 2026): contextual strings "only affect DictationTranscriber. SpeechTranscriber ignores them"; suggests `SFSpeechLanguageModel` as alternative. A developer (Apr 2026) kept SpeechTranscriber and used Levenshtein fuzzy matching after transcription instead. — [Apple Developer Forums 811083](https://developer.apple.com/forums/thread/811083)
- Same conclusion from a separate developer. — [Apple Developer Forums 801877](https://developer.apple.com/forums/thread/801877)
- Argmax: SpeechAnalyzer lacks custom vocabulary; on keyword recognition, older SFSpeechRecognizer (with custom vocabulary) beat it. — [Argmax blog](https://www.argmaxinc.com/blog/apple-and-argmax)
- As of iOS 26.0 SpeechAnalyzer has no equivalent of SFSpeechRecognizer's `contextualStrings` (author's statement for the SpeechTranscriber path). — [dev.to simple_memo](https://dev.to/simple_memo/ios-26s-speechanalyzer-on-a-live-mic-the-5-things-the-docs-dont-tell-you-2ng5)

### Inferences
- A teleprompter knows the script in advance, so DictationTranscriber + contextualStrings (rare script words, names) is a real option to A/B against SpeechTranscriber.
- The "Apple_Agent" account is the accepted answer but its Apple-employee status is not explicit on the page.

### Gaps
- No measured gain from contextualStrings on DictationTranscriber; no iOS 27 change to biasing found.

## 6. Privacy and platform restrictions

### Takeaway
SpeechAnalyzer is on-device only: audio never leaves the phone once the model is downloaded. SFSpeechRecognizer is on-device only if `requiresOnDeviceRecognition` is set. Nothing found on background/screen-dim restrictions specific to SpeechAnalyzer.

### Cited Findings
- "Transcription is entirely on device but the models need to be fetched"; "we wanted to keep speech private. Our new, on-device model achieves all of that." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- SpeechTranscriber model has no server path; SFSpeechRecognizer can still fall back to Apple servers unless `requiresOnDeviceRecognition` is set. — [voice2text issue #250](https://github.com/lucharo/voice2text/issues/250)
- WWDC19: "With on-device support, your user's data will not be sent to Apple servers"; server mode automatically falls back to on-device if the server is unavailable. — [WWDC19 session 256](https://developer.apple.com/videos/play/wwdc2019/256)
- On iOS, configure AVAudioSession (`.playAndRecord`, `.spokenAudio`) and enable microphone usage in project settings. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- SFSpeechRecognizer docs advise reminding users when recording (visual indicator, sounds). — [Apple docs: SFSpeechRecognizer](https://developer.apple.com/documentation/speech/sfspeechrecognizer)

### Inferences
- Fits the project rule "scripts never leave the browser" and removes the need for a server relay and API key on iOS.
- A teleprompter keeps the screen on (idle timer disabled) and the app in the foreground, so background-audio rules probably don't apply; unverified.

### Gaps
- Not found: whether SpeechAnalyzer requires the Speech Recognition permission prompt (`NSSpeechRecognitionUsageDescription`) in addition to mic permission; App Store review notes; behaviour on screen lock / background audio mode during SpeechAnalyzer sessions.

## 7. SFSpeechRecognizer on-device mode (fallback for older iOS)

### Takeaway
SFSpeechRecognizer is not formally deprecated in the docs, but Apple presents SpeechAnalyzer as its replacement. On-device mode works back to A9 devices, but it carries the documented one-minute guidance, conflicting reports about long sessions, and the older dictation model (same one DictationTranscriber uses).

### Cited Findings
- SFSpeechRecognizer docs show availability iOS 10.0+ with no deprecation marker; still contain the one-minute guidance and per-day limits. — [Apple docs: SFSpeechRecognizer](https://developer.apple.com/documentation/speech/sfspeechrecognizer)
- SpeechAnalyzer "replaces SFSpeechRecognizer." — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- On-device support: "All iPhones and iPads with Apple A9 or later"; "over 10 languages"; "Accuracy is good on-device, but you may find it is better on server." — [WWDC19 session 256](https://developer.apple.com/videos/play/wwdc2019/256)
- On-device SFSpeechRecognizer uses the same model as DictationTranscriber. — [Apple docs: DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber)
- SFSpeechRecognizer beat SpeechAnalyzer on custom keywords (with custom vocabulary). — [Argmax blog](https://www.argmaxinc.com/blog/apple-and-argmax)

### Inferences
- Since iPhone 12 runs iOS 26/27, there is no reason to build on SFSpeechRecognizer; DictationTranscriber gives the same model inside the newer API.

### Gaps
- No measured partial-result cadence or latency for on-device SFSpeechRecognizer found.
- Did not resolve the forum conflict on whether the one-minute cap applies on-device (Forums 697188 returned HTTP 429).

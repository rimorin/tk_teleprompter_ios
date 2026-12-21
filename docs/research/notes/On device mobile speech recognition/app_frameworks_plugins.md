# App frameworks and plugins for an on-device speech teleprompter (iOS + Android), December 2026

Repo stats (stars / open issues / last push / latest release) were pulled live with `gh api` on 2026-12-21. Each row links to its GitHub repo.

| Package | Route | Stars | Open issues | Latest release | Engine |
|---|---|---|---|---|---|
| [ionic-team/capacitor](https://github.com/ionic-team/capacitor) | Capacitor core | 17,320 | 142 | 9.2.0 (2026-12-11) | n/a |
| [capacitor-community/speech-recognition](https://github.com/capacitor-community/speech-recognition) | Capacitor | 129 | 22 | v9.0.0 (2026-12-14) | SFSpeechRecognizer / Android SpeechRecognizer |
| [Cap-go/capacitor-speech-recognition](https://github.com/Cap-go/capacitor-speech-recognition) | Capacitor | 20 | 2 | 9.0.1 (2026-12-11) | SFSpeechRecognizer, **SpeechAnalyzer on iOS 26+ (opt-in)**, Android SpeechRecognizer |
| [capacitor-community/keep-awake](https://github.com/capacitor-community/keep-awake) | Capacitor | 175 | 10 | v9.0.0 (2026-12-14) | n/a |
| [jamsch/expo-speech-recognition](https://github.com/jamsch/expo-speech-recognition) | Expo / RN | 703 | 54 | v58.2.0 (2026-12-06) | SFSpeechRecognizer / Android SpeechRecognizer |
| [software-mansion/react-native-executorch](https://github.com/software-mansion/react-native-executorch) | RN | 1,828 | 45 | v1.0.4-libs (2026-12-17) | ExecuTorch (Whisper, Qwen3-ASR, Cohere Transcribe) |
| [mybigday/whisper.rn](https://github.com/mybigday/whisper.rn) | RN | 813 | 4 | v0.8.0-rc.4 (2026-12-01, a pre-release) | whisper.cpp (Whisper + Parakeet TDT) |
| [riderodd/react-native-vosk](https://github.com/riderodd/react-native-vosk) | RN | 100 | 11 | v2.2.0 (2026-11-09) | Vosk (Kaldi) |
| [XDcobra/react-native-sherpa-onnx](https://github.com/XDcobra/react-native-sherpa-onnx) | RN | 49 | 5 | v0.4.4 (2026-09-08); pushed 2026-12-21 | sherpa-onnx |
| [DaveyEke/expo-speech-transcriber](https://github.com/DaveyEke/expo-speech-transcriber) | Expo | 153 | 3 | v0.1.6 (2025-12-03); last push 2025-12-10 | SpeechAnalyzer (iOS only) |
| [callstackincubator/ai](https://github.com/callstackincubator/ai) (`@react-native-ai/apple`) | RN | 1,459 | 21 | v0.13.0 (2026-11-11) | SpeechAnalyzer (batch) |
| [k2-fsa/sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) | Upstream (C++/Swift/Kotlin/Flutter) | 16,753 | 718 | model tag 2026-12-17; pushed 2026-12-20 | sherpa-onnx |

## Capacitor (wrap the Vite build in a WebView + native plugin)

### Takeaway
Capacitor keeps almost all of today's React DOM UI and TypeScript, and partial results reach JS through `addListener` events. The maintained Capgo fork of the community speech plugin is the only open-source Capacitor plugin found that uses Apple's iOS 26 SpeechAnalyzer. No Capacitor plugin exists for sherpa-onnx or Whisper, so a fully self-chosen model (sherpa-onnx, Moonshine, Parakeet) means writing your own native plugin.

### Cited Findings
**How plugins stream to JS**
- An iOS plugin sends events with `self.notifyListeners("myPluginEvent", data: [:])`. JS subscribes with `Plugin.addListener('myPluginEvent', …)` and calls `remove()` on the returned handle to stop. Data crossing the bridge must be JSON-serializable. A call can be kept alive with `bridge?.saveCall(call)` to "periodically return data such as streaming live geolocation data". — [Capacitor iOS plugin guide](https://capacitorjs.com/docs/plugins/ios)
- The Capacitor docs page does not discuss bridge throughput or batching. — [Capacitor iOS plugin guide](https://capacitorjs.com/docs/plugins/ios) (see Gaps)
- Capacitor 9 needs Node.js 24+, iOS 16+ (Xcode 27) and Android minSdk 26 / compileSdk 37. — [Cap-go/capacitor-speech-recognition README](https://github.com/Cap-go/capacitor-speech-recognition)

**@capacitor-community/speech-recognition (v9.0.0, 2026-12-14, 129 stars, 22 open issues)**
- It has a `partialResults` option and a `partialResults` event carrying `{ matches: string[] }`. "On Android it doesn't work if popup is true". There is no `continuous` option and no on-device option in `UtteranceOptions` (only `language`, `maxResults`, `prompt`, `popup`, `partialResults`). — [README](https://github.com/capacitor-community/speech-recognition)
- The iOS source sets `AVAudioSession` to `.playAndRecord` with `.defaultToSpeaker` and sets `shouldReportPartialResults`. It never sets `requiresOnDeviceRecognition`, so iOS may send audio to Apple's servers. — [SpeechRecognition.swift](https://github.com/capacitor-community/speech-recognition/blob/HEAD/ios/Sources/SpeechRecognitionPlugin/SpeechRecognition.swift)
- The Android source sets `EXTRA_PARTIAL_RESULTS` and `DICTATION_MODE`. It does not use `EXTRA_PREFER_OFFLINE` or `createOnDeviceSpeechRecognizer`. — [SpeechRecognition.java](https://github.com/capacitor-community/speech-recognition/blob/HEAD/android/src/main/java/com/getcapacitor/community/speechrecognition/SpeechRecognition.java)
- Open bugs that would hurt a teleprompter:
  - an iOS crash on `start()` when a session is restarted ([#128](https://github.com/capacitor-community/speech-recognition/issues/128), 2026-08)
  - Android `stop()` never resolving, and a stale recognizer after partialResults that breaks restart ([#127](https://github.com/capacitor-community/speech-recognition/issues/127))
  - Android `ERROR_SERVER_DISCONNECTED` on every other start on API 35 ([#124](https://github.com/capacitor-community/speech-recognition/issues/124))
  - partialResults missing on Android ([#123](https://github.com/capacitor-community/speech-recognition/issues/123))
  - "Running completely offline" is still an open feature request ([#106](https://github.com/capacitor-community/speech-recognition/issues/106)), as is longer silence before it stops listening ([#102](https://github.com/capacitor-community/speech-recognition/issues/102)).

**@capgo/capacitor-speech-recognition (9.0.1, 2026-12-11, 20 stars, 2 open issues)**
- It is a fork of the community plugin. It merges that repo's PRs: iOS punctuation (#74), Android segmented results and silence handling (#104), and the recognitionRequest crash fix (#105). It adds configurable silence windows and streaming segment listeners. — [README](https://github.com/Cap-go/capacitor-speech-recognition)
- `useOnDeviceRecognition: true` makes it use "Apple's `SpeechAnalyzer` / `SpeechTranscriber` stack" on iOS 26+ and "the on-device `SpeechRecognizer` path" on recent Android. `isOnDeviceRecognitionAvailable()` checks support first. On Android, on-device mode works only inline (`popup: false`), and the language model may need downloading first. — [README](https://github.com/Cap-go/capacitor-speech-recognition)
- Events: `partialResults`, `segmentResults`, `endOfSegmentedSession`, `listeningState`, `error`. Segmented results are Android only. `continuousPTT` is "experimental": it keeps a session alive by restarting recognition each time a segment finalizes. — [README](https://github.com/Cap-go/capacitor-speech-recognition)

**Capawesome speech-recognition (paid)**
- It needs a Capawesome Cloud plan and a license key. It can force on-device-only recognition with `requireOnDeviceRecognition` (Android SDK 33+, iOS). It has opt-in support for Apple's `SpeechTranscriber` (iOS 26+), which avoids the "Speech data will be sent to Apple" dialog. It has a `partialResult` event, but "continuous listening is not supported". — [Capawesome docs](https://capawesome.io/docs/sdks/capacitor/speech-recognition/)

**Vosk / sherpa-onnx / Whisper for Capacitor**
- `capacitor-offline-speech-recognition` wraps Vosk on Android and iOS with downloadable models. Its adoption is low and its maintenance is unverified. — [pkgstats](https://www.pkgstats.com/pkg:capacitor-offline-speech-recognition)
- `vosk-speech-recognition-capacitor` has only a handful of downloads. — [socket.dev](https://socket.dev/npm/package/vosk-speech-recognition-capacitor)
- No Capacitor plugin was found that wraps sherpa-onnx or whisper.cpp. sherpa-onnx's maintained mobile bindings are for React Native and Flutter. — [search results; XDcobra/react-native-sherpa-onnx](https://github.com/XDcobra/react-native-sherpa-onnx)

**Microphone in WKWebView (the alternative of running a model in the WebView)**
- WebKit bug: each `getUserMedia()` call in a WKWebView can show a new permission popup. — [WebKit bug 215884](https://bugs.webkit.org/show_bug.cgi?id=215884)
- Capacitor ≥ 3.4 includes WKUIDelegate code that stops repeat prompts. If the app's mic permission is off in Settings, the web prompt does not come back. — [Ionic forum](https://forum.ionicframework.com/t/prevent-for-reprompting-webrtc-webview-permissions-ios15/215240)
- A WKWebView getUserMedia microphone is muted when the app goes to the background. — [Apple Developer Forums 689182](https://developer.apple.com/forums/thread/689182)

**Screen awake**
- `@capacitor-community/keep-awake` (v9.0.0, 2026-12-14) provides `KeepAwake.keepAwake()`, `allowSleep()`, `isSupported()` and `isKeptAwake()`. — [keep-awake](https://github.com/capacitor-community/keep-awake)

### Inferences
- For this app, Capacitor is the smallest change. The setup, presenter, matcher, tokenizer and CSS stay as they are. A small adapter maps plugin events to the existing `{kind:'interim'|'final', text, words[]}` event. Only the AudioWorklet → WebSocket path is replaced.
- Event rate is low with OS recognizers: a partial result is a short string every ~100–300 ms. JSON bridge cost should not matter. Streaming raw PCM over the bridge to run a model in JS/WASM would be the costly path, and is not needed.
- Neither Capacitor speech plugin exposes word timings or confidence in its documented events. The matcher would get `words[]` built by tokenizing `text`.
- A sherpa-onnx (or Moonshine/Parakeet) route on Capacitor means writing a custom plugin. It would be about 300–600 lines across Swift and Kotlin, wrapping the upstream sherpa-onnx Swift/Kotlin APIs and emitting `notifyListeners('partial', …)`. That is moderate work, and it is the same native code a React Native module would need.
- The community plugin has no on-device flag and open restart bugs, so it is a poor base. The Capgo fork is newer but small (20 stars); expect to fork or vendor it.

### Gaps
- I found no published numbers on Capacitor bridge event throughput or latency per `notifyListeners` call.
- I did not verify whether the Capgo SpeechAnalyzer path returns volatile results as `partialResults`, how often it emits them, or whether it handles a 20–40 minute talk without restarts.
- I did not research Capacitor background behaviour (UIBackgroundModes `audio` with a native recognizer) beyond the getUserMedia mute report.

## React Native / Expo

### Takeaway
React Native has the richest set of on-device speech options:
- `expo-speech-recognition` for the OS recognizers, with on-device mode, continuous mode, word timing and AVAudioSession control
- `react-native-executorch` and `whisper.rn` for bundled Whisper or Parakeet
- `react-native-sherpa-onnx` for true streaming transducers
- small libraries for iOS 26 SpeechAnalyzer

The cost is rewriting the React DOM UI and CSS in React Native primitives. The matcher and `packages/shared` TypeScript would carry over unchanged.

### Cited Findings
**expo-speech-recognition (jamsch) — v58.2.0, 2026-12-06, 703 stars, 54 open issues**
- Options include `interimResults`, `continuous` ("Not supported on Android 12 and below"), `requiresOnDeviceRecognition`, `addsPunctuation` (on Android 13+ only with on-device), `contextualStrings` (vocabulary bias), `androidIntentOptions` (e.g. `EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS`), and `volumeChangeEventOptions`. — [README](https://github.com/jamsch/expo-speech-recognition)
- `iosCategory` sets the audio session, e.g. `{ category: "playAndRecord", categoryOptions: ["defaultToSpeaker", "allowBluetooth"], mode: "measurement" }`. Helpers: `getAudioSessionCategoryAndOptionsIOS()` and `setAudioCategoryIOS()`. There is also an `interrupted` error for phone calls, Siri and alarms. — [README](https://github.com/jamsch/expo-speech-recognition)
- Feature matrix: continuous recognition, on-device recognition and recording are ❌ on Android 12 and below and ✅ on Android 13, Android 14+ and iOS 17+. "Word Confidence & Timing" is ✅ on iOS and on Android 14+ only with on-device. On-device on Android "requires language model download". — [README](https://github.com/jamsch/expo-speech-recognition)
- On Android, continuous mode "runs as a segmented session": after each final result, the next partial and final results cover a new segment. On iOS, "you should expect one final result before speech recognition has stopped". If `continuous` is false on iOS, recognition stops after 3 s of silence. — [README](https://github.com/jamsch/expo-speech-recognition)
- On Android 13+ you may need `getSupportedLocales()` and then `androidTriggerOfflineModelDownload()`. On-device needs the `com.google.android.tts` package installed and enabled. Android plays a start/stop beep, which continuous mode avoids. — [README](https://github.com/jamsch/expo-speech-recognition)
- The README does not mention SpeechAnalyzer. iOS uses SFSpeechRecognizer. — [README](https://github.com/jamsch/expo-speech-recognition)
- Open issue: "Recognizer is unavailable with iOS 26.4" (2026-03-25, 10 comments, still open). — [#145](https://github.com/jamsch/expo-speech-recognition/issues/145)

**iOS 26 SpeechAnalyzer bindings for RN/Expo**
- Apple introduced SpeechAnalyzer in iOS 26 as a new API for all its platforms. — [WWDC25 session 277](https://developer.apple.com/videos/play/wwdc2025/277/)
- `expo-speech-transcriber` is iOS-only, with a real-time hook and an `isAnalyzerAvailable()` check. It has 153 stars, last released v0.1.6 on 2025-12-03 and has not been pushed since 2025-12-10, so it looks stale. — [repo](https://github.com/DaveyEke/expo-speech-transcriber)
- `@gmessier/nitro-speech` uses SpeechAnalyzer/SpeechTranscriber on iOS 26+ through Nitro Modules. Its GitHub repo was not reachable (404). — [pkgstats](https://www.pkgstats.com/pkg:@gmessier/nitro-speech)
- `@react-native-ai/apple` (Callstack) transcribes with SpeechAnalyzer through the AI SDK's `experimental_transcribe`. The post shows batch use, not streaming. It returns per-word `startTime` and `endTime`. Language assets live in a system-wide catalog and "add nothing to app size". A cited community benchmark: a 34-minute file in 45 s, versus 1 min 41 s for MacWhisper Large V3 Turbo. — [Callstack blog, 2025-08-06](https://www.callstack.com/blog/on-device-speech-transcription-with-apple-speechanalyzer)

**react-native-executorch (Software Mansion) — 1,828 stars, 45 open issues, latest libs release 2026-12-17**
- Requires RN 0.83+ or Expo SDK 55+ with a development build (Expo Go is not supported), and iOS 17+ / Android 8+ (minSdk 26). Model downloads send an anonymous telemetry event; turn it off with `setTelemetryEnabled(false)`. — [README](https://github.com/software-mansion/react-native-executorch)
- Speech-to-text supports Whisper, Qwen3-ASR and Cohere Transcribe, each with an integrated FSMN VAD. The current docs do not mention Moonshine. — [STT docs](https://github.com/software-mansion/react-native-executorch/blob/main/docs/docs/02-extensions/speech/03-speech-to-text.md)
- Live streaming API: `stream()` is an async generator yielding `{ committed, nonCommitted }`, `streamInsert(pcm)` feeds audio, and `streamStop()` ends the stream. "Whisper continuously transcribes the active speech window into `nonCommitted` text. Once the speaker pauses… that segment is finalized and appended to `committed`." Mic audio comes from `react-native-audio-api`. — [STT docs](https://github.com/software-mansion/react-native-executorch/blob/main/docs/docs/02-extensions/speech/03-speech-to-text.md)
- Model sizes: Whisper Tiny 57.1–221.8 MB, Base 97.8–380.2 MB, Small 276 MB–1.05 GB. Backends: XNNPACK, Core ML, MLX, Vulkan; QNN opt-in. — [STT docs](https://github.com/software-mansion/react-native-executorch/blob/main/docs/docs/02-extensions/speech/03-speech-to-text.md), [README](https://github.com/software-mansion/react-native-executorch)

**whisper.rn (mybigday) — 813 stars, 4 open issues, v0.8.0-rc.4 (2026-12-01)**
- It binds Whisper and NVIDIA Parakeet TDT through whisper.cpp. It offers a `RealtimeTranscriber` and a streaming Silero VAD (`createStream()`, 32 ms hop). It can use the Hexagon NPU on Snapdragon 8 Gen 1 and newer. — [README](https://github.com/mybigday/whisper.rn)
- Parakeet TDT 0.6B v3 GGUF sizes: q4_0 356 MB, q8_0 669 MB, f16 1.26 GB. "The example app downloads these models at runtime because they are too large to bundle." — [README](https://github.com/mybigday/whisper.rn)
- "Whisper always encodes a 30 s window." The `audioCtx` shrink trick is ignored while the Core ML encoder is active on iOS. — [README](https://github.com/mybigday/whisper.rn)
- Expo needs prebuild. — [README](https://github.com/mybigday/whisper.rn)

**react-native-vosk — v2.2.0 (2026-11-09), 100 stars**
- It needs RN 0.80+ / Expo SDK 54+ and has an Expo config plugin. It emits `onPartialResult` and `onResult`, and supports an optional `grammar` list. Models are bundled; downloading a model at runtime is "experimental". — [README](https://github.com/riderodd/react-native-vosk)

**react-native-sherpa-onnx (XDcobra) — 49 stars, v0.4.4, pushed 2026-12-21**
- It is a TurboModule. It supports online (streaming) STT with partial results and endpoint detection, plus a native "PCM live stream" mic capture. Streaming models: transducer/zipformer, paraformer, zipformer2_ctc, nemo_ctc, tone_ctc. It says it is "Production Ready" on both platforms. — [README](https://github.com/XDcobra/react-native-sherpa-onnx)
- The iOS XCFramework (~80 MB) is downloaded at `pod install`. It supports Android Play Asset Delivery and has a download manager (foreground service, `POST_NOTIFICATIONS`). — [README](https://github.com/XDcobra/react-native-sherpa-onnx)
- The API changed between 0.2.x and 0.3.0. — [README](https://github.com/XDcobra/react-native-sherpa-onnx)

### Inferences
- **True streaming vs re-decoding.** For a teleprompter that needs word-level interim results every ~200 ms:
  - The best fits are the OS recognizers (SFSpeechRecognizer or SpeechAnalyzer volatile results) and sherpa-onnx streaming transducers.
  - Whisper-based routes (executorch, whisper.rn) re-decode VAD-bounded windows. They commit text only at pauses, so the confirmed cursor would lag in long unbroken sentences.
- **SpeechAnalyzer coverage is thin.** No mature RN/Expo binding exposes SpeechAnalyzer with live volatile results plus word timing. A small custom Expo Module in Swift is likely needed if you want SpeechAnalyzer specifically.
- **Rewrite cost for React Native.** Every DOM element, CSS file, AudioWorklet and WebSocket client in `apps/web` would be rewritten with `View`/`Text`/`ScrollView` and StyleSheet or NativeWind. `packages/shared` (matcher, tokenizer, schemas, simulator) runs as-is in Hermes, because it is pure TypeScript with no DOM or I/O.
- **Smooth scrolling.** A teleprompter scroll is smoother as a native ScrollView driven by Reanimated than in a WebView. That is an upside of React Native, but not a requirement.

### Gaps
- I found no published 2025–2026 article that measures the Capacitor vs React Native rewrite effort for an app like this. The estimates above are my inference.
- I did not confirm whether `expo-speech-transcriber` or `nitro-speech` emit volatile (partial) results with word ranges during live mic capture.
- There are no per-device latency numbers for executorch streaming Whisper Tiny/Base on an iPhone 12-class device in the docs I read.

## Flutter and fully native (Swift + Kotlin)

### Takeaway
Flutter has a strong first-party sherpa-onnx package with streaming ASR. Fully native gives direct SpeechAnalyzer and Android `SpeechRecognizer` access with no bridge. Both force a full UI rewrite and either a port of the TypeScript matcher or embedding a JS engine. They cost the most for this TS-centric codebase.

### Cited Findings
- The Flutter `sherpa_onnx` package is at v2.0.4, published about 12 days before 2026-12-21. It supports Android and iOS (arm64), with streaming and non-streaming speech-to-text. It has 131 likes and 162k downloads. Its notes say "You need to build from source for iOS" for the prebuilt demo apps. — [pub.dev sherpa_onnx](https://pub.dev/packages/sherpa_onnx)
- Flutter packages `apple_speech` and `liquid_speech` expose SpeechTranscriber. Use requires checking `Speech.isAnalyzerSupported()` and `SpeechTranscriber.isAvailable()`, because it needs supported hardware and installed locale assets. — [pub.dev apple_speech](https://pub.dev/documentation/apple_speech/latest/), [liquid_speech](https://pub.dev/documentation/liquid_speech/latest/)
- Upstream sherpa-onnx (16,753 stars, 718 open issues, pushed 2026-12-20) is the shared engine under the RN and Flutter bindings. — [k2-fsa/sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx)

### Inferences
- Ways to reuse the TS matcher outside a JS runtime:
  - **Port it.** Rewrite to Dart, Swift or Kotlin and keep the existing `tracker.test.ts` scenarios as a cross-language golden test.
  - **Embed a JS engine.** JavaScriptCore is built into iOS. On Android use QuickJS or Hermes. Call `update(ctx, state, event)` with JSON in and out. The matcher is pure and small, so this is workable. It adds a second runtime, though, and needs debugging across the boundary.
- Fully native is only worth it if the team wants two native codebases anyway. Otherwise Capacitor or React Native reuse far more.

### Gaps
- I did not find sources on JavaScriptCore/QuickJS call overhead for a matcher called ~5–10 times per second. It is likely negligible, but unmeasured.
- I did not research Flutter WebView reuse of the React UI, or Kotlin Multiplatform.

## Practical issues: audio session, Bluetooth, app size, model download, store policy

### Takeaway
Use `.playAndRecord` with `allowBluetooth` (and probably `.measurement` mode or the voice-processing option) on iOS. Prefer OS recognizers or SpeechAnalyzer when app size matters, since their assets live outside the app. Bundled-model routes add roughly 40–700 MB, so download the model on first run; Apple staff say downloading data-only models is acceptable.

### Cited Findings
- `expo-speech-recognition` exposes `iosCategory` with `playAndRecord`, `defaultToSpeaker`, `allowBluetooth` and `mode: "measurement"`, plus a "Voice Processing" feature (iOS only) to "prevent microphone feedback". — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- The community Capacitor plugin hardcodes `.playAndRecord` + `.defaultToSpeaker` without `allowBluetooth`, so Bluetooth mics such as AirPods would not be selected through it unless patched. — [SpeechRecognition.swift](https://github.com/capacitor-community/speech-recognition/blob/HEAD/ios/Sources/SpeechRecognitionPlugin/SpeechRecognition.swift)
- SpeechAnalyzer language assets sit in a system-wide catalog outside the app bundle and add nothing to app size. — [Callstack blog](https://www.callstack.com/blog/on-device-speech-transcription-with-apple-speechanalyzer)
- Android on-device recognition needs the language model downloaded via `androidTriggerOfflineModelDownload()`, and the `com.google.android.tts` package installed and enabled. — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- Bundled-model sizes:
  - Whisper Tiny 57–222 MB and Base 98–380 MB through ExecuTorch — [executorch STT docs](https://github.com/software-mansion/react-native-executorch/blob/main/docs/docs/02-extensions/speech/03-speech-to-text.md)
  - Parakeet TDT 0.6B q4_0 356 MB — [whisper.rn README](https://github.com/mybigday/whisper.rn)
  - The sherpa-onnx iOS framework alone is ~80 MB — [react-native-sherpa-onnx README](https://github.com/XDcobra/react-native-sherpa-onnx)
- An Apple DTS engineer said on the forums that updating ML models after installation "isn't in conflict with App Store guidelines", and that existing apps depend on it. The question covered data-only model files with no executable code. This is an informal forum answer, not guideline text. — [Apple Developer Forums 793131](https://developer.apple.com/forums/thread/793131)
- Apple documents downloading and compiling a Core ML model on the user's device. — [Apple docs](https://developer.apple.com/jp/documentation/coreml/core_ml_api/downloading_and_compiling_a_model_on_the_user_s_device/)
- react-native-sherpa-onnx supports Android Play Asset Delivery for models. Its download manager needs foreground-service permissions declared in Play Console and `POST_NOTIFICATIONS` on API 33+. — [README](https://github.com/XDcobra/react-native-sherpa-onnx)

### Inferences
- The user presents from an iPhone 12, which runs iOS 26, so SpeechAnalyzer is available. That makes the OS-recognizer route the cheapest first experiment on iOS (no model to ship). Android on-device quality differs by vendor (Google vs Samsung recognizers).
- For a Whisper or sherpa-onnx route, download the model on first run, with a progress UI. That keeps the store binary small. Manual mode keeps working before the download finishes, which the project rules already require.

### Gaps
- I did not fetch the exact current text of App Store Guideline 2.5.2 or Apple Background Assets docs.
- I did not fetch Google Play's limits for Play Asset Delivery and its policy on downloading models.
- I found no source on AirPods mic quality or latency with on-device recognizers, or on whether SpeechAnalyzer honours a Bluetooth HFP input route.
- I did not research background behaviour: whether recognition continues when the screen locks, or UIBackgroundModes `audio` rules for recognizers.

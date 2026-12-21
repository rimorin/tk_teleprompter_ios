# Android built-in on-device speech-to-text for a live voice-following teleprompter (as of Dec 2026)

Scope: Android's system `SpeechRecognizer` (platform API), Google's ML Kit GenAI Speech Recognition API (basic and advanced modes), and other Google on-device options. Question: can these follow a speaker word by word, with interim results, fully on device, for a 20–45 minute talk, across Pixel, Samsung and mid-range phones?

## 1. android.speech.SpeechRecognizer: on-device mode, partial results, long sessions

### Takeaway
The platform `SpeechRecognizer` can run on device and stream partial results, but it is built for short utterances. By default it ends at the first pause. Android 13+ (API 33) adds "segmented sessions" that keep one session open across pauses, but every one of these knobs is officially a hint that the recognizer "may ignore". No source documents a session cap, and no developer report shows a 20–45 minute on-device session working, so long-session reliability is unproven and must be tested per device.

### Cited Findings
**Official framing and API levels**
- The class docs say: "The implementation of this API is likely to stream audio to remote servers to perform speech recognition. As such this API is not intended to be used for continuous recognition, which would consume a significant amount of battery and bandwidth." Methods must be called from the main thread, and `RECORD_AUDIO` is required. — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)
- `createOnDeviceSpeechRecognizer(Context)` and `isOnDeviceRecognitionAvailable(Context)` were added in API 31 (Android 12). `createOnDeviceSpeechRecognizer` throws `UnsupportedOperationException` if `isOnDeviceRecognitionAvailable` is false. — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)
- **Both methods are now marked "Deprecated in API level 10000"**, with the note "Use `SpeechRecognizer.createSpeechRecognizer(Context)` with `RecognizerIntent.EXTRA_PREFER_OFFLINE` instead." API level 10000 is the placeholder for an unreleased platform version; the API diff for the "d-beta2" build also lists them as newly deprecated. — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer); [API diff d-beta2](https://developer.android.com/sdk/api_diff/d-beta2/android/speech/SpeechRecognizer)
- `isOnDeviceRecognitionAvailable` works by reading the platform resource `config_defaultOnDeviceSpeechRecognitionService` and checking that this component is installed and registered. So availability depends on the OEM setting that resource. — [SpeechRecognizer.java (AOSP mirror)](https://git.aicp-rom.com/frameworks_base.git/plain/core/java/android/speech/SpeechRecognizer.java)
- Apps targeting Android 11+ must declare a `<queries>` entry for `android.speech.RecognitionService`. — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)
- Errors added in API 31 include `ERROR_LANGUAGE_NOT_SUPPORTED` (12), `ERROR_LANGUAGE_UNAVAILABLE` (13, "supported, but not available currently (e.g. not downloaded yet)"), `ERROR_SERVER_DISCONNECTED` (11) and `ERROR_TOO_MANY_REQUESTS` (10). — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)

**RecognizerIntent extras that matter here**
- `EXTRA_PREFER_OFFLINE` (API 23): "indicate whether to only use an offline speech recognition engine. The default is false… Depending on the recognizer implementation, these values may have no effect." — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent). Conflict: a GitHub audit issue calls it "API 33+ only"; the official reference says API 23. — [Llamenos issue #2163](https://github.com/Llamenos-Hotline/llamenos-platform/issues/2163)
- `EXTRA_PARTIAL_RESULTS` (API 8): default false; "The server may ignore a request for partial results in some or all cases." No cadence is documented. — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent)
- `EXTRA_SEGMENTED_SESSION` (API 33): a String whose value names the bounding extra: `EXTRA_AUDIO_SOURCE`, `EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS` or `EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS`. When supported, results arrive via `onSegmentResults(Bundle)` and the session ends with `onEndOfSegmentedSession()`. "Depending on the recognizer implementation, this value may have no effect." — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent)
- `EXTRA_AUDIO_SOURCE` (API 33): app passes a `ParcelFileDescriptor` of its own audio (default 16 kHz, mono, PCM 16-bit). Used as the segmented-session type, "The recognition session will end when and only when the audio is closed." — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent)
- `EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS` / `COMPLETE_SILENCE_LENGTH_MILLIS` / `POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS` (API 8): docs say it is "extremely rare you'd want to specify this", "certain values may cause undesired or unexpected results", and they "may have no effect". — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent)
- `EXTRA_REQUEST_WORD_TIMING` and `EXTRA_REQUEST_WORD_CONFIDENCE` (API 34) apply to **final** results only. `RECOGNITION_PARTS` (API 34) gives per-word parts in `onResults` / `onSegmentResults`. — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent); [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)
- `EXTRA_ENABLE_FORMATTING` (API 33): if set, each result list holds two hypotheses, formatted then raw; `FORMATTING_OPTIMIZE_LATENCY` is offered "for real-time use cases". `EXTRA_HIDE_PARTIAL_TRAILING_PUNCTUATION` stops punctuation after the last partial word. — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent)
- `stopListening()`: after calling it, clients "must wait until onResults or onError" before calling `startListening` again, "Otherwise such an attempt would be rejected." — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)

**Model download and language packs**
- `checkRecognitionSupport(intent, executor, callback)` (API 33) and `triggerModelDownload(intent)` (API 33; "might trigger user interaction to approve the download"). API 34 adds `triggerModelDownload(intent, executor, ModelDownloadListener)` with `onProgress`, `onSuccess`, `onScheduled` (download queued, "no further updates") and `onError`. — [SpeechRecognizer reference](https://developer.android.com/reference/android/speech/SpeechRecognizer)
- expo-speech-recognition documents the observed outcomes: `opened_dialog` on Android 13, `download_success` or `download_scheduled` (e.g. waiting for Wi-Fi) on Android 14+. "On Android 13+, you likely won't see any locales installed," and installed locales are "likely empty if it's not com.google.android.as". — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- A developer reports `createOnDeviceSpeechRecognizer` fails when the locale model is missing, which is the default on fresh devices for most non-English locales (their case fr-FR). — [nitro-speech issue #15](https://github.com/NotGeorgeMessier/nitro-speech/issues/15) (reporter claim, Jul 2026)

**Which service backs it**
- `com.google.android.as` is Android System Intelligence, part of Private Compute Core, with no direct network access. — [Google Pixel help](https://support.google.com/pixelphone/answer/12112173)
- expo-speech-recognition: the default recognizer is "usually `com.google.android.tts`" (Speech Recognition & Synthesis) on Android 13+ and `com.google.android.googlequicksearchbox` (Google app) on Android 12 and below; for on-device recognition `com.google.android.as` "will likely be used". Language detection works only on "Android 14+ only with com.google.android.as". Choosing another service such as Bixby "may not be able to return any results". — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- A teardown of an April 2026 "Speech Recognition & Synthesis" update found groundwork for linking it to AICore and a gRPC service, described as preparation only. — [Jetstream teardown](https://jetstream.blog/en/android-speech-recognition-grpc-update-app-teardown/) (secondary source)

**Session behaviour: pauses, beeps, long sessions**
- Cap-go capacitor-speech-recognition PR #41 (merged 17 Nov 2026): Android's recognizer "ends a session at the first pause". Fix: on Android 13+, set `EXTRA_SEGMENTED_SESSION` = `EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS` (must be the String name; "the recognizer ignores a boolean"). **Measured: a silence-bounded segmented session ignored a 15 s setting and ended after ~68 s of silence; a length-bounded session ended at the configured length.** Partials arrived word by word inside a segment, and each new segment's matches started fresh. Tested only with Google's recognizer, on an Android 17 emulator and one unnamed phone; on-device mode with this option was not tested. Before the fix, a segmented session never ended and the next `start()` was rejected. — [Cap-go PR #41](https://github.com/Cap-go/capacitor-speech-recognition/pull/41)
- Wirlwind PR #15 (merged 14 Oct 2026): restarts between sentences beeped and dropped words spoken in the gap; switched to one segmented session on Android 13+ with restart fallback (and muting beeps during restarts). Phone verification listed as still to do. — [Wirlwind PR #15](https://github.com/tobijeh/Wirlwind/pull/15)
- AnkiVoice: in the segmented route, `onResults` never fires; confidence is lost unless read from each segment bundle. — [AnkiVoice issue #67](https://github.com/BrockBadeaux14/AnkiVoice/issues/67)
- expo-speech-recognition: continuous mode is unsupported on Android 12 and below; on Android 13+ "continuous mode runs as a segmented session", so apps must concatenate finals across segments. The start/stop beep on Android 13+ is "hardcoded behavior in the underlying SpeechRecognizer API"; the workaround is `EXTRA_AUDIO_SOURCE` with the app's own mic stream (used by `continuous: true`). Word confidence and timing: Android 14+, on-device only. Punctuation on Android 13+ only with on-device. — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- Older restart-loop reports: after ~5 s of no speech the recognizer errors; restarting after a ~500 ms delay works ([MIT App Inventor thread](https://community.appinventor.mit.edu/t/speechrecognizer-runtime-errors/2816/10)); react-native-voice users report a beep and stop after a short silence on Android ([react-native-voice #483](https://www.github.com/react-native-voice/voice/issues/483)).

### Inferences
- For a teleprompter, the most promising platform path is Android 13+ with `EXTRA_AUDIO_SOURCE` as the segmented-session type: the app owns the mic, no beeps, and the session should end only when the app closes the pipe. Partials arrive per segment and reset after each segment ends, so the app must stitch segments; the project's matcher (interim moves the tentative cursor, finals move the confirmed cursor) maps naturally onto `onPartialResults` vs `onSegmentResults`.
- Because every relevant extra is "may have no effect", behaviour will differ between Google's recognizer and OEM recognizers. A restart fallback with overlap handling is mandatory, and gaps of a few hundred ms per restart can drop words.
- The deprecation of `createOnDeviceSpeechRecognizer` in the upcoming platform release means new code should prefer `createSpeechRecognizer` + `EXTRA_PREFER_OFFLINE`, yet that flag is only a preference, so "fully on device" cannot be strictly guaranteed through the platform API on every phone.

### Gaps
- No source gives a maximum on-device session length, or reports a 20–45 minute continuous on-device session (success or failure). Must be tested.
- No measured partial-result cadence (ms between `onPartialResults`) or end-to-end latency for the platform recognizer was found.
- Whether `EXTRA_AUDIO_SOURCE` segmented sessions work with the on-device (`com.google.android.as`) recognizer specifically is not documented.
- The exact upcoming Android version and timing of the `createOnDeviceSpeechRecognizer` deprecation is unconfirmed (only "API level 10000" / d-beta2).
- No battery or thermal data for long on-device sessions was found.

## 2. Samsung, Pixel and mid-range variance

### Takeaway
On Pixels the on-device recognizer is Google's (Android System Intelligence). For Samsung and other OEMs, I found no authoritative source on which on-device recognizer is configured or how it behaves; availability is decided by an OEM config resource, so it varies by device and must be probed at runtime.

### Cited Findings
- On-device availability is set per device by `config_defaultOnDeviceSpeechRecognitionService`. — [SpeechRecognizer.java (AOSP mirror)](https://git.aicp-rom.com/frameworks_base.git/plain/core/java/android/speech/SpeechRecognizer.java)
- A 2026 vendor overview says the engine behind `SpeechRecognizer` "varies by device and OS version", so accuracy differs across phones, and it takes no custom vocabulary. — [Picovoice blog](https://picovoice.ai/blog/speech-to-text-apis-and-sdks/) (vendor with a stake)
- File transcription via the platform recognizer was verified by expo-speech-recognition on a Galaxy S23 Ultra running Android 14, which shows Google's service works on at least that Samsung. — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- Forcing Google's recognition service on a Galaxy Watch 4 threw "no selected voice recognition service"; Samsung DevRel said likely not Samsung-specific. — [Samsung developer forum](https://forum.developer.samsung.com/t/recognitionlistener-samsung-galaxy-watch-4/20771)
- A Samsung community user reported Samsung's own recognition was poor and switching to Google helped (anecdotal). — [Samsung community](https://r1.community.samsung.com/t5/galaxy-note/speech-recognition/td-p/39454728)

### Inferences
- Expect three cases at runtime: (a) Google on-device recognizer present and model downloaded; (b) present but model missing (needs `triggerModelDownload`, possibly scheduled for Wi-Fi); (c) no on-device recognizer. The app needs a clear UI for each, and the project rule "manual mode must work without a microphone" covers case (c).

### Gaps
- No current source states the default on-device recognizer on Samsung One UI 7/8 phones, or whether it honours segmented sessions.
- No developer measurements comparing Pixel vs Samsung vs budget (e.g. Unisoc, low-end MediaTek) for partial latency or accuracy.

## 3. Biasing (EXTRA_BIASING_STRINGS) on device

### Takeaway
`EXTRA_BIASING_STRINGS` exists from API 33, but there is no evidence it works on the on-device recognizer; developers report on-device recognizers may ignore it.

### Cited Findings
- `EXTRA_BIASING_STRINGS` (API 33): "Optional list of strings, towards which the recognizer should bias the recognition results. These are separate from the device context." `EXTRA_ENABLE_BIASING_DEVICE_CONTEXT` "may have no effect", and may have no effect when `EXTRA_AUDIO_SOURCE` is set. — [RecognizerIntent reference](https://developer.android.com/reference/android/speech/RecognizerIntent)
- A developer issue says on-device recognizers may not honour `EXTRA_BIASING_STRINGS` or the formatting extras, so contextual strings "may degrade silently when on-device is enabled". — [nitro-speech issue #15](https://github.com/NotGeorgeMessier/nitro-speech/issues/15) (reporter claim)
- expo-speech-recognition marks `contextualStrings` as supported on Android but notes it "seems to work better on iOS". — [expo-speech-recognition README](https://github.com/jamsch/expo-speech-recognition)
- ML Kit GenAI Speech Recognition docs list no biasing or custom-vocabulary option. — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)

### Inferences
- The teleprompter should not rely on biasing to the script. The existing fuzzy matcher must absorb misheard names and jargon.

### Gaps
- No measurement of biasing effect on-device was found.

## 4. ML Kit GenAI Speech Recognition API (basic vs advanced)

### Takeaway
As of 8 Dec 2026 it is **beta** (`1.0.0-beta1`), streams partial then final text from the mic, and runs on device. Basic mode works on Android 12+ (API 31) with ~15 locales; advanced mode (Gemini Nano via AICore) only on Pixel 10/11 and a short list of 2025–26 flagship chipsets. No session limits, quotas or accuracy numbers are documented.

### Cited Findings
- Status: "offered in beta, and is not subject to any SLA or deprecation policy." Dependency `com.google.mlkit:genai-speech-recognition:1.0.0-beta1`; minSdk 26, Kotlin 2.0+. — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)
- Release history: 1.0.0-alpha1 on 28 Jan 2026 (initial alpha); 1.0.0-alpha2 on 26 Oct 2026 (added word timing, Kotlin 2.3+); **1.0.0-beta1 on 8 Dec 2026** (graduated to beta; faster-than-real-time PFD writing in streaming mode; Kotlin 2.0+). — [ML Kit release notes](https://developers.google.com/ml-kit/release-notes)
- Modes: **Basic** "uses the traditional on-device model, similar to the platform SpeechRecognizer API"; devices with API 31+. **Advanced** uses the GenAI model, with broader language coverage and no separate language packs; supported on Pixel 10 and Pixel 11 series, plus Gemini Nano devices on Snapdragon SM8750, SM8845, SM8850, SM8950, SM8975; Dimensity MT6991, MT6993, MT6995; Exynos 2600 (e.g. Galaxy S26, Z Flip8, Z Fold8). — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android). Note: older cached copies of the same page said advanced mode was Pixel 10 only. — [cached page](https://developers.google.com/ml-kit/genai/speech-recognition/android?authuser=5)
- Locales: basic = en-US plus cmn-Hans-CN, cmn-Hant-TW, de-DE, es-ES, fr-FR, hi-IN, it-IT, ja-JP, ko-KR, pl-PL, pt-BR, ru-RU, tr-TR, vi-VN (all beta except en-US). Advanced = 21 locales including en-US, de-DE, es-ES, fr-FR, ja-JP and others, several marked beta; "Beta languages may have a higher word error rate." — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)
- Results: transcription "streams continuously"; early text is partial and may change; finals arrive as `SpeechRecognizerResponse.FinalTextResponse`, errors as `ErrorResponse`. Word timing (`enableWordTiming`) is on finals and streaming sources only. — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)
- Audio sources: `AudioSource.fromMic()` (STREAMING), `fromFile`/`fromUri` (ONE_SHOT), `fromPfd(pfd, mode)` for custom pipelines (16 kHz mono 16-bit PCM; write at about real time, ~32,000 bytes/s). — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)
- Setup: call `checkStatus()`; `DOWNLOADABLE` → collect the `download` flow. Not supported on devices with an unlocked bootloader. After setup/reset/AICore reinstall: error 601 (binding failure: update AICore, reinstall app), error 606 (feature not found: wait minutes to hours or restart). — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)
- **Measured (one developer, Nokia T20 tablet, Android 13, Unisoc T610, basic mode, alpha1):** live stream final text 490–670 ms after stop on a 28.8 s clip; 196 ms on a 5 s recording; file transcription ~real time (30.3–30.4 s for 28.8 s). Logcat confirmed local recognition. First use triggered a system prompt to download the model. The author used `fromPfd` instead of `fromMic()` because `fromMic()` takes the microphone and leaves the app no audio. No accuracy numbers. — [Zayin Krige blog, 29 Sep 2026](https://zayinkrige.com/blog/on-device-speech-to-text-flutter)
- The docs do not state session length limits, quotas/rate limits, or foreground requirements. — [ML Kit GenAI Speech Recognition](https://developers.google.com/ml-kit/genai/speech-recognition/android)
- ML Kit GenAI APIs depend on the AICore system app for Gemini Nano. — [ML Kit GenAI overview](https://developers.google.com/ml-kit/genai)

### Inferences
- Basic mode is the most portable Google-provided on-device option (any API 31+ phone with the model), and its API is a cleaner streaming model than the platform `SpeechRecognizer` (no segment/restart dance documented). It is the strongest candidate to prototype first on Android.
- Advanced mode would only reach recent flagships; it cannot be the baseline for a "range of phones" goal.
- Beta status with no SLA is a product risk for a shipping app; breaking changes are possible.

### Gaps
- No session-length limit or long-session (20–45 min) report for either mode.
- No partial-result cadence or WER numbers for basic or advanced mode. No Pixel or Samsung measurements.
- Unclear whether basic mode on non-Google phones uses the same Google model or the OEM recognizer.
- Other ML Kit GenAI APIs have per-app quotas and foreground-only rules, but I found no statement of these for speech recognition.

## 5. Other Google on-device options and measured accuracy

### Takeaway
There is no public API to the Live Transcribe / Live Caption / Recorder engines. Gemini Nano is reachable only via ML Kit GenAI APIs on AICore devices. I found no independent WER or latency benchmark for Android's on-device recognizer.

### Cited Findings
- Android System Intelligence (`com.google.android.as`) hosts on-device ML features within Private Compute Core and has no direct network access. — [Google Pixel help](https://support.google.com/pixelphone/answer/12112173)
- ML Kit GenAI APIs reach Gemini Nano through the AICore system app. — [ML Kit GenAI overview](https://developers.google.com/ml-kit/genai)
- ML Kit Prompt API (`genai-prompt`) reached 1.0.0 GA on 8 Dec 2026; its notes mention text and multimodal prompts. No audio-transcription use is documented in the release notes. — [ML Kit release notes](https://developers.google.com/ml-kit/release-notes)
- A 2026 vendor overview gives no WER figure for Android `SpeechRecognizer`, only that quality varies by device and OS version. — [Picovoice blog](https://picovoice.ai/blog/speech-to-text-apis-and-sdks/) (vendor)

### Inferences
- To make a claim about accuracy on the user's own speech, the team will need to run its own benchmark (e.g. record a talk on target phones, compare with the current Deepgram baseline), in line with the project's "measure before switching" rule.

### Gaps
- No public API found for Live Transcribe's engine.
- No direct, independent WER benchmark of Android's on-device `SpeechRecognizer` against Whisper, Vosk or cloud providers was found (search turned up only vendor tables and cloud-service studies).
- No Google-published WER or latency numbers for the platform on-device recognizer or ML Kit GenAI speech recognition.
- No developer reports on battery drain or thermal throttling during long on-device transcription.

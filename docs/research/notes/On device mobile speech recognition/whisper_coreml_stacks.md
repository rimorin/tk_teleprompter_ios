# Whisper-family and ANE-optimised on-device ASR stacks for live streaming on phones (as of Dec 2026)

Scope: WhisperKit / Argmax Pro SDK (iOS + Android), FluidAudio (Parakeet / Nemotron on CoreML), whisper.cpp and whisper.rn, how Whisper fakes streaming, and published phone benchmarks. Judged for a teleprompter that needs partials every ~100–300 ms and word finality within ~1 s, for 20–45 min on iPhone 12 (A14, 4 GB) and mid-range Android.

Overall picture: open-source Whisper streaming on an A14 is limited to tiny/base/small and is "fake streaming" (re-decoding a window), so partials are fine but finality is slow (~1.7 s even in Argmax's best Mac-measured system). The streaming-native models (Parakeet EOU 120M, Nemotron streaming, Parakeet via Argmax Pro) are the better fit, but almost no vendor publishes A14 streaming latency, and nobody publishes battery or thermal numbers.

## 1. WhisperKit (Argmax, open source) on iOS: streaming, models, A14 support, measured speed

### Takeaway
Open-source WhisperKit is MIT, supports live mic streaming, and on A14 devices Argmax only supports tiny/base/small (default: base); large-v3-turbo is not supported on A14. The real-time numbers Argmax publishes (0.46 s hypothesis, ~1.7 s confirmed) were measured on an M3 Max Mac with large-v3-turbo, not on a phone.

### Cited Findings
- WhisperKit is MIT-licensed; it transcribes live microphone input (CLI `--stream`), and its local server streams results over Server-Sent Events. Models: large-v3-turbo variants (626 MB compressed recommended for multilingual), base, small, tiny (multilingual and `.en`). The README gives no iPhone speed numbers. — [argmaxinc/WhisperKit README](https://github.com/argmaxinc/WhisperKit)
- Argmax's model-support config for the A14 group (identifiers "iPhone13", iPad13,1/2/18/19): default model `openai_whisper-base`; supported models are only tiny, tiny.en, base, base.en, small, small.en. A15–A19 also default to base; M1 defaults to large-v3 626 MB; M2–M4 to full large-v3. — [whisperkit-coreml config.json](https://huggingface.co/argmaxinc/whisperkit-coreml/raw/main/config.json)
- Argmax benchmark dashboard (offline/batch long-form throughput, not streaming): **iPhone 12 mini (A14), whisper-base: speed 30.92× real time, 118.9 tokens/s, avg WER 12.39%, iOS 18.7** (the only A14 entry seen). For comparison, iPhone 13 (A15, iOS 26.2): tiny.en 63.7× / 223 tok/s / 14.9% WER; base.en 39.7× / 142 tok/s / 9.9%; small.en 12.1× / 42.6 tok/s / 7.4%; large-v3-turbo 632 MB 4.8× / 18 tok/s / 6.35%; distil-large-v3 594 MB 3.6×. Fields are not documented; "speed" is presumably audio seconds per processing second. Only the first ~100 k of 822 k chars was read. — [whisperkit-benchmarks performance_data.json](https://huggingface.co/spaces/argmaxinc/whisperkit-benchmarks/raw/main/dashboard_data/performance_data.json)
- WhisperKit paper (ICML 2025 workshop): streaming uses a re-trained large-v3-turbo encoder with block-diagonal attention over 15 s blocks ("d750") so zero-padded silence can be cached, plus the LocalAgreement policy (confirm the longest common prefix of two consecutive hypotheses). It emits two streams: hypothesis (fast, may change) and confirmed (stable). — [arXiv 2507.10860 (HTML)](https://arxiv.org/html/2507.10860v1)
- Same paper: mean per-word **hypothesis latency ~0.45 s** (WhisperKit and Fireworks) vs 0.83 s Deepgram; **confirmed latency ~1.7 s for all systems**. Encoder latency 612 ms → 218 ms with d750. **All on-device numbers are from a MacBook Pro M3 Max / M3 ANE; no iPhone was named.** — [arXiv 2507.10860 (HTML)](https://arxiv.org/html/2507.10860v1)
- Same paper: compression shrinks large-v3-turbo from 1.6 GB (FP16) to 0.6 GB (mixed-bit palettization), with WER within ~1% (LibriSpeech clean 1.93 → 2.30). Stateful CoreML decoder cut decoder step time from 8.4 ms to 4.6 ms and power per decoder pass from 1.5 W to 0.3 W on M3 ANE. Target: under 2 GB peak RAM. — [arXiv 2507.10860 (HTML)](https://arxiv.org/html/2507.10860v1)
- Abstract claims 0.46 s latency and 2.2% WER versus gpt-4o-transcribe, Deepgram nova-3 and Fireworks large-v3-turbo. — [arXiv 2507.10860 abstract](https://arxiv.org/abs/2507.10860)
- A secondary (Japanese) blog reports Argmax compiler tuning gave 1.86×–2.85× speedups across iPhone 12–15 versus the previous best implementation (vendor-derived figure). — [note.com/shu223](https://note.com/shu223/n/ne61389edccf6)
- MacRumors speed test (device not stated; iOS 26 / macOS Tahoe betas): 34-min file took 0:45 with Apple SpeechAnalyzer vs 1:41 with MacWhisper large-v3-turbo. Batch, not streaming. — [MacRumors](https://www.macrumors.com/2025/06/18/apple-transcription-api-faster-than-whisper/)

### Inferences
- On iPhone 12, open-source WhisperKit streaming realistically means base or small. Base runs ~31× real time in batch, so re-decoding a short window every 200–300 ms is affordable, but its ~12% WER (vs ~6% for turbo) will hurt word matching.
- The ~1.7 s confirmed latency is a property of LocalAgreement (two agreeing passes), and it was measured on a far faster Mac. On A14 with a smaller model it is unlikely to be better than ~1.5–2 s. That misses the ~1 s finality target unless the matcher can act on hypothesis text (this repo's matcher already moves only a tentative cursor on interim results, which fits).

### Gaps
- No published streaming (hypothesis/confirmed) latency for WhisperKit on any iPhone, let alone A14.
- No battery, power or thermal numbers for sustained 20–45 min streaming on any iPhone.
- The minimum iOS version for WhisperKit itself is not stated in the README (only macOS 14 / Xcode 16).

## 2. Argmax Pro SDK (iOS and Android): real-time features, models, pricing, licence

### Takeaway
The paid Argmax Pro SDK is where Argmax's real-time product lives, now mainly on NVIDIA Parakeet (and Qwen3-ASR from SDK 3), with a claimed 160 ms "lips-to-screen" latency, and the slowest measured device stated as an iPhone 12. It costs about $1.00–1.33 per active device per month with a 1,000-licence minimum, which is a poor fit for a small personal app. The open-source WhisperKitAndroid is archived.

### Cited Findings
- Pro SDK GA (Jul 2025): real-time transcription with Parakeet v2 at a claimed **160 ms** latency, "best in market", reproducible on OpenBench; the post says "the slowest measurement is from an iPhone 12". No WER or energy numbers. Launch price quoted as $0.42/device/month. — [Argmax blog: Pro SDK GA](https://argmaxinc.com/blog/pro-sdk-ga)
- Current pricing page: Basic free (MIT open source: WhisperKit, SpeakerKit, TTSKit). **Pro $1.33 or $1.00 per device per month** (monthly vs yearly toggle not clearly labelled), **minimum commitment 1,000 monthly licences**, 14-day trial with a $14 payment; devices must renew their licence online every 30 days. Enterprise: custom. — [Argmax pricing](https://www.argmaxinc.com/pricing)
- Pro real-time API: `LiveTranscriber` high-level API, confirmed (final) and hypothesis (interim) text streams, processing modes `voiceTriggered` (default), `batteryOptimized`, `alwaysOn` (not recommended). Supports Whisper and Parakeet (`parakeet-v2_476MB` default in examples). States "Accuracy in real-time mode is identical to pre-recorded transcription". No ms latency figure and no chip/RAM requirements. Notes iOS 27 restricts Neural Engine access in the background; recording must start in the foreground. — [Argmax docs: real-time transcription](https://app.argmaxinc.com/docs/examples/real-time-transcription)
- README: Pro adds real-time transcription with speakers, custom vocabulary, a Deepgram-compatible WebSocket local server, and Android via a Kotlin SDK. — [argmaxinc/WhisperKit README](https://github.com/argmaxinc/WhisperKit)
- Pro SDK 3 (Sep 2026): adds real-time Qwen3-ASR (30 languages, custom vocabulary), Nemotron 3 Diarization (8 speakers); Parakeet described as the fastest model in the SDK. No device latency numbers. — [Argmax blog: Pro SDK 3](https://argmaxinc.com/blog/argmax-sdk-3)
- Android: Pro SDK for Android GA (Mar 2026), Kotlin-first, on Google LiteRT with NPU/GPU acceleration for Qualcomm Snapdragon, Google Tensor and MediaTek; AOT-compiled models avoid first-launch compile. Launch version "only supports real-time transcription", using Parakeet. No latency numbers, device list or minimum Android version. — [Argmax blog: Pro SDK for Android](https://argmaxinc.com/blog/argmax-pro-sdk-for-android)
- Open-source **WhisperKitAndroid was deprecated and archived on 24 Jan 2026**; it used QNN (Qualcomm NPU) / TFLite, supported chunked streaming via repeated `transcribe()` calls, MIT licence (Qualcomm AI Hub models under Qualcomm's licence). No performance numbers. — [argmaxinc/WhisperKitAndroid](https://github.com/argmaxinc/WhisperKitAndroid)

### Inferences
- If one paid SDK is acceptable, Argmax Pro is the only option seen that covers both iOS and Android with the same streaming API, and its iPhone 12 claim directly matches the target device. The 1,000-licence minimum (~$1,000+/month) makes it impractical for a personal or small app unless Argmax offers a smaller deal.
- There is no maintained open-source WhisperKit on Android any more.

### Gaps
- The 160 ms figure's definition, device and model size were not shown on the page; OpenBench results for iPhone 12 were not retrieved.
- No Android device benchmarks for the Pro SDK.

## 3. FluidAudio (FluidInference): Parakeet / Nemotron on CoreML

### Takeaway
FluidAudio (Apache 2.0, Swift, iOS + macOS) offers a true streaming English model, Parakeet EOU 120M, with 160/320 ms chunks, plus heavier Nemotron streaming and sliding-window Parakeet. Almost all published speed numbers are from Macs; the only iPhone numbers are model compile times, which show a ~4.4 s first-load encoder compile on iPhone 13.

### Cited Findings
- Licence Apache 2.0; models mostly MIT/Apache (Sortformer under NVIDIA Open Model License). Requires Swift 6.0+ (traits need Swift 6.2 / Xcode 26); some models need iOS 18+. Parakeet TDT v3 0.6B is batch (25 European languages + Japanese); **Parakeet EOU 120M is streaming with end-of-utterance detection (English only)**; `SlidingWindowAsrManager` gives sliding-window streaming. Latest version referenced: 0.17.7. ~190× real time on M4 Pro (Mac). — [FluidInference/FluidAudio](https://github.com/FluidInference/FluidAudio)
- `StreamingEouAsrManager` (Parakeet EOU 120M): chunk sizes 160 ms (~8% WER, ~5× RTFx), 320 ms (~5% WER, ~12× RTFx, recommended default), 1600 ms; `eouDebounceMs` (example 1280 ms). Only an end-of-utterance callback is documented, no partial-result callback. — [FluidAudio docs: streaming](https://docs.fluidinference.com/asr/streaming.md)
- Benchmarks doc, **Mac M2**: Parakeet EOU 320 ms chunks → 4.88% avg WER at 19.25× RTFx; 160 ms → 8.23% WER at 5.78×. — [FluidAudio Benchmarks.md](https://raw.githubusercontent.com/FluidInference/FluidAudio/main/Documentation/Benchmarks.md)
- Same doc, **iPhone compile times (Parakeet TDT v3)**: encoder cold compile 3,361 ms on iPhone 16 Pro Max (162 ms warm) and **4,396 ms on iPhone 13**; preprocessor 633 ms cold on iPhone 13. — [FluidAudio Benchmarks.md](https://raw.githubusercontent.com/FluidInference/FluidAudio/main/Documentation/Benchmarks.md)
- Same doc: Nemotron Speech Streaming 0.6B (English) on Mac: 560 ms chunk 2.28–2.71% WER, 1120 ms, 2240 ms default. **On iOS the ANE encoder needs ~1.4 GB residency and ~130 s load**; a CPU encoder uses ~140 MB at ~66× RTFx, about 2× faster than 4-way ANE sharding. — [FluidAudio Benchmarks.md](https://raw.githubusercontent.com/FluidInference/FluidAudio/main/Documentation/Benchmarks.md)
- Same doc: Parakeet Unified streaming (M5 Pro): 2.21% WER at 29.1× RTFx using a 7.68 s window re-encoded every 1.04 s; on iPhone 14 Pro (A16) the int8 encoder fails to load, fp16 required. — [FluidAudio Benchmarks.md](https://raw.githubusercontent.com/FluidInference/FluidAudio/main/Documentation/Benchmarks.md)
- Third-party CoreML INT8 Parakeet-EOU-120M card (different Swift SDK, device not clearly named) reports 17.7 ms mean pipeline latency, RTF 0.055. — [HF: Parakeet-EOU-120M-CoreML-INT8](https://huggingface.co/kamilobad/Parakeet-EOU-120M-CoreML-INT8)

### Inferences
- Parakeet EOU 120M at 320 ms chunks is the closest open-source match to the teleprompter's needs (cadence ~320 ms, small model, ~5% WER on clean read speech). At ~19× real time on an M2, an A14 should still keep up, but that is unmeasured.
- Nemotron 0.6B streaming on a 4 GB A14 looks risky (1.4 GB ANE residency, 130 s load); CPU path would cost battery.
- Without a documented partial-results callback, a teleprompter may need to read per-chunk tokens directly from the manager (needs code check).

### Gaps
- No iPhone streaming latency, RTF, WER or energy numbers for any FluidAudio model; no A14 numbers at all.
- Whether Parakeet EOU exposes per-chunk partial text in the public API was not confirmed.

## 4. whisper.cpp and whisper.rn (React Native)

### Takeaway
whisper.cpp offers only a "naive" streaming example (re-transcribe a sliding window), with a CoreML encoder on the ANE. whisper.rn (MIT) adds a proper `RealtimeTranscriber` for iOS/Android with VAD-cut slices, draft results every 200 ms, and now Parakeet support, which is the most practical cross-platform open-source route from a React Native app. Phone numbers are sparse and none are on A14.

### Cited Findings
- whisper.cpp: CoreML runs only the encoder on the ANE, ">3× faster than CPU-only"; first run on a device is slow while the ANE compiles the model. Has iOS (objc, SwiftUI) and Android examples, Silero VAD, quantization (q5_0 etc.). No phone benchmark numbers in the README (only an iPhone 13 demo video). — [ggml-org/whisper.cpp](https://github.com/ggml-org/whisper.cpp)
- whisper.cpp `whisper-stream`: with `--step 500 --length 5000` it re-transcribes the last 5 s every 0.5 s; with `--step 0` it waits for VAD silence and transcribes up to `--length` (e.g. 30 s). The project calls the example "naive" and its VAD "very basic". — [whisper.cpp stream example](https://github.com/ggml-org/whisper.cpp/tree/master/examples/stream)
- whisper.rn (MIT): `RealtimeTranscriber` segments VAD probabilities into slices; each growing slice gets **draft transcriptions every `realtimeProcessingPauseMs` (default 200 ms)** after `initRealtimeAfterMs` (200 ms), then one final transcription when the slice ends (`endReason`: pause, max_duration, end_of_stream, manual). Slices capped by `maxSpeechDurationS` (30 s default without VAD). Long-session controls: `maxResultsInMemory`, `maxPromptSlices` (results otherwise kept in memory until stop/reset). Quality options: `minAvgLogprob`, `languageLock`, `splitOverlapMs`. — [mybigday/whisper.rn](https://github.com/mybigday/whisper.rn)
- whisper.rn VAD: vad.cpp with Silero / FireRedVAD, always on CPU, one speech probability per 32 ms. CoreML encoder on iOS 15+ (ggml model still required as fallback). Experimental Hexagon NPU on Snapdragon SM8450+. — [mybigday/whisper.rn](https://github.com/mybigday/whisper.rn)
- whisper.rn measured numbers: Hexagon NPU on Samsung S25 Ultra — encoder ~56 ms (tiny), ~705 ms (large-v3-turbo), ~612 ms (q8_0); decoder ~3–26 ms. **Parakeet on Snapdragon 888 (CPU): median final 0.46 s vs ~2 s for Whisper base.** Tested on iPhone 13 Pro Max (tiny.en + CoreML) and Pixel 6 (tiny.en) without published numbers. — [mybigday/whisper.rn](https://github.com/mybigday/whisper.rn)
- whisper.rn caveats: Parakeet realtime audio must be mono 16 kHz; Parakeet is sensitive to slice cut points (cut at pauses); Whisper-only options (`initialPrompt`, `languageLock`) don't apply to Parakeet; `splitOverlapMs` lowered English WER in host tests; 2 GB packager limit prevents bundling f16 large models. — [mybigday/whisper.rn](https://github.com/mybigday/whisper.rn)

### Inferences
- whisper.rn's 200 ms draft cadence meets the partial-update target. Finality comes only at slice end (a pause or max duration), so a speaker who talks continuously may get finals far later than 1 s; a teleprompter would have to follow drafts.
- Parakeet through whisper.rn (0.46 s median final on a 2021 Snapdragon 888 CPU) is the most promising measured mid-range-Android number found, and it beats Whisper base by ~4×.
- Re-decoding drafts every 200 ms means the encoder runs ~5×/s on the growing slice: for Whisper this pads to 30 s windows unless `audioCtx` is reduced (which CoreML ignores), so CPU/ANE load and heat over 45 min are a real concern.

### Gaps
- No published whisper.rn or whisper.cpp numbers on A14, nor any battery/thermal data for long realtime sessions.
- Latest release versions of whisper.cpp and whisper.rn were not visible on the pages fetched.

## 5. How Whisper "fakes" streaming, and what it costs (latency, compute, hallucination, long sessions)

### Takeaway
Whisper is trained on 30 s windows, so every stack streams by re-running the model on a growing or sliding buffer and confirming text only when consecutive passes agree. That gives fast partials but slow, compute-heavy finality (~1.7 s even on a Mac, ~3.3 s in the original Whisper-Streaming), and it is prone to hallucination and repetition in silence and long sessions. Streaming-native models (Nemotron, Parakeet EOU) degrade far less.

### Cited Findings
- Whisper-Streaming (LocalAgreement-2 with a self-adaptive buffer) reported ~3.3 s latency on long-form unsegmented English. — [arXiv 2307.14743](https://arxiv.org/html/2307.14743)
- WhisperKit's optimized version: hypothesis ~0.45 s but confirmed ~1.7 s (Mac M3 Max). Naive streaming zero-pads to 30 s and re-runs the encoder often; WhisperKit retrained the encoder (block-diagonal 15 s attention) to avoid this. — [arXiv 2507.10860 (HTML)](https://arxiv.org/html/2507.10860v1)
- Hallucinations cause latency spikes (one example 0.5 s → 1.9 s); log-prob thresholds alone don't catch them. — [arXiv 2409.00965](https://arxiv.org/html/2409.00965v1)
- Naive whisper.cpp streaming that pads short segments to 30 s is considered unsuitable for deployment because of word errors; sliding-window approaches still struggle to balance accuracy and latency. — [arXiv 2412.11272](https://arxiv.org/pdf/2412.11272)
- Feeding each window's transcript as prompt to the next lets errors carry forward; temperature fallback is a common mitigation for repetition loops. (Community forum, lower confidence.) — [OpenAI community forum](https://community.openai.com/t/whisper-hallucination-how-to-recognize-and-solve/218307/16)
- Microsoft CoreAI (Apr 2026), server CPU/GPU only, no phones: chunked Whisper Small (Faster-Whisper, 3 s windows) averaged **24.74% WER**, far worse than batch; Whisper large-v3-turbo batch 7.5–7.8%. Streaming-native Nemotron 0.6B degraded least (BSF 1.03 vs 1.77–2.03 for Qwen3-ASR and Parakeet TDT); int4 Nemotron is 0.67 GB at 8.20% WER, ~7.2× real time on a 32-core EPYC with 0.56 s algorithmic delay. Conclusion: offline accuracy poorly predicts streaming quality. No energy/thermal data. — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2)
- whisper.rn bounds long-session memory with `maxResultsInMemory` and `maxPromptSlices`; without them, per-slice results accumulate until stop/reset. — [mybigday/whisper.rn](https://github.com/mybigday/whisper.rn)

### Inferences
- For a teleprompter, Whisper's weak spot is exactly the "word finality within ~1 s" requirement. Hypothesis text is fast enough, but it can be rewritten, and silence (speaker pauses, applause) is where Whisper hallucinates; the matcher's "interim moves only the tentative cursor" rule is the right guard.
- A teleprompter has one advantage: the script is known. Whisper's `initialPrompt` (or Pro custom vocabulary) can bias decoding toward the script's words, but a prompt that drifts with the cursor would need care to avoid prompting hallucinations.

### Gaps
- No study measured hallucination rate or drift over 20–45 min continuous on-device sessions specifically.

## 6. Battery, thermal and memory cost on phones

### Takeaway
No source found publishes battery drain, power draw or thermal throttling for sustained on-device streaming ASR on any iPhone or Android phone. The only energy figure is per-decoder-pass power on a Mac M3 ANE.

### Cited Findings
- Stateful CoreML decoder: 1.5 W → 0.3 W per decoder forward pass on M3 ANE (Mac). — [arXiv 2507.10860 (HTML)](https://arxiv.org/html/2507.10860v1)
- Argmax Pro real-time API offers a `batteryOptimized` mode and recommends against `alwaysOn`, implying continuous inference has a battery cost, but gives no numbers. — [Argmax docs: real-time transcription](https://app.argmaxinc.com/docs/examples/real-time-transcription)
- Argmax Pro SDK GA, SDK 3 and Android posts make no battery/energy claims. — [Pro SDK GA](https://argmaxinc.com/blog/pro-sdk-ga); [SDK 3](https://argmaxinc.com/blog/argmax-sdk-3); [Android](https://argmaxinc.com/blog/argmax-pro-sdk-for-android)
- Memory: WhisperKit targets <2 GB peak RAM; FluidAudio Nemotron ANE encoder ~1.4 GB on iOS (CPU encoder ~140 MB); whisper.cpp tiny ~273 MB (device not stated); whisper.rn notes medium/large on iOS benefit from the Extended Virtual Addressing entitlement. — [arXiv 2507.10860](https://arxiv.org/html/2507.10860v1); [FluidAudio Benchmarks.md](https://raw.githubusercontent.com/FluidInference/FluidAudio/main/Documentation/Benchmarks.md); [whisper.cpp](https://github.com/ggml-org/whisper.cpp); [whisper.rn](https://github.com/mybigday/whisper.rn)
- Argmax docs: iOS 27 restricts Neural Engine access in the background; recording must start in the foreground. — [Argmax docs: real-time transcription](https://app.argmaxinc.com/docs/examples/real-time-transcription)

### Inferences
- Battery and heat for a 45-minute talk on an iPhone 12 must be measured locally (Instruments Energy Log / MetricKit, or battery % before/after). The ANE path (WhisperKit base/small, FluidAudio Parakeet EOU) should be far cheaper than CPU re-decoding (whisper.cpp without CoreML), but that is not shown by any source.
- With 4 GB RAM on iPhone 12 and a teleprompter UI running, models above ~0.6 GB (turbo, Nemotron 0.6B ANE) are risky for jetsam kills during a talk.

### Gaps
- No measured energy, battery % per hour, or thermal state data for any stack on any phone.
- No A14 measurements for streaming latency in any stack; only one A14 batch data point (WhisperKit base on iPhone 12 mini) and a vendor statement that iPhone 12 was Argmax Pro's slowest test device.

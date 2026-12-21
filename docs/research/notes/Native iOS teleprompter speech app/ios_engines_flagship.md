# On-device streaming speech-to-text for a native Swift teleprompter on an iPhone 18 Pro Max (Dec 2026)

Scope: what changes compared with the earlier iPhone 12 study (`reports/On device mobile speech recognition.md`) once the target is a 2026 flagship, plus the Swift integration details for each engine. Labels: **[iPhone]** = measured on a phone, **[iPad]** = measured on an iPad, **[Mac]** = measured on a Mac, **[vendor]** = published by the engine's own maker, **[repo docs]** = read from the project's own docs at the commit cloned on 21 Dec 2026.

Repo status (via `gh api`, 21 Dec 2026):

| Repo | Stars | Last release | Licence |
|---|---|---|---|
| FluidInference/FluidAudio | 3,441 | v0.18.8, 20 Dec 2026 | Apache-2.0 |
| soniqo/speech-swift | 1,312 | v0.0.30, 27 Nov 2026 | Apache-2.0 |
| moonshine-ai/moonshine | 11,758 | v0.1.6, 6 Nov 2026 | MIT (code and streaming models) |
| argmaxinc/WhisperKit (now argmax-oss-swift) | 6,495 | v1.2.0, 18 Dec 2026 | MIT |
| k2-fsa/sherpa-onnx | 16,753 | v2.0.4, 9 Dec 2026 | Apache-2.0 |
| kyutai-labs/delayed-streams-modeling | 3,065 | no releases; last push 26 Jan 2026 | Apache-2.0 / MIT |

---

## 1. iPhone 18 Pro Max hardware (chip, RAM, Neural Engine)

### Takeaway
The iPhone 18 Pro Max has an A20 Pro with a **dual 16-core Neural Engine** (32 cores), a 7-core GPU with Neural Accelerators, a 2+4 CPU, and almost certainly **12 GB RAM**. Apple does not list the RAM; that figure comes from unconfirmed benchmark listings. That is 3× the iPhone 12's 4 GB, so memory stops being the deciding constraint for 0.1–0.6B-parameter streaming models.

### Cited Findings
- Apple spec page (iPhone 18 Pro / Pro Max): "A20 Pro chip"; "6‑core CPU with 2 super cores and 4 efficiency cores"; "7‑core GPU with Neural Accelerators"; "Hardware‑accelerated ray tracing"; "**Dual 16‑core Neural Engine**". RAM is not listed. — [Apple: iPhone 18 Pro tech specs](https://www.apple.com/ie/iphone-18-pro/specs/)
- Apple battery figures: iPhone 18 Pro Max "video playback up to 43 hours", "typical use up to 29 hours", streamed video up to 38 hours (iPhone 18 Pro: 34 h / 23 h / 31 h). Ships with iOS 27. The only thermal mention is a "vapour chamber chassis" in the recycled-steel note. — [Apple: iPhone 18 Pro tech specs](https://www.apple.com/ie/iphone-18-pro/specs/)
- Geekbench listing for identifier iPhone19,3 ("likely iPhone 18 Pro Max"): "12 GB of physical RAM", 4,725 single-core / 12,575 multi-core, Metal 64,069. Notebookcheck calls the device match an inference. — [Notebookcheck, 10 Sep 2026](https://www.notebookcheck.net/Apple-A20-Pro-storms-Geekbench-with-near-5-GHz-clocks-and-a-massive-single-core-lead-over-Qualcomm-and-MediaTek.1395700.0.html)
- MacRumors gives the same Pro Max scores (4,725 / 12,575), a ~4.93 GHz six-core CPU, and says the A20 Pro is 21–23% faster single-core, 27–28% faster multi-core and 38–40% faster on GPU than the A19 Pro. The results "have yet to be independently verified". No RAM figure. — [MacRumors, 10 Sep 2026](https://macrumors.com/2026/09/10/iphone-18-pro-max-benchmarks-reveal-a20-pro-speed)
- Search summary of a TechSpot article (page returned 403, not read in full): two Neural Engine units with 32 cores combined; Apple says the design offers "twice the compute" of its predecessor and supports 8-bit floating point (FP8); memory bandwidth up 50%; the A20 Pro moves to WMCM packaging. — [TechSpot](https://www.techspot.com/news/113799-apple-2nm-a20-pro-can-sustain-twice-performance.html) (secondhand via search snippet)
- Source conflict on Geekbench version: Notebookcheck cites Geekbench 6.7, MacRumors says Geekbench 7. A search summary of Tom's Guide reports retail-unit results of 4,741 / 12,789 (GB6) and 4,025 / 11,525 (GB7) for the Pro Max. — [Notebookcheck](https://www.notebookcheck.net/Apple-A20-Pro-storms-Geekbench-with-near-5-GHz-clocks-and-a-massive-single-core-lead-over-Qualcomm-and-MediaTek.1395700.0.html); [MacRumors](https://macrumors.com/2026/09/10/iphone-18-pro-max-benchmarks-reveal-a20-pro-speed); [Tom's Guide](https://www.tomsguide.com/phones/iphones/iphone-18-pro-benchmarks-apple-just-built-the-most-powerful-phones-weve-ever-seen) (snippet only)
- iPhone 17 Pro: apple.com/iphone-17-pro/specs now serves the general iPhone lineup page, with no iPhone 17 Pro specs. — [apple.com/iphone-17-pro/specs](https://www.apple.com/iphone-17-pro/specs/)

### Inferences
- With ~12 GB RAM, a 0.6B int8 model (~565 MB encoder) or a 1B MLX model is no longer the risk it was on a 4 GB iPhone 12. Memory pressure now comes mostly from iOS's per-app limit, not from total RAM.
- "Twice the Neural Engine compute" plus GPU Neural Accelerators means every engine below has big headroom. On this phone, the choice turns on **finality behaviour, power draw and API shape**, not raw speed.

### Gaps
- No Apple source states the RAM, Neural Engine TOPS or sustained-performance numbers. No teardown was found.
- No reliable iPhone 17 Pro spec page was retrievable in this pass.

---

## 2. Apple SpeechTranscriber / SpeechAnalyzer on recent iPhones

### Takeaway
No one has published volatile- or final-result latency for SpeechTranscriber on an iPhone 17 or 18. The best real data is a developer's **~1.45 s average (range 0.05–3 s) from end of speech to finalized transcript with `prepareToAnalyze`, and ~2.2 s without it**, measured on short utterances (device not stated). For a teleprompter, SpeechTranscriber finalizes **after pauses**, not word by word. In unbroken speech the volatile text would drive the cursor and the finals would lag. No long-session (20–45 min) thermal, battery or memory report exists. The documented levers are `prepareToAnalyze(in:)`, `ModelRetention`, analysis `priority`, `fastResults` and manual `finalize(through:)`.

### Cited Findings
- **Measured finalization:** using `reportingOptions: [.volatileResults, .fastResults]`, one run took 2.1 s for SpeechAnalyzer to finalize the transcript (timeTillFirstSpeechDetected 2.399 s → timeTillTranscriptFinalized 4.510 s). Follow-up, n = 11 each: time from last above-noise audio to final transcript averaged **2.2 s (var 0.75) without `prepareToAnalyze`** and **1.45 s (var 1.305) with it**, ranging 0.05–3 s. Device and OS are not stated (thread from Jul/Aug 2025). — [Apple Developer Forums 794720](https://developer.apple.com/forums/thread/794720)
- Apple's accepted answer in that thread: Apple added "Improve responsiveness" guidance to the docs and suggested `prepareToAnalyze(in:)` to preheat. — [Apple Developer Forums 794720](https://developer.apple.com/forums/thread/794720)
- Developer tips in the same thread (Mar 2026, macOS 26; not Apple guidance): act on volatile text once it stabilizes, which "matched the final result about 95% of the time for short utterances"; feed 16 kHz mono, because resampling from 48 kHz "reportedly adds about 200ms"; latency may depend on whether the Neural Engine is warm. — [Apple Developer Forums 794720](https://developer.apple.com/forums/thread/794720)
- Apple docs, "Improve responsiveness": resources load lazily and unload on deallocation. `prepareToAnalyze(in:)` "may improve how quickly the modules return their first results". `SpeechAnalyzer.Options.ModelRetention` delays or prevents unloading. `Options.priority` sets the priority of analysis work. "Specific modules may also offer options that improve responsiveness." — [Apple docs: SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer)
- Apple docs, timing control: "Modules deliver results periodically, but you can manually synchronize their processing and delivery to outside cues. To deliver a result for a particular time-code, call `finalize(through:)`." There is a `volatileRangeChangedHandler` and a `volatileRange` property ("The range of results that can change"). — [Apple docs: SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer)
- Apple docs: the system limits simultaneous analyses "to a conservative number, considering hardware capabilities"; exceeding it throws `insufficientResources`. — [Apple docs: SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer)
- The current docs example uses `SpeechTranscriber(locale:preset: .transcription)`, `AnalyzerInputConverter(analyzerFormat:)` and `CaptureInputSequenceProvider` / `AssetInputSequenceProvider` (the June 2026 helpers that fix the 48 kHz silent-failure trap). — [Apple docs: SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer)
- Apple's sample "Bringing advanced speech-to-text capabilities to your app" (iOS 26.0+, Xcode 26) belongs to WWDC25 session 277. Its doc page has no further detail. — [Apple sample code](https://developer.apple.com/documentation/speech/bringing-advanced-speech-to-text-capabilities-to-your-app)
- Developer PR (Oct 2026, iPhone 11 falling back to DictationTranscriber): DictationTranscriber "reports volatile results and marks nothing final until the analyzer is finalized". The fix calls finalize after 1 s with no new result. "SpeechTranscriber finalizes on its own and is left alone." — [sean-reid/ooooh PR #192](https://github.com/sean-reid/ooooh/pull/192)
- Search summary (the PR page could not be opened; 404 via the API): one project reports SpeechTranscriber results "trail the audio by a second or more" and "arrive in a burst", and saw a silence flush finalize "Make a new document." as ".....". Treat as unverified. — [M1KUAPP/Turn PR #160](https://github.com/M1KUAPP/Turn/pull/160) (snippet only)
- Beta-era report: SpeechTranscriber "extremely slow (14+ seconds)" with Apple's WWDC sample on iPhone 16 Pro, iOS 26 beta. — [Apple Developer Forums 795924](https://developer.apple.com/forums/thread/795924)
- iOS 27 / WWDC26: a developer who reviewed the WWDC26 session catalog found nothing on SpeechAnalyzer diarization and notes a new "Core AI" framework for on-device model deployment. — [Apple Developer Forums 829751](https://developer.apple.com/forums/thread/829751). FluidAudio already ships some models on "Core AI (macOS 27 / iOS 27+)" and notes the "Neural Engine is not available to Core AI on macOS 27.0". — [FluidAudio LFM3Audio.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/LFM3Audio.md)
- The only Speech framework change listed after WWDC25 is the June 2026 input helpers. No new transcriber. (From the earlier research notes, citing [Apple: Speech updates](https://developer.apple.com/documentation/updates/speech).)

### Inferences
- On a flagship, compute isn't what limits finalization. The model waits for context or a pause. So the ~1.5–2 s "end of speech → final" figure is unlikely to shrink much on an A20 Pro. During unbroken speech, finals may lag several words behind.
- For this app, the cleanest SpeechTranscriber design is: volatile → `interim` (tentative cursor); the existing `STABLE_AFTER_WORDS = 2` rule on volatile text → early `final`; Apple's own finalized results → reconcile. A periodic `finalize(through: now − 1 s)` is the other lever, but it may cost accuracy, which is untested.
- `volatileRangeChangedHandler` gives the exact audio range that is still volatile. That could serve as a cleaner stability signal than counting words. Untested.

### Gaps
- No iPhone 17/18 measurement of time to first volatile result, volatile update rate, or volatile → final lag during continuous speech.
- No report of a 20–45 minute SpeechTranscriber session (thermal state, battery %, memory, any mid-session errors).
- Forum thread 829790 ("SpeechTranscriber Faster Results") returned 429/502 and was not read.
- Whether `finalize(through:)` mid-speech harms accuracy is undocumented.
- iOS 27 SpeechTranscriber model changes (if any) are undocumented. Apple updates assets silently.

---

## 3. Heavier streaming models now viable on a flagship

### Takeaway
Four open engines have real Swift streaming APIs. **Parakeet EOU 120M** (FluidAudio / speech-swift) is the strongest fit. It is measured on an iPhone (RTF 0.04, 297 MB peak on an iPhone 16 Pro), runs on the Neural Engine, and its partials are **append-only** (greedy RNN-T tokens are never revised). So each word is effectively final ~160–320 ms after it is spoken, with per-token timestamps. **Moonshine v2 Medium/Small** has the best published phone-class latency (174 ms / 95 ms end-of-phrase on an iPad A16) and keyterm biasing. But it runs **CPU-only** on iOS, and its line text can change until a pause. **Nemotron Streaming 0.6B** (FluidAudio) is the most accurate, but on iOS the FluidAudio team recommends a CPU encoder. The ANE path hits a ~1.4 GB / ~130 s load wall, and the default tier adds 2.24 s of latency. **Kyutai STT 1B** has a fixed 500 ms delay, no biasing and no iPhone numbers. **WhisperKit** open source is still Whisper-only, so the earlier rejection stands.

### Cited Findings

**Parakeet EOU 120M (FluidAudio and speech-swift)**
- **[iPhone]** speech-swift on-device harness, iPhone 16 Pro (A18 Pro), iOS 26.5, release build, median of 5 runs: "Streaming ASR + EOU | Parakeet-EOU 120M · CoreML INT8 | **0.04 RTF** | **297 MB**" peak `phys_footprint`. — [speech-swift ios-coreml.md](https://github.com/soniqo/speech-swift/blob/main/docs/benchmarks/ios-coreml.md)
- **[Mac]** FluidAudio, M2, LibriSpeech test-clean: 320 ms chunk 4.88% WER / 19.25× RTFx; 160 ms chunk 8.23% / 5.78×. — [FluidAudio Benchmarks.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/Benchmarks.md)
- FluidAudio chunk sizes: 160 ms ("lowest latency"), 320 ms, 1,600 ms (highest throughput); built-in EOU "with configurable debounce". — [FluidAudio ASR GettingStarted.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/GettingStarted.md)
- **FluidAudio Swift API [repo docs]:** `StreamingEouAsrManager` has `setPartialCallback(_:)` ("invoked when new tokens are decoded (for ghost text)"), `setEouCallback(_:)`, `appendAudio(_ AVAudioPCMBuffer)`, `process(audioBuffer:)`, `finish()`, `reset()`, `rearm(keepTranscript:)`, `getTokenTimestampsMs()`, `getEouTimestampsMs()`. `eouDebounceMs` defaults to 1280. The partial callback fires "only when new tokens decoded" and passes `tokenizer.decode(ids: accumulatedTokenIds)`, i.e. the whole transcript so far, built by appending tokens. — [StreamingEouAsrManager.swift](https://github.com/FluidInference/FluidAudio/blob/main/Sources/FluidAudio/ASR/Parakeet/Streaming/EOU/StreamingEouAsrManager.swift)
- FluidAudio caveat [repo docs]: "The RNN-T loop stops at a raw `<EOU>` token and does not consume the rest of that chunk, so speech that follows can decode nothing until the debounce confirms." `rearm(keepTranscript:)` replays the buffered tail. — [EouReplayTail.swift](https://github.com/FluidInference/FluidAudio/blob/main/Sources/FluidAudio/ASR/Parakeet/Streaming/EOU/EouReplayTail.swift)
- **speech-swift Swift API [repo docs]:** `model.transcribeStream(audio:sampleRate:)` or a live `session.pushAudio(float32Chunk16kHz)` yields `PartialTranscript` with `text` ("Decoded text for the current utterance so far"), `isFinal` (true when "this partial ends the current utterance (EOU or force)"), `confidence`, `eouDetected` and `segmentIndex`. The example uses `chunkDuration: 0.32`. — [speech-swift parakeet-streaming-asr-inference.md](https://github.com/soniqo/speech-swift/blob/main/docs/inference/parakeet-streaming-asr-inference.md). Default encoder input is "64 frames (640 ms at 10 ms hop)"; weights ~120 MB INT8; greedy RNNT. — [speech-swift parakeet-streaming-asr.md](https://github.com/soniqo/speech-swift/blob/main/docs/models/parakeet-streaming-asr.md)
- Minimum OS: FluidAudio `Package.swift` declares `.iOS(.v17)` [repo]; speech-swift states "macOS 15+ (Sequoia) or iOS 18+". — [FluidAudio](https://github.com/FluidInference/FluidAudio); [speech-swift](https://github.com/soniqo/speech-swift)
- Licence: model under NVIDIA Open Model License (from earlier notes, [HF card](https://huggingface.co/nvidia/parakeet_realtime_eou_120m-v1)); both Swift libraries are Apache-2.0.

**Nemotron Speech Streaming 0.6B (FluidAudio, speech-swift)**
- **[Mac]** FluidAudio, M5 Pro, LibriSpeech test-clean (100 files): 560 ms tier 2.28% WER / 42.1× RTFx; 1,120 ms 2.28% / 65.0×; **2,240 ms (default)** 2.46% / 93.6×. The default "doubl[es] the streaming chunk… at ~1.1 s extra latency". Int8 encoder ~564 MB. — [FluidAudio Nemotron.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/Nemotron.md)
- **[iOS, device not named]** "ANE gives the fastest inference but slowest load (the iOS ~1.4 GB / ~130 s residency wall for the 24-layer encoder). On iOS, running the encoder on **CPU** (instant load, ~140 MB, ~66 RTFx) is ~2× faster than 4-way ANE sharding (~33 RTFx) — so CPU, not sharding, is the iOS encoder choice." Also: "6-bit palettization beats int8 on every axis — 2.24% WER, +9% RTFx, smaller (422 MB vs 564 MB)", planned. — [FluidAudio Benchmarks.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/Benchmarks.md)
- On an M2 Pro (macOS 27.2) the ANE compiler rejected the original 1,120 ms encoder and Core ML "silently runs the whole encoder on the CPU… and a 5-minute first load". An `encoder_int8_v2` fix exists (~565 MB extra download). — [FluidAudio Nemotron.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/Nemotron.md)
- Swift API: `StreamingNemotronAsrManager(requestedChunkSize: .ms560)`, `loadModels(to:)` (auto-download), `process(audioBuffer:)` returns a partial string, `finish()`, `reset()`. — [FluidAudio Nemotron.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/Nemotron.md)
- speech-swift Nemotron CoreML export: encoder 565 MB INT8 ("ANE + GPU friendly"), decoder 29 MB and joint 18 MB on CPU; default chunk 160 ms (English) / 320 ms (multilingual). **[Mac]** MLX multilingual INT5: 0.0360 median RTF / 611 MB peak RSS. — [speech-swift nemotron-asr-streaming.md](https://github.com/soniqo/speech-swift/blob/main/docs/models/nemotron-asr-streaming.md)

**Moonshine v2 (Tiny / Small / Medium Streaming)**
- Current English streaming models: Medium 245M, 6.65% Open ASR average WER; Small 123M, 7.84%; Tiny 34M, 12.00%. All MIT. — [Moonshine available-models.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/models/available-models.md)
- **[iPad A16] [vendor]** Average time from detected end of phrase to final transcript: Medium **174 ms**, Small **95 ms**, Tiny **37 ms** (Pixel 10a: 420 / 234 / 92 ms; MacBook Pro: 59 / 38 / 18 ms). Published cells are medians of three runs with cool-down; iPad runs "landed within a millisecond of each other". — [Moonshine moonshine-vs-whisper.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/moonshine-vs-whisper.md); [benchmarks.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/using/benchmarks.md)
- **CPU only on iOS:** "Moonshine runs its models on ONNX Runtime's CPU execution provider on every platform… **iOS** builds without CoreML, and here we have no choice: ONNX Runtime 1.23's CoreML provider does not compile in a minimal build." — [Moonshine execution-providers.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/execution-providers.md)
- Event API: `LineStarted`, `LineUpdated`, `LineTextChanged`, `LineCompleted`. Updates happen "at a default interval of every 500ms of input" (configurable `update_interval`; the interval is "a floor rather than a fixed cadence"). "Once `LineCompleted` has been called, the library will never alter that line's text." `LineCompleted` fires "when we detect that someone has paused speaking". — [Moonshine transcription.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/using/transcription.md)
- Swift package: `language-bindings/swift/Package.swift` declares `.iOS(.v15)`; distributed via the auto-updated `moonshine-ai/moonshine-swift` SPM repo; the example Xcode project is `examples/ios/Transcriber`. Swift `TranscriptEventListener` has `onLineTextChanged(_:)`. — [Moonshine adding-the-library.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/using/adding-the-library.md); [api-comparison.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/design/api-comparison.md)

**Kyutai STT 1B**
- Fixed 500 ms delay ("words will be transcribed 500ms after they are said"); 2.6B English has a 2.5 s delay. — [Kyutai STT](https://kyutai.org/stt)
- "The 1b model has been tested to work fine on an iPhone 16 Pro" via MLX/moshi-swift; no numbers given. Repo: no releases, last push Jan 2026. — [kyutai-labs/delayed-streams-modeling](https://github.com/kyutai-labs/delayed-streams-modeling)
- speech-swift Kyutai port (MLX; FP16/INT4/INT8, default INT8): "language prompts and context biasing are unavailable"; token timestamps are "approximate frame positions… rather than forced word alignments"; no end-of-utterance head. MLX buffer pool defaults to 256 MiB. — [speech-swift kyutai-stt.md (model)](https://github.com/soniqo/speech-swift/blob/main/docs/models/kyutai-stt.md); [kyutai-stt.md (inference)](https://github.com/soniqo/speech-swift/blob/main/docs/inference/kyutai-stt.md)

**WhisperKit (open source)**
- v1.2.0 (18 Dec 2026) is "a transcription accuracy release": fewer hallucinations in silence (`noSpeechProb` now checked), caps Core ML predictions in flight, adds A19 and M5 to the model support config. No new streaming model. It warns that on macOS/iPadOS 27 (M1–M3) "Core ML Models over 1 GB opaquely fall back to the CPU when asked to dispatch to the Neural Engine". — [WhisperKit v1.2.0 release](https://github.com/argmaxinc/WhisperKit/releases/tag/v1.2.0)
- **[Mac]** Argmax's own paper: confirmed-text latency "All systems achieve a similar latency of 1.7 seconds" (WhisperKit on an M3 Max ANE). — [arXiv 2507.10860](https://arxiv.org/html/2507.10860v1)

**Other FluidAudio streaming options (new since the iPhone 12 study)**
- Parakeet Unified 0.6B streaming (English, punctuation): default `[L,C,R]` bundle is "2.08 s latency"; 2.21% WER [Mac]; "on A16 (iPhone 14 Pro) [int8] fails to load on every compute unit… Use `encoderPrecision: .fp16` on iOS." Nemotron Unified 0.6B offers 2.08 / 1.12 / 0.56 s bundles. — [FluidAudio Models.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/Models.md)
- LFM3-Audio-2B LiveASR: streaming English in 0.96 s chunks, ~2.5 GB download [Mac numbers only]. — [FluidAudio Models.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/Models.md)
- First-load compile cost **[iPhone]** (Parakeet TDT v3 encoder, a batch model, used as a proxy): iPhone 16 Pro Max cold 3,361 ms / warm 162 ms; iPhone 13 cold 4,396 ms. — [FluidAudio Benchmarks.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/Benchmarks.md)

### Inferences
- **Parakeet EOU's append-only partials map almost directly onto `final`.** Because greedy RNN-T never revises an emitted token, each decoded word can move the confirmed cursor straight away. Confirm latency ≈ chunk (160/320 ms) + compute (~13 ms per 320 ms at RTF 0.04). That beats Flux's ~1.2 s on paper. The risk is accuracy: the 160 ms chunk's 8.23% WER is worse than 320 ms's 4.88%, so 320 ms is the likely sweet spot. One trap needs handling: decoding stalls after an `<EOU>` until debounce and `rearm`. A speaker who pauses briefly and resumes could lose ~1.3 s of words unless the EOU path is tuned or disabled (`eouDebounceMs`, or use speech-swift's session).
- **Nemotron 0.6B on iPhone is accuracy-first, not latency-first.** The FluidAudio default (2,240 ms) is too slow for ~1 s finality. The 560 ms tier on a CPU encoder (~66 RTFx [iOS], ~140 MB) is viable on an A20 Pro, but running the CPU for 45 minutes costs more heat than the ANE. This is the most promising "accuracy ceiling" test on this phone.
- **Moonshine Medium** gives near-Nemotron accuracy at 245M with very low end-of-phrase latency. But CPU-only inference for 45 minutes is the thermal question, and its text is revisable until a pause. So it needs the `STABLE_AFTER_WORDS` rule, like SpeechTranscriber.
- Kyutai 1B fits in memory now, but it offers no biasing, no EOU and no phone numbers, and the upstream repo is quiet. It's a low-priority test.

### Gaps
- No iPhone 17/18 Pro measurement for any of these engines. The newest phone numbers are the iPhone 16 Pro (Parakeet EOU) and an iPad A16 (Moonshine).
- No measurement of word-level "spoken → shown" latency on a phone for any engine. All published latencies are RTF or end-of-phrase.
- The FluidAudio Nemotron iOS figures (~1.4 GB / 130 s ANE wall; CPU ~66 RTFx) name no device or OS.
- Moonshine Medium's on-disk size and iOS memory footprint were not found.
- speech-swift's EOU behaviour after a pause (whether it has the same stall as FluidAudio) is undocumented.
- No Parakeet EOU WER on long-form, spontaneous speech (only LibriSpeech).

---

## 4. Script biasing on device

### Takeaway
On a native app, biasing is now practical. Three engines take a word list: **Moonshine** (`setKeyterms` / context text, measured ~zero latency cost for 100 terms on an A16 iPad), **FluidAudio Nemotron Multilingual** (`setCustomVocabulary`, greedy RNN-T shallow fusion that works across chunk boundaries), and **Apple DictationTranscriber** (`contextualStrings`). **SpeechTranscriber ignores contextual strings.** Parakeet EOU, English Nemotron streaming (FluidAudio) and Kyutai have no streaming biasing. All the biasing docs warn that big lists over-fire. For a teleprompter, that argues for feeding only the next few rare script words, not the whole script.

### Cited Findings
- **Moonshine:** "up to a 40% reduction in errors with no latency cost and only a very small impact on general accuracy". It takes either a key-term list or a free-text context ("follow the document as the user moves through it: `transcriber.set_context(current_page_text)`"). — [Moonshine domain-customization.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/models/domain-customization.md)
- **[iPad A16]** Moonshine end-of-phrase latency with 100 key terms at boost 4.0: Tiny 39 → 40 ms, Small 98 → 98 ms, Medium 180 → 181 ms. With 10,000 terms at 4.0: Medium 180 → 212 ms, and total decoding work up 15–25%. List length costs accuracy: "a hundred already cost five and a half points and a thousand cost eight and a half" (Tiny at boost 4.0, on terms never said). — [Moonshine domain-customization.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/models/domain-customization.md)
- Moonshine Swift exposes `transcriber.setKeyterms([...])` and options `keyterms` / `keyterm_boost` (tests). — [Moonshine Swift TranscriberTests.swift](https://github.com/moonshine-ai/moonshine/blob/main/language-bindings/swift/Tests/MoonshineVoiceTests/TranscriberTests.swift)
- **FluidAudio Nemotron (multilingual streaming):** `await manager.setCustomVocabulary([CustomVocabularyTerm(text: "Torvane"), …])` biases "inside the greedy RNN-T decode" (default per-token bonus 4.5). "Once a boosted token wins the argmax it is committed — there is no beam to undo an over-fire." "Chunk boundaries are not a barrier." "Keep vocabularies small and relevant; do not feed speculative or screen-harvested term lists." Terms under 3 letters are skipped. — [FluidAudio NemotronMultilingual.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/NemotronMultilingual.md)
- In the FluidAudio source, `setCustomVocabulary` for Nemotron is an extension on `StreamingNemotronMultilingualAsrManager` only, not the English `StreamingNemotronAsrManager`. — [NemotronVocabularyBias.swift](https://github.com/FluidInference/FluidAudio/blob/main/Sources/FluidAudio/ASR/Parakeet/Streaming/Nemotron/NemotronVocabularyBias.swift) [repo, line 417]
- FluidAudio CTC vocabulary boosting (for TDT/sliding-window models, not Parakeet EOU) in streaming mode: cross-chunk detection "Not supported", rescoring accuracy "Reduced". **[iPhone 17 Pro]** memory: TDT encoder only ~66 MB; TDT + CTC head ~67 MB; TDT + CTC encoders ~130 MB. — [FluidAudio CustomVocabulary.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/CustomVocabulary.md)
- **Apple:** contextual strings "only affect DictationTranscriber. SpeechTranscriber ignores them" (accepted answer, Jan 2026). — [Apple Developer Forums 811083](https://developer.apple.com/forums/thread/811083). DictationTranscriber marks nothing final until the analyzer is finalized, so the app must call finalize itself (e.g. after 1 s of no new results). — [sean-reid/ooooh PR #192](https://github.com/sean-reid/ooooh/pull/192)
- **Kyutai (speech-swift):** "language prompts and context biasing are unavailable". — [speech-swift kyutai-stt.md](https://github.com/soniqo/speech-swift/blob/main/docs/models/kyutai-stt.md)
- **sherpa-onnx** transducers support hotwords (from earlier notes: [sherpa-onnx hotwords](https://k2-fsa.github.io/sherpa/onnx/hotwords/index.html)).

### Inferences
- Moonshine's `set_context(current_page_text)` matches the teleprompter's needs closely: pass the next ~1–2 paragraphs after the confirmed cursor and update as it moves. Its accuracy cost grows with list length, so a sliding window of rare words should beat the whole script.
- Biasing toward words that come *later* in the script is a run-ahead risk. An over-fire could produce a script word the speaker hasn't said yet. Any biasing test needs the simulator's "no scenario runs ahead" check.

### Gaps
- No measurement of DictationTranscriber `contextualStrings` effect size, or its latency on recent iPhones.
- Whether Moonshine's Swift binding exposes `setContext` (free text) as well as `setKeyterms` was not confirmed in source.
- No biasing data for Parakeet EOU 120M.

---

## 5. Thermal and energy for a 45-minute session

### Takeaway
No source has measured battery drain or thermal state for continuous on-device ASR on any iPhone for 20–45 minutes. Apple's only guidance is to watch `ProcessInfo.thermalState` and cut CPU, GPU and I/O at `.serious`. The engineering signal points one way: **the Neural Engine is the low-power path** (Argmax measured a 75% power cut, 1.5 W → 0.3 W, for a decoder pass moved to an ANE-friendly design; FluidAudio keeps ANE as the iOS default "for power efficiency"). The engines differ on this: SpeechTranscriber (ANE + CPU), Parakeet EOU (CoreML/ANE) and Nemotron-on-ANE are on the efficient side. Moonshine (CPU-only on iOS) and FluidAudio's recommended Nemotron CPU encoder are not.

### Cited Findings
- Apple `ProcessInfo.ThermalState`: `nominal` "within normal limits"; `fair` "slightly elevated"; `serious` "high"; `critical` "significantly impacting the performance of the system and the device needs to cool down". — [Apple docs: ProcessInfo.ThermalState](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum)
- Apple's Energy Efficiency Guide (written for Mac, 2016; the same enum on iOS): at **fair**, "An app can begin reducing CPU usage and enacting other energy-saving measures". At **serious**, "Reduce CPU usage. Reduce GPU usage. Reduce I/O. Reduce frame rates. Use lower-quality visual effects." At **critical**, reduce "to the absolute minimum level necessary in order to respond to user actions". Observe `NSProcessInfoThermalStateDidChangeNotification`. — [Apple: Respond to Thermal State Changes](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/power_efficiency_guidelines_osx/RespondToThermalStateChanges.html)
- Argmax (WhisperKit paper): "the energy consumption for one forward pass of the same model is reduced by 75% (1.5W → 0.3W)" for the Whisper Large v3 Turbo text decoder after an ANE-oriented redesign (device likely an M3 Mac; not stated in that sentence). The paper names "degraded battery life and too-hot-to-hold devices that throttle themselves" as the problem but gives no sustained or battery data. — [arXiv 2507.10860](https://arxiv.org/html/2507.10860v1)
- FluidAudio: on a Mac the GPU encoder is ~8% faster, but "ANE remains the default for power efficiency on iOS… The GPU draws more power than the ANE, so for battery- or thermal-sensitive iOS streaming, ANE is likely still the right default". — [FluidAudio EncoderComputePlacement.md](https://github.com/FluidInference/FluidAudio/blob/main/Documentation/ASR/EncoderComputePlacement.md)
- Moonshine: "a machine that cannot keep up transcribes in larger batches instead of falling further behind", and its Mac and Pixel latencies "wander… mostly according to how recently the machine had been busy" (Medium on Pixel: 383–432 ms across runs). The iPad was stable. — [Moonshine benchmarks.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/using/benchmarks.md); [transcription.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/using/transcription.md)
- Moonshine on iOS runs ONNX Runtime CPU only (no CoreML/ANE). — [Moonshine execution-providers.md](https://github.com/moonshine-ai/moonshine/blob/main/docs/execution-providers.md)
- SpeechAnalyzer runs on "Neural Engine plus CPU (hardcoded)" (earlier notes: [Argmax blog](https://www.argmaxinc.com/blog/apple-and-argmax)), and its model "operates outside of your application's memory space" ([WWDC25 277](https://developer.apple.com/videos/play/wwdc2025/277/)).
- A developer tip suggests a Neural Engine "keep-alive inference" to cut first-result latency variance, "with a power trade-off". — [Apple Developer Forums 794720](https://developer.apple.com/forums/thread/794720)
- Published battery-per-hour claims for on-device transcription range from ~1% to 25–40% per hour, and none gives a reproducible method (search summary of low-quality blogs). Treat as unusable. — e.g. [smartphoneassistant.com](https://www.smartphoneassistant.com/smartphone/device-setup-maintenance/on-device-ai-battery-drain), [promptquorum.com](https://www.promptquorum.com/power-local-llm/voice-assistant-local-mobile-offline)
- Earlier notes: Argmax docs say iOS 27 restricts Neural Engine use in the background, so recording must start in the foreground ([Argmax docs](https://app.argmaxinc.com/docs/examples/real-time-transcription)).

### Inferences
- On a Pro Max rated for 29 h typical use, a 45-minute session with the screen on is probably dominated by the display, not the ASR. That is my estimate, not a measurement. Engine choice matters more for **heat** (the phone held or on a stand under stage lights) than for battery %.
- A sensible thermal policy: at `.serious`, step down the engine (e.g. Moonshine Medium → Small, or the Nemotron 560 ms tier → Parakeet EOU) rather than stop. Never block manual scrolling.
- Measure on the phone: Xcode Instruments' Energy/Power Profiler plus a `thermalState` log every 10 s, `phys_footprint`, and battery % at start and end of a 45-minute read.

### Gaps
- No measured iPhone battery or thermal data for any continuous ASR engine (SpeechTranscriber, Parakeet EOU, Moonshine, Nemotron) over 20–45 minutes.
- No Apple-published ANE vs GPU vs CPU energy figures for iPhone.
- No data on whether SpeechTranscriber throttles itself or degrades at `.serious` thermal state.

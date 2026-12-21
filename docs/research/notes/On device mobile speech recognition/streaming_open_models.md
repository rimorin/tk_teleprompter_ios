# On-device streaming speech recognition engines for iOS and Android (state as of Dec 2026)

Scope: engines that give partial results while the speaker talks, run fully on the phone, and could drive a word-by-word teleprompter for 20–45 minutes. Weakest target: iPhone 12 (A14, 4 GB RAM), plus older/mid Android.

Labelling: **[phone]** = measured on a real phone; **[desktop]** = measured on a laptop/server; **[vendor]** = self-reported by the seller; **[unverified]** = third-party or partly garbled source.

## Q1. Comparison table: which engines stream on device, and how do they compare?

### Takeaway
Five families are real candidates today: sherpa-onnx streaming Zipformer, Moonshine v2 streaming, NVIDIA cache-aware FastConformer models (Parakeet-EOU-120M and Nemotron Speech Streaming 0.6B), Vosk, and Picovoice Cheetah. Only sherpa-onnx (transducers) and Cheetah document hotword/vocabulary boosting; only Vosk documents restricting recognition to a word list. Phone measurements are scarce: almost every latency/RTF number is from a desktop or is vendor-reported.

### Cited Findings

| Engine / model | True streaming? Chunk / lookahead | Size | Phone speed (measured) | English WER | Licence | Hotwords / biasing | Mobile bindings |
|---|---|---|---|---|---|---|---|
| **sherpa-onnx streaming Zipformer (en-2023-06-26)** | Yes, transducer; chunk-16, left-128 (from file names) — [sherpa docs](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-transducer/zipformer-transducer-models.html) | Encoder 250 MB fp32 / 68 MB int8 (+ ~1.5 MB decoder/joiner) — [sherpa docs](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-transducer/zipformer-transducer-models.html) | RTF 0.077 fp32 / 0.062 int8, 2 CPU threads, hardware not named — [sherpa docs](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-transducer/zipformer-transducer-models.html). Zipformer 20M streaming: RTF 0.12 on Galaxy S10 [phone, unverified] — [VoicePing benchmark](https://voiceping-landingpage-prod.pages.dev/en/blog/research-offline-speech-transcription-benchmark/) | Not published on the model page | Apache-2.0 — [GitHub](https://github.com/k2-fsa/sherpa-onnx) | Yes: transducers only, needs `modified_beam_search`, per-word scores — [hotwords docs](https://k2-fsa.github.io/sherpa/onnx/hotwords/index.html) | Swift, Kotlin/Java, Dart/Flutter (official); React Native third-party — [GitHub](https://github.com/k2-fsa/sherpa-onnx) |
| **Moonshine v2 streaming (Tiny 34M / Small 123M / Medium 245M)** | Yes; sliding-window encoder, 80 ms lookahead, finalized within ~320 ms — [arXiv 2602.12241](https://arxiv.org/html/2602.12241) | 34M / 123M / 245M params — [arXiv](https://arxiv.org/html/2602.12241) | End-of-speech-to-text latency 50 / 148 / 258 ms on MacBook M3 CPU [desktop] — [arXiv](https://arxiv.org/html/2602.12241). No phone numbers published. | LS clean/other: 4.49/12.09, 2.49/6.78, 2.08/5.00; Open ASR avg 12.01 / 7.84 / 6.65 — [arXiv](https://arxiv.org/html/2602.12241) | MIT (code and streaming models) — [GitHub](https://github.com/moonshine-ai/moonshine), [HF card](https://huggingface.co/moonshine-ai/moonshine-streaming-small) | None documented | Swift package (iOS 14+), Maven `ai.moonshine:moonshine-voice` (API 21+), third-party React Native — [Moonshine docs (Mintlify mirror)](https://www.mintlify.com/moonshine-ai/moonshine/platforms/android), [moonshine.rn](https://cdn.jsdelivr.net/npm/@siteed/moonshine.rn@0.4.0/README.md) |
| **NVIDIA Parakeet-realtime-EOU-120M** | Yes; cache-aware FastConformer RNNT, 80–160 ms latency, emits end-of-utterance tokens — [HF card](https://huggingface.co/nvidia/parakeet_realtime_eou_120m-v1) | 120M params — [HF card](https://huggingface.co/nvidia/parakeet_realtime_eou_120m-v1) | RTF 0.04 on iPhone 16 Pro, CoreML/ANE [phone] — [speech-swift](https://github.com/soniqo/speech-swift) | Not found | NVIDIA Open Model License — [HF card](https://huggingface.co/nvidia/parakeet_realtime_eou_120m-v1) | Not documented | speech-swift (iOS 18+, Apache-2.0); ONNX/CoreML community ports — [speech-swift](https://github.com/soniqo/speech-swift), [ONNX port](https://huggingface.co/talatapp/parakeet-realtime-eou-120m-onnx-split) |
| **NVIDIA Nemotron Speech Streaming en 0.6B** | Yes; cache-aware, chunks 80 ms / 160 ms / 560 ms / 1.12 s — [HF card](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b) | 2.47 GB fp32 ONNX; 1.28 GB int8; 0.67 GB int4 — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2) | No phone numbers. RTFx 7.2 (int4, 560 ms) on 32-core server CPU [desktop] — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2) | Open ASR avg 6.93 (1.12 s) / 7.07 (560 ms) / 7.67 (160 ms) / 8.43 (80 ms); LS clean 2.46, other 5.07 at 560 ms — [HF card](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b) | NVIDIA Open Model License, commercial use OK — [HF card](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b) | Not documented | speech-swift CoreML (iOS); LiteRT port with "speech-android" SDK; ONNX int4 — [speech-swift](https://github.com/soniqo/speech-swift), [LiteRT port](https://huggingface.co/soniqo/Nemotron-Speech-Streaming-LiteRT), [ONNX int4](https://huggingface.co/onnx-community/nemotron-3.5-asr-streaming-0.6b-onnx-int4) |
| **Vosk small en-us 0.15** | Yes (streaming API) — [Vosk](https://alphacephei.com/vosk/) | 40 MB — [Vosk models](https://alphacephei.com/vosk/models) | Not found | LS clean 9.85, TED-LIUM 10.38 — [Vosk models](https://alphacephei.com/vosk/models) | Apache-2.0 — [Vosk models](https://alphacephei.com/vosk/models) | Runtime vocabulary change on small models — [Vosk adaptation](https://alphacephei.com/vosk/adaptation) | Android, iOS, Java, C#, JS — [Vosk](https://alphacephei.com/vosk/) |
| **Picovoice Cheetah** (commercial) | Yes; word emission latency 560 ms [vendor] — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/) | 34 MB model, 260 MB peak RAM [vendor, desktop Ryzen] — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/) | Not published | 7.7% English avg [vendor] — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/) | Proprietary; Free 250 min/month, Foundation $6,000/yr [unverified] — [Activepieces](https://www.activepieces.com/blog/picovoice-pricing-2026-free-foundation-enterprise) | "Customize with domain vocabulary" [vendor] — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/) | iOS, Android, React Native, Flutter, Web, etc. — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/) |
| **Kyutai STT 1B (en/fr)** | Yes; fixed 500 ms delay — [Kyutai repo](https://github.com/kyutai-labs/delayed-streams-modeling) | 1B params (INT8 default in speech-swift) — [speech-swift](https://github.com/soniqo/speech-swift) | "Tested to work fine on an iPhone 16 Pro", no numbers — [Kyutai repo](https://github.com/kyutai-labs/delayed-streams-modeling) | Not gathered | See repo | Not documented | moshi-swift / MLX (iOS only) — [Kyutai repo](https://github.com/kyutai-labs/delayed-streams-modeling) |
| **Mistral Voxtral Mini 4B Realtime 2602** | Yes; delay 80 ms–2.4 s, 480 ms recommended — [HF card](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602) | ~3.4B LM + ~970M encoder — [HF card](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602) | Not found | Not gathered | Apache-2.0 — [HF card](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602) | Not documented | MLX port, voxtral.c; ExecuTorch "untested" — [HF card](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602) |
| **Argmax Pro SDK** (commercial, Parakeet-based) | Yes; 160 ms lips-to-screen, slowest measured on iPhone 12 [vendor, phone] — [Argmax](https://www.argmaxinc.com/blog/pro-sdk-ga) | Not found | See latency claim | Claims to reproduce Open ASR results [vendor] — [Argmax](https://www.argmaxinc.com/blog/pro-sdk-ga) | Commercial; 14-day trial — [Argmax Android](https://www.argmaxinc.com/blog/argmax-pro-sdk-for-android) | Custom vocabulary on Apple; not on Android at launch — [Argmax Android](https://www.argmaxinc.com/blog/argmax-pro-sdk-for-android) | iOS (Swift); Android (Kotlin, LiteRT NPU/GPU) since Mar 2026 — [Argmax Android](https://www.argmaxinc.com/blog/argmax-pro-sdk-for-android) |

### Inferences
- For a teleprompter, the confirmed cursor only needs finals; partials just need to arrive quickly. Every engine above meets "partials while speaking", so the choice turns on size, battery over 45 minutes, and hotword support for script terms.
- The best accuracy/size trade-offs for an iPhone 12 look like Moonshine v2 Small (123M, 7.84% avg WER) and Parakeet-EOU-120M. Nemotron 0.6B (6.9–7.1% avg WER) is the most accurate open streaming model but even int4 is 0.67 GB on disk; that is likely tight but possible on a 4 GB phone. This is an inference, not a measurement.
- Because the teleprompter already knows the script, sherpa-onnx's hotwords and Vosk's word-list restriction are unusually valuable. Other engines would rely only on the fuzzy matcher.

### Gaps
- No source measures any of these engines on an iPhone 12 or A14, or runs one for 20–45 minutes (thermals, battery, memory growth).
- WER for the sherpa-onnx English streaming Zipformer, Parakeet-EOU-120M and Kyutai 1B was not found in sources gathered.

## Q2. sherpa-onnx (k2-fsa)

### Takeaway
sherpa-onnx is the most mature open, cross-platform runtime with official Swift, Kotlin and Flutter bindings and the only open engine with documented streaming hotwords. Its official English streaming models are still the 2023 Zipformers. Its docs do not list the NeMo streaming FastConformer models or Nemotron as supported streaming models.

### Cited Findings
- Platforms: Android (arm64, arm32, x86, x64), iOS (arm64), HarmonyOS, desktop and WebAssembly; bindings for C, C++, Python, JS, Java, C#, Kotlin, Swift, Go, Dart, Rust and Pascal; Flutter covers Android and iOS; licence Apache-2.0 — [sherpa-onnx GitHub](https://github.com/k2-fsa/sherpa-onnx)
- React Native is not official. Third-party packages exist: `@siteed/sherpa-onnx.rn` and react-native-sherpa-onnx — [sherpa-onnx GitHub](https://github.com/k2-fsa/sherpa-onnx), [react-native-sherpa-onnx](https://github.com/XDcobra/react-native-sherpa-onnx)
- Prebuilt Android APKs exist for streaming ASR. No official prebuilt iOS app — [sherpa-onnx GitHub](https://github.com/k2-fsa/sherpa-onnx)
- English streaming models listed: Zipformer en-2023-06-26, en-2023-06-21, en-2023-02-21, en-20M-2023-02-17, and an LSTM en-2023-02-17 — [online transducer index](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-transducer/index.html)
- Sizes and RTF (2 CPU threads, hardware not named): 2023-06-26 encoder 250 MB fp32 / 68 MB int8, RTF 0.077 / 0.062; 2023-06-21 encoder 337 MB / 179 MB, RTF 0.076 / 0.062; 2023-02-21 encoder 338 MB / 180 MB, RTF 0.125 / 0.096 — [Zipformer models page](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-transducer/zipformer-transducer-models.html)
- Streaming Zipformer 20M ran at RTF 0.12 on a Samsung Galaxy S10 (Android 12), FP32; the same benchmark found the inference engine alone can change speed 51x for one model. The page's tables are partly garbled — [VoicePing benchmark](https://voiceping-landingpage-prod.pages.dev/en/blog/research-offline-speech-transcription-benchmark/)
- Qualcomm AI Hub lists a Zipformer encoder at 6.644 ms per call on Snapdragon 8 Gen 3 NPU (decoder 0.063 ms, joiner 0.156 ms). This is per component, not streaming RTF — [Qualcomm AI Hub](https://aihub.qualcomm.com/mobile/models/zipformer)
- Streaming CTC models listed are Chinese Zipformer-CTC and Russian T-one, with no NeMo FastConformer English entry — [online CTC index](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/online-ctc/index.html)
- NeMo appears in the README only as an offline Parakeet TDT 0.6B v2 int8 model; Nemotron appears only in third-party project listings (Modelship, akou using `OnlineRecognizer`) — [sherpa-onnx GitHub](https://github.com/k2-fsa/sherpa-onnx)
- Hotwords: transducer models only (offline and streaming), `modified_beam_search` required, a hotwords file with one phrase per line, global `hotwords-score` plus optional per-phrase `:score`, Aho-Corasick matching at token level, boost cancelled if the phrase does not complete — [hotwords docs](https://k2-fsa.github.io/sherpa/onnx/hotwords/index.html)
- Streaming Paraformer is listed in docs as an "online Paraformer" model type — [sherpa-onnx GitHub](https://github.com/k2-fsa/sherpa-onnx). (English streaming Paraformer models were not confirmed.)

### Inferences
- The 68 MB int8 Zipformer at RTF ~0.06 on an unnamed CPU should run comfortably on an A14, and a Galaxy S10 handled the 20M model at RTF 0.12. Battery over 45 minutes is untested.
- Hotwords fit a teleprompter well: feed the script's rare words (names, jargon) as hotwords. The hotwords docs show only C++ and Python examples, so check that the Swift/Kotlin APIs expose the same config.
- The 2023 Zipformers are trained largely on LibriSpeech-style data (not confirmed here); expect worse WER than Moonshine v2 or Nemotron on spontaneous speech.

### Gaps
- No published WER for the English streaming Zipformers on the model pages read.
- Whether sherpa-onnx officially supports Nemotron/FastConformer cache-aware streaming as of Dec 2026 is unconfirmed; a NeMo docs page exists in the sidebar but was not read.
- Hotwords in the Swift/Kotlin/Flutter APIs not confirmed from docs.

## Q3. Moonshine (Moonshine AI, formerly Useful Sensors)

### Takeaway
Moonshine v2 (Feb 2026) added true streaming Tiny/Small/Medium English models under MIT, with official iOS and Android SDKs. Small (123M) matches much larger models on accuracy (7.84% Open ASR avg). All latency figures are from an M3 MacBook, not a phone.

### Cited Findings
- Moonshine v2 paper ("Ergodic Streaming Encoder ASR for Latency-Critical Speech Applications"): sliding-window attention encoder without positional embeddings; windows (16,4) frames in the first/last two layers and (16,0) elsewhere; 20 ms frames; 80 ms lookahead; a conservative 320 ms bound for a finalized state — [arXiv 2602.12241](https://arxiv.org/html/2602.12241)
- Sizes: Tiny 33.57M, Small 123.36M, Medium 244.93M params — [arXiv 2602.12241](https://arxiv.org/html/2602.12241)
- Response latency, end of speech to transcript, on an Apple M3 MacBook using C++ / ONNX Runtime CPU [desktop]: v2 Tiny 50 ms (8% compute load), Small 148 ms (18%), Medium 258 ms (29%); Whisper Tiny 289 ms, Whisper Small 1,940 ms, Whisper Large v3 11,286 ms — [arXiv 2602.12241](https://arxiv.org/html/2602.12241)
- WER Tiny / Small / Medium: LibriSpeech clean 4.49 / 2.49 / 2.08; other 12.09 / 6.78 / 5.00; AMI 19.03 / 12.54 / 10.68; Earnings-22 20.27 / 13.53 / 11.90; Open ASR avg 12.01 / 7.84 / 6.65 — [arXiv 2602.12241](https://arxiv.org/html/2602.12241)
- The paper targets edge devices with 0.1–1 TOPS and sub-1 GB memory; no phone or Raspberry Pi measurements are reported — [arXiv 2602.12241](https://arxiv.org/html/2602.12241)
- Licence: MIT for code and models; only legacy non-streaming non-English models use the non-commercial Moonshine Community License — [Moonshine GitHub](https://github.com/moonshine-ai/moonshine). Streaming Small card says MIT — [HF card](https://huggingface.co/moonshine-ai/moonshine-streaming-small)
- RTFx on Open ASR leaderboard [desktop GPU]: Small 566, Tiny 847 — [HF Small](https://huggingface.co/moonshine-ai/moonshine-streaming-small), [HF Tiny](https://huggingface.co/UsefulSensors/moonshine-streaming-tiny)
- Limitations: autoregressive decoder, so full-output latency grows with transcript length; can hallucinate or repeat phrases on short or noisy segments; English only — [HF card](https://huggingface.co/moonshine-ai/moonshine-streaming-small)
- Platforms: Python, JS/WASM, iOS, Android, macOS, Linux, Windows, Raspberry Pi; 11.8k stars — [Moonshine GitHub](https://github.com/moonshine-ai/moonshine)
- iOS: Swift package in the moonshine-swift repo, `import MoonshineVoice`, iOS 14+. Android: Maven Central `ai.moonshine:moonshine-voice`, API 21+, `ai.moonshine.Transcriber`, example app with live mic transcription, version 0.0.49 cited — [Moonshine docs (Mintlify mirror)](https://www.mintlify.com/moonshine-ai/moonshine/platforms/android), [iOS](https://www.mintlify.com/moonshine-ai/moonshine/platforms/ios)
- React Native: third-party `@siteed/moonshine.rn` — [jsDelivr README](https://cdn.jsdelivr.net/npm/@siteed/moonshine.rn@0.4.0/README.md)
- Moonshine Base (offline, via sherpa-onnx) RTF 0.08 on Galaxy S10 [phone, unverified, garbled tables] — [VoicePing benchmark](https://voiceping-landingpage-prod.pages.dev/en/blog/research-offline-speech-transcription-benchmark/)

### Inferences
- Moonshine Small is the strongest open "small" candidate: ~5x smaller than Nemotron 0.6B with ~0.8 points worse average WER (7.84 vs 7.07 at 560 ms).
- Hallucination on short or noisy segments matters for a matcher that trusts finals; the existing "confirmed cursor never jumps back" rule limits the damage.
- No hotword/biasing is documented, so the matcher alone must cope with rare words.

### Gaps
- No phone latency, RAM or battery numbers for v2 streaming models.
- Moonshine docs mention "domain customization" but I found no detail on word boosting.

## Q4. NVIDIA Parakeet and Nemotron streaming models on phones

### Takeaway
Parakeet TDT 0.6B v2/v3 are offline models; chunking them for streaming hurts accuracy a lot. The streaming NVIDIA options are the cache-aware FastConformer family: Parakeet-realtime-EOU-120M (small, measured on iPhone 16 Pro) and Nemotron Speech Streaming 0.6B (best open streaming accuracy, large). Phone ports exist through community CoreML/LiteRT/ONNX conversions, not through NVIDIA.

### Cited Findings
- Nemotron Speech Streaming en 0.6B: released Jan 2026, updated Mar 12–13 2026; chunk via `att_context_size` [70,0]=80 ms, [70,1]=160 ms, [70,6]=560 ms, [70,13]=1.12 s; built-in punctuation and capitalisation; NVIDIA Open Model License (commercial OK); local C++ runtime NeMo-Speech.cpp with q8_0 GGUF; tested hardware is server GPUs and DGX Spark only — [HF card](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b)
- Nemotron 3.5 ASR Streaming 0.6B (multilingual, 40 locales): released Jun 4 2026; FastConformer-CacheAware-RNNT, 24 layers; chunks 80 ms–1.12 s; FLEURS avg WER 10.38 (80 ms) to 8.84 (1.12 s); OpenMDW-1.1 licence; no context biasing mentioned — [HF card](https://huggingface.co/nvidia/nemotron-3.5-asr-streaming-0.6b)
- Microsoft CoreAI study (Apr 2026) [desktop]: Nemotron-0.6B ONNX fp32 2.47 GB; int8 1.28 GB; int4 k-quant 0.67 GB at 8.20% avg WER (vs 8.03 fp32); RTFx 7.20 at 560 ms on a 32-core EPYC; RTFx 2.87 at 160 ms; memory not measured; no phones tested — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2)
- Same study: chunked Parakeet TDT 0.6B v3 best streaming WER 9.22 (12.83 at 2.4 s delay) vs 6.32 batch; "batch WER is a poor predictor of streaming quality" — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2)
- Reducing Nemotron history from 5.6 s to 1.12 s raised WER from 8.20 to 8.51 — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2)
- Parakeet-realtime-EOU-120M: cache-aware FastConformer, 17 layers, attention context [70,1], RNNT, 80–160 ms latency, emits end-of-utterance tokens; NVIDIA Open Model License — [HF card](https://huggingface.co/nvidia/parakeet_realtime_eou_120m-v1)
- speech-swift (Apache-2.0, iOS 18+/macOS 15+): Parakeet-EOU-120M streaming dictation on CoreML/ANE runs at RTF 0.04 on iPhone 16 Pro; also ships Nemotron Streaming English 0.6B and Nemotron 3.5 multilingual (CoreML/MLX) and Kyutai STT 1B — [speech-swift](https://github.com/soniqo/speech-swift)
- Community ports: CoreML INT8 Nemotron 3.5 — [HF](https://huggingface.co/aoiandroid/Nemotron-3.5-ASR-Streaming-0.6B-CoreML-INT8); LiteRT export whose streaming and cache management live in a "speech-android" SDK — [HF](https://huggingface.co/soniqo/Nemotron-Speech-Streaming-LiteRT); ONNX int4 tuned for 560 ms — [HF](https://huggingface.co/onnx-community/nemotron-3.5-asr-streaming-0.6b-onnx-int4); Parakeet-EOU ONNX with 320 ms chunks — [HF](https://huggingface.co/talatapp/parakeet-realtime-eou-120m-onnx-split)
- Picovoice says Nemotron 3.5 is 2.2 GB and emits words at 450 ms on LibriSpeech test-clean [vendor comparison] — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/). This conflicts with the 0.67 GB int4 size in [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2); Picovoice likely quotes unquantized size.

### Inferences
- On an iPhone 12, Parakeet-EOU-120M is the realistic NVIDIA choice; an RTF of 0.04 on an A18 Pro leaves room even if the A14 is several times slower (inference, not measured).
- Nemotron 0.6B int4 (0.67 GB) is the accuracy ceiling for open streaming but would need on-phone testing on 4 GB RAM; the 160 ms setting cost ~2.5x speed on desktop.
- Its built-in punctuation is useless to the matcher, which tokenizes anyway.

### Gaps
- No English WER found for Parakeet-EOU-120M.
- No Android phone measurements for any NVIDIA streaming model; the "speech-android" SDK was not located.
- Hotword/context biasing for cache-aware streaming models on device: not documented.

## Q5. Vosk (Kaldi)

### Takeaway
Vosk is the lightest, oldest option: a 40 MB English model with ~10% LibriSpeech-clean WER and runtime vocabulary change on small models. It is clearly less accurate than the neural options above.

### Cited Findings
- vosk-model-small-en-us-0.15: 40 MB, WER 9.85 (LibriSpeech clean) / 10.38 (TED-LIUM), Apache-2.0, described as lightweight for Android and Raspberry Pi — [Vosk models](https://alphacephei.com/vosk/models)
- vosk-model-en-us-0.22-lgraph: 128 MB, WER 7.82 / 8.20, dynamic graph; vosk-model-en-us-0.22 (1.8 GB) 5.69 / 6.05 is static — [Vosk models](https://alphacephei.com/vosk/models)
- Small models support online vocabulary change; big static-graph models do not — [Vosk adaptation](https://alphacephei.com/vosk/adaptation)
- Offline, streaming API, Android and iOS, Java/C#/JS bindings, ~50 MB portable models — [Vosk](https://alphacephei.com/vosk/)

### Inferences
- Restricting the recognizer to the script's words could help a teleprompter, but off-script speech would then be forced onto script words, which could push the cursor ahead of the speaker. That clashes with the rule "no scenario runs ahead of the speaker."

### Gaps
- The exact grammar API (JSON word list passed to the recognizer) was not confirmed in the pages read; the docs point to `test_words.py`.
- No phone RTF measurements found; no React Native or Flutter binding confirmed from official pages.

## Q6. Picovoice Cheetah (commercial)

### Takeaway
Cheetah is a small (34 MB), mature, fully offline streaming engine with SDKs for every mobile stack and custom vocabulary, but it is proprietary, its English accuracy (7.7% vendor avg) is similar to Moonshine Small, and the free tier is reported to be only 250 minutes a month.

### Cited Findings
- English WER 7.7% vs Google Streaming 9.0%, Amazon 5.3%, Azure 5.9% (Picovoice's own benchmark); word emission latency 560 ms on LibriSpeech test-clean vs Amazon 290 ms, Nemotron 3.5 450 ms, Azure 520 ms; model 34 MB; peak memory 260 MB; core-hour ratio 0.087x on a Ryzen 9 5900X [vendor, desktop] — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/)
- SDKs: Android, iOS, React Native, Flutter, Web, Python, Node, Java, .NET, C; custom domain vocabulary — [Picovoice](https://picovoice.ai/products/voice/streaming-speech-to-text/)
- Pricing: Free plan 250 min/month for Cheetah; Foundation $6,000/yr (25,000 min); Enterprise $30,000/yr [third-party, unverified] — [Activepieces](https://www.activepieces.com/blog/picovoice-pricing-2026-free-foundation-enterprise). Picovoice's 2025 free-tier post headed it "Free Plan for Non-Commercial Projects" — [Picovoice blog](https://picovoice.ai/blog/introducing-picovoices-free-tier)

### Inferences
- 250 minutes is about six 40-minute talks a month, so the free tier only suits personal use. Usage metering also implies an AccessKey check, which weakens the "no network" goal (not confirmed).

### Gaps
- The official pricing page did not render; prices are from a third party.
- Boost-word configuration details not documented on the product page.

## Q7. Kyutai STT

### Takeaway
Kyutai STT 1B (English/French) streams with a fixed 500 ms delay and Kyutai says it runs on an iPhone 16 Pro through MLX/Swift. There is no Android path and no published phone numbers; at 1B params it is likely too heavy for an iPhone 12.

### Cited Findings
- kyutai/stt-1b-en_fr: 500 ms delay, built-in semantic VAD (only in the Rust server, not in other implementations); MLX models can be used from Swift via moshi-swift; "the 1b model has been tested to work fine on an iPhone 16 Pro"; MLX examples use stt-2.6b-en — [Kyutai repo](https://github.com/kyutai-labs/delayed-streams-modeling)
- speech-swift ships Kyutai STT 1B in FP16/INT8/INT4 (INT8 default) — [speech-swift](https://github.com/soniqo/speech-swift)

### Inferences
- A 1B model on a 4 GB iPhone 12 is risky over 45 minutes (inference only).

### Gaps
- WER, licence detail and memory use for the 1B model not gathered; no Android port found.

## Q8. Other notable 2026 on-device streaming options

### Takeaway
Mistral's Voxtral Mini 4B Realtime is open (Apache-2.0) and streaming but is ~4B params and its v26.02 version is deprecated. Argmax Pro SDK is the most polished commercial option and claims 160 ms latency measured as slowest on an iPhone 12. speech-swift is a useful open Swift wrapper for several NVIDIA/Kyutai models.

### Cited Findings
- Voxtral Mini 4B Realtime 2602: ~3.4B LM + ~970M audio encoder; delay 80 ms–2.4 s (480 ms recommended); Apache-2.0; MLX port, voxtral.c, ExecuTorch path untested — [HF card](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602); deprecated since Oct 31 2026 in favour of Voxtral Mini Transcribe Realtime 3 (public preview) — [Mistral docs](https://docs.mistral.ai/models/voxtral-mini-transcribe-realtime-3-0)
- Argmax Pro SDK: 160 ms lips-to-screen latency, "the slowest measurement is from an iPhone 12" [vendor, Jul 2025]; Parakeet v2 runs >10x faster than Whisper Large v3 on the same SDK — [Argmax](https://www.argmaxinc.com/blog/pro-sdk-ga)
- Argmax Android SDK (Mar 18 2026): Kotlin, real-time transcription only at launch, Google LiteRT on Snapdragon/Tensor/MediaTek NPU/GPU, no benchmarks, custom vocabulary on Apple only, 14-day trial — [Argmax Android](https://www.argmaxinc.com/blog/argmax-pro-sdk-for-android)
- speech-swift also lists Qwen3-ASR 0.6B/1.7B, Whisper Large-v3 Turbo, Parakeet TDT 0.6B, Voxtral Mini 3B, Cohere Transcribe 2B (mostly offline) — [speech-swift](https://github.com/soniqo/speech-swift)

### Inferences
- Voxtral at ~4B params is out of reach for an iPhone 12 / 4 GB RAM.
- Argmax is the only source with a latency claim tied to the iPhone 12, but it is vendor-reported and from 2025.

### Gaps
- Not covered: Google Gemma-based ASR, Meta on-device ASR, Speechmatics/Deepgram/AssemblyAI on-device SDKs — I found no sources for these in the time available. Platform-native engines (Apple SpeechAnalyzer, Android SpeechRecognizer on-device) were out of scope for this note.
- Argmax pricing not found.

## Q9. Fit for an iPhone 12 / mid Android teleprompter (20–45 min sessions)

### Takeaway
On the evidence found, the shortlist for a first on-phone benchmark is: (1) Moonshine v2 Small, (2) sherpa-onnx streaming Zipformer int8 with script hotwords, (3) Parakeet-EOU-120M (iOS via speech-swift). Nemotron 0.6B int4 is the accuracy ceiling to test if memory allows. None has published iPhone 12 numbers, so the user's own iPhone 12 must be the benchmark.

### Cited Findings
- Moonshine v2 targets sub-1 GB memory and 0.1–1 TOPS edge devices — [arXiv 2602.12241](https://arxiv.org/html/2602.12241)
- Parakeet-EOU-120M RTF 0.04 on iPhone 16 Pro — [speech-swift](https://github.com/soniqo/speech-swift)
- Streaming Zipformer 20M RTF 0.12 on Galaxy S10 [unverified] — [VoicePing benchmark](https://voiceping-landingpage-prod.pages.dev/en/blog/research-offline-speech-transcription-benchmark/)
- Nemotron int4 0.67 GB at 8.20% avg WER — [arXiv 2604.14493](https://arxiv.org/html/2604.14493v2)
- Argmax claims 160 ms latency with the iPhone 12 as its slowest device [vendor] — [Argmax](https://www.argmaxinc.com/blog/pro-sdk-ga)

### Inferences
- Cross-platform reach: sherpa-onnx and Moonshine each give one engine for both iOS and Android (Swift + Kotlin; Flutter for sherpa-onnx; React Native third-party for both). NVIDIA models today have a clean iOS path (speech-swift, iOS 18+) but no clear open Android path.
- The current web app's matcher is provider-independent, so any of these can feed it if their partial/final results are normalized like the Deepgram adapters.
- Long sessions: Moonshine's autoregressive decoder grows latency with transcript length per segment, so segmenting by VAD/end-of-utterance matters; Parakeet-EOU emits end-of-utterance tokens natively.

### Gaps
- No source covers battery drain or thermal throttling over 20–45 minutes on any phone.
- No head-to-head WER on accented or spontaneous presentation speech; Open ASR averages are the nearest proxy.

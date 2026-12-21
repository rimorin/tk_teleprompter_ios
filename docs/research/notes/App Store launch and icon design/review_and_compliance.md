# App Review, privacy and compliance for launching "Spoken: Voice Teleprompter" (as of Dec 2026)

Scope: what Apple requires and what commonly gets apps rejected, applied to a solo-dev, iOS 27+, fully on-device voice teleprompter that downloads optional speech models (Parakeet EOU 120M and Nemotron 0.6B via FluidAudio/Core ML; Moonshine v2 via ONNX). Build 1.0 (1) is uploaded.

Local facts checked in the iOS repo (`this repo`), not from the web:

- Package versions: FluidAudio 0.18.8 and moonshine-swift 0.1.6 (from `Packages/TeleprompterKit/Package.resolved`).
- The app's `App/Resources/PrivacyInfo.xcprivacy` declares tracking false, no collected data types, and only `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1`.
- Purpose strings (in `project.yml`):
  - Mic: "Spoken listens while the mic is on so the script can follow your voice. Speech is recognized on this iPhone and audio is never stored or sent."
  - Speech: "Apple's on-device speech recognition turns your voice into words to keep your place in the script. Nothing leaves this iPhone."
- **Neither FluidAudio nor moonshine-swift ships a `PrivacyInfo.xcprivacy`.** Neither local checkout under `.build/checkouts`, nor the moonshine xcframework, contains one.
- moonshine-swift `Sources/MoonshineVoice/AssetDownloader.swift`, which the app calls from `MoonshineEngine.swift`, uses required-reason disk-space APIs:
  - It reads `.volumeAvailableCapacityForImportantUsageKey` and `.volumeAvailableCapacityKey` (lines ~396–408).
  - It calls `attributesOfItem(...)[.size]` (line ~284).
- The prebuilt `libmoonshine.a` (ios-arm64) has undefined symbols `_stat` and `_fstat`. Both are on Apple's file-timestamp required-reason list.
- FluidAudio `Sources/FluidAudio/ASR/LFM3Audio/LFM3AudioConfig.swift` reads `.volumeAvailableCapacityKey`. That code path may be dead-stripped, since the app does not use LFM3.
- The moonshine-swift checkout has no LICENSE file. GitHub's API reports no license for `moonshine-ai/moonshine-swift` and `NOASSERTION` for `moonshine-ai/moonshine`. FluidAudio is Apache-2.0.
- Hugging Face model cards (fetched via the HF API) for `nvidia/parakeet_realtime_eou_120m-v1`, `nvidia/nemotron-speech-streaming-en-0.6b`, and the `FluidInference/*-coreml` conversions all show `license_name: nvidia-open-model-license`.

## Q1. Review Guidelines that apply (2.1, 2.3, 2.5.2, 4.2, 5.1.1, 5.1.2, AI rules)

### Takeaway

No guideline bans downloading ML model weights. 2.5.2 bans downloading code that "introduces or changes features or functionality". Apple's own Core ML docs and Background Assets tooling treat runtime model download as a normal pattern.

The real risks for this app:

1. **4.2.3(ii):** the size of a required download must be shown and the user asked first.
2. **2.5.2 wording:** UI words like "install" can make a reviewer think code is being installed.
3. **Purpose strings:** they must be specific.
4. **Privacy policy:** it must be linked both in App Store Connect and inside the app.

The only AI-specific rules are 1.2 (moderation for "AI content creation apps") and 5.1.2(i) (disclosure and consent for sharing data with third-party AI). Neither applies to a speech-to-text teleprompter that keeps everything on the device.

### Cited Findings

- **2.5.2 (verbatim):** "Apps should be self-contained in their bundles, and may not read or write data outside the designated container area, nor may they download, install, or execute code which introduces or changes features or functionality of the app, including other apps." — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **Apple's Core ML docs endorse runtime model download.** The article "Downloading and Compiling a Model on the User's Device" says: "Download and compile models within your app as an alternative to bundling with the app." Listed scenarios include "Reducing the app's download size", "Providing model updates over the network". It also says: "Model instances you create from model files you've downloaded have the same capabilities as those you create from model files that you bundle." The API is `MLModel.compileModel(at:)`. The article advises saving the compiled model to Application Support and setting `isExcludedFromBackup` for large non-purgeable models. — [Apple Developer Documentation](https://developer.apple.com/documentation/coreml/downloading-and-compiling-a-model-on-the-user-s-device)
- **WWDC25 "Discover Apple-Hosted Background Assets"** names "update on device machine learning models with an accelerated submission process to the App Store" as a use case. Asset packs go through TestFlight and App Review, separately from app versions. — [WWDC25 session 325](https://developer.apple.com/videos/play/wwdc2025/325/)
- **Developer forum threads** ask whether downloaded or zipped compiled models pass 2.5.2. Forum staff pointed one asker to App Review for confirmation. No authoritative Apple yes/no answer turned up in search. — [Forum 793131](https://developer.apple.com/forums/thread/793131), [Forum 793267](https://developer.apple.com/forums/thread/793267)
- **Rejection anecdote:** one developer was rejected under 2.5.2 and believed the word "install" in their UI made the reviewer think code was being installed. The thread could not be fetched (HTTP 429), so this is from the search snippet only. — [Forum 826166](https://developer.apple.com/forums/thread/826166)
- **4.2.3:** "(i) Your app should work on its own without requiring installation of another app to function. (ii) If your app needs to download additional resources in order to function on initial launch, disclose the size of the download and prompt users before doing so." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **4.2:** "If your App doesn't provide some sort of lasting entertainment value or adequate utility, it may not be accepted." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **2.1(a):** submissions must be final, with no placeholder text or "empty websites", and "fully functional URLs". Apps must be tested on-device. Demo account info is needed only "if your app includes a login". Apple "will reject incomplete app bundles and binaries that crash or exhibit obvious technical problems." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **Before You Submit:** "Include detailed explanations of non-obvious features and in-app purchases in the App Review notes." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **2.3** requires metadata "including privacy information, your app description, screenshots, and previews" to "accurately reflect the app's core experience".
  - 2.3.3: screenshots must "show the app in use, and not merely the title art, login page, or splash screen".
  - 2.3.7: app names are limited to 30 characters, with no trademarked terms or irrelevant keywords. "Spoken: Voice Teleprompter" is 26 characters.
  - 2.3.8: icons and screenshots must suit a 4+ rating.
  - Source: [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **5.1.1(ii):** "Ensure your purpose strings clearly and completely describe your use of the data."
- **5.1.1(iii):** apps "should only request access to data relevant to the core functionality".
- **5.1.1(iv):** apps must respect permission settings and "Where possible, provide alternative solutions for users who don't grant consent."
- **5.1.1(v):** "If your app doesn't include significant account-based features, let people use it without a login." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **HIG purpose-string guidance:** "Aim for a brief, complete sentence that's straightforward, specific, and easy to understand. Use sentence case, avoid passive voice, and include a period at the end." Also: "Avoid requesting permission at launch unless the data or resource is required"; "wait to request permission until people actually use an app feature that requires access." — [HIG: Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy)
- **5.1.2(i):** "You must clearly disclose where personal data will be shared with third parties, including with third-party AI, and obtain explicit permission before doing so." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- **1.2** covers "social media, user-generated content platforms, and AI content creation apps", which need filtering, reporting, blocking, and published contact info. This is the only generative-AI-specific rule in the guidelines body. — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)

### Inferences

- **Downloaded weights fit 2.5.2.** Parakeet/Nemotron `.mlmodelc` bundles and Moonshine `.ort`/ONNX weights are data that bundled runtimes run: Core ML is part of the OS, and onnxruntime is statically linked into `libmoonshine.a`. No new executable code arrives, and every feature (the engine picker) is already in the reviewed binary. This matches Apple's own documented pattern, so the 2.5.2 risk is low.
- **Lower the 2.5.2 risk further:**
  1. In the UI, say "Download voice model (≈X MB)" rather than "Install".
  2. Say plainly in the review notes that downloads are model weights only.
  3. Keep the app fully usable with Apple's built-in SpeechTranscriber and no download.
- **4.2.3(ii) is the concrete must-do.** Every optional model download should show its size and need a tap to start. The default engine should be Apple's on-device recognizer, so first launch needs no third-party download. If the iOS 27 Speech framework asset download happens on first use, the system prompt or UI covers it, but showing a progress or size message is safer.
- **The current purpose strings are good examples of 5.1.1(ii) and the HIG.** They are specific, active voice, and end with a period. Ask for mic and speech access only when the user first starts voice-follow, not at launch.
- **Manual or tap-to-scroll mode should work when mic access is denied.** This matches 5.1.1(iv), "provide alternative solutions".
- **4.2 risk is low.** The app has real utility: voice-following scroll, script editing, and several engines.
- **5.1.2(i) and 1.2 do not apply.** No data goes to any third-party AI, and the app generates no content.

### Gaps

- No official Apple statement found that explicitly says "downloading Core ML or ONNX model weights is allowed under 2.5.2". The case rests on Apple's Core ML docs, the WWDC25 Background Assets session, and inference.
- Could not read forum thread 826166 in full (HTTP 429).
- Unverified: whether iOS 27 `SpeechAnalyzer`/`SpeechTranscriber` need `SFSpeechRecognizer` authorization at all.
  - If they don't, and the app shows the speech-recognition prompt anyway, it is a small 5.1.1(iii) data-minimization concern.
  - Worth checking on device whether the prompt actually appears.

## Q2. Open-source / model license attribution — is an in-app acknowledgements screen needed?

### Takeaway

App Review does not require an acknowledgements screen. The licenses do:

- **NVIDIA Open Model License:** anyone who distributes the model must pass on the agreement and a "Notice" containing "Licensed by NVIDIA Corporation under the NVIDIA Open Model License". The app arguably distributes the weights, even when they come from Hugging Face.
- **FluidAudio (Apache-2.0):** copies of the software must include the license and any NOTICE.

An in-app "Acknowledgements" screen (Settings → About) listing each component with its license text is the simplest way to comply. Moonshine's license status could not be confirmed and needs a manual check.

### Cited Findings

- **NVIDIA Open Model License** (last modified and version release date Oct 24, 2025):
  - "Models are commercially usable"; the license is "no-charge, royalty-free" and allows distribution "through multiple tiers of distribution."
  - Section 3: if you distribute the Model, give recipients "a copy of this Agreement" and include "Licensed by NVIDIA Corporation under the NVIDIA Open Model License" in a "Notice" text file.
  - Section 2.1: rights end if you bypass a "safety guardrail" without a "substantially similar Guardrail", or if you start patent or copyright litigation over the Model.
  - Section 8: you must indemnify NVIDIA.
  - NVIDIA may update the Agreement.
  - Source: [NVIDIA Open Model License](https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/)
- **Hugging Face license metadata:** `nvidia/parakeet_realtime_eou_120m-v1`, `nvidia/nemotron-speech-streaming-en-0.6b`, `FluidInference/parakeet-realtime-eou-120m-coreml` and `FluidInference/nemotron-speech-streaming-en-0.6b-coreml` all declare `license: other`, `license_name: nvidia-open-model-license`. — [HF API: parakeet EOU](https://huggingface.co/api/models/nvidia/parakeet_realtime_eou_120m-v1), [HF API: nemotron](https://huggingface.co/api/models/nvidia/nemotron-speech-streaming-en-0.6b), [HF: FluidInference parakeet EOU Core ML](https://huggingface.co/FluidInference/parakeet-realtime-eou-120m-coreml)
- **FluidAudio:** GitHub reports the license as Apache-2.0, and the local checkout's LICENSE is "Apache License Version 2.0". — [FluidAudio repo](https://github.com/FluidInference/FluidAudio)
- **Moonshine:** GitHub's API reports `NOASSERTION` for `moonshine-ai/moonshine` and no license for `moonshine-ai/moonshine-swift`. — [moonshine](https://github.com/moonshine-ai/moonshine), [moonshine-swift](https://github.com/moonshine-ai/moonshine-swift)

### Inferences

- **Recommended Acknowledgements screen:**
  1. NVIDIA Open Model License: the full text, or a link plus the required notice line, for Parakeet EOU 120M and Nemotron Speech Streaming 0.6B.
  2. FluidAudio: Apache-2.0 text.
  3. Moonshine and moonshine-swift: their license text, once confirmed.
  4. ONNX Runtime: MIT, if it is bundled inside `libmoonshine.a`.
  5. Any other transitive dependency, such as NemoTextProcessing, if it is linked.
- Putting the NVIDIA notice line next to the model in the engine picker is a cheap extra safeguard.
- A plain voice teleprompter does not bypass any NVIDIA "guardrail", so Section 2.1 should not be triggered.

### Gaps

- Could not confirm the Moonshine v2 model weights license. Moonshine has historically used MIT for English models and a "Moonshine Community License" for some other models, but this was not verified here.
- Read the LICENSE files in the moonshine repo and on the Hugging Face model card before shipping.
- Not checked: whether `libmoonshine.a` bundles onnxruntime (MIT) and other third-party notices.

## Q3. App Privacy "nutrition label"

### Takeaway

Answer **"No, we do not collect data from this app"**. That produces the "Data Not Collected" label. Apple's definition of "collect" means sending data off the device and keeping it. On-device speech processing is explicitly excluded. Model downloads from Hugging Face or GitHub send only a normal HTTP request (IP address and user agent) that the developer never receives or keeps. That matches Apple's "not retained" example.

### Cited Findings

- "'Collect' refers to transmitting data off the device in a way that allows you and/or your third-party partners to access it for a period longer than what is necessary to service the transmitted request in real time." — [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- "Data that is processed only on device is not 'collected' and does not need to be disclosed in your answers." — [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- "if an authentication token or IP address is sent on a server call and not retained, or if data is sent to your servers then immediately discarded after servicing the request, you do not need to disclose this." — [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- You must disclose what "you or your third-party partners collect". "Third-party partners" means "analytics tools, advertising networks, third-party SDKs, or other external vendors whose code you've added to your app." — [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)

### Inferences

- **Hugging Face and GitHub are not "third-party partners" here.** They are file hosts the app fetches public files from. Their code is not in the app, and they get no user data beyond what a normal HTTPS GET sends.
- **Caveat:** Hugging Face and GitHub log requests on their side. Strictly, the IP address reaches a third party and is kept by that third party. The developer does not receive it, and the request carries no user identifier. Most developers answer "Data Not Collected" in this case.
- **Stating it in the privacy policy is the honest belt-and-braces step.** For example: "model files are downloaded from Hugging Face/GitHub; those hosts see your IP address as part of the download."
- **FluidAudio and moonshine-swift add no telemetry**, based on the absence of analytics code. This was not audited line by line. Confirm by checking that no network calls happen beyond the model downloads, for example with a proxy or Instruments.

### Gaps

- No Apple statement found that specifically covers downloads from third-party CDNs or hosts (Hugging Face, GitHub releases) for the privacy label.
- Did not audit FluidAudio's source for any telemetry or ping. It is not expected.

## Q4. Privacy manifest (PrivacyInfo.xcprivacy) and required-reason APIs

### Takeaway

The app's manifest probably under-declares. moonshine-swift's `AssetDownloader` reads available disk capacity, which is the DiskSpace category. `libmoonshine.a` calls `stat`/`fstat`, which is the FileTimestamp category. Neither SDK ships its own manifest, and both are statically linked into the app executable, so the app's own manifest has to declare them.

Add to the existing UserDefaults `CA92.1` entry:

1. `NSPrivacyAccessedAPICategoryDiskSpace` with reason `E174.1`.
2. `NSPrivacyAccessedAPICategoryFileTimestamp` with reason `C617.1`.

Also check whether the upload of build 1.0 (1) triggered an Apple email saying reasons are missing.

### Cited Findings

- **Enforcement:** "If you upload an app to App Store Connect that uses required reason API without describing the reason in its privacy manifest file, Apple sends you an email… Starting May 1, 2024, apps that don't describe their use of required reason API in their privacy manifest file aren't accepted by App Store Connect." — [Describing use of required reason API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- **Who declares what:** "If you use the API in your third-party SDK's code, then you need to report the API in your third-party SDK's privacy manifest file… For each executable or dynamic library in an app that uses a required reason API, the bundle that includes the executable or dynamic library needs to include a privacy manifest file that reports the API." — [same](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- **Required-reason API categories and reason codes** — all from [NSPrivacyAccessedAPIType](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype). The codes were read from Apple's doc JSON; the text extraction offset labels from descriptions by one line, and they were matched by order.
  - **FileTimestamp** covers `creationDate`, `modificationDate`, `fileModificationDate`, `contentModificationDateKey`, `creationDateKey`, `getattrlist*`, `stat`, `fstat`, `fstatat`, and `lstat`.
    - `DDA9.1`: display timestamps to the user.
    - `C617.1`: timestamps, size or metadata of files inside the app container, app group container, or the app's CloudKit container.
    - `3B52.1`: files the user granted access to.
    - `0A2A.1`: third-party SDK wrapper.
  - **SystemBootTime** covers `systemUptime` and `mach_absolute_time()`.
    - `35F9.1`: measure elapsed time between in-app events and timers.
    - `8FFB.1`: absolute timestamps for in-app events.
    - `3D61.1`: optional bug report.
  - **DiskSpace** covers `volumeAvailableCapacityKey`, `volumeAvailableCapacityForImportantUsageKey`, `volumeAvailableCapacityForOpportunisticUsageKey`, `volumeTotalCapacityKey`, `systemFreeSize`, `systemSize`, and `statfs`/`statvfs`/`fstatfs`/`fstatvfs`.
    - `85F4.1`: display disk space to the user.
    - `E174.1`: "check whether there is sufficient disk space to write files… The app must behave differently based on disk space in a way that is observable to users." There is an exception that "allows the app to avoid downloading files from a server when disk space is insufficient."
    - `7D9E.1`: bug report.
    - `B728.1`: health research.
  - **ActiveKeyboards:** `3EC4.1` (custom keyboard app) and `54BD.1` (customized UI).
  - **UserDefaults:**
    - `CA92.1`: "read and write information that is only accessible to the app itself".
    - `1C8F.1`: App Group.
    - `C56D.1`: SDK wrapper.
    - `AC6B.1`: MDM managed config.
- **Local scan:** moonshine-swift `AssetDownloader.swift` uses `volumeAvailableCapacityForImportantUsageKey`/`volumeAvailableCapacityKey`, `libmoonshine.a` references `_stat` and `_fstat`, and neither package has a PrivacyInfo.xcprivacy. See the local facts at the top.
- **Hosting split by API category:**
  - `CACurrentMediaTime()` (used in `ScriptView.swift`) is not on the SystemBootTime list. The list names only `systemUptime` and `mach_absolute_time()`.
  - `UserDefaults` is declared correctly with `CA92.1`, and the app uses `UserDefaults.standard` only.
  - Source: [NSPrivacyAccessedAPIType](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)

### Inferences

- **Proposed additions to `App/Resources/PrivacyInfo.xcprivacy`:**
  - `NSPrivacyAccessedAPICategoryDiskSpace` → `E174.1`. The app checks free space before a model download, and the check changes what the user sees.
  - `NSPrivacyAccessedAPICategoryFileTimestamp` → `C617.1`, covering onnxruntime or moonshine `stat`/`fstat` on model files in the container. `attributesOfItem(...)[.size]` is also file metadata.
- **FluidAudio's `DownloadUtils`/model loaders were not fully scanned.** If they read file dates or sizes, `C617.1` also covers them.
- **The surest check:** archive the app and run `nm -u` on the app executable for `_stat`, `_fstat`, `_lstat`, `_statfs`, `_getattrlist`, `_mach_absolute_time` and the NSURL resource-key symbols. Also look in the inbox for an App Store Connect email about build 1.0 (1) mentioning "ITMS-91053: Missing API declaration". Apple sends that email for each missing category.
- **Over-declaring a category that is not actually used is harmless. Under-declaring can block an upload.**

### Gaps

- Not checked: whether FluidAudio or moonshine-swift appear on Apple's list of "commonly used third-party SDKs" that must ship their own signed manifests. They are unlikely to be on it, which was last widely updated in 2024.
- Did not inspect the build 1.0 (1) processing email.

## Q5. Export compliance (ITSAppUsesNonExemptEncryption)

### Takeaway

`ITSAppUsesNonExemptEncryption = NO` (false) is correct for an app whose only encryption is OS-provided HTTPS through URLSession for model downloads. Apple's docs say this case is "typically" exempt from document upload. Apple also notes that apps using exempt encryption "might alternatively be required to submit a year-end self-classification report". For mass-market HTTPS-only use, current US EAR practice generally does not need one, but no Apple page states that outright.

### Cited Findings

- "Set the value for this key to `NO`… to indicate that your app—including any third-party libraries you link against—either uses no encryption, or only uses encryption that's exempt from export compliance requirements." Without the key, App Store Connect asks the questionnaire on every upload. — [ITSAppUsesNonExemptEncryption](https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption)
- "Typically, the use of encryption that's built into the operating system—for example, when your app makes HTTPS connections using URLSession—is exempt from export documentation upload requirements, whereas the use of proprietary encryption is not." — [Complying with encryption export regulations](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)
- "If your app uses exempt forms of encryption, you might alternatively be required to submit a year-end self-classification report to the U.S. government. (If you use non-exempt encryption and provide documentation to Apple, the self-classification report isn't necessary.)" — [same](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)
- You are responsible for any liability from misreading the EAR or claiming an exemption wrongly. France controls import and export of encryption apps in categories such as Secure Storage, Secure Communications and Security Anti-Virus. — [Overview of export compliance](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance)

### Inferences

- The app has no custom crypto, and the third-party libraries do not add encryption for confidentiality. onnxruntime and FluidAudio do no crypto, so `NO` is right. The app is a teleprompter, outside France's controlled categories.
- The self-classification report: after the 2021 EAR changes (5A992/5D992 mass-market items and §740.17(b)(1)), apps whose only crypto is standard HTTPS for authentication or download are commonly treated as needing no annual report. The safe statement to the user is "almost certainly not required; confirm on BIS if in doubt."

### Gaps

- Did not fetch the BIS or Apple "annual self-classification" page. The 2021 EAR relaxation described above comes from training knowledge, not a source fetched here.

## Q6. Privacy policy — minimum content

### Takeaway

A privacy policy URL is required for every app, both in App Store Connect and "within the app in an easily accessible manner". Even a "we collect nothing" app must:

1. State what data it collects (none) and how on-device processing works.
2. Name the third parties involved: the model hosts.
3. Explain retention and deletion: scripts stay local, and deleting the app removes them.
4. Say how to withdraw consent: revoke mic or speech access in Settings.

### Cited Findings

- 5.1.1(i): "All apps must include a link to their privacy policy in the App Store Connect metadata field and within the app in an easily accessible manner." The policy must:
  - "Identify what data, if any, the app/service collects, how it collects that data, and all uses of that data."
  - Confirm that third parties the app shares data with give equal protection.
  - "Explain its data retention/deletion policies and describe how a user can revoke consent and/or request deletion of the user's data."
  - Source: [Guidelines 5.1.1(i)](https://developer.apple.com/app-store/review/guidelines/)
- 2.1(a): "fully functional URLs" and no "empty websites". A dead privacy-policy or support link is a classic rejection. — [Guidelines 2.1](https://developer.apple.com/app-store/review/guidelines/)

### Inferences

- **Minimal policy outline:**
  1. Who we are, plus a contact email.
  2. Data collected: none, with no accounts, analytics, ads or tracking.
  3. Microphone and speech: processed on this iPhone by Apple's Speech framework or downloaded on-device models. Audio and transcripts are never stored or sent.
  4. Scripts: stored only on the device, removed when the app is deleted.
  5. Optional model downloads: fetched from Hugging Face and GitHub, which see the device's IP address as with any download. No personal data is sent.
  6. Children: no data collected.
  7. Changes to the policy, with an effective date.
- Host it on a stable URL, such as GitHub Pages, and link it from Settings → About in the app.
- A Support URL is also a required App Store Connect field. That last point is training knowledge, not sourced here.

### Gaps

- None material.

## Q7. App Review Information (notes for the reviewer)

### Takeaway

No demo account is needed because there is no login. The notes should save the reviewer time. They should explain:

1. How to test voice-follow quickly, with a sample script preloaded.
2. That all speech processing is on-device.
3. That the optional model downloads are data files (Core ML/ONNX weights) run by bundled runtimes, not executable code.
4. That the app works with mic access denied, in manual mode.

### Cited Findings

- 2.1(a): demo account info is needed only "if your app includes a login".
- Before You Submit: "Include detailed explanations of non-obvious features… in the App Review notes."
- 2.3.1(a): new features "must be described with specificity in the Notes for Review section… (generic descriptions will be rejected)".
- Sources: [Guidelines 2.1, Before You Submit](https://developer.apple.com/app-store/review/guidelines/), [Guidelines 2.3.1](https://developer.apple.com/app-store/review/guidelines/)
- 5.1.1(iv): "Where possible, provide alternative solutions for users who don't grant consent." — [Guidelines](https://developer.apple.com/app-store/review/guidelines/)

### Inferences

- **Suggested note, adapt as needed:**
  - "Spoken is a teleprompter that scrolls your script as you read it aloud. No sign-in. To test: open the sample script, tap the mic, allow Microphone and Speech Recognition, and read the first lines aloud. The text scrolls to follow you.
  - All speech recognition runs on the iPhone (Apple SpeechAnalyzer by default). No audio, transcripts or scripts leave the device, and the app has no analytics or accounts.
  - Settings → Speech engine offers optional alternative on-device recognizers. Choosing one downloads model weight files (Core ML / ONNX data, size shown before download) from Hugging Face. They run on Core ML and ONNX Runtime built into the app. No executable code is downloaded and no features are added or changed.
  - If you deny microphone access, manual scroll mode still works."
- Ship a built-in sample script so the reviewer doesn't have to type one.
- If a model download is slow on Apple's review network, say the default engine needs no download.

### Gaps

- No Apple-published template for mic-app review notes was found. The note above is inferred best practice.

## Q8. TestFlight

### Takeaway

- **Internal testing:** up to 100 App Store Connect users, no beta review.
- **External testing:** up to 10,000 testers, invited by email or public link. The first build for an external group goes through a beta App Review.
- **Test information required:** beta description, what to test, and a feedback email.
- **Build expiry:** builds expire after 90 days.
- **Export compliance:** the `ITSAppUsesNonExemptEncryption` key already in the Info.plist removes the per-build encryption prompt.

### Cited Findings

- Internal testers: "up to 100" App Store Connect users. External testers: "up to 10,000". — [TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)
- "The first build added to a group is sent to App Review… Later builds may not need a full review." — [same](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)
- The required test information is a beta app description, the features to test, and a feedback email. Screenshots and category are optional. — [same](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)
- Builds are testable "up to 90 days", then unavailable. Invitations are by email or **public link**, with optional criteria to limit public-link testers. — [same](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)
- Without `ITSAppUsesNonExemptEncryption`, App Store Connect asks the export questionnaire on each upload. — [ITSAppUsesNonExemptEncryption](https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption)
- Distributing only via TestFlight is not acting as a DSA "trader". — [DSA help](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)

### Inferences

- **Plan for a solo developer:**
  1. Internal test on their own iPhone 18 Pro Max right away; build 1.0 (1) qualifies.
  2. Then an external group with a public link for a few presenter friends. This triggers one beta review, which also surfaces 2.5.2 or 4.2.3 issues early.
  3. Then submit to the App Store.

### Gaps

- Did not confirm whether external TestFlight requires a privacy policy URL. Historically the Beta App Information has asked for one; unverified here.

## Q9. Release mechanics: manual vs automatic, phased release, versioning, expedited review, review times, Accessibility Nutrition Labels

### Takeaway

- **Release:** for v1.0, choose "Manually release this version" so launch day is under the developer's control.
- **Phased release:** only for later updates. It covers automatic updates over 7 days (1→2→5→10→20→50→100%) and can be paused for up to 30 days in total.
- **Review times:** Apple's long-standing claim is 90% within 24 hours, but late-2026 forum reports show multi-day to multi-week waits, and December is the slowest period.
- **Accessibility Nutrition Labels:** still optional. Apple says they will become mandatory for new submissions later, with "ample time" first.

### Cited Findings

- Phased release runs Day 1: 1%, Day 2: 2%, Day 3: 5%, Day 4: 10%, Day 5: 20%, Day 6: 50%, Day 7: 100%.
  - "you may pause the release for up to 30 days, with no limit on the number of pauses".
  - Only "users with automatic updates" are sampled.
  - "apps and app updates in phased release can be manually downloaded from the App Store by anyone at any time."
  - Source: [Release a version update in phases](https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases)
- **Review times, Apple's stated pattern:**
  - Apple has said 90% of submissions are reviewed in under 24 hours.
  - In Dec 2024 Apple warned that reviews "may take longer" from Dec 20–26 while still accepting submissions.
  - No Apple holiday notice for 2026 was found.
  - Source: [MacRumors, Dec 2024](https://www.macrumors.com/2024/12/02/app-store-review-times-holidays/)
- **Late-2026 anecdotes:**
  - One developer's first app was submitted Nov 7, 2026. After a rejection and a Nov 25 resubmission, it was still "Waiting for Review" on Dec 3 (26 days total). The developer had no reply-to-App-Review option and got only an automatic support acknowledgment. — [Forum 860638](https://developer.apple.com/forums/thread/860638)
  - Other late-2026 threads report waits of 7–10+ days. — [Forum 860127](https://developer.apple.com/forums/thread/860127), [Forum 863808](https://developer.apple.com/forums/thread/863808), [Forum 852627](https://developer.apple.com/forums/thread/852627)
- **Accessibility Nutrition Labels:**
  - Apple says sharing accessibility details will eventually be required for new apps and updates, with "ample time and evaluation resources" first, so the labels are optional today.
  - Answers are given per device and can be published only for devices with a live version.
  - An optional accessibility URL is available.
  - Roles allowed: Account Holder, Admin, Finance, App Manager, Marketing.
  - Sources: [Overview of Accessibility Nutrition Labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels), [Manage Accessibility Nutrition Labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/manage-accessibility-nutrition-labels)

### Inferences

- **Submitting around Dec 21, 2026:** expect holiday slowness and possibly 1–2+ weeks given the late-2026 reports. Use manual release so approval and launch are separate.
- **Accessibility labels:** declare VoiceOver, Larger Text, Dark Interface and Sufficient Contrast only after testing them against Apple's criteria. Because labels can be published only for devices with a live version, this happens after the app is live. It is a nice trust signal for a presenter app.
- **Phased release:** enable it from 1.0.1 onward.

### Gaps

- **Version and build numbering rules** were not fetched. From training knowledge, unverified here:
  - `CFBundleShortVersionString` is up to three period-separated integers.
  - `CFBundleVersion` must increase for each upload within a version.
  - A version number can't be reused after it is released.
- **Expedited review** was not fetched. From training knowledge: it is requested through the "Contact Us"/expedite form for critical bug fixes or time-sensitive events, and is granted at Apple's discretion and not guaranteed.
- No official 2026 review-time statistics or holiday notice were found.

## Q10. China mainland: AIGC declaration and Security Assessment (deadline Jan 31, 2027)

### Takeaway

Since mid-November 2026, every app available in the China mainland storefront must complete two declarations on the App Compliance page:

1. Does the app offer AI-generated or synthetic content services?
2. Does it include features needing a Security Assessment?

New apps must have them verified before they appear in China, and existing apps by **January 31, 2027**.

Spoken does plain on-device speech-to-text for scroll tracking. It does not do chat, generation, voice or face alteration, TTS, or distribution of AI content. It fits Apple's "No" path for both. The simplest option for a solo non-Chinese developer is still to **leave China mainland out of availability**. That avoids the declarations, the separately required ICP filing, and any argument over whether on-device ASR counts.

### Cited Findings

- **Apple's declaration questions** (Apple help page):
  - "declare whether your app offers AI-generation or Synthetic services in China mainland."
  - "declare whether your app includes features in China mainland that require a Security Assessment, such as distributing AI-generated or synthetic content or enabling end-to-end encrypted instant messaging."
  - Examples of AI services: "AI chatbots, image or video generation, or voice and face alteration".
  - Source: [View China mainland compliance information](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
- "Select **No**: If your app does not offer these features, or if they are disabled or geoblocked in China mainland." — [same](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
- **Documents needed for "Yes":**
  - The approved LLM or algorithm filing number and name.
  - A third-party technology authorization matching the CAC registry owner.
  - For a Security Assessment: a screenshot from the National Internet Security Management Service Platform showing "pass", plus the report with the company seal or chop.
  - Source: [same](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
- **Deadline:** "By January 31, 2027, all existing apps in China mainland must have completed and verified compliance declarations to remain available on the App Store."
- **What happens while pending or failed:** the app is released elsewhere but "won't be available on the App Store in China mainland until your compliance information is verified." Statuses are Missing Info, Pending Verification, Verification Failed, and Active. The Account Holder or Admin role is required.
  - Source: [same](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)
- **Announcement date and coverage:** announced around Nov 16–17, 2026. — [TechNode](https://technode.com/2026/11/17/apple-adds-generative-ai-compliance-filings-to-app-store-connect-in-china/), [AppInChina](https://appinchina.co/blog/apple-adds-ai-and-security-assessment-declarations-for-apps-in-china/)
- **AppInChina's reading** (a vendor of compliance services):
  - "text-to-speech synthesis" and voice cloning are AIGC.
  - Apps with "no user-facing AIGC" answer No.
  - Overseas entities "cannot directly apply" for these filings.
  - Source: [AppInChina](https://appinchina.co/blog/apple-adds-ai-and-security-assessment-declarations-for-apps-in-china/)
- **Data Compliance China:** both declarations are yes/no, but every app on the China store must still submit them. A "No" is still a required submission. — [Data Compliance China](https://datacompliancechina.com/posts/apple-app-store-china-ai-declarations-filing-security-assessment/)
- **Open question:** a forum thread asks how general-purpose AI clients should answer. It has no Apple answer. — [Forum 859017](https://developer.apple.com/forums/thread/859017)
- **Separate older rule:** since 2023, China requires apps on the mainland store to have an ICP filing, and Apple adopted that rule. — [MacRumors, Oct 2023](https://www.macrumors.com/2023/10/03/apple-adopts-tighter-china-app-store-rules/)

### Inferences

- **Spoken's honest answers would be No and No.** Speech-to-text used only to find the reader's place is not "AI-generated or synthetic content". No sources explicitly address ASR or on-device recognition, so this is inference.
- **Excluding China is still the simplest compliant path.** The ICP filing generally needs a Chinese entity or partner, which is impractical for a solo overseas developer. The app would be blocked in China until ICP and compliance data were in place anyway.
- **How to exclude:** in Pricing and Availability, deselect "China mainland".
- **Excluding is probably not a big loss.** The engines and scripts are English-focused (Parakeet EOU and Nemotron are English models).

### Gaps

- Apple's page does not say explicitly that removing the China mainland storefront exempts an app from the declarations. It implies so: obligations apply to apps "available on the App Store in China mainland".
- Not fetched: the current Apple page on the ICP filing requirement. The MacRumors article is from 2023.

## Q11. EU Digital Services Act trader status

### Takeaway

Every developer must declare trader or non-trader status. Apple asks at the next submission, even if the developer doesn't distribute in the EU.

- **Trader:** must publish an address (P.O. box allowed), phone and email on the EU product page, after verification.
- **Non-trader:** publishes nothing, but EU users are told consumer-protection rights don't apply.

A free app with no IAP, ads or commercial intent can reasonably be declared **non-trader**. If the developer plans IAP or paid upgrades, or treats this as a business, trader status is the safe choice. Apple can't decide this for the developer.

### Cited Findings

- "Even if you don't distribute apps in the EU, you'll still need to declare a trader status." Apple "can't determine whether you're a trader." — [Manage DSA trader requirements](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)
- Factors: revenue (IAP, paid, or ad-sponsored, "especially if you're transacting in large volumes"), advertising or promotion, VAT registration, and links to your trade or profession. "If you're a hobbyist and you developed your app with no intention of commercializing it, you may not be considered a trader." — [same](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)
- **Trader disclosure:**
  - Individuals enter an address or P.O. Box, phone and email. The email and phone are verified by two-factor authentication.
  - Supporting documents are needed for the business name or address, plus proof for a P.O. Box.
  - The information is shown on product pages in all 27 EU territories.
  - Non-traders: EU consumers "will be informed that consumer rights stemming from applicable consumer protection laws won't apply."
  - Status can be set per app. The Account Holder or Admin role is required.
  - Source: [same](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)

### Inferences

- **For a free, no-IAP solo app,** choose non-trader to avoid publishing a personal address or phone. The trade-off is a small consumer-trust notice on EU product pages.
- **If monetization is planned,** a later version would likely need trader status. Status can be changed per app.
- **A P.O. box can protect a home address.**

### Gaps

- Apple's page does not state the penalty for not declaring. Historically, apps from undeclared developers were removed from EU storefronts (Feb 2025), but that was not confirmed in a source fetched here.

---

## Applied launch checklist (summary for the report writer)

Each item is derived from the findings above.

1. **Privacy manifest:** add DiskSpace `E174.1` and FileTimestamp `C617.1` (Q4). Check email for ITMS-91053 on build 1.0 (1).
2. **Model downloads:**
   - Show the size and require a tap to start (4.2.3(ii)).
   - Use the word "Download", not "Install" (2.5.2).
   - Store models in Application Support with `isExcludedFromBackup` (Core ML doc).
   - The default engine needs no download.
3. **Permissions:** request mic and speech at first voice-follow, not at launch. Manual mode must work when access is denied. The current purpose strings are good.
4. **Acknowledgements screen:**
   - NVIDIA Open Model License text and notice line for Parakeet EOU and Nemotron.
   - FluidAudio Apache-2.0.
   - Moonshine and ONNX Runtime licenses, after verifying the Moonshine weights license.
5. **Privacy policy:** a live URL in App Store Connect and in the app's Settings, using the outline in Q6. Also set a working Support URL.
6. **App Privacy:** "Data Not Collected".
7. **Export:** keep `ITSAppUsesNonExemptEncryption = NO`.
8. **Review notes:** use the template in Q7. Preload a sample script.
9. **TestFlight:** internal now, then a small external group with a public link.
10. **Release:** manual release for v1.0. Expect holiday delays. Phased release from 1.0.1.
11. **China mainland:** deselect it in availability.
12. **DSA:** non-trader if the app is free with no IAP; trader if monetized.
13. **Accessibility Nutrition Labels:** optional; fill in after launch once tested.
14. **Metadata:** the name has 26 characters (limit 30). Screenshots must show the app in use. No placeholder text.

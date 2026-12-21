# App Store Connect product page and ASO for "Spoken: Voice Teleprompter" (as of Dec 2026)

Research date: 2026-12-21. Primary sources: Apple App Store Connect Help and developer.apple.com. Secondary sources: ASO blogs and competitor pages. Where they are used, they are flagged.

## App Information: name, subtitle, categories, content rights, age rating, copyright, bundle ID / SKU

### Takeaway

Name and subtitle are 30 characters each. Together with the keyword field they are the main search inputs. Most voice-following teleprompter competitors sit in **Photo & Video** (PromptSmart Pro is #26 Top Paid there). The age rating now uses 4+/9+/13+/16+/18+. A no-account, no-UGC, no-web-view teleprompter should land at **4+**. Bundle ID and SKU are permanent once set.

### Cited Findings

- Name: "must be at least two characters and no more than 30 characters. You can edit it until you submit the app to App Review. Later, you can change the name when you create a new version…" — [ASC Help: App and compliance information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Subtitle: "appears under your app's name on your App Store product page. This can't be longer than 30 characters." — [ASC Help: App and compliance information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/). Apple's advice: avoid generic lines like "world's best app"; you can change it when you submit a new version — [Apple: Creating your product page](https://developer.apple.com/app-store/product-page/)
- Apple's naming advice: "Choose a simple, memorable name that is easy to spell and hints at what your app does. Be distinctive. Avoid names that use generic terms or are too similar to existing app names." — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- Categories: you can set one primary and one secondary category. "The primary category is particularly important for discoverability … it determines in which tab your app appears on the App Store… Choosing categories that are not relevant to your app may cause your app to be rejected." — [Apple: product page](https://developer.apple.com/app-store/product-page/). Subcategories exist only for Games and Stickers — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Competitor category: PromptSmart Pro (voice-tracking teleprompter, subtitle "Voice-Activated Prompter App") is in **Photo & Video**, ranked #26 Top Paid. Its "You might also like" list is all teleprompter or video apps (Parrot Teleprompter, Teleprompter.com, Telepromptr, Prompt+ Teleprompter, LumaFusion, Frame.io…) — [App Store: PromptSmart Pro](https://apps.apple.com/us/app/id894811756)
- Content rights: "Apps that contain, show, or access third-party content must have all the necessary rights to that content…" — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Bundle ID: "You can't change this property after you upload a build" and it must match Xcode. SKU: internal only; "can contain letters, numbers, hyphens, periods, and underscores but not start with a hyphen, period, or underscore. You can't change the SKU after you add the app to your account." — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Copyright field: "Year, then owner name (example: '2014 Example, Inc.')". Apple adds the © symbol automatically. The field is required — [ASC Help: Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- Age rating tiers are now 4+, 9+, 13+, 16+, 18+ (12+ and 17+ were removed). The deadline to answer the updated questionnaire was **Jan 31, 2026**; apps that hadn't answered couldn't submit updates — [Apple: Age Rating Updates](https://developer.apple.com/support/upcoming-requirements/requirement-20260131a); [Apple news](https://developer.apple.com/news/?id=ks775ehf); [MacRumors](https://www.macrumors.com/2025/07/25/apple-overhauls-app-store-age-ratings/)
- From **Nov 16, 2026**, App Store Connect adds new content descriptors, for example whether the app shares real-world location with another person or group — [Apple news: new age rating content descriptors](https://developer.apple.com/news/?id=yxkh08us) (summarised by search result; not fetched in full)
- Questionnaire sections: In-App Controls (Parental Controls, Age Assurance); Capabilities (Unrestricted Web Access → 16+, User-Generated Content, Social Media → 13+, Messaging and Chat, Shared Location, Advertising); Mature Themes; Medical or Wellness (Medical/Treatment info: 13+ infrequent, 16+ frequent; Health/Wellness topics 9+); Sexuality or Nudity; Violence; Chance-Based Activities (Gambling 18+, Loot Boxes 9+). 4+ = "no objectionable material." — [ASC Help: Age ratings](https://developer.apple.com/help/app-store-connect/reference/age-ratings)
- EU DSA: you must declare whether you are a "trader." If you are, your address and contact details show on EU product pages — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Privacy policy URL is "Required for iOS and macOS apps" — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)

### Inferences

- **Category pick:** Primary **Photo & Video** puts Spoken next to the apps people browse for teleprompters (PromptSmart, Parrot, Teleprompter.com). Secondary **Productivity** (or Business) covers speakers and presenters. The reverse order also fits, because Spoken is aimed at people giving talks more than at video makers. Either is defensible; Photo & Video is where the head-to-head competition sits.
- **Age rating:** No web view, no UGC sharing, no chat, no ads, no location → every answer "None/No" → 4+. If any in-app link opens an unrestricted browser (not Safari via a link), that alone pushes it to 16+. Avoid an embedded browser.
- **DSA trader status:** a free app with no monetisation can usually declare "not a trader," which keeps a home address off EU pages. Apple's help doesn't define this for hobbyists, so check the declaration wording in App Store Connect before answering. Declaring "trader" publishes your contact details.
- **Name:** "Spoken: Voice Teleprompter" is 26 characters, so it fits. The words "voice" and "teleprompter" in the name are already indexed. Don't repeat them in keywords.
- **SKU:** any stable internal string works (e.g. `spoken-ios-001`).

### Gaps

- Could not fetch the full text of the Nov 2026 descriptor announcement, or the exact new questionnaire wording for any AI-related item.
- No Apple source defines "trader" for a free solo app.

## Keywords field (100 characters) and how Apple indexes metadata

### Takeaway

Use commas with no spaces, singular forms only, and no words already in the name or subtitle. Leave out "app", category names and competitor names. Name + subtitle + keywords combine within one localization. Promotional text is **not** indexed, and Apple advises against keyword-stuffing the description. Keywords change only with a new version.

### Cited Findings

- Apple: "Keywords are limited to 100 characters total, with terms separated by commas and no spaces. (Note that you can use spaces to separate words within keyword phrases. For example: Property,House,Real Estate.)" — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- ASC Help still says "up to 100 bytes"; each keyword must be "greater than two characters"; don't duplicate your app or company name; "Names of other apps or companies aren't allowed." — [ASC Help: Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information). Practitioners treat the limit as 100 characters and say the "bytes" wording is outdated. This matters only for multibyte scripts — [ASO Agency, Sep 25 2026](https://asoagency.io/blogs/app-store-keyword-field); [search summary of 2026 guides](https://www.applaunchflow.com/blog/app-store-keyword-field-guide-2026)
- Apple says to avoid: plurals of words you already have in singular, category names, the word "app", duplicate words, and special characters. Don't use: trademarks or celebrity names, irrelevant terms, "Competing app names." "Improper use of keywords is a common reason for App Store rejections." — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- Guideline 2.3.7 warns against "trademarked terms, popular app names" in metadata; Apple may modify keywords — cited via [ASO Agency](https://asoagency.io/blogs/app-store-keyword-field)
- Company name is indexed ("searchable by app name and company name"), so don't spend keyword characters on it — [ASO Agency citing ASC Help](https://asoagency.io/blogs/app-store-keyword-field)
- Promotional text "doesn't affect your app's search ranking so it should not be used to display keywords." — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- Description: "Don't add unnecessary keywords to your description in an attempt to improve search results." Apple doesn't say outright that the description isn't indexed — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- What Apple says drives search: app name ("critical role"), keywords, ratings and reviews, and primary category for browse/filter — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- Cross-localization: several 2026 guides say the US storefront indexes 10 localizations (English (U.S.) plus Arabic, Chinese Simplified/Traditional, French, Korean, Portuguese (Brazil), Russian, Spanish (Mexico), Vietnamese). They say English terms in e.g. Spanish (Mexico) add roughly another 100 characters of US keyword space. Words **don't combine** across localizations (AppTweak test) — [ASO Agency](https://asoagency.io/blogs/app-store-keyword-field); [AppDrift](https://appdrift.co/blog/ios-app-store-keywords-field). Caveat: Apple doesn't document the extra-capacity trick as guaranteed; treat it as practitioner lore.
- Name, subtitle and keyword words combine into phrases within one localization (practitioner claim, not Apple-sourced) — [ASO Agency](https://asoagency.io/blogs/app-store-keyword-field)
- Keywords change only with a new app version and can take up to 24 h to show — [ASO Agency citing Apple help](https://asoagency.io/blogs/app-store-keyword-field)

### Inferences

- Draft keyword field for en-US (name "Spoken: Voice Teleprompter"; assumed subtitle "Script scrolls as you speak"). Don't repeat spoken/voice/teleprompter/script/scrolls/speak:
  `prompter,autocue,speech,presentation,talk,cue,notes,lines,sermon,lecture,offline,hands free,auto scroll,mirror,public`
  Trim to ≤100 characters, and drop "mirror" unless a mirror mode ships. Avoid "PromptSmart", "BIGVU" and similar names (rejection risk).
- Use Spanish (Mexico) or another US-indexed locale as a second English keyword bucket only if you also localize that metadata properly. Putting English in a Spanish listing is a low-risk, common tactic, but it is not Apple-endorsed.
- A misspelling-type term like "teleprompt" adds little, because Apple handles close matches. Spend the characters on use-cases instead (speech, sermon, lecture, wedding toast).

### Gaps

- No primary source confirms exactly which locales the US storefront indexes in Dec 2026. Apple's ASC Help locale table wasn't fetched.
- No Apple statement on whether the description is indexed on iOS (practitioner consensus is "no").

## Description (4000) vs promotional text (170)

### Takeaway

Description: up to 4000 characters, plain text, changeable only with a new version. Write it for people: the first sentence must sell. Promotional text: 170 characters, shown above the description, editable any time without a new submission, and not used for search.

### Cited Findings

- Promotional text: "can't be longer than 170 characters"; appears above the description on iOS 11+. It lets you announce features "without requiring an updated submission." — [ASC Help: Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information); "You can update promotional text at any time without having to submit a new version" — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- Description: "Limited to 4000 characters." Plain text with line breaks; "HTML format isn't supported." — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- "The first sentence of your description is the most important — this is what users can read without having to tap to read more." Avoid specific prices in the description — [Apple: product page](https://developer.apple.com/app-store/product-page/)
- "What's New": 4000 characters; not used for the first version; required after that — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- Competitor example of an opening line: PromptSmart Pro opens with "Record better videos and look more natural on camera with a teleprompter that follows your voice." — [App Store: PromptSmart Pro](https://apps.apple.com/us/app/id894811756)

### Inferences

- Lead the description with the main benefit plus the main difference: e.g. "Your script scrolls as you speak, and stops when you stop. Speech recognition runs on your iPhone, so it works offline and your words never leave the device."
- Then short blocks: How it works / Built for (talks, video, sermons, lectures) / Privacy (no account, no tracking, no ads) / Optional speech model downloads (size, Wi-Fi). Plain-text bullets ("•") work; HTML doesn't.
- Use promotional text for time-sensitive notes ("New: …") and change it without review.

### Gaps

- None material.

## Screenshots (sizes, counts, captions, simulator, frames)

### Takeaway

**Changed for 2026:** Apple's spec page now names **iPhone "Dynamic Island (medium display)"** (1206×2622 or 1179×2556) as the one always-required iPhone slot. Large-display sizes (1320×2868 / 1290×2796) are optional and scale down. Do **not** rely on the 2024–25 rule that "6.9-inch is mandatory." If the app stays universal, an **iPad 13" (2064×2752)** set is required. Up to 10 per size, PNG/JPEG, no alpha. A new **iPhone Duo** device class will require screenshots from **April 2027** for apps built with the iOS 27.1 SDK or later.

### Cited Findings

- "You must include at least one screenshot and can upload up to 10 screenshots per device size in .jpeg, .jpg, or .png formats." "Images can't include alpha channels or transparencies." — [ASC Help: Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- Required: "iPhone: At least one screenshot for iPhone with Dynamic Island (medium display)." "iPad (if your app supports iPadOS): At least one screenshot for iPad 13-inch display." — [ASC Help: Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- iPhone sizes (portrait / landscape):
  - Dynamic Island (large): 1260×2736, 1290×2796, 1320×2868. Optional.
  - Face ID (large): 1284×2778, 1242×2688. "Required if app runs on iPhone and screenshots for iPhone with Dynamic Island (large display) aren't provided."
  - Dynamic Island (medium): 1179×2556, 1206×2622. Required.
  - Face ID (medium), Home Button sizes: optional and scaled.
  - — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications) (note: the fetched table's fallback column for the medium slot was ambiguous; check in App Store Connect which slots show "required")
- iPhone Duo: outer display 1398×2034, inner display 2007×2853. "Starting in April 2027, screenshots will be required for any app using the iOS 27.1 SDK or later." Supplying them adds a "made for iPhone Duo" badge — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- iPad 13": 2064×2752 or 2048×2732 (portrait), required if the app runs on iPad. 12.9", 11", 10.5" and 9.7" scale from it — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- "If your app's user interface is consistent across multiple device sizes and localizations, you only need to provide screenshots for the highest required resolution. App Store Connect automatically scales them down." — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- "the first one to three images will appear in search results when no app preview is available, so make sure these highlight the essence of your app." If you support Dark Mode, show it in at least one screenshot — [Apple: product page](https://developer.apple.com/app-store/product-page/)

### Inferences

- Practical set for v1: make 5–6 portrait screenshots. Export them at **1320×2868** (large; Apple scales down) and **1206×2622** (fills the required medium slot), then confirm in ASC that no slot still shows "required."
- **iPad decision:** if iPad is untested, the cleanest path is to ship **iPhone-only** (remove iPad from the target's supported destinations). That avoids the required 13" iPad set, and avoids iPad-specific review failures (App Review tests on iPad when a build supports it). iPhone-only apps still run on iPad in compatibility mode. Rejected alternative: ship universal and make iPad screenshots for an untested layout.
- Simulator screenshots: Apple's pages don't forbid them, and they produce exact pixel sizes. Screenshots must show the real app UI (guideline 2.3.3, not fetched here). For a voice teleprompter, show the script mid-scroll with the highlighted current line. Add a short caption above each, e.g. "Scrolls as you speak", "Works offline", "No account. No tracking."
- Device frames are allowed by convention but not required. A frameless, full-bleed UI plus a caption band is the current common style. No Apple statement was found either way.
- iPhone Duo: if Spoken builds with the iOS 27.1 SDK after April 2027, plan a Duo set (and test the layout on it).

### Gaps

- Could not confirm from Apple whether simulator captures or marketing frames/captions are explicitly allowed. Guideline 2.3.3 wasn't fetched.
- The exact Dec 2026 fallback chain for the medium Dynamic Island slot was unclear in the fetched text.

## App previews (video)

### Takeaway

15–30 s, up to 3 per device size per language, autoplay muted. iPhone resolution is 886×1920 for all modern iPhones; iPad is 1200×1600. A short preview helps a "watch it follow my voice" app, but it is optional and v1 can ship without one.

### Cited Findings

- Length 15–30 s; max 500 MB; up to three previews per device size and language; formats `.mov`, `.m4v`, `.mp4` (H.264) or ProRes 422 HQ; max 30 fps; H.264 target 10–12 Mbps; stereo AAC 256 kbps 44.1/48 kHz; poster frame defaults to 5 s; processing takes up to 24 h — [ASC Help: App preview specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications)
- Resolutions: iPhone (Duo, Dynamic Island, Face ID): **886×1920** portrait / 1920×886 landscape; iPad 13"/11": **1200×1600** / 1600×1200 — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications)
- "App previews autoplay with muted audio … make sure the first few seconds of your video are visually compelling." When a preview exists it replaces screenshots in search results (implied by "first one to three images will appear in search results when no app preview is available") — [Apple: product page](https://developer.apple.com/app-store/product-page/)

### Inferences

- Because previews autoplay muted, a voice app's preview needs on-screen captions or a visible waveform to show the scroll following speech. A simulator recording can't capture real mic input, so record on a device (QuickTime screen capture), then scale to 886×1920 at 30 fps.
- For a solo v1, skip it. Strong first screenshots are enough. Add a preview once the UI is stable.

### Gaps

- No data on conversion lift from previews for small apps in 2026.

## Pricing and availability, China mainland (AIGC + Security Assessment)

### Takeaway

China mainland now has two declarations in App Store Connect (announced around Nov 16, 2026): an **AIGC Services Declaration** and a **Security Assessment**. Existing apps must complete them by **Jan 31, 2027**; new apps must complete them at submission. Apple's trigger examples are chatbots, image/video generation, voice/face alteration, distributing AI-generated content, and E2E-encrypted messaging. On-device speech-to-text that only follows the user's own words isn't in those examples, so Spoken can likely answer "No" to both. The simplest zero-risk option is still to leave China mainland unchecked in availability.

### Cited Findings

- Apple's text (AIGC): "if your app offers services such as AI chatbots, image or video generation, or voice and face alteration, you must declare whether your app offers these services and provide approved Large Language Model (LLM) or algorithm (Algo) filing information. If your app's AI features are powered by someone else's technology, you must also provide an authorization or usage agreement." — [ASC Help: App and compliance information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Apple's text (Security Assessment): "if your app includes features such as distributing AI-generated or Synthetic content or enabling end-to-end encrypted instant messaging (EIM), you must submit proof of a completed Security Assessment and a copy of the Security Assessment report from the National Internet Security Management Service Platform." — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Other China rules: MIIT requires "some apps" to have an ICP Filing Number matching the App Information metadata; games need an approval number; news/publishing/religious content needs permits — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- Deadline: existing apps have until **Jan 31, 2027**; new apps must provide it at submission. Announced Nov 16, 2026 with two banners in ASC — [TechNode, Nov 17 2026](https://technode.com/2026/11/17/apple-adds-generative-ai-compliance-filings-to-app-store-connect-in-china/); [AppsOnAir](https://www.appsonair.com/blogs/apple-app-store-china-compliance-2027); [21cloudbox](https://www.21cloudbox.com/security-assessment-for-app-publishers.html)
- Apps that used AI only during development and offer no AIGC features to mainland users can answer "No" — [npaka (note.com)](https://note.com/npaka/n/n41f7b42458eb?hl=en). Developers who don't need China distribution can answer "No" to both or disable the feature for mainland users — [AppInChina](https://appinchina.co/blog/apple-adds-ai-and-security-assessment-declarations-for-apps-in-china/) (a vendor that sells compliance services)
- Pen tests or security audits don't substitute for the Chinese Security Assessment — [AppsOnAir](https://www.appsonair.com/blogs/apple-app-store-china-compliance-2027)
- Developers are asking Apple's forums how edge cases (e.g. self-hosted AI clients) should answer; there is no clear Apple ruling — [Apple Developer Forums thread 859017](https://developer.apple.com/forums/thread/859017)

### Inferences

- **Does Spoken count as AIGC?** Probably not. Speech recognition converts the user's own voice to text to locate their place. It doesn't generate or synthesize content, chat, or alter voice or face. None of Apple's listed triggers apply, so "No" to both declarations is the honest answer.
- **Recommendation: exclude China mainland for v1.** Answering "No" is likely enough for AIGC, but the separate ICP filing rule ("some apps") has, in practice, blocked many foreign solo developers since 2023. Spoken also downloads ML models from the internet. Excluding the region removes all three risks at no cost to an English-first app. Do it in Pricing and Availability → Countries or Regions (exact UI path not re-verified this session). Rejected alternative: ship to China and answer "No," which saves one checkbox but invites ICP-related review friction.
- **Free app setup:** choose the free price tier (USD 0) and "all countries or regions" minus China mainland. A free app with no IAP doesn't need the Paid Apps agreement, only the Free Apps agreement (standard Apple model; not re-verified this session).

### Gaps

- Could not fetch an official Apple developer **news post** for the Nov 2026 China change; Apple's wording above is from the ASC Help reference page.
- Did not verify the current ICP rule scope (which apps need it) or the exact Pricing and Availability UI in Dec 2026.
- No source explicitly addresses on-device speech-to-text under China's AIGC labeling measures.

## Support URL, marketing URL, privacy policy URL

### Takeaway

Support URL is required and must lead to real contact info. Marketing URL is optional. Privacy policy URL is required for iOS. A static page (e.g. GitHub Pages) is the usual minimal host. Apple's pages checked here don't restrict hosting.

### Cited Findings

- Support URL: required; must include the protocol; "must lead to actual contact information as required by local law"; can be localized — [ASC Help: Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- Marketing URL: optional; full URL with protocol — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- Privacy policy URL: "Required for iOS and macOS apps." — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)
- App Review Information: phone must be in international format with "+" and country code; notes up to 4000 bytes — [ASC Help](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)

### Inferences

- One GitHub Pages site with `/support` (email contact plus a short FAQ: mic permission, model downloads, offline use) and `/privacy` covers both URLs. The privacy policy should state: no account; no data collected; audio and scripts processed on device and never sent; model downloads fetch files only; no analytics or ads. This must match an App Privacy label of "Data Not Collected."
- Guideline 5.1.1 (from prior knowledge, not re-fetched) also expects the privacy policy to be reachable **inside the app**, so add a Settings link.
- Use a personal or project email alias as support contact; don't put a home address there (DSA trader status is separate).
- In App Review notes, explain that voice-following needs the microphone and speech models, and that manual mode works without them. This saves a review round-trip.

### Gaps

- No Apple statement found on acceptable hosting (GitHub Pages, Notion, etc.). Common practice says any public HTTPS page works.
- Guideline 5.1.1 wording wasn't verified this session.

## Product page optimization, custom product pages, in-app events (v1 relevance)

### Takeaway

Not needed for v1. Custom product pages can carry keywords from your latest approved version, but they don't add keyword characters. These tools pay off only once you have traffic and ads.

### Cited Findings

- Apple's help lets you assign keywords "from your latest approved app version" to a custom product page; this routes searchers but doesn't expand the 100-character field — [ASO Agency citing Apple help](https://asoagency.io/blogs/app-store-keyword-field)
- Apple recommends testing icon options to find "the most recognizable and meaningful" one (Product Page Optimization) — [Apple: product page](https://developer.apple.com/app-store/product-page/)

### Inferences

- v1: one default product page. Revisit product page optimization (icon and screenshot A/B tests) after you have about 1–2k page views a month. Below that, tests won't reach significance.
- In-app events need something time-bound (e.g. a "Speech season" template pack). Nothing in v1 fits.

### Gaps

- Current limits (number of custom product pages, product page optimization treatments, in-app event specs) weren't fetched this session.

## Competitor teleprompter apps: names, subtitles, categories, positioning

### Takeaway

The voice-following niche is small. PromptSmart (paid, account-based, collects data), Teleprompter.com (subscription, VoiceGlide/Auto Scroll), VoicePrompter (on-device, freemium, iPhone/iPad/Mac) and VoiceScroll (on-device) are the direct rivals. Most others scroll at a fixed speed. Spoken's openings: **free, no account, "Data Not Collected", on-device.** PromptSmart's privacy label lists identifiers and usage data used for marketing and analytics.

### Cited Findings

- **PromptSmart Pro – Teleprompter**: subtitle "Voice-Activated Prompter App"; Photo & Video #26 Top Paid; $39.99 + IAP; 4.6★ from 12K ratings; 4+; iOS 16+; English only; privacy label "Data Not Linked to You" includes email, user ID, device ID, usage and diagnostics, used for marketing, analytics and functionality — [App Store US](https://apps.apple.com/us/app/id894811756)
- **PromptSmart+**: subtitle "Expanded VoiceTrack Prompter"; free with subscription ($59.99/yr, $7.99/mo); account needed for the trial — [App Store](https://apps.apple.com/app/id1526733375) (via search summary). **PromptSmart Lite**: free trial version, subtitle "Voice-Activated Prompter App" — [App Store](https://apps.apple.com/us/app/-/id922921003)
- Related apps and their subtitles from the App Store "You might also like" row: Teleprompter.com ("Smart Video Prompter Prompt"), Telepromptr ("Video Scripts & Mirror Text"), Prompt+ Teleprompter ("Smart Prompter with Mirror"), Teleprompter — Video & Mirror ("Scripts Lyrics & Speech Prompt"), Parrot Teleprompter — [App Store: PromptSmart Pro page](https://apps.apple.com/us/app/id894811756)
- Voice-following status per a competitor-written roundup (VoicePrompter, Jul 2026): VoicePrompter yes, on-device and offline, free tier 3 scripts, no account; Teleprompter.com yes (Auto Scroll); PromptSmart Pro yes (VoiceTrack), offline; VoiceScroll yes, on-device, ~11 languages. No voice tracking: BIGVU (pauses on silence), Video Teleprompter and Teleprompter Pro (Teleprompter Apps Ltd), Teleprompter – VILO, Teleprompter: Floating Notes, Telepromptr (no account) — [VoicePrompter blog](https://voiceprompter.app/blog/best-teleprompter-app-for-iphone.html) (biased source)
- Teleprompter Pro was formerly Teleprompter Premium; $59.99/yr or $159.99 one-time. Teleprompter.com's voice feature is "VoiceGlide," and its free tier watermarks recordings. BIGVU has ~35k ratings at 4.7 and is positioned as a video/captioning service — [search summary of 2026 roundups: teleprompter.com blog, bigvu.tv blog, avocadonotch, primecut](https://www.teleprompter.com/blog/best-teleprompter-apps-for-iphone) (several are self-published; weak evidence)

### Inferences

- **Keyword themes competitors use:** "prompter", "video", "script", "mirror", "speech", "lyrics", "voice-activated". Spoken's name already holds "voice" and "teleprompter". The keyword field should target **prompter, autocue, speech, presentation, cue, notes, lecture, sermon, offline, hands free**.
- **Subtitle options (≤30 chars):** #1 "Script scrolls as you speak" (27): clearest benefit. #2 "Hands-free, offline prompter" (28): adds two search terms. #3 "Follows your voice, offline" (27). Pick #1 for conversion, or #2 if search reach matters more. Note that #2's "prompter" then shouldn't repeat in keywords.
- **Positioning line for description and screenshots:** "Free. No account. Nothing leaves your iPhone." PromptSmart's label collects identifiers, and several rivals require accounts or subscriptions.

### Gaps

- Didn't fetch individual App Store pages for Teleprompter.com, VoicePrompter, VoiceScroll, BIGVU or Teleprompter Pro, so their exact subtitles and categories are unverified. The roundup data comes from competitor-authored blogs.
- No keyword volume or difficulty data (needs AppTweak, Appfigures or Astro access).

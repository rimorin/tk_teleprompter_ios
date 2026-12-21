# Automating App Store Connect from the CLI (solo developer, December 2026)

Scope: what the App Store Connect (ASC) API and CLI tools can automate today for a solo iOS developer who holds an App Manager team API key, plus what still needs the web UI. Method: Apple's release notes, help pages and OpenAPI spec (fetched 2026-12-21), Apple Developer Forums, GitHub repo data, and `--help` output from the local Xcode 27.3 tools.

Main sources:

- Apple OpenAPI spec (the zip linked from the release-notes index): https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip. Its `info.version` is **4.6.1**, and the file in the zip is dated 19 Nov 2026.
- Release notes index: https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-release-notes

---

## 1. App Store Connect API: current version, recent additions and resource coverage

### Takeaway

The current API is **v4.6.1**. It covers metadata, age rating, pricing, availability, TestFlight, build upload, accessibility declarations and review submission end to end. Three things are missing from the public API: **app creation**, **App Privacy ("nutrition label")**, and some first-time availability bootstrapping. The biggest 2026 change is **API 4.5.1**: it deprecates `appScreenshotSets`/`appScreenshots` in favour of the new **App Asset Library** (`appAssetLibraryImages` + `appAssetLibraryPlacements`).

### Cited Findings

**Version history (only items relevant to this project)**

- 4.0: adds `webhooks` (app version state and TestFlight feedback events) and **Accessibility declarations** resources ("create, update, read accessibility declarations per device family"). `PATCH /v1/apps/{id}` can now set `accessibilityURL`. **Removes "Create an App Store version submission"; use `POST /v1/reviewSubmissions` instead.** Removes the `gamblingAndContests`/`seventeenPlus` age-rating fields, replaced by `contests`/`gambling`. — [ASC API 4.0 release notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-0-release-notes)
- 4.1: adds **Build uploads** (`buildUploads`, a way to upload builds through the REST API), app tags, and per-territory age ratings (`GET /v1/appInfos/{id}/territoryAgeRatings`). `platform` is no longer required on `POST /v1/reviewSubmissions`. Deprecates the age-rating values `INFREQUENT_OR_MILD`/`FREQUENT_OR_INTENSE`; use `INFREQUENT`/`FREQUENT`. Adds `BuildIcon.masked` (true when Liquid Glass treatment is applied). — [ASC API 4.1 release notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-1-release-notes)
- 4.2: adds `BetaTester.appDevices`. Deprecates `AppInfo.kidsAgeBand`; use the age rating declaration instead. — [4.2 notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-2-release-notes)
- 4.3 / 4.4: deprecate the `ACCESS_TO_REPORTS` role permission. Remove `GET /v1/appStoreVersions/{id}/ageRatingDeclaration`; read it through `GET /v1/appInfos/{id}/ageRatingDeclaration`. — [4.3](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-3-release-notes), [4.4](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-4-release-notes)
- 4.3.1 (listed on Apple's releases feed as 12 May 2026): localized metadata in 11 more languages, and a `BRAZIL_GAMBLING_NOT_VERIFIED` status on `GET /v2/appAvailabilities/{id}/territoryAvailabilities`. — [4.3.1 notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-3-1-release-notes); [developer releases](https://developer.apple.com/news/releases/release-20260512a/)
- 4.4.1: new age-rating booleans `socialMedia` and `socialMediaAgeRestricted`. — [4.4.1 notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-4-1-release-notes)
- 4.5: Korea age-rating override values; an app performance overview endpoint. — [4.5 notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-5-release-notes)
- **4.5.1: App Asset Library.** New `POST /v1/appAssetLibraryImages`, `POST /v1/appAssetLibraryVideos`, `GET /v1/apps/{id}/assetLibrary`, `POST /v1/appAssetLibraryPlacements`, `POST /v1/appAssetLibraryPlacementOrderingRequests` and `GET /v1/appAssetLibraryRefData`, plus a new `IPHONE_DUO` display class. **Deprecated: "App Screenshot Sets, App Screenshots, App Preview Sets, and App Previews resources."** — [4.5.1 notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-5-1-release-notes)
- 4.6: retention messaging for subscriptions; the `INSTALLS` sales report type is deprecated (no new reports after 4 Nov 2026). 4.6.1: age-rating booleans `sharedLocation` and `datingAndRelationships`. — [4.6](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-6-release-notes), [4.6.1](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-6-1-release-notes)

**Endpoints in the 4.6.1 OpenAPI spec (methods as listed in the spec)** — [OpenAPI spec](https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip)

- Apps: `GET /v1/apps` and `GET/PATCH /v1/apps/{id}`. **There is no `POST /v1/apps`, so apps still can't be created through the public API.**
- App info (name, subtitle, privacy policy URL): `GET/PATCH /v1/appInfos/{id}`, `GET /v1/apps/{id}/appInfos`, `POST /v1/appInfoLocalizations`, `GET/PATCH/DELETE /v1/appInfoLocalizations/{id}`.
- Version (description, keywords, promo text, support/marketing URLs, what's new): `POST /v1/appStoreVersions`, `GET/PATCH/DELETE /v1/appStoreVersions/{id}`, `POST /v1/appStoreVersionLocalizations`, `GET/PATCH/DELETE /v1/appStoreVersionLocalizations/{id}`.
- Review contact and notes: `POST /v1/appStoreReviewDetails`, `GET/PATCH /v1/appStoreReviewDetails/{id}`.
- Phased release and manual release: `POST /v1/appStoreVersionPhasedReleases`, `POST /v1/appStoreVersionReleaseRequests`.
- Screenshots, legacy (deprecated): `POST /v1/appScreenshotSets`, `POST /v1/appScreenshots`, `GET/PATCH/DELETE /v1/appScreenshots/{id}`. New: `POST /v1/appAssetLibraryImages`, `POST /v1/appAssetLibraryPlacements`, `POST /v1/appAssetLibraryPlacementOrderingRequests`, `GET /v1/appStoreVersionLocalizations/{id}/placements`.
- Age rating: `PATCH /v1/ageRatingDeclarations/{id}`, read through `GET /v1/appInfos/{id}/ageRatingDeclaration`.
- Pricing: `GET /v1/apps/{id}/appPricePoints`, `GET /v3/appPricePoints/{id}`, `POST /v1/appPriceSchedules`, `GET /v1/apps/{id}/appPriceSchedule`.
- Availability: `POST /v2/appAvailabilities`, `GET /v2/appAvailabilities/{id}`, `GET /v1/apps/{id}/appAvailabilityV2`, `PATCH /v1/territoryAvailabilities/{id}`.
- Accessibility: `POST /v1/accessibilityDeclarations`, `GET/PATCH/DELETE /v1/accessibilityDeclarations/{id}`.
- Export compliance: `GET/POST /v1/appEncryptionDeclarations` (or set `ITSAppUsesNonExemptEncryption` in Info.plist).
- TestFlight: `GET/POST /v1/betaGroups`, `GET/PATCH/DELETE /v1/betaGroups/{id}`, `GET/POST /v1/betaTesters`, `POST /v1/betaTesterInvitations`, `GET/POST /v1/betaAppLocalizations`, `GET/POST /v1/betaBuildLocalizations` (what to test), `GET/PATCH /v1/betaAppReviewDetails/{id}`, `GET/POST /v1/betaAppReviewSubmissions` (external beta review), `GET/PATCH /v1/buildBetaDetails/{id}`.
- App Review submission: `GET/POST /v1/reviewSubmissions`, `GET/PATCH /v1/reviewSubmissions/{id}` (PATCH `submitted: true` to submit, or `canceled: true`), `POST /v1/reviewSubmissionItems`.
- Build upload: `POST /v1/buildUploads`, `GET/DELETE /v1/buildUploads/{id}`, `POST /v1/buildUploadFiles`, `GET/PATCH /v1/buildUploadFiles/{id}`.
- Provisioning: `GET/POST /v1/certificates`, `GET/POST /v1/profiles`, `GET/POST /v1/bundleIds`.
- **No path or schema in the spec mentions "privacy", "dataUsage" or nutrition labels.** The only privacy hits are `privacyPolicy*` URL attributes, so **App Privacy is still web-only** in the public API.

**New screenshot upload flow (Asset Library)** — [Migrating to the App Asset Library](https://developer.apple.com/documentation/appstoreconnectapi/migrating-to-the-app-asset-library)

1. `GET /v1/apps/{id}/assetLibrary`. Cache the library ID; it is stable for the life of the app.
2. `POST /v1/appAssetLibraryImages` (related to the library). The response includes `uploadOperations`.
3. PUT the file parts as `uploadOperations` describes, "exactly as before".
4. Commit with `PATCH` `uploaded: true`. **No `sourceFileChecksum` is needed any more.**
5. `POST /v1/appAssetLibraryPlacements` with `placementType`, `placementGroup` (e.g. `IPHONE_DYNAMIC_ISLAND_LARGE_PROFILE`), the asset, and the target `appStoreVersionLocalization`.
6. `POST /v1/appAssetLibraryPlacementOrderingRequests` to set the order.

- Read placement groups from `GET /v1/appAssetLibraryRefData`; don't hard-code them, because "Apple adds new device families … without an API version change". App Store Connect reports the matched specification as `specId`.
- You must delete placements before the asset (`STATE_ERROR.ASSET_HAS_PLACEMENTS`), and you can only place assets while the version is `PREPARE_FOR_SUBMISSION`.
- The old flow, still working but deprecated: create or find an `appScreenshotSet` (with `screenshotDisplayType`), `POST /v1/appScreenshots` (fileName, fileSize) to reserve, PUT the parts, then PATCH `uploaded: true` plus an MD5 `sourceFileChecksum`. — same source

### Inferences

- Use the Asset Library flow for new code. A tool still built on `appScreenshotSets` (fastlane deliver, `asc screenshots upload --device-type`) works today, but it uses deprecated resources.
- A minimal review-submission sequence is: `POST /v1/reviewSubmissions` (relate the app), then `POST /v1/reviewSubmissionItems` (relate the `appStoreVersion`), then `PATCH /v1/reviewSubmissions/{id}` with `submitted: true`. This sequence follows the endpoint list; I did not read the request-schema details field by field.

### Gaps

- Release dates for 4.0–4.6.1: the doc pages carry no dates. Only 4.3.1 (12 May 2026) was confirmed through the releases feed.
- I did not confirm whether `buildUploads` accepts App Manager keys, or whether it is meant to replace altool and Transporter.
- I did not read the `accessibilityDeclarations` field list (the per-feature booleans such as VoiceOver, Larger Text and Dark Interface).

---

## 2. Role requirements: App Manager vs Admin, and cloud signing

### Takeaway

App Manager keys can upload builds, manage TestFlight, edit metadata and pricing, and submit for review. **Cloud signing through an API key works in practice only with an Admin key.** Apple offers no per-key "Access to Cloud Managed Distribution Certificate" toggle. A local Apple Distribution certificate plus a manual profile, which this developer already uses, is the standard workaround and keeps the key at App Manager.

### Cited Findings

- Team keys "can access all apps, regardless of their role", and roles match user roles. **Only an Admin can generate team keys.** Individual keys "aren't able to use Provisioning endpoints, access Sales and Finance, or `notaryTool`." — [Creating API keys for App Store Connect API](https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api)
- Uploading builds is open to "Account Holder, Admin, App Manager, or Developer". — [ASC Help: Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)
- The exact error from a Developer or App Manager key: `exportArchive: Cloud signing permission error … You haven't been given access to cloud-managed distribution certificates. Please contact your team's Account Holder or an Admin…`. The poster reports that only an Admin key worked. Another user: "There is no option in the Web-UI to enable 'Access to Cloud Managed Distribution Certificate' for an API-Key." There is no Apple staff reply. — [Forums 698117](https://developer.apple.com/forums/thread/698117)
- Bitrise's documentation reportedly requires an Admin key for automatic (cloud) signing. — [Bitrise discuss](https://discuss.bitrise.io/t/xcode-automatic-signing-potential-issues-for-api-key-with-admin-privileges/21728) (via search snippet)
- Even Admin keys sometimes fail. One thread reports a 403 with ResultCode 7495 that Apple traced to a backend permission problem. Another, with a moderator-accepted answer, says cloud signing with Developer ID through an API key is a known bug. — [Forums 810658](https://developer.apple.com/forums/thread/810658), [Forums 776036](https://developer.apple.com/forums/thread/776036) (search snippets; the full pages returned HTTP 429)
- Apple's roles page lists separate rights for "Create cloud-managed Developer ID certificates", "Create other cloud-managed certificate types" and "Manage access to other cloud-managed certificates". Access to Certificates, Identifiers & Profiles is granted separately to non-Admins. The role checkmarks didn't survive extraction, so the matrix itself is unverified. — [Apple Developer: Roles](https://developer.apple.com/help/account/access/roles/)

### Inferences

- The developer was able to `POST /v1/certificates` and `/v1/profiles` with an App Manager team key, which shows App Manager team keys can use the provisioning endpoints. That fits the doc, which only excludes _individual_ keys.
- Cleanest option: keep the App Manager key, a local distribution certificate (in the login keychain, with the `.p12` backed up) and a manual `IOS_APP_STORE` profile. Pay the cost of renewing them once a year rather than granting Admin to a key stored on disk.

### Gaps

- I found no current official Apple doc that states "cloud signing via API key requires Admin". The evidence is forum reports and the error text.

---

## 3. Tools: Apple's own, fastlane, `asc`, the Swift SDK, and the leanest choice

### Takeaway

Upload builds with `xcodebuild -exportArchive` (`destination: upload`), which is already working, or with `altool --upload-package` and the API key. For everything else, **the Go `asc` CLI (rorkai/App-Store-Connect-CLI, MIT, v7.21.4 released 2026-12-21)** is the leanest fit: a single binary, API-key auth, and commands for metadata, screenshots, TestFlight, submission and status. fastlane (v2.243.0, 11 Dec 2026) is mature and active, but it brings Ruby. Both tools reach the web-only areas (app creation, App Privacy) only through an Apple ID web session.

### Cited Findings

**Apple tools**

- Apple supports uploads through Xcode, altool, Transporter, and the ASC API with JWTs. "Upload for all target types is supported for Transporter and altool." iOS apps must be **built with Xcode 26 or later** (uploaded with Xcode 14+). — [ASC Help: Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)
- Local `xcrun altool --help` (Xcode 27.3) lists `--upload-package <file>`, `--upload-app -f <file>`, `--api-key <string>` and `--api-issuer <id>`. altool reads `AuthKey_<id>.p8` from `~/.appstoreconnect/private_keys`. — local tool output
- altool is deprecated **for notarization only** (replaced by notarytool), not for App Store uploads. Apple's altool reference marks `--upload-app` as deprecated in favour of `--upload-package`. One forum anecdote reports altool broken in the 26.0 tools while Transporter worked. — [altool help](https://help.apple.com/asc/appsaltool/en.lproj/static.html); [Forums 812132](https://developer.apple.com/forums/thread/812132) (search snippets)
- Example: `xcrun altool --upload-package build/App.ipa --api-key <KEY_ID> --api-issuer <ISSUER_ID>`. The flags come from the local help; this exact invocation was not run.

**asc CLI (Go)** — [README](https://github.com/rorkai/App-Store-Connect-CLI) (the repo moved from rudrankriyam to the rorkai org; 8.7k stars; pushed 2026-12-21)

- Install: `brew install asc`. Auth: `asc auth login --name X --key-id … --issuer-id … --private-key AuthKey.p8`, then `asc auth status --validate`.
- Commands: `asc builds upload --app ID --ipa App.ipa`, `asc builds next-build-number`, `asc testflight groups list`, `asc builds add-groups … --submit --confirm` (external beta review), `asc metadata init|apply --dir ./metadata --version 1.0 --dry-run`, `asc metadata keywords audit`, `asc screenshots plan|apply|upload --device-type IPHONE_65`, `asc screenshots matrix` (simulator capture), `asc publish appstore --ipa … --version … --submit --confirm`, `asc status --until review-done`, `asc review doctor`, `asc signing fetch --profile-type IOS_APP_STORE`, `asc xcode archive|export`, `asc api GET /v1/apps` (raw requests), and `asc xcode-cloud run`.
- **`asc web …` uses private Apple web-session endpoints** (Apple ID + 2FA, not the API key): `asc web apps create --name … --bundle-id … --sku …`, `asc web privacy plan|apply|pull --file privacy.json`, and `asc web apps availability create` ("bootstrap app availability where the public API falls short"). Creating a team API key through `asc web api-keys create` needs an Admin or Account Holder session. — [web.mdx](https://github.com/rorkai/App-Store-Connect-CLI/blob/main/website/src/content/docs/commands/web.mdx)
- Telemetry is opt-in for the install ID; see the README's "Privacy and telemetry" section. — README

**fastlane** — [GitHub releases](https://github.com/fastlane/fastlane/releases) (v2.243.0, 2026-12-11, 42.7k stars, active)

- Recent changes: `[pilot] Add testers with an App Store Connect API key`; `[spaceship] Add sharedLocation and datingAndRelationships age rating attributes`; `[deliver] sync screenshots per screenshot set` (still on screenshot sets, so no Asset Library support yet); `upload_app_privacy_details_to_app_store` fixes; `[gym] deprecate the export method names Xcode 16 replaced`; CI tests Ruby 4.1 preview.
- `produce` (app creation) and `upload_app_privacy_details_to_app_store` rely on an Apple ID session, as with `asc web`. This comes from fastlane docs I know, not from a source fetched this session.

**Swift SDK**

- AvdLee/appstoreconnect-swift-sdk v4.6.2 (2026-11-26), generated from the OpenAPI spec. It suits writing your own Swift tooling. — [GitHub](https://github.com/AvdLee/appstoreconnect-swift-sdk)

### Inferences

- Leanest stack for this setup: `xcodebuild archive` + `-exportArchive` (manual signing, upload) for binaries, `asc` for metadata, TestFlight, screenshots and submission (API key, App Manager), and a one-time web UI pass (or `asc web`) for app creation and App Privacy. fastlane only pays off for frameit framing or a team that already knows Ruby.
- `asc web` and fastlane's Apple ID paths use undocumented endpoints that Apple can change at any time. For a one-person, one-app launch, clicking through App Privacy once in the browser is lower risk than automating it.

### Gaps

- I did not verify whether `asc screenshots upload` uses the new Asset Library API or the deprecated sets. Its `--device-type IPHONE_65` flag suggests sets.
- I did not verify whether Transporter's CLI (`iTMSTransporter`) is still bundled in Xcode 27. It was not found at the usual ContentDeliveryServices path locally.

---

## 4. Screenshot automation (simulator, XCUITest, status bar)

### Takeaway

Since late 2026, **the only required iPhone size is "iPhone with Dynamic Island (medium display)": 1179×2556 or 1206×2622** (iPhone 16/17/18 Pro size). 1320×2868 (6.9") is _accepted but optional_. Plain `xcodebuild test` with XCUITest `XCTAttachment` screenshots, `xcresulttool export attachments`, and `simctl status_bar override` covers the whole pipeline without fastlane.

### Cited Findings

- "To submit your app, you must provide screenshots for … iPhone: At least one screenshot for iPhone with Dynamic Island (medium display). iPad (if your app supports iPadOS): At least one screenshot for iPad 13-inch display." — [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- Dynamic Island (large), covering 16/17/18 Pro Max and Air: 1260×2736, 1290×2796 and **1320×2868**, all optional; if missing, scaled Face ID (large) shots are used. Face ID (large) 1284×2778 / 1242×2688 is "required if app runs on iPhone and screenshots for iPhone with Dynamic Island (large display) aren't provided". The page's wording on what is required is not fully consistent. — same source
- App Store Connect scales the "highest required resolution" down to smaller sizes. Limits: 1–10 screenshots per size, `.jpeg/.jpg/.png`, no alpha. New iPhone Duo sizes (1398×2034 outer, 2007×2853 inner) become required for apps built with the iOS 27.1 SDK or later from April 2027. — same source
- `xcrun simctl status_bar <device> override --time … --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --operatorName '' --batteryState …` and `simctl status_bar <device> clear`. — local `xcrun simctl help status_bar` (Xcode 27.3)
- `xcrun xcresulttool export attachments --path Result.xcresult --output-path out/ [--test-id …] [--only-failures]` writes the attachments plus a `manifest.json`. — local `xcresulttool` help
- fastlane snapshot/frameit are active: frameit added iPad Pro 13" (M5) 2064×2752 framing, and snapshot added `report_only`. — [fastlane releases](https://github.com/fastlane/fastlane/releases)
- `asc screenshots matrix --plan .asc/screenshots-matrix.json` captures from booted simulators into an offline review report without uploading. — [asc README](https://github.com/rorkai/App-Store-Connect-CLI)

### Inferences

- Plain pipeline: `xcrun simctl boot "iPhone 18 Pro"` → `simctl status_bar … override --time 9:41 …` → `xcodebuild test -scheme AppUITests -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -resultBundlePath out.xcresult` (tests call `XCUIScreen.main.screenshot()`, wrap it in `XCTAttachment` with `lifetime = .keepAlways` and a name) → `xcresulttool export attachments`. Optionally also capture on a Pro Max simulator for 1320×2868. Device names should match the installed runtimes.
- The developer's own phone is an iPhone 18 Pro Max (6.9"). A one-size strategy that matches the _required_ group is the 6.1"-class 1206×2622 (iPhone 17/18 Pro).

### Gaps

- No primary source confirms the date the required group changed from 6.9"/6.5" to Dynamic Island (medium).

---

## 5. Build numbering (agvtool vs XcodeGen)

### Takeaway

With XcodeGen, `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` live in `project.yml` (this repo has `MARKETING_VERSION: "1.0"` and `CURRENT_PROJECT_VERSION: "1"`), and Info.plist reads them through `$(…)`. Override them per build on the command line instead of running agvtool, which edits the generated `.xcodeproj` that XcodeGen overwrites.

### Cited Findings

- `talk_teleprompter_ios/project.yml` lines 12–13 and 28–29: `CFBundleShortVersionString: $(MARKETING_VERSION)`, `CFBundleVersion: $(CURRENT_PROJECT_VERSION)`. — local repo file
- `asc builds next-build-number` returns the next free build number from App Store Connect, and `asc xcode inject --set build_number=42` writes it in. — [asc README](https://github.com/rorkai/App-Store-Connect-CLI)
- Builds are listed through `GET /v1/apps/{id}/builds` and `GET /v1/apps/{id}/preReleaseVersions` (4.1 added a `buildAudienceType` filter). — [OpenAPI spec](https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip), [4.1 notes](https://developer.apple.com/documentation/appstoreconnectapi/app-store-connect-api-4-1-release-notes)

### Inferences

- Simplest approach: `xcodebuild archive … CURRENT_PROJECT_VERSION=$(date +%Y%m%d%H%M)`. A timestamp always increases, so no ASC lookup is needed. Alternatively, use `asc builds next-build-number`. Build settings passed on the command line override `project.yml` without editing it.

### Gaps

- I did not fetch Apple docs on agvtool. The claim that agvtool doesn't suit XcodeGen is an inference from XcodeGen regenerating the project.

---

## 6. Xcode Cloud as an alternative

### Takeaway

25 free compute hours a month is plenty for a solo app. Xcode Cloud signs on Apple's side, which avoids local certificate handling. But it is a hosted CI tied to a Git provider, it needs the `.xcodeproj` or a `ci_post_clone.sh` step to run XcodeGen, and it doesn't handle metadata, screenshots or App Privacy.

### Cited Findings

- "Apple Developer Program membership includes 25 compute hours per month." Paid tiers: 100 h at US$49.99/mo, 250 h at US$99.99/mo, 1,000 h at US$399.99/mo. — [Xcode Cloud](https://developer.apple.com/xcode-cloud/)
- The ASC API exposes Xcode Cloud (`GET /v1/apps/{id}/ciProduct`), and `asc xcode-cloud run --workflow-id …` can trigger builds. — [OpenAPI spec](https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip), [asc README](https://github.com/rorkai/App-Store-Connect-CLI)
- Users have reported Xcode Cloud export failures caused by App Store Connect authentication errors. — [Forums 803610](https://developer.apple.com/forums/thread/803610) (search title only)

### Inferences

- Pros: no certificate or profile to look after (Apple manages signing), and builds can run on a push to `main`. Cons: setup in Xcode's GUI, a dependency on a GitHub/GitLab/Bitbucket connection (the iOS repo is private on GitHub), an XcodeGen bootstrap script, and slower feedback than a local `xcodebuild`. For a solo developer whose local manual-signing flow already works, Xcode Cloud is optional. It's worth adopting mainly to free the laptop or to stop renewing certificates.

### Gaps

- I did not verify the current rules on Xcode Cloud compute hours for macOS 27 and Xcode 27 images, or how XcodeGen projects get set up there.

---

## Summary: what still needs the web UI (or an Apple ID web session)

1. **Creating the app record** (no `POST /v1/apps`). `asc web apps create` and fastlane `produce` do this through a web session. — [spec](https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip), [asc web.mdx](https://github.com/rorkai/App-Store-Connect-CLI/blob/main/website/src/content/docs/commands/web.mdx)
2. **App Privacy (data collection) answers and publishing them** (not in the spec). `asc web privacy apply` and fastlane `upload_app_privacy_details_to_app_store` do this through a web session.
3. **First-time availability bootstrap** in some cases (`asc web apps availability create` "where the public API falls short"). Edits after that go through `PATCH /v1/territoryAvailabilities/{id}`.
4. Agreements, tax and banking (the Paid Apps agreement for paid apps); regulatory declarations such as the EU DSA trader status, which is account-level; Resolution Center messages. — [asc web.mdx](https://github.com/rorkai/App-Store-Connect-CLI/blob/main/website/src/content/docs/commands/web.mdx)
5. Creating API keys (Admin web session).

Everything else can be done with the App Manager key: metadata, age rating, accessibility declarations, pricing, TestFlight groups and testers, beta review, screenshots, review submission and release.

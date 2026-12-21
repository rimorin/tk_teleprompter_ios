# iOS app icon format and toolchain in the Liquid Glass era (Icon Composer `.icon`, Xcode 26/27), as of Dec 2026

Method note: besides web sources, I ran hands-on checks on this Mac (Xcode 27.3 build 27C47, Icon Composer 27.3, actool 27.3, XcodeGen 2.49.1, macOS 26.7.3) in a scratch folder. Those results are cited as "[local test, Xcode 27.3]". They are first-hand, but they cover one machine and one Xcode build.

## 1. Icon Composer and the `.icon` bundle format (folder layout, icon.json keys, inputs, canvas, masking)

### Takeaway

A `.icon` file is a plain folder: `icon.json` plus an `Assets/` subfolder that holds the SVG/PNG layers. Apple publishes no schema for it, but the keys are stable and easy to write by hand: a document `fill`, up to 4 `groups`, each with `layers`. Liquid Glass settings (`specular`, `translucency`, `shadow`, `blur-material`, `lighting`) live on groups. Per-appearance overrides use `<key>-specializations` arrays. Canvas is 1024×1024 for iPhone/iPad/Mac (1088 for Watch). The system applies the rounded-rect mask, so never bake it in.

### Cited Findings

**What it is and where it ships**

- Icon Composer builds "a single multilayer file that you can add to your Xcode project to represent your Liquid Glass app icon everywhere your app icon appears across iOS, iPadOS, macOS, watchOS, and the App Store." You launch it with Xcode > Open Developer Tool > Icon Composer, or download it on its own from developer.apple.com/icon-composer. — [Apple: Creating your app icon using Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)
- On this Mac it ships inside Xcode at `/Applications/Xcode.app/Contents/Applications/Icon Composer.app` (version 27.3). It bundles two CLI tools, `Contents/Executables/ictool` and `icrtool`, plus private frameworks `IconComposerFoundation`, `IconComposerKit`, `IconRendering`, `CoreSVG` and `RenderBox`. — [local test, Xcode 27.3]
- Xcode 27 has a file template, File > New > File From Template > Icon Composer Icon (default name `AppIcon`). Its description reads: "Icon Composer icons are the modern way to provide application icons for iOS, macOS, and watchOS apps." — [local test: `Xcode.app/.../File Templates/MultiPlatform/Resource/Icon Composer Icon.xctemplate/TemplateInfo.plist`]; [Use Your Loaf](https://useyourloaf.com/blog/adding-icon-composer-icons-to-xcode/) also notes that Xcode 27 projects include one for the main app icon.

**Bundle layout**

- Layout: `AppIcon.icon/icon.json` and `AppIcon.icon/Assets/<layer files>`. Layers refer to files by bare filename through `"image-name"`. Examples: XcodeGen's test fixture `TestIcon.icon/Assets/back.svg` + `TestIcon.icon/icon.json` — [XcodeGen PR #1600](https://github.com/yonaskolb/XcodeGen/pull/1600). The local test bundle `AppIcon.icon/Assets/glyph.svg` compiled and rendered correctly — [local test, Xcode 27.3].
- Apple's minimal template `icon.json`, verbatim (Xcode 27.3):
  ```json
  {
    "fill": {
      "automatic-gradient": "extended-srgb:0.00000,0.53333,1.00000,1.00000"
    },
    "groups": [],
    "supported-platforms": { "circles": ["watchOS"], "squares": "shared" }
  }
  ```
  — [local test: Xcode template `___FILEBASENAME___.icon/icon.json`]

**icon.json keys seen in real files**

- Document level: `fill` (or `fill-specializations`), `groups`, `supported-platforms` → `squares` (`"shared"` or an array such as `["iOS","macOS"]` / `["macOS"]`) and `circles` (`["watchOS"]`). — [Shopify/tophat icon.json](https://github.com/Shopify/tophat/blob/main/Tophat/AppIcon.icon/icon.json); [rudrankriyam Foundation Lab icon.json](https://github.com/rudrankriyam/Foundation-Models-Framework-Lab/blob/main/Foundation%20Lab.icon/icon.json); [phpmon icon.json](https://github.com/nicoverbruggen/phpmon/blob/main/phpmon/AppIcon.icon/icon.json)
- `fill` value forms:
  - `{"solid": "<color>"}`
  - `{"automatic-gradient": "<color>"}`
  - `{"linear-gradient": ["<color>","<color>"], "orientation": {"start": {"x":0.5,"y":0}, "stop": {"x":0.5,"y":0.7}}}`
  - the string presets `"system-light"` and `"automatic"`

  `system-dark` also shows up as a compiled asset name. — [tophat](https://github.com/Shopify/tophat/blob/main/Tophat/AppIcon.icon/icon.json); [AssetCatalogTinkerer AppIconV7 icon.json](https://github.com/insidegui/AssetCatalogTinkerer/blob/main/Resources/AppIconV7.icon/icon.json); [QuickLookVideo icon.json](https://github.com/Marginal/QuickLookVideo/blob/main/app/AppIcon.icon/icon.json); [local test: `AppIcon_Assets/system-dark` in Assets.car]

- Color string formats: `srgb:r,g,b,a`, `display-p3:r,g,b,a`, `extended-srgb:r,g,b,a`, `extended-gray:white,alpha`, each component written with 5 decimals. Display P3 is supported directly, and extended values above 1.0 occur (for example `display-p3:0.38403,0.64839,1.04685,1.00000`). — [tophat](https://github.com/Shopify/tophat/blob/main/Tophat/AppIcon.icon/icon.json); [QuickLookVideo](https://github.com/Marginal/QuickLookVideo/blob/main/app/AppIcon.icon/icon.json)
- Group keys: `name`, `layers`, `hidden`, `lighting` (`"individual"` | `"combined"`), `specular` (bool), `translucency` `{"enabled": bool, "value": 0–1}`, `shadow` `{"kind": "neutral"|"layer-color"|"none", "opacity": 0–1}`, `blur-material` (number such as `0.3`, or `null`), `blend-mode` (seen: `normal`, `overlay`, `plus-lighter`, `soft-light`, `hard-light`, `screen`), `opacity`, `position`. — [AssetCatalogTinkerer](https://github.com/insidegui/AssetCatalogTinkerer/blob/main/Resources/AppIconV7.icon/icon.json); [tophat](https://github.com/Shopify/tophat/blob/main/Tophat/AppIcon.icon/icon.json); [phpmon](https://github.com/nicoverbruggen/phpmon/blob/main/phpmon/AppIcon.icon/icon.json); [Foundation Lab](https://github.com/rudrankriyam/Foundation-Models-Framework-Lab/blob/main/Foundation%20Lab.icon/icon.json)
- Layer keys: `name`, `image-name`, `glass` (bool, Liquid Glass on/off for that layer), `hidden`, `fill` (`"automatic"`, `{"solid":…}`, `{"automatic-gradient":…}`, `{"linear-gradient":…}`), `opacity`, `blend-mode`, and `position` `{"scale": 1.24, "translation-in-points": [x, y]}`. — same sources as above
- Specializations (per appearance): the `<key>-specializations` array holds entries `{"value": …}` (the default) and `{"appearance": "dark"|"tinted", "value": …}`. Seen: `fill-specializations`, `opacity-specializations`, `shadow-specializations`, `translucency-specializations`, `blend-mode-specializations`, `specular-specializations`. Example:
  ```json
  "opacity-specializations" : [ { "value" : 0.15 }, { "appearance" : "dark", "value" : 0.3 } ]
  ```
  — [tophat](https://github.com/Shopify/tophat/blob/main/Tophat/AppIcon.icon/icon.json); [AssetCatalogTinkerer](https://github.com/insidegui/AssetCatalogTinkerer/blob/main/Resources/AppIconV7.icon/icon.json)
- Specialization values can be `"automatic"`, `null`, or a concrete value, and "an explicit null can behave differently from an omitted property". — [rozd/icon-kit](https://github.com/rozd/icon-kit) (community reverse engineering)
- Other key names in the Icon Composer 27.3 binaries that I could not find in public sample files: `image-name-specializations`, `position-specializations`, `hidden-specializations`, `glass-specializations`, `lighting-specializations`, `blur-material-specializations`, `specular-highlight-placement(-specializations)` (matches the 27 "Inside/Outside/Automatic" specular menu), `refractivity`, `refractivity-strength(-specializations)`, `refractivity-depth(-specializations)` (matches the Xcode 27 "Refraction" control), `idiom`, `canvas-size`, `color-space-for-untagged-svg-colors`, `design-generation`, `svg-contains-text`, `too-many-visible-groups`. — [local test: `strings` over Icon Composer.app/Contents/Frameworks, Xcode 27.3] (exact JSON shapes unverified)
- An open-source Swift model and CLI exists: rozd/icon-kit (`IconDocument`, `IconGroup`, `IconLayer`, `IconFill`, `IconShadow`, `Specialization<T>`). Commands: `iconkit inspect --json AppIcon.icon`, `iconkit generate sf --symbol … --output AppIcon.icon`. — [rozd/icon-kit](https://github.com/rozd/icon-kit)

**Inputs, groups, canvas**

- Inputs are SVG or PNG: "choose the SVG format whenever possible. For layers that contain unsupported SVG features, choose PNG or another raster image format." Dropped folders become groups and files become layers, both sorted alphabetically. — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)
- "organize the layers … into a maximum of four groups … The groups become the layers in the app icon image the platform renders to give the icon its depth." Layers render "in the z-plane from the bottom to the top as they appear in the sidebar". The list is front-most first: icon-kit's ribbon inserts the front-most layer at "group index 0". — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md); [icon-kit](https://github.com/rozd/icon-kit)
- Canvas: "1024 x 1024 pixels for iPhone, iPad, and Mac, and 1088 x 1088 pixels for Apple Watch". "Don't export the canvas mask because the system applies that automatically to ensure a perfect crop." — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md); WWDC25: "we never include the rounded rectangle or circle mask in our exports" — [WWDC25-361 Create icons with Icon Composer](https://developer.apple.com/videos/play/wwdc2025/361/)
- Before export, Apple says: "Remove blurs and shadows, and specular, opacity, and translucency settings. Remove background colors and gradients" (set these in Icon Composer instead). — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)
- Group Liquid Glass options: Mode Individual/Combined (`lighting`); Specular Off/Automatic/Inside/Outside; Blur, Refraction, Translucency, Shadow. "In … versions earlier than 27, specular highlights appear on when you choose Inside or Outside, and Refraction settings have no visible effect." — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)

### Inferences

- `translation-in-points` is very likely an offset from the canvas center in 1024-pt canvas units, and `scale` multiplies the layer's own size. The SVG `viewBox` should be the full 1024×1024 canvas so art drops in at scale 1 and translation [0,0]. XcodeGen's fixture and my local test both used a 1024 viewBox at scale 1 and rendered as placed.
- The cleanest hand-authored setup is: document `fill` = solid or gradient background (no background SVG), one or two groups holding white or flat-colored SVG glyph layers, and the default glass/shadow/translucency left on.

### Gaps

- No official icon.json schema from Apple. The key list comes from real files and binary strings. The JSON shape of the Xcode 27-only keys (`refractivity*`, `specular-highlight-placement`) is unverified. Save a file from the Icon Composer GUI once to capture them.
- I did not establish whether Watch/`circles` and `"squares": "shared"` affect iOS output. For iOS-only use `"squares": ["iOS"]` (tested, works) or keep `"shared"`.

## 2. How Xcode compiles a `.icon` (actool, build settings, fallbacks, coexistence, XcodeGen)

### Takeaway

Add `AppIcon.icon` to the app target as a resource and set `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`. actool compiles it into `Assets.car` and always generates flattened, opaque 1024 fallback images (light, dark, tintable). XcodeGen ≥ 2.45.1 handles `.icon` folders natively. I verified end to end with `xcodegen generate` + `xcodebuild` on Xcode 27.3.

### Cited Findings

- To wire it up, the target's General > App Icon field "matches the name of the Icon Composer file without the extension. You can have multiple Icon Composer files in your project but only one that matches the name in the App Icon text field." — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)
- That field is the build setting `ASSETCATALOG_COMPILER_APPICON_NAME` → actool flag `--app-icon` ("Primary App Icon Set Name"). Related settings: `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS` (`--include-all-app-icons`) and `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` (`--alternate-app-icon`). — [local test: SwiftBuild `AssetCatalogCompiler.xcspec`, Xcode 27.3]
- Xcode's file type for it: `Identifier = folder.iconcomposer.icon; BasedOn = folder.abstractassetcatalog; Extensions = (icon); UTI = "com.apple.iconcomposer.icon"`, with the comment "Icon Composer icons are not really wrappers according to launch services, but we treat them like wrappers in Xcode as we want them to be opaque". The asset catalog compiler accepts `folder.iconcomposer.icon` as an input type. — [local test: SwiftBuild `StandardFileTypes.xcspec` / `AssetCatalogCompiler.xcspec`, Xcode 27.3]
- Fallbacks: "If your app supports previous releases … Xcode automatically generates app icon images at build time for those releases from the Icon Composer file." Also: "If you add an Icon Composer file to your Xcode project, it replaces any existing icon asset catalog … If you want your existing icon to appear in previous releases, continue to use asset catalogs." — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)
- What actool actually emits [local test, Xcode 27.3]. Command:

  ```
  xcrun actool AppIcon.icon --compile out --platform iphoneos --minimum-deployment-target 17.0 --app-icon AppIcon --output-partial-info-plist out/partial.plist --target-device iphone --target-device ipad
  ```

  It produces `Assets.car`, `AppIcon60x60@2x.png` and `AppIcon76x76@2x~ipad.png`, plus a partial Info.plist with `CFBundleIcons/CFBundlePrimaryIcon/CFBundleIconName = AppIcon`. `assetutil --info` on the `.car` shows:
  - layered `IconImageStack` + `IconGroup` renditions for `UIAppearanceLight`, `UIAppearanceDark` and `ISAppearanceTintable`;
  - SVG layers kept as `Vector` assets;
  - flat `Icon Image` 1024×1024 renditions for Any, Dark and Tintable (phone and pad), all `Opaque: True`, sRGB.

  Output was identical in structure for deployment target 17.0 and 26.0.

- Coexistence: compiling `Assets.xcassets` (with `AppIcon.appiconset`) and `AppIcon.icon` together in one actool call succeeded with no warning. The `.icon` provided the icon (light/dark/tintable stacks and flats appeared, though the appiconset had a single image). — [local test, Xcode 27.3]. Apple's note: "The latest version of Xcode uses the Icon Composer file instead of an existing `AppIcon` asset catalog" — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md). One report says an asset catalog can suppress the Icon Composer icon on macOS — [Apple Developer Forums 823443](https://developer.apple.com/forums/thread/823443) (macOS, not verified for iOS).
- Back-deploy bug: on iOS 16.4 the generated background doesn't render. Apple known issue 152258860 advises "Keep the previous Asset Catalog app icon in your project until this issue is resolved." Alternate icons failed in Xcode 26 and work in Xcode 27 (needs "Include all app icon assets"). — [Use Your Loaf](https://useyourloaf.com/blog/adding-icon-composer-icons-to-xcode/)
- XcodeGen: issue #1556 says that before support, XcodeGen added `icon.json`/`*.svg` as separate resources, which "breaks Xcode's recognition". The workaround was `options: fileTypes: "icon": file: true`. — [XcodeGen #1556](https://github.com/yonaskolb/XcodeGen/issues/1556). Fixed in 2.45.1 ("Added built in `.icon` folder support for IconComposer #1600", merged 2026-03-05). It maps `"icon": FileType(buildPhase: .resources)` and writes `lastKnownFileType = wrapper.icon`. — [XcodeGen CHANGELOG](https://github.com/yonaskolb/XcodeGen/blob/master/CHANGELOG.md); [PR #1600](https://github.com/yonaskolb/XcodeGen/pull/1600)
- End to end: an XcodeGen 2.49.1 project with `sources: [App]`, where `App/AppIcon.icon` sits in the folder and the setting is `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`, generated `AppIcon.icon in Resources` (`wrapper.icon`). `xcodebuild … -sdk iphonesimulator build` → BUILD SUCCEEDED. The .app contained `Assets.car`, `AppIcon60x60@2x.png` and `CFBundleIconName = AppIcon`. No `fileTypes` override was needed. — [local test, Xcode 27.3]

### Inferences

- For an iOS 27-only app, delete `AppIcon.appiconset` once `AppIcon.icon` is in. Keeping both works but is redundant, and the `.icon` wins anyway. The iOS 16.4 bug doesn't matter at an iOS 27 minimum.
- XcodeGen writes `wrapper.icon` while Xcode's native identifier is `folder.iconcomposer.icon`. Builds work either way, because the build system matches on the `.icon` extension. If Xcode re-saves the project it may rewrite the type, which is harmless.

### Gaps

- I could not tell from the hashes whether the flat fallbacks in the "both" build came from the `.icon` or the appiconset, because rendition hashes change between builds. Only the appearance set points to the `.icon`.
- I did not upload to App Store Connect. That the marketing icon comes from these opaque flat renditions is inferred from `Opaque: True`, not tested.

## 3. Appearance variants: Default, Dark, Clear (light/dark), Tinted (light/dark)

### Takeaway

There are six renditions. The designer controls three "authoring" appearances (Default, Dark, Mono/tinted) through specializations. Clear and Tinted are generated from the artwork automatically. Dark gets an automatic treatment, but Apple says it needs manual tuning.

### Cited Findings

- "Six appearances: Default, Dark, Clear light, Clear dark, Tinted light, Tinted dark". The old light/dark/tinted annotations are now "default, dark and mono, with the artwork producing all the appearances for clear and for tinted." — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- Mono: Icon Composer does "an automatic conversion for this, but it's important to tune it to get the best contrast" (set at least one element to white, map other colors to grays). Dark needs manual tuning with fills; for PNG layers without fill, import a variant image. — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- Opacity, blend mode and fill are pre-configured per appearance. Other attributes apply to all appearances unless varied. Keep neutral shadows for dark and mono. — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- In JSON, only `"appearance": "dark"` and `"appearance": "tinted"` are used as specialization keys in real files. There is no `clear` key, because clear is derived from tinted/mono. — [AssetCatalogTinkerer](https://github.com/insidegui/AssetCatalogTinkerer/blob/main/Resources/AppIconV7.icon/icon.json); [QuickLookVideo](https://github.com/Marginal/QuickLookVideo/blob/main/app/AppIcon.icon/icon.json)
- With zero specializations (the local test file had only a default fill and a white glyph), actool still compiled Dark and Tintable stacks. For Dark it substituted the `system-dark` background. ictool renders of Dark, TintedDark and ClearDark all looked sensible: TintedDark showed a dark squircle with tinted glyph bars. — [local test, Xcode 27.3]
- Compiled appearance names: `UIAppearanceLight`/Any, `UIAppearanceDark`, `ISAppearanceTintable`. — [local test, Xcode 27.3]

### Inferences

- The simplest strategy: a white glyph layer over a colored document fill gives good automatic dark/clear/tinted results. Add `fill-specializations` for `dark` only if the brand color looks wrong on the system-dark background.

### Gaps

- No official description of the exact algorithm behind the automatic dark and mono conversion.

## 4. SVG constraints and pitfalls in Icon Composer

### Takeaway

Use solid-filled, outlined (no `<text>`) SVGs on a 1024 viewBox. Icon Composer's CoreSVG renders gradients, dashed strokes, clipPaths and even Gaussian-blur filters. But `<text>` makes actool warn, and in my test it crashed `ictool`. Apple wants flat shapes; glass, shadow, blur and background belong in Icon Composer.

### Cited Findings

- "Because SVG format doesn't preserve fonts, convert text to outlines." — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md). A forum report shows SVG text rendered in a different (system) font in the built icon — [Apple Developer Forums 799618](https://developer.apple.com/forums/thread/799618)
- actool on an SVG with `<text>`: `warning: SVG contains text. One layer uses an SVG asset that contains text elements. Text should be converted to paths before use in icons.` The build still succeeds. — [local test, Xcode 27.3]
- `ictool --export-image` on the same SVG crashed (exit code 11, SIGSEGV). Removing only the `<text>` element fixed it. — [local test, Xcode 27.3]
- These rendered correctly through ictool (glass off): `linearGradient`, `radialGradient`, `clip-path` with `clipPath`, `stroke` with `stroke-dasharray`, element `opacity`, and `filter` with `feGaussianBlur`. The blur looked cropped to a square filter region. — [local test, Xcode 27.3]
- Apple's guidance: use PNG "whenever using custom gradients, raster images, or any elements or software that can't be expressed through SVG"; "simple background colors and gradients get added directly in Icon Composer". — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- Specular on thin or complex shapes can look "pillowy". The fix is to turn off specular on the group or glass on the layer. — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- An upload pitfall: a group near the canvas edge with "blur" enabled produced an alpha channel in the generated large icon ("Invalid large app icon"). Disabling blur fixed it. — [Apple Developer Forums 795411](https://developer.apple.com/forums/thread/795411)

### Inferences

- Even though CoreSVG renders gradients and strokes, keep SVG layers flat (solid fill, outlined strokes) so `fill` overrides, mono conversion and glass edges work predictably. Strokes become fill-recolorable only after converting them to outlines.
- Don't place a blurred group touching the canvas edge.

### Gaps

- No Apple list of unsupported SVG features. CSS `<style>` blocks, `<use>`, masks (`<mask>`), patterns and embedded `<image>` were not tested.

## 5. Canvas grid, safe areas and App Store icon rules

### Takeaway

Supply full-bleed square art on a 1024 canvas, with no rounded corners and no mask. The background comes from the document `fill`. With a `.icon`, Xcode generates opaque 1024 flats, so the old no-alpha rule is handled for you. A hand-made legacy PNG must still be opaque, 1024×1024, with no alpha channel.

### Cited Findings

- Start from Apple Design Resources templates "that has the latest grid, shape, and canvas size". Icon Composer has a toolbar Grid overlay (Light/Dark). — [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)
- iPhone, iPad and Mac share a 1024px rounded rectangle and a new grid. Watch uses 1088px, which "overshoots our rounded rectangle and uses the same grid". — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- ictool renders are masked: corner pixels are alpha 0 and the center is alpha 1, so the squircle mask is applied at render. The actool flat 1024 renditions are `Opaque: True`. — [local test, Xcode 27.3]
- App Store uploads fail with ITMS-90717 "Invalid App Store Icon … can't be transparent nor contain an alpha channel" when the 1024 icon has alpha. Preview's "uncheck Alpha" export is reported as unreliable, so check with Get Info. — [Apple Developer Forums 86829](https://developer.apple.com/forums/thread/86829); [Apple Developer Forums 795411](https://developer.apple.com/forums/thread/795411)

### Inferences

- Do not use an ictool PNG (it has transparent corners) as an `.appiconset` 1024 image without flattening it onto an opaque square first. Better still, ship only the `.icon`.

### Gaps

- The HIG App icons page did not render through my fetch tool, so I don't have exact keyline circle sizes, grid dimensions or corner-radius values. Get them from the Apple Design Resources iOS 27 / macOS 27 app icon template (Figma/Sketch/Illustrator).

## 6. Command-line rendering and preview of a `.icon`, plus SVG rasterization on macOS

### Takeaway

Use `ictool` inside Icon Composer.app. It renders any platform and rendition to PNG headlessly, including the iOS 26 vs 27 look. For SVG → PNG, the built-in `sips` and `qlmanage` both work on macOS 26. `resvg` and `librsvg` are available from Homebrew.

### Cited Findings

- `ictool` usage (Xcode 27.3), verbatim:
  ```
  ictool input-document --export-image --output-file <output-file-path> --platform <platform> --rendition <rendition> --width <width> --height <height> --scale <scale> [--tint-color <tint-color>] [--tint-strength <tint-strength>] [--design-generation <26 or 27>]
  ```
  Example: `ictool input-document.icon --export-image --output-file output.png --platform iOS --rendition TintedDark --width 1024 --height 1024 --scale 2 --tint-color 0.25 --tint-strength 0.75`. Valid renditions: "Default", "Dark", "TintedLight", "TintedDark", "ClearLight", "ClearDark". `--scale 2` at width 1024 gives a 2048px PNG. — [local test, Xcode 27.3]
  - Path: `/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool`.
  - `icrtool` is internal ("icrtool-should-not-be-invoked-directly").
  - Use absolute paths. With a relative input, actool once resolved against a stale directory.
- Other ways to check output:
  - `xcrun assetutil --info Assets.car` lists the compiled renditions.
  - actool `--warnings --notices --errors` surfaces things like the "SVG contains text" warning.
  - The Xcode project navigator previews a `.icon`, and Icon Composer has an Effects 26/27 comparison toggle.

  — [local test, Xcode 27.3]; [Apple doc](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)

- WWDC25: "you can even export out the images for any marketing or other needs" (GUI export). — [WWDC25-361](https://developer.apple.com/videos/play/wwdc2025/361/)
- Third-party tools: rozd/icon-kit (`iconkit inspect`, `generate`, `ribbon`) — [icon-kit](https://github.com/rozd/icon-kit); UnityIconComposer (copies a `.icon` into generated Xcode projects) — [KevinOttenVR/UnityIconComposer](https://github.com/KevinOttenVR/UnityIconComposer).
- SVG rasterizers on this Mac (macOS 26.7.3):
  - `sips -s format png in.svg --out out.png` worked (1024px, with alpha).
  - `qlmanage -t -s 1024 -o . in.svg` worked (writes `in.svg.png`, with alpha).
  - `rsvg-convert`, `resvg`, `inkscape` and `magick` are not installed. Homebrew offers `resvg` 0.51.0 and `librsvg` 2.63.5.

  — [local test]

### Inferences

- A scriptable pipeline: write SVGs and icon.json → `ictool … --rendition Default/Dark/TintedDark/ClearLight` for a visual check → `xcodebuild` for the real build. For a fallback marketing PNG, rasterize and then flatten onto an opaque background, for example with a small Swift/CoreGraphics script or `resvg` with a full-bleed background rect, and check `sips -g hasAlpha`. Note that `sips` reports `hasAlpha: yes` even for opaque content.

### Gaps

- No open-source renderer reproduces Liquid Glass. Only Apple's `ictool`/actool render it faithfully.
- I didn't verify whether `ictool` output carries a Display P3 profile. The default render reported RGB space, and actool flats are sRGB.

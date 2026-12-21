# App icon design practice for "Spoken: Voice Teleprompter" (iOS, Liquid Glass era, Dec 2026)

Method note: Apple's HIG page was read from its JSON data feed (current change log runs to 28 Oct 2026). WWDC25 sessions 220 and 361 and the WWDC26 group lab 8012 were read from Apple's transcript pages. Competitor icons were pulled at 256 px from the iTunes Search API (`artworkUrl512`) on 21 Dec 2026, tiled into a contact sheet and inspected visually. The icon descriptions below come from that direct inspection, and each one links to the app's App Store page.

## 1. Apple HIG app icon principles (2025–2026 Liquid Glass update)

### Takeaway

Apple wants one simple, bold, centred idea drawn from as few flat vector shapes as possible. It sits on a plain solid or gradient background, with no baked-in effects, because the system adds the glass, highlights and shadows itself. The icon must still read in six appearances (default, dark, clear light/dark, tinted light/dark) and at tiny sizes.

### Cited Findings

- Layer model: iOS, iPadOS, macOS and watchOS icons have "a background layer and one or more foreground layers". These "take on Liquid Glass attributes like specular highlights, refraction, and translucency. These effects automatically adapt with the size of your icon… and can appear differently between system versions." — [HIG: App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- "Prefer clearly defined edges in foreground layers… avoid soft and feathered edges on foreground layer shapes." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- "Vary opacity in foreground layers to increase the sense of depth and liveliness." Apple's tip is to import fully opaque layers and set transparency in Icon Composer. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Background: "Design a background that both stands out and emphasizes foreground content. If you choose a gradient… ensure that it responds well to system lighting effects." Icon Composer supports solid and gradient backgrounds, so custom background images are "unnecessary… in most cases". — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- "Prefer vector graphics (such as SVG or PDF)… Outline artwork and convert text to outline." Use PNG for mesh gradients and raster art. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- If you supply a flat bitmap instead of an Icon Composer file, the system tries to split it into two layers. It applies glass only to "large, simple shapes", and "doesn't automatically apply Liquid Glass effects to smaller, more complex elements… like text and thin lines". — [HIG (format guidance added 28 Oct 2026)](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Shape: provide square, unmasked layers. "Providing layers with pre-defined masking negatively impacts specular highlight effects and makes edges look jagged." "Keep primary content centered." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Simplicity: "Find a concept or element that captures the essence of your app… express it in a simple, unique way with a minimal number of shapes. Prefer a simple background… you don't need to fill the entire icon canvas with content." Fine features "might look busy when rendered with system-provided shadows and highlights". — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- "Consider basing your icon design around filled, overlapping shapes… particularly when paired with transparency and blurring." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Text: "Include text only when it's essential… Text in icons doesn't support accessibility or localization, is often too small to read." A first-letter mnemonic is acceptable. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- "Prefer illustrations to photos and avoid replicating UI components… avoid extremely thin line weights and sharp corners." Don't "replicate standard UI components or use app screenshots". — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- "Don't use replicas of Apple hardware products." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Effects: "Let the system handle blurring and other visual effects… no need to include specular highlights, drop shadows between layers, beveled edges, blurs, glows." Custom effects are static, while the system's effects are dynamic. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Appearances: "Keep your icon's core visual features the same in the default, dark, clear, and tinted appearances." Dark icons are "more subdued, and clear and tinted icons are even more so… A great app icon is visible, legible, and recognizable, regardless of its appearance variant." For dark icons, "avoid excessively bright images. Color backgrounds generally offer the greatest contrast." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Spec: iOS layout 1024×1024 px, layered. Appearances: Default, dark, clear light, clear dark, tinted light, tinted dark. Colour spaces: sRGB, Gray Gamma 2.2, Display P3. The system scales the icon down for Settings, notifications and other places. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- HIG change log: 9 Jun 2025 (layered icons and Liquid Glass), 8 Jun 2026 ("Refined guidance for Liquid Glass"), 28 Oct 2026 (icon format options). — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Colour-blind users: "you wouldn't want to depend on people's ability to be able to see color, to get meaning out of the icon." — [WWDC26 Icon Composer for Beginners Group Lab (8012)](https://developer.apple.com/videos/play/wwdc2026/8012/)

### Inferences

- The guidance favours one bold glyph with 2–3 foreground shapes over a light-to-dark gradient or solid background. A "screenshot of the teleprompter UI" icon would break both the "don't replicate UI" rule and the "minimal shapes" rule.
- Thin underline-style focus markers and text-like lines are the exact case the system won't glass well ("text and thin lines"). Any marker or line motif needs thick, rounded strokes.

### Gaps

- The HIG gives no point-size rule for small-size legibility. The only advice is "look at it small and on device" (see section 2). No official minimum stroke width was found.

## 2. WWDC25/WWDC26 guidance on designing layers (sessions 220, 361 and WWDC26 lab 8012)

### Takeaway

Draw flat, opaque, bold vector shapes, one colour per layer, at full 1024 canvas, with no mask and no effects. Put the background in Icon Composer. Use groups (up to 4) to control glass. In iOS 27 Apple reduced translucency and sharpened specular highlights, so icons need checking in the new renderer and in the iOS 26 back-deploy preview.

### Cited Findings

- WWDC25 "Say hello to the new look of app icons" (220): the new grid is "simpler and more evenly spaced" with "a rounder corner radius", and circular artwork gets "more breathing room". — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- 220: "Realistic 3D objects and perspectives… can compete with the material qualities." Prefer a frontal, flatter view: "we let the material add nuance to the artwork." — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- 220: "By reducing the amount of overlapping, we now allow for the intersections and reflective edges of our material to really shine." Also recommends "pairing back any built-in static effects" (drop shadows, bevels). — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- 220: "Ideally, sharp edges and thin lines should be avoided." Use "bolder line weights as it will preserve details at a smaller scale." Rounder corners let light travel along edges (as in the Settings gears). — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- 220: "softer light-to-dark gradients harmonize best with the direction of light." Use the "System Light and System Dark gradient… instead of pure white or black backgrounds". Apple also recommends "leaning more into colored backgrounds, so that there is a nicer distinction when switching between modes." — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- 220 examples: Messages is a single foreground bubble with translucency and a subtle shadow. Podcasts moved from stencil style to stacked shapes. Home has fewer layers and no baked-in effects. Chess went from 3D to flat frontal. — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- WWDC25 "Create icons with Icon Composer" (361): export SVG for flat vector art and PNG for custom gradients or raster. "Each layer represents a step in Z depth." "Splitting different colors out by layers will give you the most control." Groups: default one, "up to four". — [WWDC25 361](https://developer.apple.com/videos/play/wwdc2025/361/)
- 361: "Still my source art down to its graphic essence, so that it's flat, opaque, and easy to control later." Never include the rounded-rect mask. Simple backgrounds are added in Icon Composer, not exported. Convert text to outlines, since SVG doesn't keep fonts. Export at full canvas size so layers drop into position. — [WWDC25 361](https://developer.apple.com/videos/play/wwdc2025/361/)
- 361, mono/tinted: "Setting at least one element of your icon to be white, usually the most prominent or recognizable part… the other colors can be mapped to tones of gray." In dark mode, check that a coloured element doesn't get "lost against black" (the Dictionary bookmark example). — [WWDC25 361](https://developer.apple.com/videos/play/wwdc2025/361/)
- 361: use neutral shadows by default and try chromatic shadows for colour on white. Turn off specular for "pillowy" narrow areas. Preview "up close and down small" against wallpapers. — [WWDC25 361](https://developer.apple.com/videos/play/wwdc2025/361/)
- WWDC26 lab 8012 (iOS 27): "we reduced the use of translucency… that part doesn't happen automatically. So that's something that you'll want to review with your icon." — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- 8012: the new specular treatment is "a lot sharper and a lot crisper". Specular "inside… looks really great when you have the foreground that's darker than the background, and outside is best when you have a background that's darker than the foreground." — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- 8012, most common mistake is complexity: "think in terms of… simple and elegant geometries, not… complex fine details." Glass is "sensitive to the number of shapes… how big they are and how they overlap." "Look at the icon at its smallest size… review your icon when it's small and on device." Practical test: put it in a Home Screen folder, take the phone outside in daylight, and compare it with dozens of other icons. — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- 8012, mono annotation: there is a single mono mode for clear and all tinted modes. "Maximize the dynamic range… dark darks… bright highlights." Keep at least one foreground element white or near-white. Clear-mode glass doesn't respond to the transparency slider. — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- 8012: Icon Composer now has "ring shadows", refraction controls (height/strength, inverse), and a preview of how the icon back-deploys to OS 26. The `.icon` file goes next to the Swift files, not in the asset catalog. Remove the old asset-catalog AppIcon. — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- MacRumors (iOS 27 beta 1): icons now get multiple distinct glass layers, "more visual separation between layers, resulting in sharper edges", glass as "a refined finish rather than a dominant overlay". The gyroscope-driven shimmer "appears to have been removed entirely" in beta 1. — [MacRumors, 16 Jun 2026](https://macrumors.com/2026/06/16/ios-27-revamps-app-icons) (beta-era press report; final behaviour may differ)

### Inferences

- A good SVG plan for Icon Composer: a background set in Icon Composer (gradient), plus 2–3 foreground SVG layers in at most 2 groups. Example: group 1 holds the "script lines"; group 2 holds the single accent element (the focus marker or highlighted word). This lets the accent get its own glass, shadow and dark-mode fill.
- iOS 27 rewards a design whose meaning survives with translucency turned down, i.e. one that depends on shape, not on see-through effects.

### Gaps

- I didn't find a full official transcript of a main WWDC26 design session on icons (only lab 8012 and press coverage). Final iOS 27 shipping behaviour of the specular and shimmer was not confirmed from Apple release notes.

## 3. Competitor icon survey (teleprompter + voice/speech apps)

### Takeaway

The category is crowded with four clichés: (a) document or page with text lines, (b) video camera with script, (c) microphone or record dot, and (d) waveform/bars. Orange and blue dominate the teleprompter apps, and black dominates the voice apps. Nobody shows the product's real differentiator: one highlighted word or line being followed. That is the open space.

### Cited Findings (descriptions from direct inspection of App Store artwork, 21 Dec 2026)

Teleprompters:

- PromptSmart Pro: white document with black text lines and one orange top line on an orange background, with a "PRO" corner ribbon. — [App Store](https://apps.apple.com/us/app/promptsmart-pro-teleprompter/id894811756)
- PromptSmart+: same document motif on a muted purple background, with a purple "+". — [App Store](https://apps.apple.com/us/app/promptsmart/id1526733375)
- Teleprompter Premium: white line-art video camera with a scrolling script inside it, on navy blue. — [App Store](https://apps.apple.com/us/app/teleprompter-premium/id6772535254)
- Teleprompter Pro: rounded pill-shaped "text lines" in light blue on blue, with a white play triangle at left. — [App Store](https://apps.apple.com/us/app/teleprompter-pro/id941070561)
- BIGVU: white abstract double-loop mark on a magenta-to-blue radial glow over near-black. — [App Store](https://apps.apple.com/us/app/bigvu-teleprompter-captions-ai/id1124958568)
- Teleprompter.com: dark graphite tile filled with grid-like beige dashes (text). One gold row is highlighted, with a gold play caret at the left. This is the closest to "highlighted line being read". — [App Store](https://apps.apple.com/us/app/teleprompter-com/id1420515755)
- VoicePrompter: gold microphone plus a white "P" ring on black. — [App Store](https://apps.apple.com/us/app/voiceprompter-teleprompter/id6758573080)
- Cue: Teleprompter + Captions: white open "C" ring with a red record dot on black. — [App Store](https://apps.apple.com/us/app/cue-teleprompter-captions/id6795992585)
- Cue: Teleprompter for Creators: 3D orange paper scroll on off-white. — [App Store](https://apps.apple.com/us/app/cue-teleprompter-for-creators/id6762567822)
- Speakflow: Teleprompter (search result; not confirmed to be the speakflow.com product): two white speech bubbles that form an "S" on a pink-to-orange diagonal gradient. — [App Store](https://apps.apple.com/us/app/speakflow-teleprompter/id6760727779)
- Parrot Teleprompter: multicolour parrot line illustration on orange. — [App Store](https://apps.apple.com/us/app/parrot-teleprompter/id1010384663)
- Elegant Teleprompter for Video: glossy 3D blue device with text pills and a red record button, on light blue. — [App Store](https://apps.apple.com/us/app/elegant-teleprompter-for-video/id6759238471)
- Glide – Teleprompter for Video: black geometric camera/"G" mark on neon lime. — [App Store](https://apps.apple.com/us/app/glide-teleprompter-for-video/id6756239678)
- Teleprompter – Voice Scroll: orange play triangle plus three orange rounded lines on black. — [App Store](https://apps.apple.com/us/app/teleprompter-voice-scroll/id6823641016)

Voice/speech:

- Apple Voice Memos: red and white waveform bars with a blue playhead on dark graphite. — [App Store](https://apps.apple.com/us/app/voice-memos/id1069512134)
- Otter: blue "O" plus bars (wordmark-as-waveform) on white. — [App Store](https://apps.apple.com/us/app/otter-transcribe-voice-notes/id1276437113)
- Whisper Transcription (MacWhisper itself is sold outside the App Store, so it wasn't surveyed): realistic studio microphone on blue. — [App Store](https://apps.apple.com/us/app/whisper-transcription/id1668083311)
- Wispr Flow: white vertical bars of different heights on black. — [App Store](https://apps.apple.com/us/app/wispr-flow/id6497229487)
- Just Press Record: big white ring with a red record dot on coral red. — [App Store](https://apps.apple.com/us/app/just-press-record/id1033342465)
- SpeakNotes: glossy 3D blue-purple speech-bubble swirl with sparkles on lavender ("AI" look). — [App Store](https://apps.apple.com/us/app/speaknotes-ai-lecture-notes/id6449847831)

Apps whose names overlap with "Spoken" (important for distinctiveness):

- "Spoken: Language practice": bold blue-to-violet gradient letter "S" on white. — [App Store](https://apps.apple.com/us/app/spoken-language-practice/id6599847742)
- "Spoken – Tap to Talk AAC": thin teal bracket with coral sound arcs on cream. — [App Store](https://apps.apple.com/us/app/spoken-tap-to-talk-aac/id1034487817)
- "Spokenly: AI Voice Keyboard": white looping wave line on black. — [App Store](https://apps.apple.com/us/app/spokenly-ai-voice-keyboard/id6740315592)
- "Live Voice Translator: Spoken": two glossy speech bubbles with bars on red. — [App Store](https://apps.apple.com/us/app/live-voice-translator-spoken/id6755172546)

### Inferences

- Clichés to avoid: microphone (5 of 20 apps use a mic or record dot), waveform bars (4), camera/record (4), plain document with lines (3+), and speech bubbles (3).
- A **purple "S" letter mark would directly collide** with "Spoken: Language practice", which already uses a blue-violet gradient "S" and shares the name. Choosing the violet accent and an "S" together is the riskiest combination.
- Teleprompter.com already owns "dark tile with one highlighted gold row of text dashes". A "lines with one highlighted line" concept must differ clearly: fewer, bolder lines, a word-level highlight rather than a whole row, a different colour, and no play caret.
- Black backgrounds are common among voice apps (Wispr Flow, Spokenly, Cue, VoicePrompter, Voice Scroll). A coloured background would stand out more, and Apple recommends it anyway (section 2).

### Gaps

- No App Store listing was found for the real "Speakflow" (speakflow.com) or "Glide" brands with certainty. The listings surveyed may be same-named apps from other developers. PromptSmart and Teleprompter.com icons may change seasonally. Descriptions reflect the 21 Dec 2026 artwork only.

## 4. Motif options for "follows your voice through a script"

### Takeaway

The best fit, both distinctive and on-brand, is **a few thick, rounded script lines where one short word-segment is lit or "caught" by the voice**. It mirrors the app's real UI (spoken words dim, current word marked) without copying it. A sound wave turning into text is clever, but it is too detailed at small sizes and drifts into the waveform cliché.

### Cited Findings (evidence that bears on each option)

- Apple: use one essential concept, a minimal number of shapes, bold line weights, no thin lines or sharp corners, and don't replicate UI. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons); [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- Glass is applied well to "large, simple shapes", not to "text and thin lines". — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Apple's own Messages icon is one bold foreground shape with translucency, and Podcasts uses stacked shapes. Both show the "one hero shape plus depth" idiom. — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- Letter mnemonics are allowed ("the first letter of your app's name"). — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Meaning must not depend on colour alone (colour-blind users). — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- Competitor overlap: see section 3 (Teleprompter.com highlighted row; Spoken: Language practice purple "S"; many waveforms and mics).

### Inferences (option analysis)

1. **Script lines plus one lit word (recommended).** Draw 3–4 thick rounded bars (stroke about 70–90 px on the 1024 canvas). The upper bars are dimmed (already "spoken"), and one short bar segment in the middle line is bright, or has a glass "lens/pill" over it. _Pros:_ tells the product story (your voice moves the highlight), matches the app UI, and has 2 groups that map cleanly to Icon Composer (lines plus accent). Mono/tint works: the accent is white and the lines are grey. _Cons:_ close to Teleprompter.com's highlighted row. Avoid that by using far fewer bars, a word-length highlight rather than a full row, and a coloured background, not black.
2. **Reading-line / focus marker.** A bold horizontal "now" bar or caret across faint lines. _Pros:_ simple. _Cons:_ a lone bar reads as a "minus" or slider at 29 pt. A play-caret version duplicates Teleprompter Pro and Voice Scroll.
3. **Sound wave flowing into text lines.** Bars on the left turn into horizontal lines on the right. _Pros:_ tells the full story. _Cons:_ many small shapes, so it fails the "complexity" warning in 8012 and the small-size test. It also leans on the waveform cliché (Voice Memos, Wispr Flow, Otter, Spokenly).
4. **Quotation / speech mark.** One bold glass quote mark. _Pros:_ very simple, glass-friendly, recognisable. _Cons:_ generic. Speech bubbles are already used by Speakflow, SpeakNotes and Live Voice Translator: Spoken. It says "quotes" more than "teleprompter".
5. **Abstract "S" made of lines.** _Pros:_ brand mnemonic. _Cons:_ collides with "Spoken: Language practice" (purple gradient "S") and Speakflow (bubble "S"). Stacked lines bent into an S create thin gaps that blur at small sizes.
6. **Hybrid of 1 and 4**: script lines inside a soft speech-mark silhouette. It's more ownable but adds shapes. Only consider it if it survives the folder/daylight test.

### Gaps

- No user-testing data on which motif reads best for teleprompters; the ranking above is reasoned from Apple guidance and the competitor survey.

## 5. Colour trends under Liquid Glass and contrast

### Takeaway

Apple recommends coloured backgrounds with soft light-to-dark gradients over pure black or white, plus a white or near-white hero element for tint and mono modes. For Spoken, a deep violet-to-indigo gradient with a white or very light lit word fits the app's accent. A graphite background would match the UI, but it would blend in with the many black voice apps and with dark mode.

### Cited Findings

- Apple: use "softer light-to-dark gradients", use the System Light and Dark gradients instead of pure white or black, and lean "more into colored backgrounds" for a clearer distinction between modes. — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- For dark icons, "avoid excessively bright images. Color backgrounds generally offer the greatest contrast in dark icons." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- In tinted modes, keep at least one foreground part white or near-white. Watch luminance if you supply your own gradient background. — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)
- Apple's Photos redesign used "more vibrant colors" with chromatic shadows. — [WWDC25 220](https://developer.apple.com/videos/play/wwdc2025/220/)
- Trade-blog view (lower authority): gradients are the most visible style among top-charting apps. Restrained analogous pairs (for example purple to blue) are advised over clashing complementary pairs that turn muddy when small. — [ManyPixels, icon trends 2026](https://www.manypixels.co/blog/post/the-key-trends-in-icon-design-in-2022). Gloss, chrome and holographic gradients are returning. — [Produkto](https://produkto.io/blog/icon-design-trends)
- Press reception: iOS 26 icons were criticised as blurry and over-refracted. TechRadar called the uniform glass "inaccessible" and said clear icons were hard to find. — [TechRadar](https://www.techradar.com/phones/iphone/im-a-huge-ios-26-fan-but-liquid-glass-has-totally-ruined-one-of-the-iphones-most-important-features). iOS 27 responded with higher contrast and less translucency. — [MacRumors](https://macrumors.com/2026/06/16/ios-27-revamps-app-icons)
- Supported colour spaces include Display P3, so vivid violets are available. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)

### Inferences

- Suggested palette: a background gradient from deep violet (top, lighter) to indigo or near-graphite violet (bottom, darker). Dim lines in a light lavender at reduced opacity, with the lit word in white. White on deep violet gives high contrast, and the mono annotation maps the lit word to white and the lines to mid-grey.
- Avoid a near-black background. It matches the app's own UI but collides with the black-tile voice apps, and Apple advises against pure black.
- Check dark mode so the violet doesn't go muddy. The specular setting probably needs "outside" if the background is darker than the foreground (per 8012).

### Gaps

- No quantitative study of colour use across 2026 top-chart icons was found. Trend claims come from marketing blogs and are flagged as such.

## 6. App Store rejection and quality issues with icons

### Takeaway

The real risks are: Apple-like imagery (hardware, SF Symbols, Apple app look-alikes), similarity to another developer's icon or name, a mismatch between icon variants or the App Store icon, and the long-running alpha-channel validation error that Icon Composer files have triggered.

### Cited Findings

- 2.3.8: icons must suit a 4+ rating, and the app name and icons (small, large, Watch, alternate) must be "similar to avoid creating confusion." — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 2.3.9: "You are responsible for securing the rights to use all materials in your app icons." — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 4.1(a)–(c): no copycats, and you "cannot use another developer's icon, brand, or product name in your app's icon or name, without approval." — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 5.2.5: "Don't create an app that appears confusingly similar to an existing Apple product, interface… app." — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- HIG: "Don't use replicas of Apple hardware products." — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- SF Symbols: the terms prohibit "using symbols — or images that are confusingly similar — in app icons, logos, or any other trademarked use." — [HIG: SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols). A developer reports a 5.2.5 rejection for iPhone imagery in an app icon. — [Apple Developer Forums 129822](https://developer.apple.com/forums/thread/129822)
- Alternate icons need their own dark, clear and tinted variants and are subject to review. — [HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- ITMS-90717 "Invalid large app icon… can't be transparent or contain an alpha channel" has hit Icon Composer `.icon` files. Reported triggers: a layer larger than the canvas, and a blur-enabled group near the canvas edge. Reported workarounds: disable blur, find the bad layer by hiding layers one at a time, or flatten the icon. Reports continued into Xcode 26.2 and Icon Composer 1.2. — [Apple Developer Forums 795411](https://developer.apple.com/forums/thread/795411); [Forums 798597](https://developer.apple.com/forums/thread/798597)
- Xcode setup: put the `.icon` file next to the Swift sources (not in the asset catalog), make the app icon name match the file, and remove the old asset-catalog icon. — [WWDC26 8012](https://developer.apple.com/videos/play/wwdc2026/8012/)

### Inferences

- Don't draw a microphone that looks like the SF Symbol `mic.fill`, or an iPhone outline. Both cause trouble under the SF Symbols terms and 5.2.5, and the mic is a cliché anyway.
- Don't mimic Voice Memos (waveform with a playhead on graphite) or Notes/Pages-style document icons (5.2.5 look-alike risk).
- Keep the icon free of text. "Spoken" as a word would fail at small sizes and adds nothing next to the label.
- Keep each SVG layer inside the 1024 canvas, and avoid blur on edge-touching groups, to reduce the ITMS-90717 risk. Do a TestFlight upload early to catch it.

### Gaps

- I couldn't confirm whether Apple has fixed ITMS-90717 for `.icon` files as of Xcode 27 / Dec 2026. The forum threads I found end around Xcode 26.2. The current SF Symbols license PDF wasn't fetched; the quote is from the HIG summary of it.

# SwiftUI animation and motion APIs and best practices (iOS 26/27, as of December 2026)

App context for the report writer: "Spoken: Voice Teleprompter", iOS 27 minimum. The script is a TextKit 1 `UITextView` in a `UIViewRepresentable`, with a focus marker (rounded rect) moving between words and self-driven auto-scroll. SwiftUI controls around it: status pill, mic button with voice-level ring, section buttons, sheets, library list. Speech updates arrive several times per second.

Because the app targets iOS 27, every API below (iOS 17, 18 and 26 ones included) is available. The minimum version is still marked so the writer can tell old features from new ones.

## Springs: which to use, how Apple says to choose, and interruptibility

### Takeaway
Use springs everywhere. Pick a duration first, then add bounce only for playful or end-of-gesture motion: 0 by default, about 0.15–0.3 when it should feel physical, and rarely above about 0.4. SwiftUI springs keep their velocity when retargeted, so a word marker that gets a new target mid-flight bends smoothly instead of restarting. That fits a marker driven by frequent speech updates.

### Cited Findings
- Springs take "just 2 parameters: duration and bounce", now used across Apple's design and engineering. Duration is a *perceptual* duration chosen to stay predictable while other parameters change (iOS 17+) — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Bounce runs from -1.0 to 1.0. Above 0 overshoots. 0 is smooth with a long tail. Negative is flatter — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Apple's default advice: "When you're not sure, use a spring with bounce 0 … a great general purpose spring that's the most versatile." Add bounce to feel playful or physical, "like if it's going to be used at the end of a gesture." About 15% bounce gives a brisk tail, about 30% is noticeably bouncy, and "be cautious about using values higher than around 0.4" for UI elements — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Tuning order: choose duration for pacing, then bounce for character. Match the app's personality ("serious or playful? relaxed or fast-paced?") — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Presets: `.snappy`, `.snappy(duration: 0.4)` and `.snappy(extraBounce: 0.1)` are "based on spring values that are used in iOS". The session does not publish the preset values. `.smooth` and `.bouncy` are the sibling presets — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/); `.smooth` used in Apple's sample code — [Unifying your app's animations](https://developer.apple.com/documentation/swiftui/unifying-your-app-s-animations.md)
- `withAnimation` defaults to a spring since iOS 17. `Animation.spring(duration:bounce:blendDuration:)` and the `Spring` struct were added in June 2023 (iOS 17), "standardized across all Apple frameworks" — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- The same spring exists in UIKit, `UIView.animate(duration: 0.6, bounce: 0.2)`, and in Core Animation, `CASpringAnimation(perceptualDuration:bounce:)` — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- The `Spring` model gives `mass/stiffness/damping`, `Spring(mass:stiffness:damping:)`, `value(target:time:)` and `velocity(target:time:)`. The conversion is stiffness = (2π/duration)², damping = 1 − 4π·bounce/duration for bounce ≥ 0 — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Interruptibility: "a spring animation uses the velocity it had when it was retargeted as the initial velocity towards its new destination". SwiftUI "will now automatically track velocities any time a gesture is changing properties" — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- `Transaction.tracksVelocity` and `DragGesture.Value.velocity` (iOS 17) make gesture-to-animation handoff continuous — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- Don't wait for the *settling* duration in user-facing logic. Completion handlers use the perceptual duration — [WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)
- Retargeting example: start `.spring(duration: 1.0)`, then 0.5 s later call `withAnimation(.spring)` to a new target, and it "carr[ies] the animation forward with continuous velocity". The same works for `UIView.animate(.spring)` — [Unifying your app's animations](https://developer.apple.com/documentation/swiftui/unifying-your-app-s-animations.md)
- During a gesture, each `.changed` event uses `.interactiveSpring`, which retargets the previous one. The final `.spring` on `.ended` inherits the accumulated velocity, so you don't compute the initial velocity yourself — [WWDC24 Enhance your UI animations and transitions](https://developer.apple.com/videos/play/wwdc2024/10145/)

### Inferences
- Focus marker between words: a bounce-0 spring (`.smooth` or `.spring(duration: ~0.2–0.3)`) suits a reading aid that updates often. Bounce would add an overshoot to every word, which goes against "avoid adding motion to UI interactions that occur frequently" (HIG, below). Retargeting keeps velocity continuous when the next word arrives mid-flight.
- Use `.snappy` for taps (mic button, section buttons) and small `extraBounce` only for one-off moments (start of a session, finishing a script).

### Gaps
- Apple does not publish the exact duration and bounce values behind `.smooth`, `.snappy` and `.bouncy` in the sources read. From memory and not verified: defaults of about 0.5 s with bounce 0, 0.15 and 0.3. Check the Xcode header or Quick Help before relying on this.

## PhaseAnimator, KeyframeAnimator, completion, Transaction, CustomAnimation, contentTransition, matched geometry and navigation transitions

### Takeaway
Since iOS 17, SwiftUI has a full toolkit for multi-step animation (`PhaseAnimator`, `KeyframeAnimator`/`Keyframes`), completion callbacks, scoped transactions and fully custom curves (`CustomAnimation`, `UnitCurve`). Since iOS 18 it has zoom navigation transitions, custom `Transition` types and scoped `transaction(_:body:)`. iOS 27 adds a `crossFade` sheet transition.

### Cited Findings
- iOS 17 (June 2023): `withAnimation(_:completionCriteria:_:completion:)`, the `CustomAnimation` protocol, `PhaseAnimator`, the `Keyframes` protocol (keyframe animation), custom `TransactionKey`, `UnitCurve` for custom curves, and spring(duration:bounce:) — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- Keyframe types seen in practitioner code: `KeyframeTrack`, `SpringKeyframe`, `CubicKeyframe`, `LinearKeyframe`, `MoveKeyframe`. Apple's WWDC24 session drives shader time with `keyframeAnimator(initialValue:trigger:)` plus `MoveKeyframe` and `LinearKeyframe` — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/); [Nathan Fennel 2026](https://nathanfennel.com/blog/swiftui-animation-techniques-2026)
- Scoped transaction (iOS 17+): `content.transaction { t in if !t.disablesAnimations { t.animation = .linear(duration: 0.9) } } body: { view in view.textRenderer(renderer) }`. Apple's sample applies an animation to only part of a modifier chain and respects `disablesAnimations` — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)
- Custom transitions (iOS 17+ `Transition` protocol): implement `body(content:phase:)` with `TransitionPhase` (`isIdentity`, `.willAppear`, `.didDisappear`). `TransitionProperties(hasMotion: true)` declares that a transition moves things. Apple: a transition should fit its context and not feel "tacked on" — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)
- Zoom transition (iOS 18): source `.matchedTransitionSource(id:in:)`, destination `.zoom(sourceID:in:)`. Works for `NavigationLink`, `sheet` and `fullScreenCover`. It is continuously interactive, so the user can grab the view mid-transition — [WWDC24 Enhance your UI animations and transitions](https://developer.apple.com/videos/play/wwdc2024/10145/)
  - **Naming conflict:** the WWDC24 video transcript uses `navigationTransitionStyle(_:)` (beta-era name), but Apple's current updates page lists the shipped modifier as `navigationTransition(_:)` — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md). Use `navigationTransition(.zoom(sourceID:in:))`.
- UIKit zoom: `vc.preferredTransition = .zoom { context in … }`. Capture a stable model ID, not the view, because the closure runs on both zoom-in and zoom-out. Don't guard `push` against running transitions. Reset transition state in `viewDidAppear`/`viewDidDisappear` — [WWDC24 Enhance your UI animations and transitions](https://developer.apple.com/videos/play/wwdc2024/10145/)
- **iOS 27 (June 2026):** `NavigationTransition.crossFade` "to have a sheet appear by fading in over content" — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md). Custom presentation transitions are still not supported — [swiftuisnippets, WWDC26 presentation transitions](https://swiftuisnippets.wordpress.com/2026/06/10/wwdc26-the-evolution-of-presentation-transitions-in-swiftui/)
- `matchedGeometryEffect` is still the in-hierarchy shared-element tool. Liquid Glass morphing reuses the idea with `glassEffectID` (next section) — [glassEffectID docs](https://developer.apple.com/documentation/swiftui/view/glasseffectid(_:in:).md)

### Inferences
- Library → script: `navigationTransition(.zoom(sourceID: script.id, in: ns))` with `matchedTransitionSource` on the library row gives a native, interruptible zoom for little code. Under Reduce Motion, iOS 27's `.crossFade` is a ready-made dissolve for sheets.
- Mic start: a `PhaseAnimator` or `KeyframeAnimator` with a `trigger:` is better than chained `DispatchQueue.asyncAfter` for a one-shot "listening started" flourish.

### Gaps
- `.contentTransition(.numericText(value:))`, `.contentTransition(.interpolate)` and `.contentTransition(.symbolEffect(.replace))`: well known (numericText iOS 16/17), but not re-verified this session. Useful for a word counter or elapsed-time label in the status pill.
- `animation(_:body:)` (iOS 17 scoped animation modifier) was not re-verified this session. Likewise the exact `CustomAnimation` requirements (`animate(value:time:context:)`, `velocity`, `shouldMerge`).

## Scroll effects, visualEffect, scroll geometry, TextRenderer, MeshGradient, shaders

### Takeaway
`scrollTransition` and `visualEffect` give cheap, geometry-driven effects for SwiftUI scroll views such as the library list. `TextRenderer` (iOS 18) allows per-line and per-glyph text animation, but only for SwiftUI `Text`, so it does not apply to the UIKit script view. Use `onScrollGeometryChange` sparingly and map it to coarse values. Shaders and `MeshGradient` are GPU effects best kept to decorative, rarely-changing surfaces.

### Cited Findings
- `scrollTransition(axis:)` (iOS 17) gives `content` plus a `phase`. Use `phase.value` (−1…1) and `phase.isIdentity` — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/); added June 2023 — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- `visualEffect { content, proxy in … }` (iOS 17) reads geometry such as `proxy.frame(in: .global)`. Apple calls it "a performant way" to vary visuals with position and size, well suited to scroll views. Suitable properties: offset, scale, opacity, blur, rotation, brightness, saturation, hue — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)
- iOS 18 scrolling: `scrollPosition(_:anchor:)` with `ScrollPosition` (scroll to view/offset/edge), `onScrollVisibilityChange(threshold:_:)`, `onScrollPhaseChange(_:)` with old and new values — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- `onScrollGeometryChange(for:of:action:)` (iOS 18) — [Apple docs](https://developer.apple.com/tutorials/data/documentation/swiftui/view/onscrollgeometrychange(for:of:action:).md). A developer reports that writing `contentOffset` into `@State` on every change "results in bad scrolling performance" — [Apple Developer Forums](https://developer.apple.com/forums/thread/761172). The common fix maps the geometry to a `Bool` or other coarse value so the action fires only when it crosses a threshold — [Level Up](https://levelup.gitconnected.com/swiftui-scrollview-check-item-visibility-and-load-more-if-needed-c9c48a6f6cf8); [Donny Wals stretchy header](https://donnywals.com/building-a-stretchy-header-view-with-swiftui-on-ios-18)
- iOS 26: `scrollEdgeEffectStyle(_:for:)` and `backgroundExtensionEffect()`. iOS 27: `toolbarMinimizationBehavior(_:for:)` hides bars on scroll — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md); [WWDC26 What's new in SwiftUI notes](https://github.com/ivan-magda/wwdc26-notes/blob/main/sessions/269-what-s-new-swiftui/transcript.md)
- `TextRenderer` (iOS 18): `draw(layout: Text.Layout, in context: inout GraphicsContext)`. The layout is lines → runs → `RunSlice` (glyph). Make it `Animatable` by forwarding `animatableData` to `elapsedTime`. Mark words with `TextAttribute` + `.customAttribute(...)` and check `run[MyAttr.self]`. Use `context.draw(slice, options: .disablesSubpixelQuantization)` to avoid jitter while a spring settles. Helpers: `flattenedRuns`, `flattenedRunSlices` — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)
- Apple's TextRenderer advice: per-line animation depends on line count, which changes with locale and Dynamic Type, so prefer per-glyph or per-word. Animating every glyph the same way "reduced emphasis", so reserve the effect for key words — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)
- `MeshGradient(width:height:points:colors:)` (iOS 18). Points are `SIMD2<Float>` in 0…1. It can animate to signal a change — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)
- Shaders (iOS 17): `ShaderLibrary.Name(...)` with `[[ stitchable ]]` Metal functions, applied via `colorEffect`, `distortionEffect` and `layerEffect(_:maxSampleOffset:isEnabled:)`. Layer effects are a superset of the others. Shaders run per pixel on the GPU and have no notion of time, so drive time from SwiftUI (keyframes or `TimelineView`) — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/). `Shader.compile(as:)` (iOS 18) precompiles shaders to avoid a first-use hitch — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- iOS 27 "layer shaders, timeline-driven animation, alignment guides during transitions" appear only in one practitioner post with no code. Its example uses `TimelineView(.animation(minimumInterval:))`, which predates iOS 27. **Treat as unverified** — [Nathan Fennel 2026](https://nathanfennel.com/blog/swiftui-animation-techniques-2026); not present in Apple's June 2026 updates list — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)

### Inferences
- TextRenderer could animate a SwiftUI `Text` preview, for example the next-section title or a rehearsal summary. Moving the live script from `UITextView` to `TextRenderer` would mean rebuilding word hit-testing and long-text scrolling in SwiftUI. Not recommended for the main view.
- MeshGradient: a slow, low-contrast background that shifts gently on state changes (idle → listening) is on trend. Pause it under Reduce Motion and Low Power Mode.
- Voice-level ring: drive a single `scaleEffect`/`trim`, or a cheap `colorEffect` shader, from a throttled level value. Don't rebuild a view tree per audio buffer.

### Gaps
- No Apple per-shader performance budget was found.
- `.drawingGroup()` advice (rasterizes to Metal; hurts if content changes during animation) comes only from a practitioner — [Nathan Fennel 2026](https://nathanfennel.com/blog/swiftui-animation-techniques-2026).

## SF Symbols effects, Liquid Glass morphing, sensoryFeedback, and what's new in iOS 26 and iOS 27

### Takeaway
iOS 26 (WWDC25) was the big motion release: Liquid Glass (`glassEffect`, `GlassEffectContainer`, `glassEffectID` morphing), SF Symbols 7 Draw On/Off, and the `@Animatable` macro. iOS 27 (WWDC26) adds little animation API. It has `NavigationTransition.crossFade` for sheets, a system-animated drag reorder (`reorderable()`/`reorderContainer`), an updated Liquid Glass look applied automatically, and interactive custom glass.

### Cited Findings
- **`@Animatable` macro** (June 2025, iOS 26 per Apple's update list): "have SwiftUI synthesize custom animatable data properties" — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md). It synthesizes the `Animatable` conformance on a struct, class or enum. `@AnimatableIgnored` excludes properties — [Apple Animatable() docs](https://developer.apple.com/documentation/swiftui/animatable().md); [Axiom ref](https://charleswiltgen.github.io/Axiom/reference/swiftui-animation-ref). One community page claims it back-deploys to iOS 13. This is unverified and doesn't matter for an iOS 27 app — [skills.sh](https://skills.sh/fotescodev/ios-agent-skills/axiom-swiftui-animation-ref)
- **Liquid Glass (iOS 26):** `glassEffect(_:in:)`, `.buttonStyle(.glass)`, `ToolbarSpacer` — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md). Morphing needs the elements in one `GlassEffectContainer`, each with `glassEffectID(_:in:)` on a shared `@Namespace`, and an animated state change — [Apple glassEffectID docs](https://developer.apple.com/documentation/swiftui/view/glasseffectid(_:in:).md); [Create with Swift](https://www.createwithswift.com/morphing-glass-effect-elements-into-one-another-with-glasseffectid/). The container's `spacing` sets how close shapes must be to blend. `glassEffectTransition` changes the default matched-geometry transition — [gitconnected](https://levelup.gitconnected.com/swiftui-liquid-glass-from-basic-to-a-little-advance-cdef4e4c5b90). The UIKit equivalent is `UIGlassContainerEffect` (forum answer) — [Apple Developer Forums](https://developer.apple.com/forums/thread/791540)
- HIG: Liquid Glass motion "responds to direct touch interaction with greater emphasis" and is subdued with a trackpad. System components adapt motion to accessibility settings on their own — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- **iOS 27 Liquid Glass:** the updated look applies automatically when built with the 2027 SDK, and a system slider adjusts the tint. Custom glass elements can be marked *interactive* so they respond more fluidly to taps — [WWDC26 What's new in SwiftUI notes](https://github.com/ivan-magda/wwdc26-notes/blob/main/sessions/269-what-s-new-swiftui/transcript.md)
- **iOS 27 reorder:** `reorderable()` on `DynamicViewContent` and `reorderContainer(for:isEnabled:move:)`. SwiftUI runs the drag and its animation in lists, stacks, grids and custom layouts — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- **iOS 27 `@State` macro:** class objects are initialized once (back-deployed to iOS 17). `ContentBuilder` improves type-checking — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- **SF Symbols 7 Draw On/Off (iOS 26):** `DrawOnSymbolEffect` availability iOS 26.0+. Options `.byLayer`, `.wholeSymbol`, `.individually`. Conforms to `TransitionSymbolEffect` and `IndefiniteSymbolEffect` — [Apple DrawOnSymbolEffect](https://developer.apple.com/documentation/symbols/drawonsymboleffect.md); `SymbolEffect.drawOff` — [Apple docs](https://developer.apple.com/documentation/symbols/symboleffect/drawoff.md). Draw is "inspired by the calligraphic movement of handwriting". Draw Off can reverse. Magic Replace uses Draw Off for the outgoing symbol and Draw On for the incoming one — [WWDC25 What's new in SF Symbols 7](https://developer.apple.com/videos/play/wwdc2025/337/). SwiftUI usage: `.symbolEffect(.drawOn, isActive: flag)` — [Axiom SF Symbols](https://charleswiltgen.github.io/Axiom/skills/ui-design/sf-symbols)
- iOS 18 symbol effects: `.wiggle`, `.rotate`, `.breathe` via `symbolEffect(_:options:value:)` — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- `sensoryFeedback(_:trigger:)` (iOS 17) gives haptic or audio feedback on an event — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md). HIG: pair visual motion with haptics and audio so motion isn't the only signal — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- iOS 27 also lists `toolbarMinimizationBehavior`, `visibilityPriority`, `ToolbarOverflowMenu` and gesture input kinds. These are not animation APIs, but they change how bars move — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)

### Inferences
- Mic button: `.symbolEffect(.drawOn)` or Magic Replace (mic → mic.slash, or a waveform drawing on) is the current-trend, low-cost way to signal start and stop. Combine it with `sensoryFeedback(.start/.stop, trigger:)`.
- Status pill and controls: put the pill and the mic and section buttons in one `GlassEffectContainer` with `glassEffectID`, so the pill can morph out of or into the mic button when a session starts. This is the signature iOS 26/27 motion pattern.
- iOS 27 brought no animation primitive Spoken lacks today. The "latest trend" is using the iOS 26 glass and symbol APIs well, not new iOS 27 APIs.

### Gaps
- No Apple WWDC26 session on animation was found. The WWDC26 "What's new in SwiftUI" transcript has no content on transitions, text effects, shaders or symbol effects.
- iOS 27 SF Symbols changes (an "SF Symbols 8"?) were not researched or found.
- Exact `sensoryFeedback` cases (`.start`, `.stop`, `.impact(weight:intensity:)`, `.selection`, `.levelChange`) are from memory, not verified this session.

## Bridging SwiftUI motion into the UIKit script view; 120 Hz and smooth scrolling

### Takeaway
On iOS 18+, animate the `UITextView`'s marker layer and view properties with SwiftUI `Animation` values through `UIView.animate(_:changes:completion:)` or `context.animate {}` inside `updateUIView`. The marker then shares the springs, velocity-preserving retargeting and timing of the SwiftUI chrome. Caveats: no `CAAnimation` is created, it doesn't work with `UIViewPropertyAnimator` or keyframes, and on iPhone above 60 Hz needs `CADisableMinimumFrameDurationOnPhone` for custom display-link work.

### Cited Findings
- From iOS 18, pass a SwiftUI `Animation` to `UIView.animate(_:changes:completion:)`, for example `UIView.animate(.smooth) { … } completion: { … }`. Retargeting carries velocity forward like SwiftUI — [Unifying your app's animations](https://developer.apple.com/documentation/swiftui/unifying-your-app-s-animations.md)
- Troubleshooting notes from Apple: SwiftUI animations "run on a background thread in your app's process", "don't have a backing `CAAnimation`", and "aren't compatible with `UIViewPropertyAnimator` or `UIView` keyframe animations" — [Unifying your app's animations](https://developer.apple.com/documentation/swiftui/unifying-your-app-s-animations.md)
- The SwiftUI-animation path animates presentation values directly on the layer, and they still show in the presentation layer. Code that inspects `layer.animationKeys()`/`CAAnimation` will see nothing — [WWDC24 Enhance your UI animations and transitions](https://developer.apple.com/videos/play/wwdc2024/10145/)
- `UIViewRepresentableContext.animate(changes:completion:)` applies the current `Transaction`'s animation to UIView changes made in `updateUIView`. If the transaction isn't animated, changes run inline right away, so one code path handles both — [WWDC24 Enhance your UI animations and transitions](https://developer.apple.com/videos/play/wwdc2024/10145/); [Apple docs](https://developer.apple.com/documentation/swiftui/uiviewrepresentablecontext/animate(changes:completion:).md)
- Works with repeating animations too, e.g. `SwiftUI.Animation.linear(duration: 1.3).repeatForever()` passed to `UIView.animate` (iOS 18) — [Nil Coalescing](https://www.nilcoalescing.com/blog/AnimateUIKitViewsWithSwiftUIAnimations)
- Instruments 26 SwiftUI instrument: the "Long View Body Updates" lane is orange above 500 µs and red above 1000 µs. A "Long Representable Updates" lane flags slow `UIViewRepresentable` updates. Drill in with "Set Inspection Range and Zoom" → Time Profiler — [WWDC25 Optimize SwiftUI performance with Instruments](https://developer.apple.com/videos/play/wwdc2025/306/); [Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance.md)
- Display link: `CADisplayLink.preferredFrameRateRange` (`CAFrameRateRange`) sets the callback frequency range — [Apple docs](https://developer.apple.com/documentation/quartzcore/cametaldisplaylink/preferredframeraterange.md). On iPhone, custom rendering above 60 Hz needs Info.plist `CADisableMinimumFrameDurationOnPhone = YES` (iPad Pro doesn't) — [iMore on Apple's 120 Hz clarification](https://imore.com/apple-clears-120hz-iphone-13-pro-confusion-developers); [Apple Developer Forums](https://developer.apple.com/forums/thread/690806). Developers report display links capped at 60 or 90 Hz when the key is missing or callbacks run too long — [Apple Developer Forums](https://developer.apple.com/forums/thread/761616); [Apple Developer Forums](https://developer.apple.com/forums/thread/792011)
- Background on ProMotion rates: [WWDC21 session 10147](https://developer.apple.com/videos/play/wwdc2021/10147/?time=1317)

### Inferences
- Focus marker: keep it a single `CALayer`/`UIView` above or behind the text. Move it with `UIView.animate(.smooth(duration: 0.22)) { marker.frame = newRect }`. Each new word retargets with continuous velocity, with no relayout and no recoloring of the whole text storage.
- Auto-scroll: use one owner. Either a `CADisplayLink` (with `preferredFrameRateRange` up to 120 and the plist key) that steps `contentOffset` toward a spring target, or `UIView.animate(.smooth) { textView.contentOffset = target }`. Don't mix both, and don't use `setContentOffset(_:animated: true)`, whose fixed curve can't be retargeted. Pause the auto-scroll while the user drags (`isTracking`/`isDragging`).
- Keep `updateUIView` cheap: compare against the last applied word index and return early. The "Long Representable Updates" lane is the check for this.

### Gaps
- Not verified: whether `UIView.animate(SwiftUI.Animation)` on `UIScrollView.contentOffset` gives frame-accurate, retargetable scrolling identical to a display link, and whether SwiftUI-driven UIKit animations run at 120 Hz without the plist key. Needs an on-device test with the Core Animation / Hitches instrument.
- No source was found on TextKit 1 recoloring cost on very long text (e.g. `layoutManager.addTemporaryAttribute` vs `textStorage` edits). Practitioner lore holds that temporary attributes avoid relayout, but this is unsourced here.
- Status of a forum question on whether `UIView.animate(with:changes:)` was deprecated in favour of `animate(_:changes:)` was not resolved — [Apple Developer Forums](https://developer.apple.com/forums/thread/775495).

## Reduce Motion and purposeful motion

### Takeaway
Read `@Environment(\.accessibilityReduceMotion)`. For *meaningful* motion (marker moves, scroll follows the speaker, sheets), replace movement with dissolve, highlight fade or color shift. Don't remove it. Stop *decorative* or continuous motion (mesh gradients, pulsing rings, parallax, scale or zoom) entirely. Apple's App Store "Reduced Motion" label has concrete criteria you can claim against.

### Cited Findings
- HIG: "Add motion purposefully … Don't add motion for the sake of adding motion." "Make motion optional": don't make motion the only carrier of information, and supplement it with haptics and audio — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- HIG: "Aim for brevity and precision in feedback animations." "In apps, generally avoid adding motion to UI interactions that occur frequently." "Let people cancel motion": don't make people wait for an animation to finish — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- HIG: avoid sustained oscillation, especially near 0.2 Hz (stated for visionOS) — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)
- App Store Reduced Motion criteria: when Reduce Motion is on, disable or change depth simulation (parallax, animated blur, depth of field), multi-axis or multi-speed motion, spinning and vortex effects, and scaling or zoom. Scaling and spinning are "the most problematic". Stop ongoing motion such as auto-advancing carousels or give a control to stop it. Stop purely decorative animation. Don't remove meaningful motion; replace it with a dissolve, highlight fade or color shift. Claim support only when common tasks have no such triggers, and re-evaluate on every update — [App Store Connect: Reduced motion evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/reduced-motion-evaluation-criteria)
- SwiftUI exposes the setting as the `accessibilityReduceMotion` environment value — [Apple Accessible appearance](https://developer.apple.com/documentation/swiftui/accessible-appearance.md). Common pattern: a computed animation that switches to a subtler one, e.g. `snappy` vs `bouncy` — [GetStream JiggleOfJello](https://github.com/GetStream/JiggleOfJello); [Use Your Loaf](https://useyourloaf.com/blog/reducing-motion-of-animations/); [Create with Swift](https://www.createwithswift.com/ensure-visual-accessibility-supporting-reduced-motion-preferences-in-swiftui/)
- Respect `transaction.disablesAnimations` in custom renderers and transitions — [WWDC24 Create custom visual effects](https://developer.apple.com/videos/play/wwdc2024/10151/)

### Inferences
- Under Reduce Motion in Spoken: the marker cross-fades or jumps with a short opacity change instead of sliding. Auto-scroll moves in discrete, non-springy steps, or as a plain linear glide with no overshoot. Avoid zooming the library → script transition (use `.crossFade` on iOS 27). Stop the pulsing voice ring and use a static level bar or color change. Haptics stay on.
- Purposeful motion in a teleprompter: the only always-on motion should be the marker and the scroll, because they carry the reading position. Everything else should be one-shot (session start/stop, section jump, error).

### Gaps
- UIKit side: `UIAccessibility.isReduceMotionEnabled` and `UIAccessibility.reduceMotionStatusDidChangeNotification` are the UIKit counterparts (well known, not re-fetched this session). The `UITextView` wrapper can also just read the SwiftUI environment in `updateUIView` (`context.environment.accessibilityReduceMotion`).
- Whether iOS 26/27 also exposes a "Prefer Cross-Fade Transitions" SwiftUI environment value was not checked.

## Performance pitfalls: long text, frequent speech updates, low-power and thermal states

### Takeaway
The main risks are rebuilding SwiftUI view bodies, or doing heavy representable updates, at speech rate, and per-change scroll-geometry writes to `@State`. Keep the high-frequency path in UIKit (marker layer + scroll), keep SwiftUI state narrow, and profile with Instruments 26's SwiftUI lanes plus Hitches.

### Cited Findings
- Long body updates (>500 µs orange, >1 ms red) are a common cause of SwiftUI slowness. Expensive work inside `body` is a frequent culprit. Long Representable Updates are flagged separately — [WWDC25 Optimize SwiftUI performance with Instruments](https://developer.apple.com/videos/play/wwdc2025/306/); [Apple: Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance.md)
- Writing scroll offsets to `@State` on every change hurts scrolling. Map to coarse values or thresholds instead — [Apple Developer Forums](https://developer.apple.com/forums/thread/761172); [Hacking with Swift via mirror](https://chanhi2000.github.io/bookshelf/hackingwithswift.com/swiftui/how-to-read-the-size-and-position-of-a-scrollview.html)
- Practitioner advice: isolate state so only the animating view observes it. Prefer value-scoped `.animation(_:value:)` over broad `withAnimation`. Use `.drawingGroup()` sparingly. Profile shaders — [Nathan Fennel 2026](https://nathanfennel.com/blog/swiftui-animation-techniques-2026)
- `@Observable` (iOS 17) gives better performance when sharing data, because views track only the properties they read — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- `@State` as a macro in Xcode 27 initializes class objects once, avoiding repeated allocation on view re-creation — [SwiftUI updates](https://developer.apple.com/documentation/updates/swiftui.md)
- SwiftUI animations run off the main thread in-process, which helps keep them smooth when the main thread is busy with matcher work — [Unifying your app's animations](https://developer.apple.com/documentation/swiftui/unifying-your-app-s-animations.md)
- HIG (games section, applies generally): let people trade visual quality for battery, e.g. power modes — [HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md)

### Inferences
- Speech updates at several Hz: publish only `confirmedWordIndex` and `tentativeWordIndex` (or similar) through one `@Observable`, and read them only in the representable and a tiny status view. The library, sheets and controls must not depend on them.
- Coalesce marker moves to one per display frame. If two speech results land in the same frame, animate only to the latest. Spring retargeting makes this look continuous.
- Voice-level ring: throttle to about 20–30 Hz in the model, animate with a short `.linear` or `.smooth` toward each sample, and keep it a single shape modifier (scale/trim/opacity). Don't use a `TimelineView` that re-runs a big body.
- Low Power Mode and thermal states: when `ProcessInfo.processInfo.isLowPowerModeEnabled` is true or `thermalState >= .serious`, drop decorative animation (mesh gradient drift, glow shaders, pulsing). Lower any custom `CADisplayLink` `preferredFrameRateRange` to e.g. 30–60 for the scroll ticker. Keep the marker and scroll animations, because they are functional.

### Gaps
- No Apple source was found on how iOS throttles SwiftUI or Core Animation frame rates under Low Power Mode or thermal pressure. Commonly reported: ProMotion is capped at 60 Hz in Low Power Mode. This is unverified this session.
- `ProcessInfo.isLowPowerModeEnabled`, `NSProcessInfoPowerStateDidChange`, `ProcessInfo.thermalState` and `thermalStateDidChangeNotification` are well-known APIs, but no doc was fetched this session.
- No measured numbers were found for TextKit 1 `UITextView` relayout cost on very long scripts. Measure on the user's iPhone with the Hitches and Time Profiler instruments.

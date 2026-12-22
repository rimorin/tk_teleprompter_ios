# Reading surface and teleprompter UX: glanceable, calm script text on stage

Scope: how "Spoken: Voice Teleprompter" (SwiftUI, iPhone) should set and move script text so a speaker can glance down mid-talk and find their place, in dim rooms, on lecterns and stands, and on mirrored external displays. Current app state for reference: rounded-rect focus marker on the current word, spoken words fade, auto-scroll keeps the current line at a fixed reading position, a status pill ("Listening" / "Finding your place"), dark and light themes, default 30 pt text.

Evidence quality note: there is almost no peer-reviewed research on teleprompter reading as such. Most "teleprompter" numbers come from vendors and operators. The strongest evidence is general reading science (glance legibility, polarity, line length, eye-voice span, reading rulers) plus Apple/W3C guidance. Inferences below apply that evidence to this app and are marked as opinion.

## Readability for glanceable text: size, line length, spacing, font, case, contrast, polarity

### Takeaway
Bigger, regular-width (not condensed), mixed-case sans text wins for glances; light-on-dark is measurably *worse* for glance legibility in a dark room than dark-on-light, but dark themes still win on stage for glare and light-spill reasons, so a dark theme should use off-white (not pure white) text, generous size and medium-or-heavier weight to offset the polarity penalty. Special "dyslexia fonts" give no measured benefit.

### Cited Findings
**Size and viewing distance**
- Teleprompter industry rule of thumb: screen size in inches ≈ viewing distance in feet (a 10-inch prompter is read from ~10 ft, 15-inch from ~15 ft). It is a screen-size rule, not a font-size rule, and is vendor heuristic rather than tested guidance — [Datavideo](https://datavideo.com/article/590/how-to-choose-the-right-teleprompter); [Autocue](https://www.autocue.com/education/tutorials/what-size-of-prompter-do-i-need/).
- A vendor says small 7–8 inch prompter monitors need fonts of 48 pt or larger to stay readable at camera distance (vendor claim, unverified) — [Teleprompter.com](https://www.teleprompter.com/blog/teleprompter-monitor).
- Apple: iOS default body text 17 pt, minimum 11 pt; tvOS (a "10-foot" UI) default 29 pt, minimum 23 pt — [Apple HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility.md).
- MIT AgeLab/Monotype glance study (Sawyer et al., 2017, lexical decision at 3 mm and 4 mm text): larger text was faster in every condition (p<0.01); 4 mm lowercase performed about like 3 mm uppercase — [NN/g summary](https://www.nngroup.com/articles/glanceable-fonts/).

**Case and width**
- Same study: lowercase took 26% more time to read accurately than uppercase *for isolated short words*; condensed width took 11.2% more time than regular width; the lowercase penalty grew at small sizes. NN/g still advises *against* all caps for longer text (Tinker 1963 found all caps harder to read than mixed case in general; Arditi & Cho 2007 found caps help only at very small sizes / small x-heights) — [NN/g](https://www.nngroup.com/articles/glanceable-fonts/).
- Teleprompter practitioner advice: "resist the temptation to type all-caps"; upper and lower case is easier to read. All caps in news prompting is described as a typewriter-era holdover — [Videomaker](https://www.videomaker.com/article/1408-prompting-your-talent-a-look-at-cue-cards-paper-scrolls-and-computer-screens/); [Creative Cow forum (anecdotal)](https://creativecow.net/?p=837620).
- All caps forms uniform rectangular word shapes, which reduces readability for some users — [Stanford UIT accessibility](https://uit.stanford.edu/accessibility/learn-about/typography/all-caps).

**Line length**
- Dyson (2004 review): characters per line is the key variable for on-screen line length. Secondary summaries report ~100 cpl gave fastest screen reading while readers preferred 45–72 cpl; Dyson & Haselgrove (2001) found 55 cpl supported effective speed and comprehension. (Numbers taken from secondary summaries; the PDF text was garbled — verify before quoting) — [Dyson 2004 PDF](https://gwern.net/doc/design/typography/2004-dyson.pdf); [Weinschenk, 100 Things](https://oreilly.com/library/view/100-things-every/9780132658638/ch18.html).
- These studies are about silent reading of long passages with the eyes doing all the work, not read-aloud glancing; long lines increase return-sweep cost, which matters more when the reader looks away and back — inference, see below.

**Spacing**
- WCAG 1.4.12 (AA) test values that content must tolerate: line height 1.5× font size, letter spacing 0.12×, word spacing 0.16×, paragraph spacing 2× — [W3C Understanding 1.4.12](https://www.w3.org/WAI/WCAG22/Understanding/text-spacing).
- NN/g notes the AgeLab work did not test letter spacing/tracking, x-height or humanist vs grotesque design; these remain open — [NN/g](https://www.nngroup.com/articles/glanceable-fonts/).

**Font choice and dyslexia**
- Rello & Baeza-Yates (ASSETS 2013, eye tracking, 48 readers with dyslexia): sans-serif, roman, monospaced fonts (Helvetica, Arial, Verdana, Courier, CMU) read best; OpenDyslexic gave no better or worse readability than standard fonts and was less preferred than Verdana/Helvetica; italics consistently hurt readability — [Rello & Baeza-Yates 2013](https://typeset.io/pdf/good-fonts-for-dyslexia-2debffz8dl.pdf); [BYU summary](https://editingresearch.byu.edu/2020/05/28/which-fonts-are-best-for-dyslexia/).
- A later study (Wery & Diliberto 2017, Annals of Dyslexia) with dyslexic elementary students found OpenDyslexic had no effect on reading rate or accuracy — [Springer](https://link.springer.com/article/10.1007%2Fs11881-017-0154-6).
- AgeLab advises avoiding thin typefaces in distracting environments — [NN/g](https://www.nngroup.com/articles/glanceable-fonts/).

**Contrast and polarity**
- Apple: contrast at least 4.5:1; aim for 7:1 for custom foreground/background pairs; check both appearances; Increase Contrast + Reduce Transparency can expose dark-on-dark failures — [Apple HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode.md); [Apple HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility.md).
- Dobres, Chahine & Reimer (Applied Ergonomics 2017, glance-like lexical decision): legibility thresholds were *worst* for light-on-dark (negative polarity) under dark ambient light; dark-on-light in the dark and all conditions in bright light were significantly better. Proposed cause: a brighter screen constricts the pupil and reduces optical aberrations — [PubMed 28166901](https://pubmed.ncbi.nlm.nih.gov/28166901/); [MIT AgeLab project](https://agelab.mit.edu/transportation-and-livable-communities/projects/glance-based-legibility).
- NN/g summarizing the same work: no polarity effect in daytime; at night light mode performed better — [NN/g Dark Mode](https://www.nngroup.com/articles/dark-mode/).
- Halation: light text on black can "fuzz" for people with astigmatism; Level Access cites ~half the population with ≥0.5 D astigmatism, 10% ≥1 D. No controlled study found measuring halation's effect on reading speed; common mitigation (avoid pure #FFF on pure #000, use off-white) comes from design blogs, not studies — [Level Access](https://www.levelaccess.com/blog/accessibility-for-people-with-astigmatism/); [All About Vision](https://www.allaboutvision.com/digital-eye-strain/is-dark-mode-better-for-eyes/).

### Inferences
- **Font**: keep SF Pro (system sans, large x-height, regular width) as default. Don't add OpenDyslexic as a "dyslexia mode" — evidence says no benefit. New York (serif) can stay as an option, but don't default to it; never use italics for script body. Avoid SF Pro *Condensed/Compressed* widths (11% slower in glance study). Opinion: offer SF Pro Rounded only as a style option; no evidence either way.
- **Weight**: use Medium/Semibold rather than Regular for light-on-dark themes. Reason: thin strokes suffer most from the negative-polarity + dark-room penalty and from halation (inference from Dobres 2017 + AgeLab "avoid thin" advice; not directly tested).
- **Case**: keep mixed case. Do not add an ALL CAPS mode as default; the uppercase advantage is only for single short words at tiny sizes.
- **Size**: 30 pt default is reasonable for handheld/lectern distance (40–70 cm). Rough check (inference, my arithmetic): iPhone ≈ 155–165 pt per inch, so 30 pt ≈ 4.7–4.9 mm em, x-height ≈ 2.5 mm; at 60 cm that subtends ≈ 14 arcmin, comfortably above the ~5 arcmin acuity limit. For a phone on a stand at 1–1.5 m, x-height angle halves; 40–48 pt would be needed for the same angle. Suggest the size control expose a quick "distance" preset (Hand / Lectern / Stand) rather than only a raw point slider — opinion.
- **Line length**: at 30 pt in portrait on a Pro Max (~440 pt wide, minus margins), expect ~22–28 characters (≈4–5 words) per line — very short. That is fine for glancing (fewer words to scan per line, shorter return sweeps), but it means each sentence wraps across many lines, so the look-ahead window measured in *lines* must be larger (see next section). In landscape (~950 pt), cap the text column to ~55–70 cpl rather than spanning full width (Dyson's preferred range; also keeps the eyes nearer the camera if recording).
- **Spacing**: line height ~1.3–1.5× (WCAG 1.5 is a tolerance test, not a mandate; at 30+ pt, 1.3–1.4 keeps more look-ahead on screen). Paragraph gap ~1× line height so the eye can use paragraph breaks as landmarks. Do not tighten tracking on large display sizes beyond SF's own optical sizing.
- **Contrast/polarity**: dark theme should be the stage default (glare/spill reasons, next sections) but with text at ~#E6E6E6–#F0F0F0 on true black (#000 for OLED) rather than pure white, keeping ≥7:1 (both pass easily: #E6E6E6 on #000 ≈ 16.7:1). The light theme is objectively more legible for glances in a dark room, but it floods the speaker's face — offer it, and say why in settings help copy.

### Gaps
- No study found on teleprompter-specific font size vs distance; numbers above are vendor heuristics plus my visual-angle arithmetic.
- No controlled data on letter spacing for glance reading, or SF Pro vs New York specifically.
- Exact threshold values from Dobres 2017 not retrieved (PubMed blocked); only direction and significance confirmed.
- Dyson line-length numbers come via secondary summaries.

## Reading position, look-ahead, and highlighting the current word/line

### Takeaway
Put the current line about a quarter to a third of the way down the reading area, so most of the screen shows upcoming text; readers' eyes run ~2 words (~16 characters) ahead of their voice and perceive ~14–15 characters right of fixation, so in a 4–5-word-per-line layout the speaker needs the current line plus at least 2–4 lines below visible at all times. A subtle line-level guide (grey bar / dimmed surroundings) is supported by research; a strong word-level "karaoke" box is not, and risks pulling the eye to the wrong place when the tracker lags.

### Cited Findings
- Autocue glossary: place the cue marker about a quarter down from the top; "don't read from the top of the screen because you risk getting left behind by the script" — [Autocue Prompting A–Z](https://www.autocue.com/education/prompting-101/).
- Prompter guide: put the reading marker in the upper third so more upcoming text is visible below; a camera operator reports most talent wanted the current line at the top third as they were about to say it — [Rundown Studio setup guide](https://rundownstudio.app/blog/teleprompter-setup-guide/); [Creative Cow forum](https://creativecow.net/?p=837620).
- Conflicting advice: some guides say read the centre line (it sits in front of the lens) or just above middle. This is driven by on-camera eye-line, not reading comfort — [B&H Anatomy of a Teleprompter](https://www.bhphotovideo.com/explora/video/hands-on-review/anatomy-of-a-teleprompter); [Presenter Network](https://presenternetwork.squarespace.com/learning-resources/usingateleprompter).
- Elgato's Voice Sync prompter exposes a **reading position slider** (user chooses where the current line sits) and a **sensitivity slider** for how tightly voice sync follows speech, plus read-text dimming "so you always know where you are" and an optional overlay of script progress and session time — [Elgato Virtual Prompter](https://www.elgato.com/ca/en/explorer/products/teleprompter/virtual-prompter/); [Elgato Studio 2.0](https://www.elgato.com/eu/lv/explorer/products/teleprompter/whats-new-in-elgato-studio-20/).
- Perceptual span: ~14–15 characters to the right of fixation (Rayner); word-identification span ~7 characters; span is smaller when reading aloud — [Frontiers in Psychology 2015](https://www.frontiersin.org/articles/10.3389/fpsyg.2015.01432/full); [PMC4585246](https://pmc.ncbi.nlm.nih.gov/articles/PMC4585246).
- Eye-voice span (how far the eye runs ahead of the voice when reading aloud) averages ~2 words / ~16 characters in skilled readers; it is studied within and across line breaks — [Bournemouth: Eye-voice span within and between lines](https://eprints.bournemouth.ac.uk/39427/1/The%20Eye-voice%20Span%20within%20and%20between%20Lines.pdf); [Springer 2021](https://link.springer.com/10.1007/s00426-021-01610-6).
- Digital reading rulers (Adobe-led, 177 participants, ~51% dyslexic, designs: Grey Bar, Lightbox, Shade, Underline): three designs raised speed ~10–20 wpm vs no ruler; dyslexic readers gained most; non-dyslexic readers did not read faster but often preferred a ruler; no single design preferred by all — [Adobe blog](https://blog.adobe.com/en/publish/2023/04/25/new-adobe-research-examines-user-centric-designs-diverse-digital-reading-needs); [Adobe Research](https://research.adobe.com/publication/digital-reading-rulers-evaluating-inclusively-designed-rulers-for-readers-with-dyslexia-and-without).
- Hover-based line highlighting (Visible Language, 80 participants): no direct improvement in comprehension or speed, but higher *perceived* focus — [Visible Language](https://journals.uc.edu/index.php/vl/article/download/8818/7090/13184) (via search summary; not fetched in full).
- Speakflow's Flow mode "scrolls the word into view as you read"; docs do not describe word highlighting or reading-position settings; it stops listening after 30 s of silence — [Speakflow scroll modes](https://www.speakflow.com/docs/scroll-modes-flow-auto).

### Inferences
- **Reading position**: default the current line at ~25–33% from the top of the visible text area (Autocue + operator consensus), not centre. Since the phone is usually below eye level on a lectern, there is no lens eye-line reason to centre it. Offer a reading-position control (Elgato does) — opinion that it is worth the setting; at least pick one well-tested default.
- **Look-ahead**: with ~4–5 words per line in portrait, the eye-voice span (~2 words) often crosses a line break. Keep ≥3–4 upcoming lines fully visible and *undimmed* below the current line. With 30 pt × 1.4 line height ≈ 42 pt per line, a ~700 pt tall reading area at 30% gives ~12 lines below — ample; at 48 pt it drops to ~7 lines — still fine.
- **Highlight**: prefer a *line/phrase-level* guide (soft grey bar or slight dimming of lines far above/below, à la Adobe "Grey Bar"/"Shade") as the primary place marker, with the word-level marker kept subtle (low-contrast fill, no border pulse). Reason: the eye is ~2 words *ahead* of the voice, so a hard box on the spoken word sits behind where the eye is; and when ASR lags, a bold word box visibly trails the speaker, which reads as "the app is lost". Evidence for this specific claim is inferential (eye-voice span + ruler studies); test with users.
- **Fading spoken text**: dimming already-read text matches Elgato's "read-text highlighting". Keep the previous 1–2 lines at moderate opacity (e.g. 50–60%) rather than near-invisible, so a speaker who re-reads a phrase or looks back to recover still finds it. Opinion.

### Gaps
- No study found that compares word-level (karaoke) vs line-level highlighting for read-aloud tasks. The Visible Language and Adobe studies cover silent reading.
- No peer-reviewed study on optimal teleprompter reading-line position; only practitioner advice, which conflicts (quarter / third / centre).

## Scroll motion: continuous vs stepped, speed, smoothness, and how competitor apps behave

### Takeaway
Smooth, continuous movement is easier to read than stepped jumps (Kang & Muter: smooth-scrolling text matched RSVP comprehension at 100–300 wpm and was preferred), but voice-following apps get their complaints from *jumps* — skipping ahead, freezing, snapping to the top. The calm target is: small, eased, continuous corrections that never move the text faster than the eye can follow, never move backward on their own, and fade-swap rather than slide for large jumps.

### Cited Findings
- Kang & Muter (1989, Behaviour & Information Technology 8(1)): compared RSVP with "Times Square" scrolling at several step sizes, including continuous pixel-by-pixel; comprehension for smooth scrolling was at least as high as RSVP from 100 to 300 wpm, and readers preferred smooth scrolling — [Cogprints abstract](https://web-archive.southampton.ac.uk/cogprints.org/1971/1/Abs1989.htm).
- Earlier work (Kolers et al. 1981; Schwarz et al. 1983) found paging superior to scrolling in performance and preference; Harvey et al. (2017) found reduced sentence-level integration for scrolling vs static text — cited in [JEMR / Bern article](https://bop.unibe.ch/JEMR/article/download/2336/3532/8560) and [Muter, Interface design and optimization of reading of continuous text](https://web-archive.southampton.ac.uk/cogprints.org/753/1/pmuter1.htm). (Note: these compare user-paced paging vs machine scrolling in silent reading, not voice-paced prompting.)
- Natural speaking pace: BIGVU's teleprompter defaults to 160 wpm; Teleprompter.com suggests 130–150 wpm — [BIGVU online teleprompter](https://bigvu.tv/tools/online-teleprompter/); [Teleprompter.com](https://www.teleprompter.com/blog/script-speed-tips-for-teleprompter-delivery).
- Broadcast practice: a good operator keeps pace with the presenter and never stops while the talent reads; operators adjust speed in real time — [Autocue Prompting A–Z](https://www.autocue.com/education/prompting-101/); [Teleprompter.com news prompting](https://www.teleprompter.com/blog/how-a-news-teleprompter-works).
- PromptSmart VoiceTrack user complaints: scrolling stops at random, often at the same spot; runs smoothly then jumps ahead without warning; "randomly jumping to the top of the page"; freezing with an external mic. Developer acknowledges environment affects accuracy. Other users call it very accurate — [SourceForge reviews](https://sourceforge.net/software/product/PromptSmart); [G2 reviews](https://www.g2.com/products/promptsmart/reviews); [App Store PromptSmart Pro](https://apps.apple.com/us/app/id894811756).
- PromptSmart says VoiceTrack detects off-script speech and holds place until you return — [App Store PromptSmart+](https://apps.apple.com/app/promptsmart/id1526733375).
- Competitors market "pauses when you pause, picks up where you left off" (Teleprompter.com) and "keeps you from losing your place" (SpeakSync) — developer claims — [App Store listings via search](https://apps.apple.com/us/app/speaksync/id6761032745).
- Elgato added a voice-sync *sensitivity* slider in Studio 2.0 to tune how tightly scrolling follows speech, e.g. when going off script — [Elgato Studio 2.0](https://www.elgato.com/eu/lv/explorer/products/teleprompter/whats-new-in-elgato-studio-20/).
- Apple HIG Motion: add motion purposefully; gratuitous motion "may make them feel disconnected or physically uncomfortable"; make motion optional; let people cancel motion; give a stationary frame of reference; avoid sustained oscillation around 0.2 Hz; "consider using fades when you need to relocate an object" (visionOS section, but principle general) — [Apple HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md).
- WCAG 2.3.3 (AAA): motion triggered by interaction should be disable-able; vestibular reactions (dizziness, nausea) are the rationale; honour reduced-motion preferences — [W3C Understanding 2.3.3](https://w3.org/WAI/WCAG21/Understanding/animation-from-interactions).

### Inferences
- **Continuous follow, not line snaps**: drive scroll offset with a critically damped spring (no overshoot/bounce) toward the target line, so each new confirmed word nudges the text a few points rather than snapping a whole line. At 150 wpm and ~4.5 words/line, the text advances about one line every ~1.8 s — slow enough that a damped follow (response ~0.4–0.6 s) looks like steady drift. Opinion on exact spring values; the principle follows Kang & Muter.
- **Never bounce**: avoid springs with overshoot; a bouncing text block is exactly the "sustained oscillation" Apple warns against and moves the line under the reader's eye.
- **Big jumps (re-sync after "Finding your place", or a manual tap)**: if the jump is more than ~1 screen, cross-fade (quick fade out, reposition, fade in ~200–300 ms) instead of fast-scrolling through pages of text. A long fast scroll is both disorienting and reads as "app is broken". This matches Apple's "fade to relocate" advice.
- **Hold still when unsure**: when tracking confidence drops, *stop* rather than guess forward. User complaints are about jumping ahead and snapping; stopping is tolerated ("pauses when you pause" is a selling point). This is consistent with the project rule that the confirmed cursor never jumps backward automatically.
- **Reduce Motion**: when `accessibilityReduceMotion` is on, replace the spring follow with short cross-fades per line or stepped moves with a fast ease-out, and drop any marker pulsing.
- **Fixed frame of reference**: keep the reading-position band and chrome static while text moves beneath (Apple's stationary-frame advice).

### Gaps
- No published comparison of voice-following scroll strategies (continuous vs line-step vs page) for read-aloud.
- Kang & Muter full results (exact wpm/accuracy numbers by step size) not retrieved.
- No direct user-review data found for BIGVU's or Teleprompter Premium's voice modes about jumpiness; search returned mostly PromptSmart.

## Stage and low-light use: brightness, glare, spill, night themes, chrome, status, progress

### Takeaway
In a dark room, a mostly-black screen with dim off-white or warm (amber/red) text minimises light on the speaker's face and glare in their eyes; red text is the least glare-inducing colour, and ~20 cd/m² is enough to read comfortably in the dark. Keep the screen awake, hide all chrome during delivery, and signal "lost place" quietly (a calm text change or soft colour, no flashing). Progress and elapsed time are features speakers and vendors actually ship.

### Cited Findings
- Mantiuk et al. (Cambridge/UBC, "Display considerations for night and low-illumination viewing"): a red display causes the least disability glare; red is visible to cones but almost invisible to rods (preserving dark adaptation); a display viewed in the dark needs at least ~20 cd/m² (low photopic) to be comfortable to read — [Mantiuk et al. 2009 PDF](https://www.cl.cam.ac.uk/~rkm38/pdfs/mantiuk09dcnliv.pdf); [UBC project page](https://www.cs.ubc.ca/labs/imager/tr/2009/Mantiuk_Night_Viewing).
- Full dark adaptation can take up to ~40 min to recover after bright light; rhodopsin is not bleached by red light — [US National Park Service](https://nps.gov/articles/dark-adaptation-of-the-human-eye-and-the-value-of-red-flashlights.htm).
- iOS Night Shift alone leaves the OS bright and bluish; a red colour filter plus dimming is used by astronomers on iPhone — [Space.com](https://www.space.com/stargazing/skywatching-kit/red-light-white-light-how-to-preserve-your-night-vision-while-using-stargazing-apps); [Sky & Telescope](https://skyandtelescope.org/stargazing-and-observing/stargazers-corner/red-light-filter-for-iphone/).
- Counterpoint: dark-on-light is more legible for glances in a dark room (Dobres 2017, previous section), so a red/amber or dark theme trades some legibility for less glare and spill — [PubMed 28166901](https://pubmed.ncbi.nlm.nih.gov/28166901/).
- Elgato's prompter offers an optional overlay showing script progress and overall session time — [Elgato Virtual Prompter](https://www.elgato.com/ca/en/explorer/products/teleprompter/virtual-prompter/).
- Speakflow stops listening automatically after 30 s of silence (a behaviour speakers can trip over during long pauses or Q&A) — [Speakflow docs](https://www.speakflow.com/docs/scroll-modes-flow-auto).
- Apple: don't rely on motion alone to communicate important information; supplement with haptics/audio — [Apple HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion.md).
- Apple minimum tap target guidance (44×44 pt) — referenced in project rules; HIG accessibility page lists control sizes — [Apple HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility.md).

### Inferences
- **True black + OLED**: use #000000 background in the dark/stage theme so unlit OLED pixels emit nothing; the only light is the text itself (less face spill, less glare, less battery). Avoid large lit UI areas (big filled buttons, light status pill backgrounds) during delivery.
- **Night/stage theme**: add an amber (~#FFB000-ish) or red-on-black theme for very dark venues; keep contrast ≥4.5:1 (pure red #FF0000 on black ≈ 5.25:1 — passes 4.5 but not 7; amber passes 7 easily). Opinion: amber is the better default night tint, since pure red at low luminance loses legibility and some users have reduced red sensitivity (protanopia ~1% of men — general knowledge, not sourced here).
- **Brightness**: provide an in-app brightness/dim control (separate from system) so the speaker can drop to just-readable (~20 cd/m² per Mantiuk) without leaving the app. Restore system brightness on exit. Keep the screen awake (`isIdleTimerDisabled`) only while presenting.
- **Calm "lost place" signal**: show it in the status area only, in a neutral tone (e.g. dim text "Finding your place…", no red, no flash, no bounce), and keep the script still and readable. Add an optional single light haptic when tracking is regained/lost? — opinion; a haptic on a phone lying on a lectern may buzz audibly, so default it off.
- **Don't stop listening on silence** like Speakflow's 30 s cutoff; speakers pause for questions, applause, slides. Opinion based on Speakflow's documented behaviour.
- **Progress/time**: a thin progress line and elapsed time (or time remaining at current pace) are shipped by Elgato and are useful for pacing; keep them small, low-contrast, at a screen edge, and optional.
- **Accidental taps**: during delivery, require a deliberate gesture for destructive or navigation actions (e.g. long-press or two-step to exit), and keep tap-to-move-cursor limited to tapping a word directly. Opinion; no source found on accidental-tap rates for prompter apps.

### Gaps
- No source found measuring light spill from a phone onto a presenter's face, or recommended nit levels for stage prompting.
- No source found on how speakers want "lost place" communicated; recommendation is opinion grounded in Apple motion guidance.
- No user research found on which progress indicator (percent, words left, time left) speakers prefer.

## Mirrored/external display and landscape reading

### Takeaway
Little hard evidence exists; vendor practice is to let the user choose text position, narrow the text column near the camera, and mirror horizontally for beam-splitter glass. In landscape, cap line length (~55–70 characters) instead of filling the width.

### Cited Findings
- Beam-splitter prompters reflect the screen off angled glass, so text must be horizontally mirrored; Elgato's integrated display mirrors automatically — [Elgato Virtual Prompter](https://www.elgato.com/ca/en/explorer/products/teleprompter/virtual-prompter/); [B&H Anatomy of a Teleprompter](https://www.bhphotovideo.com/explora/video/hands-on-review/anatomy-of-a-teleprompter).
- BIGVU: text position Left/Centre/Right setting based on camera location, and a resize control to narrow the text window — "position the text near the camera lens and resize the text window as narrow as possible" for eye contact — [BIGVU FAQ](https://faq.bigvu.tv/en/article/qjfpa3/).
- Screen-size ≈ distance rule (10-inch screen at 10 ft) for external prompter monitors — [Datavideo](https://datavideo.com/article/590/how-to-choose-the-right-teleprompter).
- Preferred on-screen line lengths 45–72 cpl; 55 cpl good for speed and comprehension (secondary summaries of Dyson) — [Weinschenk](https://oreilly.com/library/view/100-things-every/9780132658638/ch18.html).
- Voice Teleprompter Lite markets pausing during rotation and continuing from the same place (keeping place across orientation change) — [App Store](https://apps.apple.com/app/id1090183097).

### Inferences
- **External display**: render a chrome-free reading surface on the external screen (no status pill, no buttons), with its own font size (larger: the reader is farther away) and an optional horizontal mirror. Keep controls on the phone.
- **Landscape**: max text column ~60 cpl centred (or user-positioned near the camera if recording), reading line still ~25–33% from top; with fewer lines visible in landscape, bump the reading line slightly higher to preserve ≥3 lines of look-ahead.
- **Orientation change**: keep the current word pinned to the reading line through rotation (no visible re-scroll); fade rather than animate the reflow.

### Gaps
- No research found on reading mirrored text off beam-splitter glass (contrast loss, ghosting) or recommended theme for it; practitioner sources only say to mirror.
- No data on external-display font scaling for voice prompter apps specifically.

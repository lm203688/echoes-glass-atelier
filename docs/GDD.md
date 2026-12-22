# Echoes: The Glass Atelier — Game Design Document (Release Candidate v0.3)

## 1. One-line pitch

To restore a midnight stained-glass atelier, you bend beams of light through mirrors, prisms and dye glass, waking every lantern with its true colour — one luminous window at a time.

## 2. Positioning

- **Genre:** pure logic / spatial light puzzle. No hidden object, no story deduction, no timer, no fail.
- **Platforms (planned):** iPhone and iPad first (Apple ecosystem), portrait, offline, English only.
- **Audience:** 25–55 puzzle players who enjoy short, elegant, calming sessions and mastery loops (similar shelf to *The Witness*/*Lyne*/*Mini Metro* simplicity, but original beam-splitting mechanics).
- **Review-risk posture:** explicitly a puzzle game in UI, rules and description (App Store 4.3(b) design/spam risk). Every screenshot and the first minutes of play show readable, turn-based beam logic; zero reliance on a narrative skin.
- **Price hypothesis:** premium buyout **US$2.99** (regional pricing), no ads, no IAP, no subscriptions, no data collection. Final price/TBD after user review.

## 3. Design pillars

1. **Light is legible.** Every tap visibly changes the beams in the same instant; colour mixing and lantern states can be read at a glance.
2. **Quiet mastery.** No timer or punishment, only par, hint count and 3★ self-improvement. Failure never feels like a loss; it feels like "one more look".
3. **Jewel-box polish.** Midnight navy, brass arcs, cut-glass petals, soft bloom and particle dust; tactile rotation and procedural glass chimes. The screen should look expensive in a screenshot.
4. **Always one more window.** 36 windows, six chapter reveals, three-star upgrades, a daily streak drawn from the full late-game pool and par-adjacent "try for three" loop keep the next action small and immediate.

## 4. Core rules (implemented)

Grids are 5×5, 6×6 or 7×7. Colours are additive RGB bitmasks (Ruby=1, Emerald=2, Sapphire=4, White=7). A level may contain one or two sources, one or two prisms and one or two dye panes.

| Piece | Behaviour | Turns |
|---|---|---|
| Source | Emits white light in one direction; blocks from behind | fixed |
| Mirror | Two states `/` and `\`; bends any beam 90° | 2 |
| Prism | White entering splits into three beams: left, straight, right. At rotation `r`, the straight colour is `mask_cycle[(slot+r)%3]`, left/right take the other two. Coloured light passes straight through unchanged | 3 |
| Dye glass (filter) | Recolours every beam crossing it to its own colour | fixed |
| Lead wall | Blocks light | fixed |
| Lantern | Absorbs any beam; lit only if beam colour equals target | fixed |
| Empty pane | Transparent; multiple beams can cross | — |

**Win:** every lantern in the level is lit. **Star rule** `stars_for(taps, hints, par)`:
- `hints == 0 and taps <= par` → 3★
- `hints == 0 or taps <= par + 2` → 2★
- otherwise → 1★

**Hint:** selects the next rotatable piece not in its solution orientation, turns it one step toward the solution, highlights it, shows the window's short colour hint in a toast, increments `hints`, and is pushed onto the same undo stack as manual taps, so HINT can be taken back.
**Undo:** restores the full snapshot (rotations, taps, hints, solved).
**Reset:** returns rotations and taps to the start of the current attempt, keeps hints already spent.

**Simulation detail:** beams are queued as `(x, y, direction, colour)`; visited states plus a 600-step guard prevent loops. Prism white-light splitting queues all three outgoing beams from the prism's own cell rather than skipping the next cell. Deterministic — identical state always produces identical beams.

**Offline solver:** `LightEngine.solution_count(level)` enumerates every rotatable state combination and counts winning arrangements; `min_taps(level)` finds the true shortest click distance from the shuffled start. Every shipped window is asserted to have exactly one winning arrangement, and `par == min_taps`.

## 5. Campaign structure

Six chapters, 36 windows: chapters I–III are 4 windows each (the original vertical slice); chapters IV–VI are 8 windows each and escalate to 7×7 rooms, two lamps, two prisms and two dye panes. Each chapter opens with a dedicated rose-window card and a thematic quote.

| # | Chapter | Title | Grid | Par | What it teaches / tests |
|---|---|---|---|---|---|
| 01 | I First Light | First Light | 5×5 | 1 | Turn one mirror; follow a single white beam |
| 02 | I First Light | The Long Hall | 5×5 | 2 | Chain two mirrors across the room |
| 03 | I First Light | Corner of the Eye | 5×5 | 3 | Three turns around corners |
| 04 | I First Light | Glass Waltz | 6×6 | 4 | Larger room, frame-following route |
| 05 | II Colour Takes Wing | Prism Awakens | 6×6 | 1 | First prism: white splits into three lantern colours |
| 06 | II Colour Takes Wing | Three Windows | 6×6 | 3 | Route all three prism colours to three lanterns |
| 07 | II Colour Takes Wing | Dichroic Garden | 6×6 | 4 | Mirrors + prism routing |
| 08 | II Colour Takes Wing | The Cardinal Hour | 6×6 | 5 | Five-piece full-room routing |
| 09 | III The Evening Window | Red Glass | 6×6 | 4 | Dye glass turns a beam ruby for red lanterns |
| 10 | III The Evening Window | The Leaded Maze | 6×6 | 5 | Dye + prism + maze walls |
| 11 | III The Evening Window | Amber Weather | 6×6 | 6 | Two dye crossings feeding red lanterns |
| 12 | III The Evening Window | The Whole Window | 6×6 | 7 | Green/blue crossing, two red lanterns, chapter capstone |
| 13 | IV The Prism Garden | Glass Lilies | 6×6 | 5 | Chapter IV opens with a compact prism-and-three-lantern room |
| 14 | IV The Prism Garden | The Sunken Path | 6×6 | 5 | Prism routing around the lower edge |
| 15 | IV The Prism Garden | Lanterns in a Row | 6×6 | 6 | One lamp feeds three lanterns down the right, centre and left |
| 16 | IV The Prism Garden | The Crooked Aisle | 6×6 | 6 | Long mirror descent before the prism split |
| 17 | IV The Prism Garden | Garden of Echoes | 7×7 | 6 | First 7×7: a folded route wraps around walls to the prism |
| 18 | IV The Prism Garden | The Quiet Fountain | 7×7 | 6 | Centre-column climb with symmetric side lanterns |
| 19 | IV The Prism Garden | The Prism Keeper | 7×7 | 7 | Deep 7×7 detour before the three-way split |
| 20 | IV The Prism Garden | Two Lamps, One Garden | 7×7 | 8 | First two-source, two-prism room; six lanterns with open exits |
| 21 | V The Dye Works | First Dip | 6×6 | 5 | Dye pane actively changes a prism branch (sapphire → emerald) |
| 22 | V The Dye Works | Green Thread | 6×6 | 5 | Ruby branch turns emerald on the way to a green lantern |
| 23 | V The Dye Works | The Dyer's Table | 6×6 | 6 | Sapphire branch becomes ruby for the far lantern |
| 24 | V The Dye Works | Emerald Alchemy | 6×6 | 6 | Ruby branch becomes emerald while sapphire stays clean |
| 25 | V The Dye Works | The Long Stain | 7×7 | 6 | 7×7 dyed branch after a long hall traverse |
| 26 | V The Dye Works | The Cobalt Workshop | 7×7 | 7 | Corner-to-prism route with a cobalt dye pane |
| 27 | V The Dye Works | Two Vats | 7×7 | 7 | Two dye panes on separate branches of one prism |
| 28 | V The Dye Works | The Blue Waltz | 7×7 | 7 | Three-colour branch routing through a blue pane |
| 29 | VI The Master's Window | The Narrow Gallery | 7×7 | 8 | Two lamps, two prisms, one dye pane, open side exits |
| 30 | VI The Master's Window | The Master's Mix | 7×7 | 8 | Top and left lamps converge on two prisms and four lanterns |
| 31 | VI The Master's Window | The High Window | 7×7 | 8 | Mirror loop around the bottom wall to a small upper prism |
| 32 | VI The Master's Window | Twin Prisms, One Heart | 7×7 | 9 | Nine-tap dual-prism puzzle, four lanterns |
| 33 | VI The Master's Window | The Glass Fence | 7×7 | 9 | Nine-tap split route with a mid-board blue pane |
| 34 | VI The Master's Window | The Double Dawn | 7×7 | 8 | Two left-side lamps enter two prisms; four lanterns |
| 35 | VI The Master's Window | The Crown | 7×7 | 9 | Nine-tap double-loop climb with a ruby pane |
| 36 | VI The Master's Window | The Master's Window | 7×7 | 8 | Capstone: two lamps, two prisms, two dye panes, four lanterns, every colour used |

Every level stores `start` and `sol` for each rotatable piece; `par == Engine.solution_taps(level)` and uniqueness are asserted for all 36 windows in `tests/test_rules.gd`. Level unlock chain: each window unlocks the next; chapter IV–VI unlock when the previous chapter's final window is restored. The Ending screen appears after window 36 and reports windows (36/36), stars (108/108) and daily streak.

**Why 4 + 4 + 4 + 8 + 8 + 8?** Chapters I–III are the fast, readable teaching arc inherited from the vertical slice. The three late chapters double in length because each introduces a richer room vocabulary (7×7, two lamps, two prisms, two dyes) and then explores it for a full eight-window arc before the finale.

## 6. Daily Window & retention loop

- `level_for_daily(date_key, date_seed)` picks a base from windows 05–36 (all non-tutorial windows) by local date, applies an FNV-hash deflection of 1..states-1 to each rotatable piece, recalculates `par`, and names it `daily_YYYY-MM-DD`.
- Entirely deterministic and offline; no server, no clock beyond the local date. Streak counts consecutive calendar days using previous-day string arithmetic; missing a day resets to 1. Best stars per day are stored.
- HUD surfaces `STREAK n DAYS · BEST n STARS`; daily result says "Come back tomorrow for a new window" and returns to title.

**Addiction/habit design (without dark patterns):**
- **One-more-window pacing:** each solve is 30–150 seconds; the NEXT WINDOW button is always the primary gold action.
- **Mastery chase:** 3★ upgrades on replay; a hint solve caps at 2★, creating a clean "I can do it cleanly" retry pull. Par is the true minimum, never padding.
- **Collection pull (Atelier Gallery):** every restored window unlocks a unique stained-glass triptych tile in its chapter grid. Sealed tiles remain dim silhouettes, so opening the gallery always shows exactly which panes of light are still missing and tappable restored tiles double as replay shortcuts.
- **Flawless chapter seals:** each chapter carries a brass wax-seal medal awarded only when every window in that chapter holds 3★. The Journey card shows the earned seal or a progress line ("x of y windows at three stars"), the chapter's final 3★ result celebrates the seal, and the ending displays all six medals — a concrete completionist goal that never blocks story progress.
- **Chapter surprise:** every chapter opens with a full rose-window card; 36 windows give six milestone beats instead of three.
- **Daily ritual:** one fresh arrangement per day from the 32-window pool + streak + best score; no energy gate, no push-notification dependency.
- **Escalation:** 7×7 grids, two lamps, two prisms and two dye panes arrive in the second half, so the "one more window" loop keeps showing a new room shape.
- **Ending payoff:** a large rotating rose window and aggregate stats; title copy changes to ENTER THE ATELIER after completion.

## 7. Screen flow & UX

1. **Title** — rose window hero, BEGIN/CONTINUE/ENTER THE ATELIER primary, JOURNEY, DAILY WINDOW, HOW TO PLAY, SETTINGS, footer "36 windows · no timer · fully offline".
2. **Journey** — six chapter cards with progress, star totals and (once earned) a 30 pt flawless seal badge; a top **ATELIER GALLERY · n / 36 RESTORED** entry; window pills in a two-column grid (4 or 8 per chapter); completed windows get gold edges; locked chapters show a muted card and "Complete the previous chapter to open these windows." A completed but imperfect chapter reads "Chapter restored. x of y windows at three stars."
3. **Atelier Gallery** — header back/title/restored count, summary strip (restored, flawless windows, seals), then one section per chapter with a 28 pt seal medallion and a two-column grid of 36 unique `WindowTile` cards. Each tile draws a deterministic three-lancet stained-glass window with a motif by window number, title, best stars, and `SEALED` / `UNLIT` state. Restored tiles glow in the chapter accent and open the window on tap; sealed/unlit tiles explain what is needed and stay on the gallery.
4. **Chapter intro modal** — blocker + ornate panel, chapter numeral/title/tagline/quote, ENTER THE WINDOW.
5. **Game** — top bar (back, chapter·title or daily date, help), window number/name (`WINDOW nn OF 36`), 320×320 board (7×7 cells scale down inside the same frame), HUD card (one dot per lantern, lit/unlit, `n of m lanterns awake`, taps·par·hints), HINT/UNDO/RESET, closing quote.
6. **Result modal** — small rose window, kicker, title, animated 3★, taps/hints/par stats, encouraging line (replaced by "Three stars — flawless chapter seal earned." when a chapter's final window seals the chapter at 3★), NEXT WINDOW/SEE THE ATELIER/BACK TO TITLE + REPLAY.
7. **Ending** — large rose window, "The atelier is awake.", stats card (36 windows, 108 stars, daily streak), row of six seal medallions with caption ("n of 6 flawless chapter seals" / "Every chapter flawless — all six seals earned."), JOURNEY / GALLERY / TITLE.
8. **How To Play** — intro card (mentions two-lamp and 7×7 late windows), four illustrated legend cards (mirrors, prisms, dye glass, lanterns), quiet rules, Daily Window and Atelier Gallery/seal explanation.
9. **Settings** — Sound, Reduce Motion, High Contrast, Larger Text toggles; RESET ALL PROGRESS with two-tap confirm (3 s auto-disarm); local-only note.

**iPad width polish:** every full-screen builder computes side margins via `_page_margin(..., max_width)`: content columns cap at 400 pt (title/journey/howto/settings/ending) or 352 pt (game) and centre on wider canvases, leaving the midnight backdrop visible on both sides.

**Accessibility:** reduce motion stops drifting dust/rays/rotation animations; high contrast deepens backdrop and strengthens pane edges; larger text scales UI copy by 15%; all interactive targets ≥ 34 pt at base; icon + text + colour redundantly encode lantern state.

**Feedback:** piece rotation tween + pulse ring, hint gold frame + hint text toast, undo/reset toasts, procedural click/rotate/prism/lantern/solve/star/hint/deny/ending sounds and ambient pad; all audio generated at boot, no assets to download. Toasts hide automatically on screen change or result modal.

## 8. Art & audio direction

- **Palette:** midnight navy `#060A18`→`#0D1733`, brass/gold `#C9A25B`/`#E8C27A`/`#FFE7B0`, cream `#FFF6E2`, jewel accents ruby/coral, emerald, sapphire, violet, amber. Six chapter accent colours: brass `#C7A56A`, violet `#B891FF`, amber `#FFD37A`, garden gold `#F2B45E`, dye teal `#4ED1C7`, master rose `#FF8FA3`.
- **Rose window:** custom `TitleArt` drawing — 12 leaded outer petals with facet shading and specular ridge, 8 inner star petals, multiple brass rings, soft halo, light rays, jewel tips, pulsing light heart. Reused at title, chapter cards, result cards, ending and (through `render_icon.gd`) the app icon.
- **Backdrop:** full-screen canvas shader — vertical night gradient, low centre glow, diagonal light shafts, drifting stardust, film grain, vignette; accent colour follows the chapter.
- **Board:** glass-pane wells, brass frame with corner ornaments, stone diamond walls, dye panes with etched triangles and jewel tint, target-coloured lanterns with petal bezels and lit halo, layered beams (glow/mid/core/hot + travelling sparks), metallic mirrors with rotation tween, triangular prisms with tri-colour crystal edges.
- **Audio:** 100% procedural (11,025 Hz mono WAV): modal D Dorian pad loop with bass, chords and shimmer; short glass chimes for interaction. Ships no audio files and no licences to track.

## 9. Technical implementation

- **Engine:** Godot 4.8, GL Compatibility, portrait 360×640 base, `canvas_items` stretch + `expand`; intended iOS minimum 16.0, ETC2/ASTC import enabled; Xcode 27 / iOS 27 SDK is the planned archive path when the project reaches the release stage.
- **State:** single JSON at `user://glass_atelier_save.json` (completed map, daily_done, daily_last, streak, ending_seen, four preferences). Tolerant parser (`JSON.new().parse`) silently falls back on corrupt data.
- **No network / permissions / third-party SDKs.**
- **Testability:** `save_path_override`, `set_forced_date`, named nodes for every button/modal, real `_gui_input` synthesis for board taps in the playthrough test, deterministic screenshot fixtures.
- **Authoring pipeline:** `tools/level_search.py` generates candidate levels with explicit quality constraints (boundary sources, unique solution, every filter changes a beam, every prism performs white splitting, all filters/prisms used by the canonical route, minimum 2 lantern colours); `tools/trace_final.py` prints canonical light paths for hints; `tools/verify_selected.gd` cross-checks selections with the in-engine solver; `tests/test_rules.gd` re-verifies all 36 shipped windows.
- **Bundle id & export preset:** `com.lixing.echoes.glassatelier` in `export_presets.cfg` (iOS 16.0 minimum, arm64, ETC2/ASTC, `export_project_only=true`, excludes tests/tools/shots/store/docs; team `98KA35Y747`; app version 1.0 build 1). No signed archive or ASC record exists yet.
- **Release assets:** `index.html`, `privacy.html`, `support.html` static English Pages bundle with local assets only; `tools/make_store_shots.py` composes 8 iPhone 6.9" (1320×2868) + 8 iPad 13" (2064×2752) marketing frames; `tools/check_pages.py` validates pages, links, image dimensions and bundle counts; `.github/workflows/ci.yml` runs tests, captures all three tiers, composes store frames and checks Pages.

## 10. Scope: release candidate v0.3

**In this build (done):** full core simulation, **36 windows / 6 chapters**, par and star system, hints with colour text/undo/reset, chapter intro cards, result modal, ending (36/36, 108/108, 6 seals), daily generator over windows 05–36 + streak, **Atelier Gallery with 36 collectible stained-glass tiles and six flawless chapter seals**, full screen flow, 4 accessibility toggles, sound/music, reset-all with confirm, iPad-width content caps, icon, **17 raw screenshots in each of three tiers**, **8 iPhone + 8 iPad App Store frames**, static landing/privacy/support pages, iOS export preset, CI workflow, **1,559 automated checks**, docs.

**Still to do before submission:**
1. User review/acceptance of v0.3 (campaign length, name, price US$2.99 vs US$3.99, bundle id `com.lixing.echoes.glassatelier`).
2. Push repository to GitHub, enable Pages so privacy/support URLs go live and return 200; run the CI workflow remotely.
3. Xcode 27 / iOS 27 SDK archive and upload only after submission unfreezes; create ASC record + metadata + privacy answers + availability excluding mainland China + App Store screenshots, then submit via reviewSubmissions.
4. Polish backlog: device haptics, real-device audio/visual check, optional shape-coded colour-blind mode, subtle board entrance animation, expanded How-to examples.

## 11. Risks & mitigations

- **4.3(b) / similarity:** original beam-splitting with three-state prisms and additive colours; every window is a logic grid first, art second.
- **Puzzle difficulty spikes:** par is the true minimum and every level has a unique solution; chapters IV–VI ramp 6×6 → 7×7 and single → double lamps/prisms. The 8-window late chapters give room to explore each new room type.
- **Accessibility:** colour-blind players can rely on lantern target bezel positions and high contrast; consider a future palette/shape-coded toggle.
- **Review/rejection** is not a concern until submission; keep all claims in metadata factual.

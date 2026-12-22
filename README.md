# Echoes: The Glass Atelier

A midnight stained-glass light-bending puzzle for iPhone and iPad. Turn mirrors and prisms, split white light into ruby, emerald and sapphire, send it through dye glass, and wake every lantern in the old atelier.

> **Status: release candidate build (v0.3).** Full 36-window / 6-chapter campaign plus the **Atelier Gallery** (36 collectible stained-glass window tiles) and **six flawless chapter seals**, Daily Window, accessibility options, procedural audio, 1024 icon, 17 screenshots in each of three tiers, 8+8 App Store marketing frames, static English landing/privacy/support pages, iOS export preset and GitHub Actions CI are in place. No App Store Connect record, Xcode archive or upload has been done; submission stays frozen until Field Notes clears review.

## Play the build

Requires Godot 4.8 (GL Compatibility). From this folder:

```bash
# First import (fonts, icon)
/home/user/.tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --import

# Run the game window
/home/user/.tools/godot/Godot_v4.8-stable_linux.x86_64 --path .
```

Target viewport is 360×640 portrait with `canvas_items` + `expand`; content columns cap at 400 pt on iPad-width screens. Layouts were rendered and reviewed at 360×640, 1320×2868 (iPhone 6.9") and 2064×2752 (iPad 13").

## Rules in one minute

- Every window hides a path for light. Tap any **mirror** or **prism** to turn it; beams update in real time.
- A **mirror** has two states (`/` and `\`) and bends a beam 90°.
- A **prism** has three states. White light splits into three colours in the order left / straight / right; each tap cycles which colour travels straight. Coloured light passes through unchanged.
- **Dye glass** recolours any beam that crosses it. Late windows combine two dye panes, two lamps or two prisms. **Lead walls** block light. Empty panes let every beam pass.
- A **lantern** wakes only when its exact colour reaches it. Light every lantern to restore the window.
- No timer, no fail state. **HINT** turns the next piece toward the valid window, highlights it and shows a short colour hint; **UNDO** takes any move (including a hint) back; **RESET** restores the board but keeps hints.
- Stars: 3★ for solving at or under par with no hints; 2★ for no hints, or solving within par + 2 with hints; otherwise 1★. Hints cap a window at 2★.
- **Daily Window** deterministically rearranges one of windows 05–36 from the local date, with no network call, and grows a consecutive-day streak.

## Screens

Title → Journey (6 chapters, 36 windows, flawless seal badges) → **Atelier Gallery** (36 collectible window tiles, chapter seal progress) → Chapter intro → Game → Result → Ending (36/36, 108/108, six seals). Also How To Play, Settings (Sound, Reduce Motion, High Contrast, Larger Text, two-tap Reset All Progress), and Daily Window.

The **Atelier Gallery** turns every restored window into a jewel-toned triptych tile: sealed tiles stay dark, restored tiles glow in their chapter colour with their best star count, and tapping a restored tile reopens it. Finishing every window of a chapter at three stars earns that chapter's **flawless seal**; seals appear on Journey, in the final-window result message, and across the ending screen.

## Project layout

```
scenes/GlassAtelier.tscn      Main scene
scripts/engine.gd             Deterministic beam simulation, star rules and offline solver
scripts/data.gd               6 chapters, 36 window definitions, daily generator
scripts/game_state.gd         Save data, puzzle session, hints/undo/reset, streak
scripts/synth_audio.gd        Procedural chimes and low atelier pad
scripts/backdrop.gd + shaders/backdrop.gdshader   Animated midnight backdrop, six chapter accents
scripts/title_art.gd          Hand-drawn rose window artwork (title/chapter/result/ending)
scripts/board.gd              Board rendering, beams, lanterns, input, pulses
scripts/star_row.gd           Brass star reveal
scripts/rule_diagram.gd       How-to diagrams
scripts/window_tile.gd        Atelier Gallery stained-glass tile (Button, deterministic art per window)
scripts/seal_badge.gd         Wax-seal style flawless chapter medal
scripts/main.gd               All screens (incl. Gallery), modal flow, accessibility, persistence wiring
scripts/capture_shots.gd      Deterministic screenshot driver
scripts/render_icon.gd        1024×1024 icon renderer from in-game artwork
tests/test_rules.gd           864 deterministic engine/data checks (incl. uniqueness + true min taps)
tests/test_state.gd           27 save/session/seal checks
tests/test_playthrough.gd     668 UI flow checks (36 windows, gallery, seals, daily, settings, ending)
assets/icon.png               1024×1024 RGB app icon (no alpha)
assets/fonts/                 Noto Serif Display + Lato (OFL)
shots/                        17 screens at 360×640
shots_tall/                   17 screens at 1320×2868
shots_wide/                   17 screens at 2064×2752
store/                        8 iPhone 6.9" + 8 iPad 13" composed App Store frames
index.html / privacy.html / support.html   Static English Pages bundle (not yet deployed)
export_presets.cfg            iOS preset (bundle com.lixing.echoes.glassatelier)
.github/workflows/ci.yml      Tests, screenshots, store frames and Pages validation
tools/                        Offline level pipeline, screenshot composer, Pages checker
docs/                         GDD, release candidate report, App Store metadata draft
```

## Verification

```bash
for t in test_rules test_state test_playthrough; do
  /home/user/.tools/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script tests/$t.gd
done
```

Latest run: `RULES PASS: 864 checks`, `STATE PASS: 27 checks`, `PLAYTHROUGH PASS: 668 checks` — **1,559 checks, 0 failures**.

Every window is validated by the offline solver: starts unsolved, canonical solution solves, every lantern is lit, exactly one arrangement solves it, and `par` equals the true minimum taps. All new dye panes actively recolour a beam, and every prism splits white light in the canonical route.

Screenshots and App Store frames:

```bash
GLASS_SHOT_DIR="$PWD/shots" xvfb-run -a -s "-screen 0 800x1400x24" \
  /home/user/.tools/godot/Godot_v4.8-stable_linux.x86_64 --path . --resolution 360x640 --script scripts/capture_shots.gd
# Use 1320x2868 with -screen 0 1400x3000x24 → shots_tall (17 shots)
# Use 2064x2752 with -screen 0 2400x3200x24 → shots_wide (17 shots)
python3 tools/make_store_shots.py shots_tall shots_wide store
python3 tools/check_pages.py
```

## Scope guardrails for this stage

- No App Store Connect record or write, no Xcode archive/upload, no submission for this project yet; new submissions stay frozen until Field Notes finishes review. The pages and CI exist locally but have not been pushed/deployed. The project is initialized as a local git repository on `main` (v0.3 commit `1e8adeb`), with no remote configured.
- No network permission, no account, no analytics, no ads, no IAP; everything is stored locally in `user://glass_atelier_save.json`.
- All in-game copy is English. Planned store availability excludes mainland China, consistent with the other apps.
- Next stage: lock final name/price (US$2.99 vs US$3.99) and final bundle id if changed; push Pages/CI when GitHub credentials are available; set up Xcode 27 / iOS 27 archive and ASC record once submissions are unfrozen.

See `docs/GDD.md`, `docs/PROTOTYPE_REPORT.md` and `docs/APP_STORE_METADATA_DRAFT.md`.

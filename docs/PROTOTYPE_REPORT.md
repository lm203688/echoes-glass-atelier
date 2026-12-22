# Release Candidate Report — Echoes: The Glass Atelier (v0.3)

Date: 2026-12-23 · Environment: Linux VM (`/home/user/Doubao/chats/38459585081558274/EchoesGlassAtelier`) · Godot 4.8 stable (Linux, GL Compatibility)

## 1. What changed in v0.3

v0.2 delivered the full 36-window / 6-chapter campaign. v0.3 turns that build into a release candidate by adding the retention meta layer and every local release asset that does not require App Store Connect or GitHub credentials.

### Atelier Gallery (new)

- **36 collectible stained-glass window tiles.** `scripts/window_tile.gd` is a custom `Button` that deterministically draws a three-lancet pointed-arch window for each window: jewel colours rotate through eight glass tones, the central motif varies by window number (rose, diamond, prism, sunburst, quatrefoil, crescent flame), and each card shows `WINDOW nn`, the window title, and its best 3★ row.
- **Collectible states.** Restored tiles glow in their chapter accent colour and show their best stars; unlit tiles are dark with `UNLIT`; locked-chapter tiles are darker still with `SEALED`. Tapping a restored tile reopens that window directly (no chapter intro), while sealed/unlit tiles explain what is still needed with a toast.
- **Chapter-grouped gallery screen.** `_show_gallery()` in `scripts/main.gd` renders a summary strip (restored, flawless windows, seals), then one card header per chapter with its 28 pt seal medallion and a two-column tile grid, inside a scroll view. Reachable from the Journey top button (`ATELIER GALLERY · n / 36 RESTORED`) and from the ending screen.
- **Six flawless chapter seals.** `scripts/seal_badge.gd` draws a brass wax-seal medal for chapters where every window holds 3★. Earned seals appear on the Journey chapter header, in the Gallery chapter header, and in a six-medal row on the ending screen (locked silhouettes before earning). The final window of a chapter at 3★ changes the result line to “Three stars — flawless chapter seal earned.”

### State additions

- `GameState.flawless_chapter(chapter)`, `flawless_seals()`, `flawless_windows()`, `chapter_three_star_count(chapter)` — pure derivations from the existing `completed` save map, so no migration and no new save keys were needed. Corrupt-save fallback and Reset All Progress remain unchanged and keep preferences.

### Release assets

- **App Store frames.** `tools/make_store_shots.py` composes **8 iPhone 6.9" frames (1320×2868)** and **8 iPad 13" frames (2064×2752)** from `shots_tall/` and `shots_wide/`: midnight-navy gradient, jewel light shafts, brass-framed device shot, serif headline, brass rules, jewel studs, stained-glass horizon and footer. Order: title, Journey, Atelier Gallery, partial prism/dye beams, solved finale board, three-star result, Daily Window, ending.
- **Static English Pages bundle.** `index.html`, `privacy.html`, `support.html` with local assets only, no scripts, no external URLs. Landing page covers rules, six-chapter table, 8 store frames, features, privacy and links; privacy policy is the Data Not Collected policy; support page covers quick start, exact rules, star formula, hints/undo/reset, Daily Window, Gallery, flawless seals, accessibility, reset and contact (`lm203688@gmail.com`).
- **Pages validator.** `tools/check_pages.py` verifies three pages, local-only refs, anchors, 16 store frame dimensions, 17×3 raw captures, 1024 RGB icon, required copy and the iOS preset. Current output: `PAGES OK: 3 pages, 16 store frames, 51 captures, local refs and anchors valid`.
- **iOS export preset.** `export_presets.cfg` defines preset `iOS`, `com.lixing.echoes.glassatelier`, min iOS 16.0, arm64, ETC2/ASTC project, team `98KA35Y747`, version 1.0 build 1, `export_project_only=true`, excluding tests/tools/shots/store/docs/CI/markdown/HTML. No archive or upload performed.
- **CI workflow.** `.github/workflows/ci.yml` runs config/boot check, asset import, three test suites, three screenshot captures (17 each), store-frame composition, Pages validation and artifact upload.
- **Screenshot driver.** `scripts/capture_shots.gd` now produces 17 raw captures per tier (added `02c_gallery.png`, `02d_gallery_late.png`), shows Chapter I flawless in the gallery fixture, and uses an all-3★ 36-window fixture for the ending so the ending screenshot honestly shows 36/36, 108/108 and all six seals.

**Not done (needs credentials or unfreeze):** no Git repository init/push, no live GitHub Pages URL, no ASC record, no signed Xcode 27 archive, no TestFlight, no upload or submission. Field Notes monitoring/freeze rules remain untouched.

## 2. Verification results

| Suite | Command (headless) | Result |
|---|---|---|
| Rules & data | `tests/test_rules.gd` | **RULES PASS: 864 checks, 0 failures** |
| Save / session / seals | `tests/test_state.gd` | **STATE PASS: 27 checks, 0 failures** |
| UI playthrough | `tests/test_playthrough.gd` | **PLAYTHROUGH PASS: 668 checks, 0 failures** |
| Selected-level solver | `tools/verify_selected.gd` | **24/24 OK, bad=0** (unchanged levels) |
| Pages / assets | `python3 tools/check_pages.py` | **PAGES OK: 3 pages, 16 store frames, 51 captures** |
| Import / boot | `--headless --path . --import`, `--quit-after 3` | exit 0 |
| Pages render | headless Chromium at 1440×900 and 390×844 | no console errors, no horizontal overflow, all 8 screens loaded |

**Total automated checks: 1,559, 0 failures.**

### What the new checks cover

- **State (27):** fresh defaults, hint caps at 2★, undo after hint, par solve, unlock chain, reset preserves hints, save roundtrip, daily streak 1→2→gap→1, malformed-save fallback, reset keeps settings, and new seal derivation: one 3★ window is not a flawless chapter; a 2★ window blocks the seal; four 3★ windows earn Chapter I's seal; partial next chapter does not earn a second seal.
- **Playthrough (668):** fresh Journey shows `0 / 36 RESTORED`; Gallery empty state has 36 tiles, locked seal, locked `w13`; tapping unlit `w01` toasts “Restore this window to add it to the gallery.”; tapping sealed `w13` toasts “Restore the previous window first.”; Back returns to Journey and hides the toast. During the campaign, w04 at 3★ asserts Chapter I flawless + the result celebrates the seal. At the ending, all six seals are earned, the full-seal caption appears, Journey shows `ChapterSeal1`/`ChapterSeal6` and `36 / 36 RESTORED`, Gallery shows 36 / 36 and 6 / 6, `GalleryTile_w36` is lit at 3★, `GallerySeal6` is earned, and tapping restored `GalleryTile_w01` reopens w01 without a chapter intro.

## 3. Artifact inventory

| Artifact | Path | Notes |
|---|---|---|
| Playable project | `./` | Godot 4.8, 36 windows, 6 chapters, Gallery + seals |
| Core scripts | `scripts/` | incl. new `window_tile.gd`, `seal_badge.gd`; `main.gd` gallery/ending/journey updates |
| 1024 icon | `assets/icon.png` | RGB, 1024×1024, no alpha (unchanged) |
| Raw captures | `shots/`, `shots_tall/`, `shots_wide/` | 17 PNGs each at 360×640 / 1320×2868 / 2064×2752 |
| App Store frames | `store/` | 8 iPhone + 8 iPad composed marketing frames |
| Static pages | `index.html`, `privacy.html`, `support.html` | English, local assets, no scripts; not yet live |
| Export preset | `export_presets.cfg` | iOS, `com.lixing.echoes.glassatelier` |
| CI | `.github/workflows/ci.yml` | test + capture + store frames + pages validation |
| Tools | `tools/` | level pipeline + `make_store_shots.py` + `check_pages.py` |
| Tests | `tests/` | 3 suites, 1,559 checks |
| Docs | `README.md`, `docs/` | README, GDD, this report, metadata draft |

Raw capture order (17, same names in all tiers): 01 title, 02 journey, 02b journey late chapters, 02c gallery top, 02d gallery mid-campaign, 03 chapter intro (V), 04 window 29 start, 05 partial dye split (w24), 06 hint + toast, 07 finale solved board (w36), 08 result, 09 how-to, 10 settings, 11 daily, 12 ending, 13 high contrast, 14 larger text.

Store frame order (8): 01 title “BEND THE LIGHT. WAKE THE GLASS.”, 02 Journey “SIX CHAPTERS. THIRTY-SIX WINDOWS.”, 03 Gallery “EVERY WINDOW, A PANE OF LIGHT.”, 04 partial beams “SPLIT WHITE LIGHT INTO JEWELS.”, 05 solved finale “EVERY LANTERN AWAKE.”, 06 result “THREE STARS. NOT A RAY WASTED.”, 07 Daily Window “A NEW WINDOW EVERY DAY.”, 08 ending “THE ATELIER IS AWAKE.”

Visual review notes:
- Gallery at 360×640: tile art reads clearly as leaded triptychs; rose, diamond, prism, sunburst and quatrefoil motifs are distinct; Chapter I earned seal is legible; summary strip and chapter headers fit without clipping.
- Gallery at iPad 13": 400 pt content column remains centred with clean midnight margins; tiles keep comfortable tap size and art detail.
- Ending now shows six gold seals, 36/36, 108/108 and the dynamic all-seals caption; three-button JOURNEY / GALLERY / TITLE row fits at 360 width.
- Store frames at both iPhone 6.9" and iPad 13": headline, brass frame and footer do not collide with the screenshot; all eight frame pairs are 1320×2868 and 2064×2752.

## 4. Known limitations / open questions

- No live Pages URL, git remote, Xcode archive or ASC record yet; these need credentials or the Field Notes freeze to clear.
- Final name (`Echoes:` prefix), price (US$2.99 vs US$3.99), and bundle id `com.lixing.echoes.glassatelier` remain open for user confirmation.
- How-to legend diagrams remain small (92×62) at 360 width; copy carries the explanation.
- No shape-coded colour-blind toggle yet; lantern target bezels repeat the colour cue.
- Device haptics and real-device audio/visual verification are not possible on the Linux VM.
- Godot prints ObjectDB leak warnings on quick exit from screenshot/test runs; no impact on results.
- Pages were rendered locally in headless Chromium at 1440×900 and 390×844: no console errors, no horizontal overflow, and a mobile header wrapping issue was fixed; live deployment still awaits GitHub auth.

## 5. Recommended next steps

1. Review the 16 store frames and gallery screenshots; confirm name, price and bundle id.
2. When GitHub auth is available: push the repository, enable Pages, verify landing/privacy/support return 200 and check the CI run.
3. When Field Notes clears review and submissions unfreeze: generate the Xcode 27 / iOS 27 export project, archive, upload, create the ASC record, metadata, privacy answers, availability excluding mainland China, and submit via `reviewSubmissions`.
4. After approval: back up source, screenshots, metadata, pages and release artifacts to the Windows backup directory per policy, then monitor read-only.
5. Optional polish: shape-coded colour-blind mode, subtle board entrance animation, device haptics, expanded how-to examples.
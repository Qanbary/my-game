# D03 — Localization Progress (Persian + English)

**Date:** 2026-12-14

## 1. Persian

- **Font:** `assets/fonts/ssne_ui_font.tres` is a `SystemFont` that prefers Persian-capable families
  (`Vazirmatn`, `Vazir`, `Noto Naskh Arabic`, `Noto Sans Arabic`, `Droid Arabic Naskh`, `sans-serif`)
  and allows system fallback. `project.godot` sets it as `gui/theme/custom_font`, so every Control
  uses it instead of the engine default font, which contains no Arabic-script glyphs.
- **Why a system font and not a bundled file:** the repository cannot take a binary font through the
  current commit path. Bundling Vazirmatn (SIL OFL) later is still recommended; it removes the last
  dependency on the device font set. The subset used for testing was 78 KB (TTF) and covered
  U+0020–00FF, U+0600–06FF, U+200C–200F, U+FB50–FDFF.
- **Direction:** `SSNEUiLocalizer` sets `layout_direction` to RTL for `fa`/`ar`/`he`/`ur` on every
  Control of the running scene, and to LTR otherwise. Persian screens are now RTL everywhere, not
  only in the main menu.

## 2. English

- **Service:** `ssne_core/localization/ui_localizer.gd`, autoload `SSNEUiLocalizer`.
  It translates the UI that is built in code, because Persian strings are hard-coded literals.
- **Data:** `localization/en/fa_to_en.json` maps an exact Persian string to English (83 entries so
  far: boot screen, main menu, origin/prologue overlay, settings, data inspector, diagnostics, and
  the most frequent HUD labels and stat names).
- **Dynamic messages** that end with a variable part are handled by `PREFIX_RULES` in the service
  (scene-flow error panel and the recovery dialog).
- **Refresh:** the pass runs on scene change and on locale change. While English is active it also
  re-scans at most once per second, and only when the node count changed, so text created later
  (for example the origin overlay) is translated without a per-frame cost.

### How to extend the English coverage

1. Find a Persian literal in a script, for example `"آمار جنگجوی پارسی"`.
2. Add it as a key in `localization/en/fa_to_en.json` with its English text.
3. Nothing else is needed: the next refresh pass translates the Control that shows it.

Remaining work: about 2,300 Persian literals are still untranslated, mostly inside the 3D HUD,
inventory, world map and quest text. They stay Persian in English mode until they are added to the
map. Bulk extraction of those literals is the next step, then translation in themed batches
(combat, inventory, quests, world).

## 3. Verification

- Clean headless import after the change.
- Main menu in English: 27 of 27 visible texts were English (title, subtitle, badge, buttons,
  settings labels, data panel, diagnostics).
- Persian run: 55 Controls received RTL direction.
- Boot, main menu and Chenar Village still run with no new script errors.
- Not verified: actual glyph rendering on the phone. The test machine has no fontconfig, so the
  system font cannot be resolved there. Check on the device that Persian text looks unchanged and
  that English text uses the same font family.

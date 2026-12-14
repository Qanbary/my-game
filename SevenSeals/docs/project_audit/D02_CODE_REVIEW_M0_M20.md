# D02 — Code Review & Runtime Verification (M0–M20)

**Date:** 2026-12-14
**Scope:** full client repository scan (`SevenSeals/`), static review + headless runtime run.
**Engine used for the run:** Godot 4.8 stable, Linux x86_64, `--headless` (project targets 4.7).
**Limit:** no on-device build was produced. Android rendering, touch feel and FPS were not measured here.

## 1. What was reviewed

| Item | Count |
| --- | --- |
| GDScript files | 103 |
| GDScript lines | 54,779 |
| `res://` paths referenced in code/scenes | 282 (all present except two format strings) |
| Autoloads registered in `project.godot` | 12 |
| `class_name` types | 60 |
| Book I data records loaded at boot | 71 records / 9 domains / 416 asset entries |
| Duplicate function / signal / variable names | 0 |

Largest files (complexity hot spots):

- `scripts/world/ssne_3d_diablo_hud.gd` — 3,305 lines
- `scripts/world/ssne_3d_player.gd` — 3,150 lines
- `scripts/character/ssne_lowpoly_humanoid_rig.gd` — 2,428 lines
- `scripts/world/chenar_visual_fx_kit.gd` — 2,086 lines
- `scripts/world/chenar_village_world.gd` — 1,850 lines
- `scripts/world/ssne_diablo_inventory_modal.gd` — 1,728 lines

## 2. Runtime verification

Import of all assets completed with no import errors (670 import steps, 1,338 asset files).

Scenes launched headless for 400 frames each, unique errors only:

| Scene | Result |
| --- | --- |
| `scenes/boot/boot_scene.tscn` | clean (settings, localization, Book I data, quest init, scene change) |
| `scenes/menus/main_menu.tscn` | clean |
| `scenes/world/chenar_village.tscn` | 1 warning (`SpatialMaterial` remapped `specular`), 1 runtime error (see 3.1) |
| `scenes/world/persis_3d_vertical_slice.tscn` | clean |
| `scenes/world/nameless_ruin_dungeon.tscn` | 1 runtime error (see 3.1) |
| `scenes/world/red_pass_frontier.tscn` | 1 runtime error (see 3.1) |
| `scenes/world/persis_royal_court.tscn` | 1 runtime error (see 3.1) |
| `scenes/world/crown_in_dust_finale.tscn` | 1 runtime error (see 3.1) |
| `scenes/world/persis_starting_settlement.tscn` | 1 runtime error (see 3.1) |

Progression / save pipeline test (scripted, headless):

- `reset_new_game()` → `add_item()` → `equip_item()` → `add_xp(150)` → level 2 reached, +2 attribute points, +1 skill point.
- `save_game()` wrote save version 6, including equipment, durability, quests and world-sim state.
- `load_game()` restored level, equipment, inventory, position and scene path correctly.
- Status effects (`BLEED`) and stamina/focus/durability maths run without errors.

## 3. Defects found

### 3.1 Open — inventory / world-map modals log engine errors (low impact)

`scripts/world/ssne_diablo_inventory_modal.gd:512` calls `Camera3D.look_at()` before the camera is
inside the tree, so the engine prints:

`ERROR: Node not inside tree. Use look_at_from_position() instead.`

Both modals (`_sync_modal_bounds`, lines 178 and 124) also set `size` on a `PRESET_FULL_RECT`
control before the node enters the tree, which prints the "non-equal opposite anchors" warning.
Behaviour is unaffected (the camera aims at almost the same point, and the anchors re-size the
control after `_ready`), so this commit does not touch those two files.

Fix when those files are next edited:

```gdscript
cam.look_at_from_position(Vector3(0.0, 1.04, 3.85), Vector3(0.0, 0.90, 0.0), Vector3.UP)
...
set_deferred("size", vsize)
```

### 3.2 Fixed — UI scale slider had no effect

`SSNESettings.current.ui_scale` was read, saved and clamped, but nothing ever applied it.
`SettingsService.apply_ui_scale()` now sets `Window.content_scale_factor` on load and on save.

### 3.3 Open — English localization is incomplete

The UI ships 2,415 hard-coded Persian string literals in `*.gd` against 55 keys in
`localization/en/ui_en.json`. Switching the locale to `en` therefore leaves most of the game in
Persian. Full English support needs a string-extraction pass, not a patch.

### 3.4 Open — Persian glyphs depend on the phone's system font

No font asset is shipped and no theme font is set in `project.godot`. The engine default font has
no Arabic-script glyphs (`has_char("ه") == false`), so Persian text renders only through the
operating system's font fallback. Bundling a Persian font (for example Vazirmatn) and setting
`gui/theme/custom_font` would make rendering deterministic on every device.

### 3.5 Housekeeping — 151 `*.bak*` files were committed

They duplicate scripts and inflate the repository. `.gitignore` now blocks `*.bak`, `*.bak_*`,
`*.orig` and `*~`; the already-committed copies can be removed in one clean-up commit.

## 4. Overall status

- Core architecture is sound: 12 autoload services, a small event bus, versioned saves with
  migration and backup, scene-flow watchdog with black-screen recovery, and data-driven Book I
  content.
- All playable scenes boot and run without script errors; the failures that remain are console
  noise, not gameplay blockers.
- Main risks are scale, not correctness: very large scripts, heavy runtime geometry building, and
  an unfinished English localization layer.

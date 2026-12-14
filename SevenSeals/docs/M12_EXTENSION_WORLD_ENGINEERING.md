# SEVEN SEALS — M12 EXTENSION: ADVANCED WORLD ENGINEERING & IMMERSION

**Baseline:** Extends M12 World & Region Master Production (Preserving M1–M12 without replacement)  
**Benchmark Region:** `persis` (`LOC-SET-START` — Persis Starting Settlement, `2200×1500`)  
**Engine Target:** Godot 4.7.2-stable | GDScript | `gl_compatibility` | Nearest-Neighbor (`filter=0`) | Android-First

---

## 1. GEOGRAPHICAL ENGINEERING & WATERSHED LOGIC `[FACT]` / `[DESIGN]`

Every Book I region is anchored to real southwestern Iranian plateau geomorphology (`Parsa` / Zagros foothills, ~500–330 BCE):

- **Persis Benchmark (`persis`, `1536m–1568m`, NW→SE slope)**:
  - **Watershed**: Subterranean gravity-fed **qanat** (`[FACT]`, Persian hydraulic engineering attested by Achaemenid era) taps the northern limestone aquifer (`1568m`), surfaces at the **Qanat Water-Gate (`1556m`)**, feeds terraced pomegranate/barley plots (`1552m`), and drains southeast toward the Royal Road valley (`1544m`).
  - **Settlement Placement Logic**: Mudbrick dwellings cluster on the dry sun-facing middle terrace (`1550m`) above seasonal flash-flood lines (`[FACT]`), with workshops downwind on the east/west flanks, bazaar near the east trade gate, and wild Zagros scrub/wolf edge kept south (`1536m`).
- **Regions 02–07 Geographical Continuity**:
  - `royal_road` (`1480m`): Alluvial gravel plain carrying the paved Achaemenid Royal Road (`[FACT]`), bounded by dry wadis.
  - `nameless_ruin` (`1320m`): Sunken eroded basalt sinkhole north of the highway (`[FICTION]`), collecting cool mountain shadow and stagnant mineral seepage.
  - `royal_court` (`1620m`): Artificial cut-stone terrace against the Kuh-e Rahmat foothill (`[FACT]` Persepolis terrace engineering), fed by rock-cut cisterns.
  - `red_pass` (`2150m`): High-altitude iron-oxide sandstone defile (`[DESIGN]`) controlling east-west mountain transit.
  - `west_watchpost` (`1780m`): Wind-exposed slate ridge commanding sightlines toward Sardis (`[FACT]`).
  - `crown_in_dust` (`1630m`): Scorched ceremonial limestone terrace overlooking the Marvdasht plain (`[FACT]` 330 BCE).

---

## 2. PROFESSIONAL LEVEL DESIGN — PERSIS BENCHMARK (`2200×1500`) `[DESIGN]`

At `Camera2D.zoom = 1.0` (`720×1280` viewport) and player walk speed `~210 px/s`, crossing Persis west-to-east takes `~10.5 seconds` (zero dead walking corridors):
- **Primary Route**: West Courtyard → Central Square (Azarbod) → Bazaar & East Caravan Gate → Royal Road portal.
- **Secondary Loop**: Central Square → Northern Stone Stairs → Qanat Spring & Black Stone Altar → Eastern Orchards → Back to East Gate (zero forced backtracking).
- **Safe vs. Danger Zoning**:
  - *Safe Core* (`y < 1120`): Settlement courtyard, bazaar, qanat terrace, workshops, patrolling guards.
  - *Frontier Danger Edge* (`y >= 1150`): Zagros wolf territory (`[1180, 1320]`) and eastern bandit outskirts.
- **Playable Environmental Puzzle (`M12-PUZ-PERSIS-QANAT`)**: Three linked **Qanat Sluice Stones** (1: سرچشمه شمال → 2: حوضچه شرقی → 3: کانال باغ انار) that must be cleared in hydrological flow order (upstream → downstream) to restore full irrigation pressure, shift Persis security/prosperity, and grant a permanent reward.

---

## 3. LIVING WORLD ECOSYSTEM & REACTIVE SCHEDULES `[DESIGN]`

NPCs in `m12_world_master.gd` dynamically respond to **4 live world drivers**:
1. **Time of Day** (`SSNEWorldSim`: بامداد / نیمروز / غروب / شب): Daytime work/patrol loops vs. nighttime hearth/brazier shelter.
2. **Regional Weather**: During `گردوغبار فلات` (Plateau Dust Wind) or `باران کوهستان` (Highland Rain), civilian artisans/farmers seek shelter near courtyards while guards hold gate posts.
3. **Regional Security**: When a region is `THREATENED` or `DISRUPTED`, guards tighten patrol speed (`+20%`) and warn the player in dialogue; when `SECURE`, merchants/farmers share prosperity lines.
4. **Quest & Puzzle State**: Completing `M12-PUZ-PERSIS-QANAT` updates the Qanat Keeper's and Farmer's dialogue to reflect restored water flow.
- **Ambient Wildlife**: Non-hostile Zagros village goats/doves graze in Persis orchards with distance-culled updates.

---

## 4. ATMOSPHERE & REGIONAL WEATHER SYSTEM `[FACT]` / `[DESIGN]`

Historically and geographically grounded Iranian plateau weather states (no modern or anachronistic conditions):
- `CLEAR` (**آفتابی صاف**): Crisp highland light, warm golden dust motes.
- `BREEZE` (**نسیم گرم فلات**): Gentle drifting golden pollen/dust.
- `DUST_WIND` (**گردوغبار فلات**): Warm ochre horizontal dust streaks (Persis, Royal Road, West Watchpost).
- `HIGHLAND_RAIN` (**باران بهاری کوهستان**): Cool diagonal mountain rain streaks (Persis, Red Pass, Royal Court).
- `ASH_DRIFT` (**غبار خاکستر**): Rising warm embers and ash (Crown in Dust, Nameless Ruin).

---

## 5. ADVANCED ARCHITECTURAL MODULARITY (7 CONSTRUCTION FAMILIES) `[FACT]` / `[DESIGN]`

Each region uses a distinct structural material family (never color-swapped clones):
1. **Persis**: Sun-dried ochre mudbrick + cedar timber lintels + carved sandstone terrace stairs + terracotta kilns (`[FACT]`).
2. **Royal Road**: Dressed limestone waystation arches + parasang milestones + dyed wool caravan awnings (`[FACT]`).
3. **Nameless Ruin**: Pre-dynastic dark weathered basalt monoliths + cracked ashlar vaults (`[FICTION]`).
4. **Royal Court**: Polished Persepolis cream limestone + double-bull capitals + lapis-glazed tiles (`[FACT]`).
5. **Red Pass**: Iron-rich red sandstone dry-stone bastions + timber signal towers (`[DESIGN]`).
6. **West Watchpost**: Arid grey slate ramparts + garrison supply tents (`[DESIGN]`).
7. **Crown in Dust**: Scorched marble columns + collapsed cedar roof beams (`[FACT]` 330 BCE).

---

## 6. PROFESSIONAL MAP, FOG OF WAR & NAVIGATION SYSTEM `[DESIGN]`

Unified 2-Tab Persian Map (`🗺 نقشه جهان و منطقه`):
- **World Map (`نقشه جهان`)**: Discovery-gated Fog of War — regions start shrouded (`ناشناخته`) until physically visited or unlocked, enforcing real Fast-Travel eligibility rules (plus a clearly labeled `حالت پیش‌نمایش سازنده` toggle for owner QA testing).
- **Regional Map (`نقشه منطقه`)**: Real-time `8×6` cell Fog-of-War grid revealed by player movement (`SSNEQuestSystem.objectives`), showing player position, discovered landmarks, puzzle/quest nodes, NPCs, legend, and **tap-to-place Custom Player Map Markers (`📌 نشانگر من`)**.

---

## 7. WORLD DENSITY & PLAYER EXPERIENCE AUDIT (ALL 7 REGIONS)

| Region | Dimensions | Walk Cross (W→E) | Landmarks + Interactables | Safe vs. Combat Split | Audit Finding & M12-Ext Action |
|---|---|---|---|---|---|
| `persis` (Benchmark) | `2200×1500` | `~10.5s` | 8 Landmarks, 5 Interactables (incl. 3-step Qanat Puzzle), 4 Living NPCs + Wildlife | 75% Safe / 25% South Edge | **Gold Benchmark** — zero dead zones, clear terraced sightlines, full exploration loop. |
| `royal_road` | `2400×1500` | `~11.4s` | 3 Landmarks, 2 Interactables, 1 Courier + Waystation Cast | 45% Waystation / 55% Highway | Strong west-east sightline; northern ruin fork clearly marked by milestone cairns. |
| `nameless_ruin` | `2000×1680` | `~9.5s` | 3 Landmarks, 2 Interactables, 1 Scholar + Guardian Arena | 20% Vestibule / 80% Dungeon | Tight dungeon pacing; vertical south→north progression toward boss sanctum. |
| `royal_court` | `2300×1500` | `~11.0s` | 3 Landmarks, 2 Interactables, 1 Archive Scribe + Court Cast | 100% Diplomatic Hub | Clear ceremonial axis; archive wing separated from courtyard qanat. |
| `red_pass` | `2500×1600` | `~11.9s` | 3 Landmarks, 2 Interactables, 1 Pass Lookout + Raiders | 25% Camp / 75% Canyon | Chokepoint ambush pacing; watchtower sightline dominates northwest approach. |
| `west_watchpost` | `2400×1500` | `~11.4s` | 3 Landmarks, 2 Interactables, 1 Sergeant + Vanguard | 40% Bastion / 60% Ridge | High visibility east-west frontier line; clear transition to Persepolis finale. |
| `crown_in_dust` | `2600×1650` | `~12.4s` | 4 Landmarks, 2 Interactables, 1 Witness + Finale Boss | 20% Approach / 80% Terrace | Dramatic ember-lit processional walk; no filler rooms before finale altar. |

---

## 8. ANDROID WORLD PERFORMANCE BUDGET `[DESIGN]`

- **NPC & Wildlife Distance Culling**: `_M12PatrolNPC` and `_M12AmbientWildlife` throttle/pause movement updates when `distance_to(player) > 920.0 px` (`~1.3×` screen width), saving Android CPU & battery.
- **Texture Memory**: All 16 M12/M12-Ext PNGs use indexed/optimized RGBA PNGs (`128–256px`, total `< 1.8 MB` on disk, `< 5 MB` VRAM uncompressed) under `gl_compatibility`.
- **Fog-of-War Efficiency**: `8×6 = 48` cells updated on a `0.35s` timer (not per-frame), serialized as a compact 48-char bitstring in `SSNEQuestSystem.objectives`.
- **Clean Scene Transitions**: All dynamic nodes attach inside `scene_root`, so Godot frees 100% of regional particles, timers, and textures automatically on `change_scene_to_file()`.

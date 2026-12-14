# SEVEN SEALS — M12 WORLD & REGION MASTER PLAN (BOOK I: THE FIRST SEAL)

**Baseline:** Godot 4.7.2-stable | GDScript | `gl_compatibility` | Nearest-Neighbor (`default_texture_filter=0`) | Orthographic 3/4 2D Y-Sorting | `720×1280` Portrait-Mobile  
**Era Anchor:** `ERA-01` — Achaemenid Empire (`~500–330 BCE`) `[FACT]`  
**Canonical Scope:** All 7 Book I Regions (`persis`, `royal_road`, `nameless_ruin`, `royal_court`, `red_pass`, `west_watchpost`, `crown_in_dust`).

---

## 1. MACRO-WORLD GEOGRAPHY & TOPOLOGY `[FACT]` / `[DESIGN]`

Book I unfolds across the southwestern highlands and imperial arteries of the Achaemenid heartland (`Parsa` / Persis) extending northwest along the Royal Road toward the Zagros passes and western frontier outposts:

1. **Elevation & Landform Gradient**:
   - **Highland Foothills (`persis`, `~1550m`)**: Terraced mudbrick agricultural settlement fed by a subterranean qanat channel (`[FACT]`), framed by limestone outcrops, cypress groves, and pomegranate orchards.
   - **Imperial Artery (`royal_road`, `~1480m`)**: Paved limestone-and-gravel highway marked by parasang milestones (`[FACT]`), linking rural Persis to the caravan waystation, northern dry-stone ruin trail, and eastern imperial capital.
   - **Sunken Pre-Achaemenid Basin (`nameless_ruin`, `~1320m`)**: Eroded sunken sanctuary predating the current dynasty (`[FICTION]`), carved into dark basalt and weathered ashlar masonry with a seven-line cracked obelisk and sealed chamber.
   - **Terraced Imperial Platform (`royal_court`, `~1620m`)**: Elevated carved-limestone terrace modeled on Persepolis administrative quarters (`[FACT]`), featuring double-bull columns, lapis-glazed accents, and clay-tablet archive vaults.
   - **Zagros Mountain Chokepoint (`red_pass`, `~2150m`)**: High-altitude iron-oxide red sandstone canyon (`[DESIGN]`) with narrow defensive defiles, watchtowers, and signal-fire ridges.
   - **Western Frontier Ridge (`west_watchpost`, `~1780m`)**: Wind-scoured arid slate plateau overlooking the road toward Sardis (`[FACT]`), fortified by stone ramparts, beacon braziers, and garrison tents.
   - **Ruined Ceremonial Terrace (`crown_in_dust`, `~1630m`)**: Ash-dusted marble and cracked limestone terrace echoing the historical 330 BCE burning of Persepolis (`[FACT]`), with shattered double-bull capitals, drifting embers, and the Book I finale altar (`[FICTION]`).

2. **Water & Climate Systems**:
   - **Qanat Irrigation Network** (`persis`, `royal_court`): Subterranean gravity-fed channels surfacing in stone basins and water-gates (`[FACT]`), sustaining settlement life and serving as interactive regional state indicators.
   - **Dry Wadi & Seasonal Torrents** (`royal_road`, `red_pass`): Flash-flood gravel beds framing ambush zones and caravan crossings.
   - **Arid Dust & Ash Winds** (`west_watchpost`, `crown_in_dust`): High-contrast daylight glare transitioning into dusk amber and ash-lit twilight.

3. **Interconnected Region Graph (`7` Nodes, `10` Directed/Bidirectional Routes)**:
   - `persis` ↔ `royal_road` (Main Imperial Highway — East/West)
   - `royal_road` ↔ `nameless_ruin` (Hidden Dry-Stone Trail — North/South)
   - `royal_road` ↔ `royal_court` (Royal Administrative Road — East/West)
   - `royal_court` ↔ `red_pass` (Zagros Garrison Pass — North/South)
   - `red_pass` ↔ `west_watchpost` (Western Frontier Military Track — West/East)
   - `west_watchpost` ↔ `crown_in_dust` (Ashen Imperial Approach — East/West Finale)

---

## 2. REGIONAL MASTER DESIGN SPECIFICATIONS (ALL 7 REGIONS)

### Region 01 — آبادی پارس (`persis` / `LOC-SET-START`, `2200×1500`) `[DESIGN]`
- **Visual Identity & Palette**: Sun-baked ochre mudbrick (`#C7A06A`), sandstone flagstones (`env_persis_ground_tile.png`), turquoise qanat water, deep cypress greens, warm terracotta awnings.
- **Districts & Landmarks**:
  - *Central Courtyard & Black-Stone Altar* (North): Azarbod's lore hub and the mysterious pre-Achaemenid black stone (`PROP-FIC-001`).
  - *Qanat Water-Gate & Cistern* (East-Center, `env_qanat_well_m12.png`): Interactive irrigation gate revealing village water health and feeding `SQ-B1-01`.
  - *Bazaar & Pomegranate Stall* (West-Center, `env_market_stall_m12.png`): Trade hub with interactive spice/cloth ledger and village rumor trigger.
  - *Southern Wolf-Edge Perimeter* (South): Safe separation between settlement life and Zagros wolf territory (`[1180, 1320]`).
- **Living NPCs & Daily Routines**:
  - *آب‌بان قنات (Qanat Keeper)*: Inspects water-gate at Day, patrols courtyard at Dusk, rests near hearth brazier at Night.
  - *نگهبان دروازه پارس (Gate Watchman)*: Patrols east road approach at Day/Dusk, stands guard by brazier at Night.
- **Environmental Storytelling & Secrets**: Carved seal-imprint hidden behind the pomegranate cypress grove (`M12-DISC-PERSIS-SEAL`), dry clay ration tally at the market stall (`M12-INT-PERSIS-LEDGER`).

### Region 02 — جاده شاهی (`royal_road` / `LOC-RTE-ROYAL`, `2400×1500`) `[FACT]` / `[DESIGN]`
- **Visual Identity & Palette**: Warm compacted ochre limestone highway (`env_royal_road_tile_m12.png`), weathered parasang milestones, indigo-crimson waystation awnings, dusty caravan wheel ruts.
- **Districts & Landmarks**:
  - *Imperial Waystation & Courtyard* (West-Center): Rest stop for royal couriers (`angarium`, `[FACT]`), Three-Shadow Man (`CHR-FIC-003`), and Caravan Merchant.
  - *Ambushed Caravan Wreckage* (East Highway, `env_broken_cart_m12.png`): Overturned merchant cart with spilled amphorae, bandit tracks, and coded wax-seal residue.
  - *Northern Dry-Stone Fork* (North): Weathered guide cairns leading toward `nameless_ruin`.
- **Living NPCs & Daily Routines**:
  - *پیک شاهی (Royal Courier)*: Paces between waystation gate and milestone markers during Day/Dusk; rests by waystation brazier at Night.
  - *ساربان کاروان (Caravan Driver)*: Checks stalls at Day, moves near gatehouse at Night.
- **Environmental Storytelling & Secrets**: Burned courier dispatch pouch tucked beside the shattered cart (`M12-INT-ROAD-WRECK`), hidden parasang boundary inscription (`M12-DISC-ROAD-MILESTONE`).

### Region 03 — ویرانه بی‌نام (`nameless_ruin` / `LOC-DNG-RUIN01`, `2000×1680`) `[FICTION]`
- **Visual Identity & Palette**: Dark basalt and slate flagstones (`env_nameless_ruin_tile_m12.png`), mossy cracks, pale limestone relief dust, faint amber-emerald brazier glow.
- **Districts & Landmarks**:
  - *Outer Sunken Vestibule* (South): Crumbling entryway with fallen lintels.
  - *Hall of the Seven-Line Monolith* (Center, `env_ruin_monolith_m12.png`): Towering cracked basalt obelisk with 7 faint cuneiform/pre-script lines (`[FICTION]`) — preserves Book I mystery without exposing the Nameless' true motive.
  - *Sealed Inner Sanctum* (North): Boss/guardian arena and seal-echo altar.
- **Living NPCs & Daily Routines**:
  - *پژوهشگر سنگ‌نبشته (Inscriptions Scholar)*: Studies the southern threshold during Day, retreats toward entry torchlight at Dusk/Night.
- **Environmental Storytelling & Secrets**: Resonance inspection on the Seven-Line Monolith (`M12-INT-RUIN-OBELISK`), forgotten offering niche (`M12-DISC-RUIN-NICHE`).

### Region 04 — دیوان اداری پارس (`royal_court` / `LOC-REG-PERSIS`, `2300×1500`) `[FACT]` / `[DESIGN]`
- **Visual Identity & Palette**: Polished cream-and-gold Persepolis limestone (`env_royal_court_tile_m12.png`), lapis lazuli geometric inlay, gilded bronze braziers, monumental column shadows.
- **Districts & Landmarks**:
  - *Audience Terrace* (Center): Imperial colonnade and ceremonial braziers.
  - *Royal Clay-Tablet Archive* (North-East): Administrative records modeled on the Persepolis Fortification Tablets (`[FACT]`).
  - *Courtyard Qanat Fountain* (South-West, `env_qanat_well_m12.png`): Ceremonial water basin reflecting court prosperity.
- **Living NPCs & Daily Routines**:
  - *دبیر بایگانی شاهی (Royal Archive Scribe)*: Walks between archive desk and colonnade at Day/Dusk; secures scrolls inside northern wing at Night.
  - *نگهبان جاویدان (Immortal Guard)*: Formal patrol along central limestone axis (`[FACT]`).
- **Environmental Storytelling & Secrets**: Fortification clay-tablet discrepancy ledger (`M12-INT-COURT-TABLETS`), erased satrap seal on rear pillar (`M12-DISC-COURT-SEAL`).

### Region 05 — گردنه سرخ (`red_pass` / `LOC-REG-REDPASS`, `2500×1600`) `[DESIGN]`
- **Visual Identity & Palette**: Iron-rich terracotta and crimson sandstone canyon floor (`env_red_pass_tile_m12.png`), dark slate crags, smoky signal braziers, weathered timber barricades.
- **Districts & Landmarks**:
  - *Upper Signal Watchtower* (North-West, `env_frontier_tower_m12.png`): Stone-and-timber lookout commanding the canyon chokepoint.
  - *Supply Ambush Defile* (Center-East, `env_broken_cart_m12.png`): Broken military supply wagon marking recent frontier skirmishes.
  - *Garrison Camp & Forge* (South-West): Staging point for `SQ-B1-04`.
- **Living NPCs & Daily Routines**:
  - *دیده‌بان گردنه (Pass Lookout)*: Patrols between watchtower and signal brazier across all phases.
- **Environmental Storytelling & Secrets**: Signal-fire mirror brazier check (`M12-INT-REDPASS-BEACON`), hidden smuggler cleft cache (`M12-DISC-REDPASS-CACHE`).

### Region 06 — پاسگاه مرز غربی (`west_watchpost` / `LOC-REG-WEST`, `2400×1500`) `[DESIGN]`
- **Visual Identity & Palette**: Weathered arid beige-grey slate flagstones (`env_west_watchpost_tile_m12.png`), sun-bleached stone parapets, imperial crimson banners, bronze signal fires.
- **Districts & Landmarks**:
  - *Western Bastion Watchtower* (North-East, `env_frontier_tower_m12.png`): Overlooks the distant road toward Sardis.
  - *Garrison Quartermaster Stall* (South-West, `env_market_stall_m12.png`): Rations, arrows, and frontier dispatches.
  - *Sardis Road Milestone* (East): Frontier boundary marker linking to the Book I finale path.
- **Living NPCs & Daily Routines**:
  - *سرجوخه مرزبان (Frontier Sergeant)*: Inspects bastion perimeter at Day, shifts to main gate brazier at Dusk/Night.
- **Environmental Storytelling & Secrets**: Frontier watchtower dispatch log (`M12-INT-WEST-LOG`), buried bronze frontier medallion (`M12-DISC-WEST-MEDALLION`).

### Region 07 — تاج در غبار (`crown_in_dust` / `LOC-REG-FINALE`, `2600×1650`) `[FACT]` / `[FICTION]`
- **Visual Identity & Palette**: Ash-dusted cracked cream marble (`env_crown_dust_tile_m12.png`), scorched timber embers, shattered double-bull capitals (`env_shattered_column_m12.png`), dramatic amber-crimson twilight atmosphere.
- **Districts & Landmarks**:
  - *Colonnade of Fallen Bulls* (Approach): Toppled and cracked monumental double-bull columns framing the final walk.
  - *Ashen Treasury Threshold* (West-Center): Scorched remnants of the imperial archive.
  - *Altar of the First Seal* (East-North): Culmination of Book I (`QST-B1-008`), balancing historical tragedy (`330 BCE` fire `[FACT]`) with the mythic Seal arc (`[FICTION]`).
- **Living NPCs & Daily Routines**:
  - *بازمانده آتش‌سوزی (Survivor Witness)*: Moves cautiously along the sheltered southern colonnade, offering stark witness testimony.
- **Environmental Storytelling & Secrets**: Intact double-bull capital inscription (`M12-INT-CROWN-COLUMN`), ember-sealed First Seal echo (`M12-DISC-CROWN-EMBER`).

---

## 3. IMPLEMENTATION ARCHITECTURE & ANDROID CONSTRAINTS

- **Data-Driven Runtime**: `data/book1/m12_world_topology.json` defines all 7 region biomes, landmarks, functional interactables, patrolling NPC schedules, hidden discoveries, and world-map topology.
- **Safe Dynamic Loader**: `scripts/world/m12_world_master.gd` is invoked dynamically from `scripts/world/m6_gameplay_hub.gd` via `ResourceLoader.exists()` + `load()` (avoiding Android class-cache crashes).
- **Physical LTR Touch Ergonomics**: All 7 region scenes enforce `LAYOUT_DIRECTION_LTR` on touch controls so Persian RTL localization never mirrors the left-thumb joystick or right-thumb combat buttons.
- **Interactive World Map (`نقشه جهان`)**: Dedicated top-HUD button opens a mobile-friendly visual map displaying all 7 regions, route types, current region indicator, landmark discovery progress, and narrative summaries.

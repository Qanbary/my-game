# M13 — World Simulation Architecture (Seven Seals: Book I)

## Layered Architecture (Zero Service Duplication)
M13 extends the existing `SSNEWorldSim` Autoload (`scripts/world/world_simulation_service.gd`) rather than creating parallel world-state services:

- **Layer A — Authoritative World State**: `day_count`, `phase_index` (4 phases/day), `snapshot_version`, `settlements` (7 Book I regions), `caravans` (4 routes), `regional_reputation`, `npc_memories`, `faction_influence`, `dynamic_events`, `world_chronicle`, `idempotency_ledger`.
- **Layer B — Simulation Systems**: Central World Time Clock + Multi-LOD Scheduler (`LOD0` 0.5s nearby, `LOD1` 4s local settlement, `LOD2` 15s remote caravans, `LOD3` 45s long-term conditions), Production Chains, Caravan Router, Event Director, and Reputation/Memory Engine.
- **Layer C — Gameplay Integration**: `m13_living_world_runtime.gd` connects `SSNEWorldSim` outputs to `SSNEMerchantCatalog` dynamic prices (`[0.72, 1.55]`), in-world Scenario A–E interactables, memory-aware NPC dialogue, and `road_bandit_ai.gd` tactical enemy AI.
- **Layer D — Presentation**: Persian-first `🌍 جهان زنده` HUD overlay (4 tabs: Settlements/Economy, Caravans/Events, Reputation/Factions, World Chronicle) + in-world scenario beacons & intelligent NPCs.
- **Layer E — Persistence & Networking**: `SAVE_VERSION = 4` non-destructive save migration (`player_state_service.gd`), bounded offline elapsed-time catch-up (max 3 days), and FastAPI + SQLite WAL authoritative tables (`m13_world_clock`, `m13_settlements`, `m13_caravans`, `m13_world_chronicle`, `m13_scenario_resolutions`).

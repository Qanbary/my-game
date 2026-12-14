# M13 — System Integration Map

| System | Authoritative Owner | Consumes | Produces / Affects |
|---|---|---|---|
| World Clock & LOD Scheduler | `SSNEWorldSim` | `m13_living_world_data.json` | Phase/Day ticks, bounded offline catch-up |
| Settlements & Production Chains | `SSNEWorldSim` | `settlements`, `production_chains`, canonical `MAT-*`/`CON-*` | Storage stocks, `STABLE..DAMAGED` condition, `SSNEMerchantCatalog` prices |
| Caravans & Routes | `SSNEWorldSim` | M12 topology (`persis..west_watchpost`), regional security | Cargo delivery into destination storage, `DELAYED`/`ARRIVED` states |
| Intelligent NPCs & Memory | `m13_living_world_runtime.gd` + `SSNEWorldSim` | `npc_profiles`, `phase_index`, `settlements.security`, `npc_memories` | Hybrid FSM+Utility routines, threat reactions, memory-aware dialogue |
| Dynamic Events (Scenarios A–E) | `SSNEWorldSim` + `Server/main.py` | Regional conditions, idempotency keys | Security/trade/caravan shifts, XP/Siglos rewards, event chains, Chronicle |
| Tactical Enemy AI | `scripts/enemies/road_bandit_ai.gd` | Player distance, HP threshold, `enemies` group | `INVESTIGATE`, `FLANKING`, `RETREAT`, `ALERT_PROPAGATION` |
| Online Sync & Persistence | `Server/database.py` + `Server/main.py` | SQLite WAL + FastAPI `/api/v1/m13/*` | Server-authoritative snapshots, 409 duplicate protection, safe offline merge |

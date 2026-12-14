# M13 — Simulation LOD & Android Performance Strategy

- **No Frame-by-Frame Remote Simulation**: `SSNEWorldSim._process()` uses 4 decoupled accumulators (`LOD0` 0.5s, `LOD1` 4.0s, `LOD2` 15.0s, `LOD3` 45.0s).
- **Android Distance Culling**: `_M13IntelligentNPC` skips processing when > `920px` from the player and evaluates utility decisions every `1.5s`.
- **Aggregated Background Populations**: Settlement demographics (18–260 residents) are simulated as aggregate integers while only authored occupation-representative NPCs instantiate scene nodes.
- **Bounded Memory**: `world_chronicle` capped at 60 entries (never evicting `HISTORICAL_CANON` anchors); `npc_memories` capped at 12 per NPC.
- **Honest Verification Note**: Architectural bounds and static checks are verified; on-device Android FPS/memory profiling in Godot 4.7.2 remains `NOT_VERIFIED` until tested on device.

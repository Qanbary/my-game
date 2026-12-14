# Seven Seals — Production Assumptions & Open Decisions Register
**Integrated from:** `Seven_Seals_Android_Production_Pack_v1.0` (`15_GEMINI_EXECUTION_PROTOCOL.md`, `18_OPEN_DECISIONS_AND_RISK_REGISTER.md`)
**Date:** 2026-12-09 | **Milestone:** M11 (Visual, Combat Feel, 2.5D Depth & Android UX Overhaul)

## Active Assumptions
1. **Engine & Renderer (Locked):** Godot 4.7.2-stable, GDScript, `gl_compatibility`, Nearest-Neighbor (`default_texture_filter=0`), Android-first smartphone workflow (`FolderSync` + Godot Android Editor).
2. **World Representation:** 2D orthographic three-quarter sprites with explicit foot-point Y-sorting and dynamic 2.5D ground contact shadows (`03_CAMERA_MOVEMENT_AND_WORLD_SCALE.md`).
3. **Art Scale:** Cohesive 128px native character/enemy/prop sprites, 192px architecture/tree kits, and 256px seamless sandstone flagstones (`04_PIXEL_ART_128PX_ART_BIBLE.md`).
4. **Offline + Online Continuity:** Full offline single-player Book I remains 100% playable without server access; authoritative Python/SQLite WAL backend (`SevenSeals_Server`) governs online state, guilds, chat, atomic P2P trade, PvP, and shared world events.
5. **No Monetization:** Zero paid store or pay-to-win mechanics implemented until explicitly approved by the owner (`01 §8`).

## Open Owner Decisions (Carried from Doc 18)
- Final commercial title (working title `Seven Seals` remains provisional per `DEC-006`).
- Production cloud hosting region and target concurrent player cap after real Android load profiling.
- Final class/archetype roster names (provisional roles only; historical social categories not locked as classes).
- Cross-platform Android/Windows PvP matchmaking policy (`17_WINDOWS_COMPATIBILITY_CONTRACT.md`).
- Persian/English launch scope and voice-acting budget.

# M13 — NPC Intelligence, Social Memory & Reputation Spec

## Hybrid Decision Architecture
- **Profiles**: 10 representative authored NPC profiles across all 7 Book I regions in `m13_living_world_data.json`, reusing canonical IDs (`CHR-FIC-001` Azarbod, `CHR-FIC-002` Mehrayin, `CHR-FIC-003` Three-Shadow Man, `CHR-FIC-004` White-Clad Woman) with zero duplication.
- **States**: `WORKING`, `GUARDING`, `SOCIALIZING`, `RESTING`, `INVESTIGATING`, `FLEEING`, `COMBAT`, `EVENT_RESPONSE`.
- **Utility + Context Reactions**: Evaluated every `1.5s` (never per-frame) within `920px` Android LOD 0 radius. When regional security drops below `35`, NPCs switch dynamically to their occupation-appropriate `threat_reaction` (`FLEEING`, `GUARDING`, `INVESTIGATING`, `COMBAT`).
- **Multi-Dimensional Reputation**: Separate regional reputation (`-100..100`) mapped to 7 data-driven tiers (`HOSTILE`, `DISLIKED`, `SUSPECTED`, `UNKNOWN`, `RECOGNIZED`, `TRUSTED`, `RESPECTED`) with bounded price modifiers (`0.84`–`1.28`) and access levels (`BLOCKED`–`FULL`), alongside existing 7-faction reputation (`SSNEFactionSimulation`).
- **Bounded Social Memory**: Up to 12 importance-weighted memories per NPC (`npc_memories`), unlocking trusted dialogue and memory notes upon interaction.

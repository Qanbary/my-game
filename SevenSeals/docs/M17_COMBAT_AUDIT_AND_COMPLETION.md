# M17 — Combat Feel & Gameplay Refinement (Audit & Completion Report)

**Project:** Seven Seals: The Memory of Earth, Fire and Forgetting (Book I — The First Seal)  
**Target:** Godot 4.7.2-stable | GDScript | `gl_compatibility` | Android Smartphone-Only  
**Architecture Rule:** Extended existing `SSNEPlayerController`, enemy AI scripts, and `SevenSeals_Server` without creating duplicate combat controllers.

## 1. M17-A Actual Gameplay Audit

| System | Classification | Finding Before M17 | M17 Action Taken |
| :--- | :--- | :--- | :--- |
| Player Attack & Buffering | IMPROVE | Inputs during cooldown silently dropped; indentation defect in `ABL-SUNDER-STRIKE` | Added 0.18s single-slot input buffer + fixed indentation + forward micro-lunge |
| Parry & Counterattack | REBUILD | Parry set `_counter_ready_timer` but melee never consumed it for a riposte | Wired Riposte (1.65x melee / 1.45x heavy + `ARMOR_BREAK` + `STAGGERED` + hit-stop) |
| Movement & Cancel Feel | IMPROVE | `CombatState` barely transitioned; recovery couldn't be canceled | Full `CombatState` transitions + Dodge/Parry cancel out of recovery + low-stamina feedback |
| Targeting & Hit-Stop | IMPROVE | Raw nearest-distance lock ignored facing; no micro hit-stop | Directional cone-weighted soft-lock + safe 38–55ms real-time micro hit-stop |
| Seven Seals Tactical Roles | IMPROVE | Several Seals overlapped as generic AoE bursts | Differentiated all 7 Seals (Memory Riposte, Oath Slow/Ward, Fire 110° Cone, Blood Lifesteal, Wisdom Focus Refund, Shadow Dash+Poison, Fate Stun+Reset) |
| Enemy & Boss Telegraphs | REBUILD | `faceless_guardian_boss.gd` dealt basalt slam damage on frame 0 before `await`; standard enemies had no windup rings | Added `SSNEM17EnemyTactics` ground telegraph rings (0.30–0.42s), interruptible windups, and 1.65s boss post-shockwave punish window |
| 6-Status Matrix | IMPROVE | Enemies lacked `POISON`, `BURN`, `STUN`, and boss stun immunity cooldown | Unified 6-status tick/apply (`BLEED`, `POISON`, `BURN`, `STAGGERED`, `STUN`, `ARMOR_BREAK`, `SLOW`) with 6.0s boss stun immunity cooldown |
| Online Consistency | IMPROVE | No M17 combat action or encounter reward idempotency endpoints | Added `/api/v1/m17/combat/validate-action` & `/api/v1/m17/combat/claim-encounter` + pytest suite |

## 2. Modified & Added Files
- `data/book1/m17_combat_refinement.json` (new authoritative M17 combat config)
- `scripts/player/player_controller.gd` (upgraded)
- `scripts/enemies/m17_enemy_tactics.gd` (new stateless shared telegraph & 6-status helper)
- `scripts/enemies/faceless_guardian_boss.gd` (upgraded)
- `scripts/enemies/road_bandit_ai.gd` (upgraded)
- `scripts/enemies/frontier_raider_ai.gd` (upgraded)
- `scripts/enemies/western_vanguard_ai.gd` (upgraded)
- `scripts/enemies/ruin_creature_ai.gd` (upgraded)
- `Server/main.py` & `Server/tests/test_m17_combat_refinement.py` (upgraded / added)

## 3. Verification Status
- **IMPLEMENTED & INTEGRATED:** All M17 client, enemy AI, config, and server changes complete.
- **STATICALLY VERIFIED:** Full GDScript + JSON audit passed with 0 errors.
- **AUTOMATED TESTED:** Server pytest suite (including M17) passed.
- **ANDROID RUNTIME VERIFIED / OWNER ACCEPTED:** Pending on-device playtest via FolderSync + Godot 4.7.2 Android Editor.

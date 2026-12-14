# SEVEN SEALS — MASTER REMAINING DEVELOPMENT ROADMAP
**Principle:** Do NOT begin mass migration of all 7 regions until the isolated Persis 3D Vertical Slice (v2) is device-tested and approved by the owner.

## 1. Immediate Critical Work (Do First)
1. **Clean Duplicate Active Files in Google Drive (`scripts/world/`):** Archive/remove the 2 older duplicate `chenar_village_world.gd`, 1 older `ssne_terrain_zoning_kit.gd`, 1 older `ssne_zagros_atmosphere_polish_kit.gd`, and 6 `.tmp_gdoc`/`.gdoc_unused` files so FolderSync syncs deterministically.
2. **Device-Test Persis 3D Vertical Slice (v2) on Samsung Galaxy S20 FE:** Run `scenes/world/persis_3d_vertical_slice.tscn`, test Isometric Perspective vs. Ortho, Equipment Inspector close-up, Drawn/Sheathed states, and Azarbod NPC dialogue.
3. **Owner Visual Benchmark Sign-Off:** Lock lighting, camera FOV/pitch, and character proportions based on real device screenshots.

## 2. Character & Animation Production (Post-Sign-Off)
- Promote `SSNE3DModularEquipment` (22 sockets) into production `SSNE3DPlayer` with full `SSNEPlayerState` transactional sync.
- Add bow aiming & arrow-release combat animation states + projectiles.
- Move 11+ `.bak` files out of `scripts/character/` into an external archive folder.

## 3. World & Environment Production (Phased Rollout)
- **Stage 1:** Promote approved Isometric Camera & daylight lighting into `persis_starting_settlement.tscn` and unify with `chenar_village.tscn`.
- **Stage 2–4:** Migrate the remaining 6 Book I regions per `docs/MASTER_3D_MIGRATION_MAP.md` using shared modular Achaemenid/Zagros kits.

## 4. Gameplay Systems, UI/UX & Online Infrastructure
- Wire full M14 Seven Seals abilities, crafting recipes, and boss encounters into the 3D combat loop.
- Standardize Persian RTL mobile HUD and tactical mini-map across all regions.
- Deploy and verify the authoritative Python/SQLite backend (`Server/`) on a staging endpoint while preserving offline-first fallback.

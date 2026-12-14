# SEVEN SEALS — MASTER 3D ENVIRONMENT KIT
**Existing Reusable Kits:**
- `res://scripts/world/ssne_zagros_arch_presentation_kit.gd` (Kahgel mudbrick, oak timber, dry-stone plinth, Orosi lattice window shaders & vernacular detailing)
- `res://scripts/world/ssne_zagros_flora_kit.gd` (10 native Zagros/Persis 3-tier LOD trees, shrubs & karst limestone outcrops)
- `res://scripts/world/ssne_zagros_terrace_masonry_kit.gd` (Dry-stone retaining walls, stone stairs & bridge ramps)
- `res://scripts/world/ssne_3d_arch_kit.gd` & `res://scripts/world/chenar_3d_arch_builder.gd` (Core Achaemenid columns, merlons, courtyards, braziers & props)

## 1. Modular Asset Categories
- **Royal & Administrative:** Stepped limestone plinths, fluted columns with bull-horn capitals, lapis-lazuli glazed friezes, Persepolis stepped merlons, recessed arched portals.
- **Residential & Market:** Hand-plastered mudbrick (`kahgel`) volumes anchored on deep dry-stone foundations, projecting oak roof beams, wooden rain-spouts (`navdan`), timber verandas, striped fabric market awnings, produce crates, and woven kilims.
- **Ground & Water:** Layered compacted earth, dressed limestone plaza slabs with carved kerbs, ceremonial mosaic runners, and stone-lined sunken Qanat water channels with animated turquoise water shader and arched limestone footbridges.
- **Nature:** Native Persian Cypress (`sarv`), Ancient Plane (`chenar`), Pomegranate (`anar`), Zagros Oak (`baloot`), Barberry (`zereshk`), and sculpted karst limestone boulders.

## 2. Construction Rules
- Every vertical structure must include a grounded stone plinth extending below `y = 0.0` (or below local terrain height) so zero floating corners occur.
- Static gameplay blockers use clean `StaticBody3D` + `BoxShape3D` colliders aligned to architectural footprints.

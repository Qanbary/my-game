# Seven Seals — Book I Scale & Art Pipeline Specification (M10 Reconciliation)

## 1. Locked Technical Baseline
- **Engine:** Godot 4.7.2-stable (GDScript only)
- **Renderer:** `gl_compatibility` (LOCKED by `DEC-TECH-02`)
- **Texture Filtering:** `default_texture_filter=0` (`TEXTURE_FILTER_NEAREST`, `DEC-P1-03`)
- **Viewport:** `720 × 1280` portrait mobile (`canvas_items`, `expand`)
- **Camera Zoom:** `Vector2(1.0, 1.0)` (1 Godot world unit = 1 logical screen pixel)

## 2. Formal Asset Dimensions & World-Unit Reconciliation
All Book I pixel art is authored on a base pixel grid and upscaled **4× with Nearest-Neighbor** (`Image.NEAREST`) to preserve razor-sharp orthographic 3/4 silhouettes on high-DPI Android displays:

| Asset Category | Base Pixel Grid | Exported PNG Size | In-Scene Scale | Effective World Footprint |
|---|---|---|---|---|
| Character / NPC Sprites | `32 × 32` | `128 × 128` | `0.75 – 0.85` | `~96 × 96` px (visual), `r = 12–22` px (collision) |
| Animation Strips (4-frame) | `128 × 32` | `512 × 128` | `0.75 – 0.85` | `~96 × 96` px per frame |
| Wildlife / Elite / Bosses | `36 × 36` | `144 × 144` | `0.75 – 0.88` | `~108–126` px (visual), `r = 22–28` px (collision) |
| Environment Tiles | `32 × 32` | `128 × 128` | `1.0` | `128 × 128` Godot world units |
| Architecture Building Kits | `48 × 48` | `192 × 192` | `0.85 – 1.0` | `~163–192` px (visual), `118 × 66` px base collider |
| Gameplay & UI Icons | `16 × 16` | `64 × 64` | `UI 32–56` px | Crisp mobile touch icons |
| UI Screen Banners | `64 × 16` | `256 × 64` | `UI Fit` | High-contrast mobile headers |
| Cinematics & Maps | `256 × 144` | `1024 × 576` | `UI Aspect Fit` | Full-width 16:9 storyboards & regional maps |

## 3. Reconciliation of DEC-P1-03 vs 128px Tile Scale
- **Observed Fact:** The 128px exported tile/character PNGs represent a **32px pixel-art base grid rendered at 4× nearest-neighbor**, matching `DEC-P1-03` pixel-art readability on 720×1280 mobile viewports at `Camera2D.zoom = 1.0`.
- **Policy:** Existing working dimensions, colliders, and camera zoom are **preserved without destructive rescaling**. All future Book II+ assets should follow this exact 4× nearest-neighbor table.

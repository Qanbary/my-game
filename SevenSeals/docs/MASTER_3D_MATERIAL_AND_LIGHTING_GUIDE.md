# SEVEN SEALS — MASTER 3D MATERIAL & LIGHTING GUIDE
**Renderer:** `gl_compatibility` (OpenGL ES 3.0 Mobile Safe — zero `dFdx`/`dFdy`, zero unsupported Forward+ features).

## 1. Coherent Material Library
| Material | Shader / Setup | Roughness | Metallic | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **Kahgel (Mudbrick)** | `SSNEZagrosArchPresentationKit.make_kahgel_shader()` | `0.93` | `0.0` | Warm ochre/sand, golden straw flecks, vertical base AO |
| **Dry-Stone / Limestone** | `make_stone_plinth_shader()` / dressed limestone | `0.86–0.92` | `0.0` | Staggered courses, dark mortar, warm highlight cap |
| **Zagros Oak Timber** | `make_timber_shader()` | `0.84` | `0.0` | Hand-hewn grain for columns, awnings, beams, crates |
| **Bronze / Iron** | Sculptural metallic PBR | `0.36–0.42` | `0.68` | Weapon blades, bull-horn trim, braziers, shield boss |
| **Woven Fabric / Leather** | Sculptural cloth/matte PBR | `0.86–0.92` | `0.0` | Lapis, crimson, saffron, cream linen |
| **Orosi Lattice Window** | `make_orosi_window_shader()` | `0.24 / 0.88` | `0.0` | Cool reflective glass by day, warm candle glow at dusk/night |
| **Qanat Water** | ES 3.0 animated ripple & shoreline foam shader | `0.10` | `0.0` | Turquoise depth gradient with subtle flowing caustics |

## 2. Lighting & Atmospheric Standard (Persis Daylight Reference)
- **Key Sun (`DirectionalLight3D`):** Rotation `Vector3(-36.0, -42.0, 0.0)`, warm golden sunlight `Color(1.0, 0.90, 0.72)`, energy `1.12`, `SHADOW_ORTHOGONAL`, `directional_shadow_max_distance = 58.0`, `shadow_bias = 0.05`, `shadow_normal_bias = 1.2`, `shadow_blur = 1.15`.
- **Sky Fill (`DirectionalLight3D`, no shadows):** Opposing cool sky bounce `Color(0.68, 0.78, 0.94)`, energy `0.42` to prevent crushed black back-faces.
- **Environment (`WorldEnvironment`):** `TONE_MAPPER_ACES`, `tonemap_exposure = 1.04`, subtle warm atmospheric haze (`fog_density = 0.0045`), restrained glow (`glow_intensity = 0.24`, `glow_bloom = 0.08`) to avoid orange washout.

# SEVEN SEALS — MASTER 3D ANDROID PERFORMANCE PIPELINE
**Target Device:** Samsung Galaxy S20 FE (Adreno 650 / Mali-G77, OpenGL ES 3.0)
**Renderer:** `gl_compatibility` (preserved as production default; no Vulkan/Forward+ migration required).

## 1. Shader & Rendering Constraints
- Strict **OpenGL ES 3.0** compliance across all custom shaders (no screen-space derivative `dFdx`/`dFdy`, no `GPUParticles3D` compute dependencies; use lightweight `CPUParticles3D` or `ImmediateMesh` trails).
- Reuse shared `ShaderMaterial` instances across building modules, stone walls, and character parts to minimize shader program switches.

## 2. Draw Call, Shadow & Rig Budgets
- **Shadows:** Single shadow-casting `DirectionalLight3D` (`SHADOW_ORTHOGONAL`, max distance `58m`). Decorative braziers and ground accent stones disable shadow casting (`SHADOW_CASTING_SETTING_OFF`).
- **Dynamic Lights:** Maximum 4–6 active `OmniLight3D` sources within camera range; zero shadow casting on point lights.
- **Flora & Props:** 3-tier constant-silhouette LOD meshes prewarmed in `SSNEZagrosFloraKit`.
- **Character Rigs:** Procedural 26-joint `Node3D` hierarchy (`SSNELowPolyHumanoidRig`) avoids heavy GPU skinning overhead on ES 3.0 while maintaining crisp flat-faceted silhouettes and smooth 60 FPS animation on mobile.

# SEVEN SEALS — MASTER 3D CAMERA SPECIFICATION
**Inspected Baseline:** `res://scripts/world/ssne_3d_region_base.gd` (currently defaults to `THIRD_PERSON_BEHIND` with 4-stage zoom presets, while retaining `CameraPerspective.ISOMETRIC_ORTHO` enum).

## 1. New Official Isometric Three-Quarter Standard
For the Stylized Low-Poly 3D Isometric RPG vertical slice (`persis_3d_vertical_slice.gd`), the camera adopts a clean **Three-Quarter Isometric Perspective** tuned for mobile readability (Samsung Galaxy S20 FE landscape/portrait):
- **Primary Mode (Isometric Perspective):** `PROJECTION_PERSPECTIVE`, `fov = 34.0°` (narrow tele-isometric lens eliminates perspective distortion while preserving architectural depth), `pitch = -38.0°`, `yaw = 32.0°`, `distance = 18.5m`.
- **Optional A/B Orthographic Mode:** `PROJECTION_ORTHOGONAL`, `size = 13.5m`, `pitch = -38.0°`, `yaw = 32.0°` (toggleable in the isolated vertical slice for owner review).
- **Zoom Bounds:** Scroll wheel / pinch / UI button between `14.0m` (tactical close) and `24.0m` (expansive vista).

## 2. Follow, Look-Ahead & Framing
- **Follow Smoothing:** Frame-rate-independent exponential damping (`1.0 - exp(-8.5 * dt)`).
- **Velocity Look-Ahead:** Controlled forward offset (`velocity * 0.22`, clamped to `1.8m` radius, damped at `4.5 * dt`) so approaching terrain and NPCs remain visible without jarring swings.
- **Bounds & Anti-Clipping:** Camera target clamped to playable world bounds (`cam_bounds_x`, `cam_bounds_z`); `near = 0.4`, `far = 220.0`; elevated pitch (`-38°`) prevents architecture clipping in front of the player.

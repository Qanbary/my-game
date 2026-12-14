# Game/Client (SSNE on Godot 4.7.2-stable)

- **Main Project Configuration:** `Game/Client/project.godot` (`run/main_scene="res://scenes/boot/boot_scene.tscn"`)
- **Primary On-Device Editor:** Godot Android Editor (`DEC-TECH-03`)
- **Primary Scripting Language:** GDScript (`DEC-TECH-01`)
- **Official Android Renderer:** **Compatibility (`gl_compatibility`)** — **LOCKED** by Owner Decision `DEC-TECH-02`
- **Phase 01 (`ACCEPTED` on Samsung Galaxy S20 FE):** BootScene, MainMenu, DiagnosticsPanel, 6 SSNE Autoloads, Persian/English localization, Book I runtime JSON mirror.
- **Phase 02 (`IMPLEMENTED_UNVERIFIED` pending on-device run):**
  - Modular Player (`scenes/character/player.tscn`, `scripts/player/player_controller.gd`, `player_visual_temp.gd`)
  - Decoupled 8-Direction Virtual Joystick (`ui/controls/virtual_joystick.tscn`, `.gd`)
  - Orthographic 3/4 2D Camera (`scripts/camera/ortho_camera_2d.gd`)
  - Playable Test Courtyard (`scenes/world/phase02_test_courtyard.tscn`, `.gd`, `scripts/world/world_interactable.gd`) connected to MainMenu with Safe-Area HUD and dismissible Persian guide.
  - All Phase 02 visuals are clearly labeled **TEMP** runtime-generated textures (0 production PNG assets created).
- **Scope Guard:** Phase 03 (Interaction & UI expansion) has not started.

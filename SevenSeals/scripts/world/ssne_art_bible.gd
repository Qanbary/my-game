class_name SSNEArtBible
extends RefCounted
## Seven Seals — Master Visual Identity & Art Bible Runtime Specification (v1.0)
## Single source of truth for:
## - True 2.5D/3D Orthographic 3/4 Isometric Camera & Scale Standards
## - Historical Achaemenid Color Language & Gameplay Semantic Colors
## - Distinct Visual Languages for all Seven Seals (Fictional Narrative Motifs)
## - Unified 7-Region Lighting, Fog, Ambient & Atmospheric Grading Presets
## Compatible with Godot 4.7.2-stable gl_compatibility (Android Galaxy S20 FE Portrait 720x1280).

# --- 1. LOCKED ORTHOGRAPHIC 3/4 CAMERA & SPATIAL SCALE ---
const CAM_PITCH_DEG: float = -45.0
const CAM_YAW_DEG: float = 35.264
const CAM_DISTANCE: float = 34.0
const ORTHO_SIZE_PORTRAIT: float = 16.5
const ORTHO_SIZE_LANDSCAPE: float = 12.5
const CAM_LOOKAHEAD_DIST: float = 1.35
const CAM_FOLLOW_SPEED: float = 6.2
const CAM_NEAR: float = 0.5
const CAM_FAR: float = 160.0

# Stage C2 Locked Character & World Scale Standards (1 world unit = ~1.0 meter)
# Hero Paper-Doll: 128x128 cell, 98px visible body, 12px bottom pad -> 98 * 0.0228 = 2.23u tall
const PLAYER_PIXEL_SIZE: float = 0.0228
const NPC_PIXEL_SIZE: float = 0.0185       # 128x128 cell, ~112-120px body -> 2.07-2.22u tall
const ENEMY_PIXEL_SIZE: float = 0.0190     # 128x128 humanoid -> 2.26-2.28u tall
const BEAST_PIXEL_SIZE: float = 0.0155     # 128x128 quadruped (wolf) -> ~1.32u tall
const BOSS_PIXEL_SIZE: float = 0.0205      # 192x192 boss (169px body) -> ~3.46u tall

# Stage C2 Locked Ground Layer & Shadow Elevation Stack (zero Z-fighting on gl_compatibility)
const GROUND_LAYER_BASE_Y: float = 0.000
const GROUND_LAYER_ROAD_Y: float = 0.012
const GROUND_LAYER_COURT_Y: float = 0.020
const GROUND_LAYER_PLAZA_Y: float = 0.028
const GROUND_LAYER_MOSAIC_Y: float = 0.036
const CONTACT_SHADOW_Y: float = 0.046
const BEACON_RING_Y: float = 0.056

# --- 2. SEMANTIC COLOR LANGUAGE (Controlled Gameplay Meaning) ---
const COL_NEUTRAL_ENV: Color = Color(0.68, 0.59, 0.46, 1.0)       # Warm sandstone / limestone
const COL_LANDMARK: Color = Color(0.86, 0.72, 0.36, 1.0)          # Antique Achaemenid gold
const COL_FRIENDLY_NPC: Color = Color(0.32, 0.72, 0.68, 1.0)      # Aged Persian turquoise
const COL_HOSTILE_ENEMY: Color = Color(0.86, 0.20, 0.16, 1.0)     # Muted crimson danger
const COL_INTERACTIVE: Color = Color(0.92, 0.84, 0.62, 1.0)       # Warm parchment ivory
const COL_QUEST_OBJECTIVE: Color = Color(0.96, 0.76, 0.28, 1.0)   # Imperial amber-gold
const COL_PUZZLE_STATE: Color = Color(0.26, 0.54, 0.88, 1.0)      # Lapis lazuli blue
const COL_DAMAGE_DANGER: Color = Color(0.94, 0.18, 0.14, 1.0)     # Crimson impact
const COL_HEALING: Color = Color(0.28, 0.76, 0.44, 1.0)           # Deep Persian garden green
const COL_RARE_DISCOVERY: Color = Color(0.76, 0.58, 0.94, 1.0)    # Restrained amethyst glint

# Status Effect Semantic Colors (Combat Readability)
const STATUS_COLORS: Dictionary = {
	"bleeding": Color(0.78, 0.08, 0.10, 1.0),
	"poison": Color(0.34, 0.68, 0.24, 1.0),
	"burning": Color(0.98, 0.46, 0.10, 1.0),
	"stagger": Color(0.92, 0.82, 0.34, 1.0),
	"stunned": Color(0.96, 0.88, 0.42, 1.0),
	"armor_break": Color(0.86, 0.54, 0.24, 1.0),
	"slow": Color(0.38, 0.66, 0.88, 1.0),
	"parry": Color(0.96, 0.92, 0.72, 1.0),
	"dodge": Color(0.56, 0.78, 0.86, 1.0),
}

# --- 3. THE SEVEN SEALS — DISTINCT FICTIONAL VISUAL LANGUAGES ---
const SEVEN_SEALS: Dictionary = {
	"memory": {
		"name_fa": "مُهر حافظه",
		"motif": "concentric_inscribed_ripple",
		"primary": Color(0.24, 0.54, 0.88, 0.90),     # Lapis lazuli
		"secondary": Color(0.84, 0.78, 0.58, 0.75),   # Warm ivory script
		"particle_style": "rising_glyph_shards",
		"sfx": "seal_stamp",
		"duration": 0.56,
	},
	"oath": {
		"name_fa": "مُهر پیمان",
		"motif": "octagonal_bronze_sigil",
		"primary": Color(0.88, 0.68, 0.26, 0.92),     # Burnished bronze-gold
		"secondary": Color(0.96, 0.90, 0.72, 0.80),   # Sunlit ivory
		"particle_style": "locking_pillars",
		"sfx": "seal_stamp",
		"duration": 0.52,
	},
	"fire": {
		"name_fa": "مُهر آتش",
		"motif": "solar_ember_corona",
		"primary": Color(0.98, 0.44, 0.12, 0.92),     # Hearth ember orange
		"secondary": Color(1.0, 0.82, 0.34, 0.85),    # Bright flame core
		"particle_style": "spiraling_embers",
		"sfx": "seal_stamp",
		"duration": 0.48,
	},
	"blood": {
		"name_fa": "مُهر خون",
		"motif": "crimson_fissure_pulse",
		"primary": Color(0.76, 0.12, 0.14, 0.92),     # Deep carnelian red
		"secondary": Color(0.42, 0.08, 0.10, 0.80),   # Dark iron-blood
		"particle_style": "inward_crimson_wisps",
		"sfx": "hit_impact",
		"duration": 0.50,
	},
	"wisdom": {
		"name_fa": "مُهر خرد",
		"motif": "astrolabe_turquoise_arc",
		"primary": Color(0.22, 0.74, 0.70, 0.90),     # Aged turquoise
		"secondary": Color(0.76, 0.90, 0.88, 0.78),   # Pale mineral mist
		"particle_style": "orbital_motes",
		"sfx": "puzzle_unlock",
		"duration": 0.58,
	},
	"shadow": {
		"name_fa": "مُهر سایه",
		"motif": "eclipse_basalt_veil",
		"primary": Color(0.26, 0.22, 0.38, 0.92),     # Deep obsidian-slate
		"secondary": Color(0.58, 0.46, 0.76, 0.72),   # Muted violet edge
		"particle_style": "ground_smoke_tendrils",
		"sfx": "second_seal_awaken",
		"duration": 0.54,
	},
	"fate": {
		"name_fa": "مُهر سرنوشت",
		"motif": "woven_horizon_threads",
		"primary": Color(0.84, 0.72, 0.44, 0.92),     # Pale ancient gold
		"secondary": Color(0.32, 0.48, 0.74, 0.80),   # Deep dusk indigo
		"particle_style": "converging_threads",
		"sfx": "second_seal_awaken",
		"duration": 0.62,
	},
}

# --- 4. SEVEN REGION UNIFIED LIGHTING & ATMOSPHERE PRESETS ---
# Calibrated for ACES tonemapping on Android gl_compatibility:
# - Zero pitch-black crush (ambient >= 0.48)
# - Zero sprite overexposure (sun_energy <= 1.28, exposure 1.02-1.12)
# - Warm/cool shadow contrast grounded in each region's geography & mood
const REGION_ATMOSPHERES: Dictionary = {
	"persis": {
		"bg_color": Color(0.08, 0.07, 0.085, 1.0),
		"ambient_color": Color(0.36, 0.39, 0.48, 1.0),   # Cool twilight sky fill
		"ambient_energy": 0.78,
		"sun_color": Color(0.98, 0.84, 0.66, 1.0),       # Warm golden Persis late-afternoon sun
		"sun_energy": 1.18,
		"sun_rot": Vector3(-44.0, -34.0, 0.0),
		"fog_color": Color(0.24, 0.20, 0.18, 1.0),
		"fog_density": 0.0065,
		"exposure": 1.06,
		"glow_intensity": 0.34,
		"mote_color": Color(0.96, 0.84, 0.60, 0.55),
	},
	"royal_road": {
		"bg_color": Color(0.11, 0.08, 0.06, 1.0),
		"ambient_color": Color(0.42, 0.36, 0.32, 1.0),
		"ambient_energy": 0.76,
		"sun_color": Color(1.0, 0.78, 0.52, 1.0),        # Dusty ochre travel dusk
		"sun_energy": 1.22,
		"sun_rot": Vector3(-38.0, -42.0, 0.0),
		"fog_color": Color(0.34, 0.25, 0.17, 1.0),
		"fog_density": 0.0085,
		"exposure": 1.05,
		"glow_intensity": 0.32,
		"mote_color": Color(0.88, 0.70, 0.46, 0.50),
	},
	"nameless_ruin": {
		"bg_color": Color(0.035, 0.035, 0.055, 1.0),
		"ambient_color": Color(0.24, 0.27, 0.42, 1.0),   # Deep basalt-indigo shadow fill
		"ambient_energy": 0.62,
		"sun_color": Color(0.64, 0.70, 0.88, 1.0),       # Cold shaft of skylight
		"sun_energy": 0.78,
		"sun_rot": Vector3(-52.0, -28.0, 0.0),
		"fog_color": Color(0.08, 0.09, 0.15, 1.0),
		"fog_density": 0.011,
		"exposure": 1.08,
		"glow_intensity": 0.42,
		"mote_color": Color(0.54, 0.68, 0.94, 0.52),
	},
	"royal_court": {
		"bg_color": Color(0.06, 0.07, 0.11, 1.0),
		"ambient_color": Color(0.34, 0.40, 0.56, 1.0),   # Cerulean twilight
		"ambient_energy": 0.82,
		"sun_color": Color(0.98, 0.88, 0.72, 1.0),       # Ceremonial limestone brilliance
		"sun_energy": 1.15,
		"sun_rot": Vector3(-46.0, -32.0, 0.0),
		"fog_color": Color(0.16, 0.18, 0.26, 1.0),
		"fog_density": 0.0055,
		"exposure": 1.05,
		"glow_intensity": 0.35,
		"mote_color": Color(0.94, 0.84, 0.52, 0.48),
	},
	"red_pass": {
		"bg_color": Color(0.11, 0.05, 0.045, 1.0),
		"ambient_color": Color(0.42, 0.28, 0.26, 1.0),   # Red canyon bounce light
		"ambient_energy": 0.72,
		"sun_color": Color(1.0, 0.68, 0.46, 1.0),        # Steep highland crimson sunset
		"sun_energy": 1.18,
		"sun_rot": Vector3(-36.0, -48.0, 0.0),
		"fog_color": Color(0.32, 0.16, 0.13, 1.0),
		"fog_density": 0.009,
		"exposure": 1.05,
		"glow_intensity": 0.38,
		"mote_color": Color(0.96, 0.56, 0.32, 0.55),
	},
	"west_watchpost": {
		"bg_color": Color(0.06, 0.08, 0.10, 1.0),
		"ambient_color": Color(0.34, 0.42, 0.50, 1.0),   # Cold mountain frontier mist
		"ambient_energy": 0.76,
		"sun_color": Color(0.78, 0.86, 0.94, 1.0),       # Crisp overcast highland light
		"sun_energy": 0.96,
		"sun_rot": Vector3(-48.0, -24.0, 0.0),
		"fog_color": Color(0.22, 0.27, 0.33, 1.0),
		"fog_density": 0.010,
		"exposure": 1.06,
		"glow_intensity": 0.32,
		"mote_color": Color(0.76, 0.84, 0.92, 0.46),
	},
	"crown_in_dust": {
		"bg_color": Color(0.10, 0.055, 0.04, 1.0),
		"ambient_color": Color(0.36, 0.24, 0.22, 1.0),   # Ash-veiled amber twilight
		"ambient_energy": 0.70,
		"sun_color": Color(1.0, 0.58, 0.34, 1.0),        # Atmospheric historical sunset
		"sun_energy": 1.12,
		"sun_rot": Vector3(-32.0, -50.0, 0.0),
		"fog_color": Color(0.26, 0.15, 0.12, 1.0),
		"fog_density": 0.011,
		"exposure": 1.04,
		"glow_intensity": 0.42,
		"mote_color": Color(0.98, 0.52, 0.22, 0.65),
	},
}


static func get_region_atmosphere(region_key: String) -> Dictionary:
	if REGION_ATMOSPHERES.has(region_key):
		return REGION_ATMOSPHERES[region_key] as Dictionary
	return REGION_ATMOSPHERES["persis"] as Dictionary


static func get_seal_spec(seal_key: String) -> Dictionary:
	var k: String = seal_key.to_lower()
	if SEVEN_SEALS.has(k):
		return SEVEN_SEALS[k] as Dictionary
	return SEVEN_SEALS["fire"] as Dictionary

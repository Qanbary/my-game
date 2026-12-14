extends Node
## SSNE Audio Service (M2 + M3 + M4 + M5 Full Regional Music, Ambience & Foley).
## Plays 26 real 16-bit PCM WAV files across separate Music, Ambience, and 6-channel SFX layers.

const SFX_PATHS := {
	"melee_slash": "res://assets/audio/sfx_melee_slash.wav",
	"sling_shot": "res://assets/audio/sfx_sling_shot.wav",
	"hit_impact": "res://assets/audio/sfx_hit_impact.wav",
	"combat_foley": "res://assets/audio/sfx_combat_foley_ast_b1_383.wav",
	"ui_click": "res://assets/audio/sfx_ui_feedback_ast_b1_384.wav",
	"footstep_sand": "res://assets/audio/sfx_footstep_sand.wav",
	"footstep_stone": "res://assets/audio/sfx_footstep_stone.wav",
	"door_portal": "res://assets/audio/sfx_door_portal.wav",
	"quest_complete": "res://assets/audio/sfx_quest_complete.wav",
	"coin_trade": "res://assets/audio/sfx_coin_trade.wav",
	"war_horn": "res://assets/audio/sfx_war_horn.wav",
	"beacon_ignite": "res://assets/audio/sfx_beacon_ignite.wav",
	"seal_stamp": "res://assets/audio/sfx_seal_stamp.wav",
	"second_seal_awaken": "res://assets/audio/sfx_second_seal_awaken.wav",
	"evacuation_bell": "res://assets/audio/sfx_evacuation_bell.wav",
	"wolf_howl": "res://assets/audio/sfx_wolf_howl.wav",
	"boss_phase_shift": "res://assets/audio/sfx_boss_phase_shift.wav",
	"puzzle_unlock": "res://assets/audio/sfx_puzzle_unlock.wav",
}

const AMBIENT_PATHS := {
	"desert": "res://assets/audio/amb_desert_wind.wav",
	"red_pass": "res://assets/audio/amb_red_pass_wind.wav",
	"settlement": "res://assets/audio/amb_settlement_ast_b1_379.wav",
	"caravan_road": "res://assets/audio/amb_caravan_road_ast_b1_380.wav",
	"workshop": "res://assets/audio/amb_workshop_ast_b1_381.wav",
	"water_wind": "res://assets/audio/amb_water_wind_ast_b1_382.wav",
	"memory_silence": "res://assets/audio/amb_memory_silence_ast_b1_385.wav",
	"finale": "res://assets/audio/mus_book1_finale_ast_b1_386.wav",
	"nameless_ruin": "res://assets/audio/mus_nameless_ruin_theme.wav",
	"royal_court": "res://assets/audio/mus_royal_court_theme.wav",
	"west_watchpost": "res://assets/audio/mus_west_watchpost_theme.wav",
}

const MUSIC_PATHS := {
	"persis": "res://assets/audio/mus_persis_theme.wav",
	"royal_road": "res://assets/audio/mus_royal_road_theme.wav",
	"boss": "res://assets/audio/mus_boss_encounter.wav",
	"finale": "res://assets/audio/mus_book1_finale_ast_b1_386.wav",
	"nameless_ruin": "res://assets/audio/mus_nameless_ruin_theme.wav",
	"royal_court": "res://assets/audio/mus_royal_court_theme.wav",
	"west_watchpost": "res://assets/audio/mus_west_watchpost_theme.wav",
}

var _sfx_cache: Dictionary = {}
var _ambient_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ambient_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _current_ambient: String = ""
var _current_music: String = ""
var _sfx_idx: int = 0


func _ready() -> void:
	for k in SFX_PATHS.keys():
		var p: String = SFX_PATHS[k]
		if ResourceLoader.exists(p):
			_sfx_cache[k] = load(p)

	for ak in AMBIENT_PATHS.keys():
		var ap_path: String = AMBIENT_PATHS[ak]
		if ResourceLoader.exists(ap_path):
			var stream: AudioStream = load(ap_path)
			if stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			_ambient_cache[ak] = stream

	for mk in MUSIC_PATHS.keys():
		var mp_path: String = MUSIC_PATHS[mk]
		if ResourceLoader.exists(mp_path):
			var mstream: AudioStream = load(mp_path)
			if mstream is AudioStreamWAV:
				(mstream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			_music_cache[mk] = mstream

	for i in range(6):
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		_sfx_players.append(ap)

	_ambient_player = AudioStreamPlayer.new()
	add_child(_ambient_player)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_apply_volumes()


func play_sfx(sfx_name: String, volume_offset_db: float = 0.0) -> void:
	if not _sfx_cache.has(sfx_name) or _sfx_players.is_empty():
		return
	var player := _sfx_players[_sfx_idx % _sfx_players.size()]
	_sfx_idx += 1
	player.stream = _sfx_cache[sfx_name]
	player.volume_db = _calc_db(true) + volume_offset_db
	player.play()


func start_ambient(track_name: String = "desert") -> void:
	if _ambient_player == null:
		return
	var key := track_name if _ambient_cache.has(track_name) else "desert"
	if not _ambient_cache.has(key):
		return
	if _current_ambient == key and _ambient_player.playing:
		return
	_current_ambient = key
	_ambient_player.stream = _ambient_cache[key]
	_ambient_player.volume_db = _calc_db(false) - 8.0
	_ambient_player.play()


func start_music(theme_name: String = "persis") -> void:
	if _music_player == null:
		return
	if not _music_cache.has(theme_name):
		return
	if _current_music == theme_name and _music_player.playing:
		return
	_current_music = theme_name
	_music_player.stream = _music_cache[theme_name]
	_music_player.volume_db = _calc_db(false) - 5.0
	_music_player.play()


func stop_ambient() -> void:
	if _ambient_player != null and _ambient_player.playing:
		_ambient_player.stop()
	_current_ambient = ""


func stop_music() -> void:
	if _music_player != null and _music_player.playing:
		_music_player.stop()
	_current_music = ""


func refresh_volumes() -> void:
	_apply_volumes()


func _apply_volumes() -> void:
	if _ambient_player != null:
		_ambient_player.volume_db = _calc_db(false) - 8.0
	if _music_player != null:
		_music_player.volume_db = _calc_db(false) - 5.0


func _calc_db(is_sfx: bool) -> float:
	var master := 0.85
	var channel := 0.85
	if SSNESettings != null and SSNESettings.current != null:
		master = SSNESettings.current.master_volume
		channel = SSNESettings.current.sfx_volume if is_sfx else SSNESettings.current.music_volume
	var lin := clampf(master * channel, 0.001, 1.0)
	return linear_to_db(lin)

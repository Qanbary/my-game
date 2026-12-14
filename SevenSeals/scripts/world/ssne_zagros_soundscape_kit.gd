extends RefCounted
class_name SSNEZagrosSoundscapeKit
## Book I — منظر صوتی پویا، فصلی و واکنش‌گرا به سطح زمین روستای چنار (Procedural Audio / Android Safe)
## بدون نیاز به فایل صوتی خارجی (تولید یک‌باره بافرهای AudioStreamWAV سبک در شروع صحنه):
## 1. صدای قدم هوشمند متناسب با جنس زمین، فصل و آب‌وهوا (برف، گِل/خاک خیس، سنگ‌فرش میدان، آب/گودال باران، خاک خشک)
## 2. صدای باد زاگرس (تغییر شدت و زیر و بمی در باران، برف و فصل‌های مختلف)
## 3. صدای بارش باران (تنظیم خودکار هنگام فعال شدن باران)
## 4. صدای شرشر رودخانه و حوض قنات چنار (تنظیم پویا بر اساس فاصله کاراکتر تا آب)
## 5. صدای جیرجیرک‌های شبانه زاگرس (در عصرگاه و شب‌های غیرزمستانی و غیربارانی)

const PLAN_CENTER_X: float = 92.0
const PLAN_CENTER_Y: float = 78.0
const SCALE_XY: float = 0.92
const SAMPLE_RATE: int = 16000

static var _root: Node = null
static var _wind_player: AudioStreamPlayer = null
static var _rain_player: AudioStreamPlayer = null
static var _water_player: AudioStreamPlayer = null
static var _night_player: AudioStreamPlayer = null
static var _step_player: AudioStreamPlayer = null

static var _step_streams: Dictionary = {}
static var _current_day: int = 196
static var _current_weather: String = "clear"
static var _step_accum: float = 0.0
static var _last_ppos: Vector3 = Vector3.ZERO
static var _has_last_ppos: bool = false
static var _rng := RandomNumberGenerator.new()


static func _make_wav_from_floats(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


## Soft low-pass filtered wind loop (2.0s seamless)
static func _gen_wind_loop() -> AudioStreamWAV:
	var n: int = SAMPLE_RATE * 2
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var wn: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.06)
		lp2 = lerpf(lp2, lp, 0.04)
		var gust: float = 0.72 + 0.28 * sin(TAU * float(i) / float(n))
		buf[i] = clampf(lp2 * 2.6 * gust, -0.9, 0.9)
	# Crossfade loop seam
	for k in range(400):
		var t: float = float(k) / 400.0
		buf[k] = lerpf(buf[n - 400 + k], buf[k], t)
	return _make_wav_from_floats(buf, true)


## Crisp rain patter loop (1.5s seamless)
static func _gen_rain_loop() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 1.5)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var wn: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.35)
		var bp: float = lp - hp_prev * 0.65
		hp_prev = lp
		var drop: float = 0.0
		if _rng.randf() < 0.0025:
			drop = _rng.randf_range(-0.35, 0.35)
		buf[i] = clampf(bp * 0.55 + drop, -0.85, 0.85)
	for k in range(300):
		var t: float = float(k) / 300.0
		buf[k] = lerpf(buf[n - 300 + k], buf[k], t)
	return _make_wav_from_floats(buf, true)


## Flowing river & qanat water loop (1.8s seamless)
static func _gen_water_loop() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 1.8)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var wn: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, wn, 0.14)
		var bubble: float = 0.78 + 0.22 * sin(TAU * 3.0 * float(i) / float(n)) * cos(TAU * 7.0 * float(i) / float(n))
		buf[i] = clampf(lp * 1.35 * bubble, -0.85, 0.85)
	for k in range(350):
		var t: float = float(k) / 350.0
		buf[k] = lerpf(buf[n - 350 + k], buf[k], t)
	return _make_wav_from_floats(buf, true)


## Gentle Zagros night crickets loop (2.0s seamless)
static func _gen_night_crickets_loop() -> AudioStreamWAV:
	var n: int = SAMPLE_RATE * 2
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t_s: float = float(i) / float(SAMPLE_RATE)
		# Soft rhythmic chirp bursts
		var burst: float = maxf(0.0, sin(TAU * 2.5 * t_s))
		var pulse: float = maxf(0.0, sin(TAU * 28.0 * t_s))
		var tone: float = sin(TAU * 4150.0 * t_s) * 0.65 + sin(TAU * 4320.0 * t_s) * 0.35
		buf[i] = tone * burst * burst * pulse * 0.16
	return _make_wav_from_floats(buf, true)


## Surface-specific footstep one-shot generator
static func _gen_footstep(surface: String) -> AudioStreamWAV:
	var dur: float = 0.16 if surface != "water" else 0.22
	var n: int = int(float(SAMPLE_RATE) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var p: float = float(i) / float(n)
		var env: float = sin(minf(1.0, p * 6.0) * PI * 0.5) * pow(1.0 - p, 2.2)
		var wn: float = _rng.randf_range(-1.0, 1.0)
		var s: float = 0.0
		match surface:
			"snow":
				lp = lerpf(lp, wn, 0.42)
				var crunch: float = 0.7 + 0.3 * sin(p * 42.0)
				s = (wn * 0.35 + lp * 0.65) * env * crunch * 0.65
			"mud":
				lp = lerpf(lp, wn, 0.18)
				var squelch: float = sin(TAU * (240.0 + p * 180.0) * (float(i) / float(SAMPLE_RATE))) * 0.22
				s = (lp * 1.1 + squelch) * env * 0.75
			"water":
				lp = lerpf(lp, wn, 0.52)
				s = (wn * 0.45 + lp * 0.55) * pow(1.0 - p, 1.5) * 0.72
			"stone":
				lp = lerpf(lp, wn, 0.28)
				var tap: float = sin(TAU * 320.0 * (float(i) / float(SAMPLE_RATE))) * exp(-p * 18.0) * 0.55
				s = (lp * 0.45 + tap) * env * 0.80
			_:
				# Dry earth / grass
				lp = lerpf(lp, wn, 0.22)
				s = lp * env * 0.62
		buf[i] = clampf(s, -0.85, 0.85)
	return _make_wav_from_floats(buf, false)


static func _make_loop_player(parent: Node, p_name: String, stream: AudioStreamWAV, init_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = p_name
	p.stream = stream
	p.volume_db = init_db
	parent.add_child(p)
	p.play()
	return p


static func build_soundscape(world_root: Node3D, day_of_year: int) -> void:
	_rng.seed = 20261214
	_current_day = clampi(day_of_year, 1, 365)
	_step_accum = 0.0
	_has_last_ppos = false

	_root = Node.new()
	_root.name = "ZagrosSoundscapeAudio"
	world_root.add_child(_root)

	_wind_player = _make_loop_player(_root, "ZagrosWindAudio", _gen_wind_loop(), -24.0)
	_rain_player = _make_loop_player(_root, "ZagrosRainAudio", _gen_rain_loop(), -60.0)
	_water_player = _make_loop_player(_root, "ZagrosWaterAudio", _gen_water_loop(), -42.0)
	_night_player = _make_loop_player(_root, "ZagrosNightAudio", _gen_night_crickets_loop(), -60.0)

	_step_streams = {
		"earth": _gen_footstep("earth"),
		"stone": _gen_footstep("stone"),
		"mud": _gen_footstep("mud"),
		"snow": _gen_footstep("snow"),
		"water": _gen_footstep("water"),
	}
	_step_player = AudioStreamPlayer.new()
	_step_player.name = "ZagrosFootstepAudio"
	_step_player.volume_db = -14.0
	_root.add_child(_step_player)


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode


static func _dist_to_water_m(wpos: Vector3) -> float:
	var px: float = (wpos.x / SCALE_XY) + PLAN_CENTER_X
	var py: float = (-wpos.z / SCALE_XY) + PLAN_CENTER_Y
	var river_x: float = 34.0 + clampf((88.0 - py) * 0.42, 0.0, 34.0)
	var d_river: float = absf(px - river_x) * SCALE_XY if (py > 14.0 and py < 126.0) else 60.0
	var d_qanat: float = Vector2(px - 92.0, py - 78.0).length() * SCALE_XY
	return minf(d_river, d_qanat)


static func _is_on_stone_plaza(wpos: Vector3) -> bool:
	var px: float = (wpos.x / SCALE_XY) + PLAN_CENTER_X
	var py: float = (-wpos.z / SCALE_XY) + PLAN_CENTER_Y
	if Vector2(px - 92.0, py - 78.0).length() < 14.5:
		return true
	if Vector2(px - 156.0, py - 84.0).length() < 12.5:
		return true
	return false


static func update(delta: float, player_pos: Vector3, night_factor: float) -> void:
	if _root == null or not is_instance_valid(_root):
		return

	# 1. Dynamic Wind Volume & Pitch (stronger in rain/snow/autumn)
	if _wind_player != null:
		var tgt_wind_db: float = -24.0
		var tgt_pitch: float = 1.0
		if _current_weather == "rain":
			tgt_wind_db = -16.0
			tgt_pitch = 1.18
		elif _current_weather == "snow":
			tgt_wind_db = -18.0
			tgt_pitch = 0.88
		elif _current_day > 180 and _current_day <= 270:
			tgt_wind_db = -21.0
		_wind_player.volume_db = lerpf(_wind_player.volume_db, tgt_wind_db, minf(1.0, delta * 2.0))
		_wind_player.pitch_scale = lerpf(_wind_player.pitch_scale, tgt_pitch, minf(1.0, delta * 2.0))

	# 2. Dynamic Rain Volume
	if _rain_player != null:
		var tgt_rain_db: float = -15.0 if _current_weather == "rain" else -60.0
		_rain_player.volume_db = lerpf(_rain_player.volume_db, tgt_rain_db, minf(1.0, delta * 2.5))

	# 3. Distance-Based River & Qanat Water Flow Volume
	if _water_player != null:
		var d_w: float = _dist_to_water_m(player_pos)
		var prox: float = clampf(1.0 - (d_w / 28.0), 0.0, 1.0)
		var tgt_water_db: float = lerpf(-52.0, -17.0, prox * prox)
		_water_player.volume_db = lerpf(_water_player.volume_db, tgt_water_db, minf(1.0, delta * 3.5))

	# 4. Night Crickets (Dusk & Night, Spring-Autumn, Clear Weather)
	if _night_player != null:
		var want_crickets: bool = (night_factor > 0.35) and (_current_day <= 265) and (_current_weather == "clear")
		var tgt_night_db: float = lerpf(-34.0, -21.0, clampf((night_factor - 0.35) / 0.65, 0.0, 1.0)) if want_crickets else -60.0
		_night_player.volume_db = lerpf(_night_player.volume_db, tgt_night_db, minf(1.0, delta * 2.0))

	# 5. Surface-Aware Footstep Trigger
	if not _has_last_ppos:
		_last_ppos = player_pos
		_has_last_ppos = true
	else:
		var step_d: float = Vector2(player_pos.x - _last_ppos.x, player_pos.z - _last_ppos.z).length()
		if step_d > 0.002 and step_d < 4.0:
			_step_accum += step_d
			if _step_accum >= 0.78:
				_step_accum = 0.0
				_play_surface_footstep(player_pos)
		_last_ppos = player_pos


static func _play_surface_footstep(pos: Vector3) -> void:
	if _step_player == null or not is_instance_valid(_step_player):
		return
	var surface: String = "earth"
	var d_w: float = _dist_to_water_m(pos)
	var is_snowy: bool = (_current_weather == "snow") or (_current_day > 270 and _current_weather != "rain")
	var is_wet: bool = (_current_weather == "rain") or (_current_day <= 90) or (_current_day >= 210 and _current_day <= 270)

	if d_w < 5.2:
		surface = "water"
	elif is_snowy:
		surface = "snow"
	elif _current_weather == "rain":
		surface = "water" if _rng.randf() < 0.45 else "mud"
	elif _is_on_stone_plaza(pos):
		surface = "stone"
	elif is_wet:
		surface = "mud"

	var strm: AudioStreamWAV = _step_streams.get(surface, null) as AudioStreamWAV
	if strm != null:
		_step_player.stream = strm
		_step_player.pitch_scale = _rng.randf_range(0.90, 1.12)
		_step_player.volume_db = -14.0 if surface != "earth" else -17.0
		_step_player.play()

extends Node
## M8 Online MMORPG Client Service (Autoload: SSNEOnlineClient)
## Preserves Offline Single-Player Mode (M1-M6) 100% by default.
## Supports: Persistent World, Guilds, Multi-Channel Chat, Atomic P2P Trading, Controlled PvP & Shared Events.
## Strict Godot 4.7 typing — never stores plaintext passwords or server secrets on disk.

signal status_changed(status_text_fa: String, is_online: bool)
signal auth_completed(ok: bool, message_fa: String)
signal characters_updated(characters: Array)
signal zone_snapshot_received(snapshot: Dictionary)
signal remote_player_joined(player_data: Dictionary)
signal remote_player_moved(char_id: String, pos: Vector2, facing: String)
signal remote_player_left(char_id: String)
signal position_corrected(pos: Vector2)
signal combat_result_received(result: Dictionary)
signal party_updated(party_data: Variant)
signal guild_updated(guild_data: Variant, pending_invites: Array)
signal chat_message_received(msg_data: Dictionary)
signal trade_updated(trade_data: Dictionary)
signal pvp_updated(pvp_data: Dictionary)
signal world_event_updated(event_data: Dictionary)

const ONLINE_CFG_PATH: String = "user://ssne_online_cfg.json"
const OFFLINE_SAVE_PATH: String = "user://ssne_save_v1.json"

var server_http_url: String = "http://127.0.0.1:8765"
var username: String = ""
var auth_token: String = ""
var account_id: String = ""
var characters: Array = []
var active_char_id: String = ""
var current_zone_id: String = "persis"
var current_pvp_mode: String = "safe"
var pvp_opted_in: bool = false
var current_region_state: Dictionary = {}

var remote_players: Dictionary = {}
var zone_enemies: Array = []
var current_party: Variant = null
var current_guild: Variant = null
var pending_guild_invites: Array = []
var current_trade: Variant = null
var active_world_events: Array = []
var chat_log: Array = []

var is_connected_world: bool = false
var last_status_fa: String = "حالت آفلاین فعال است (پیش‌فرض امن)"

var _ws: WebSocketPeer = WebSocketPeer.new()
var _ws_active: bool = false
var _move_seq: int = 0
var _move_accum: float = 0.0
var _last_sent_pos: Vector2 = Vector2(-9999, -9999)
var _reconnect_attempts: int = 0
var _reconnect_timer: float = 0.0
var _want_world_connection: bool = false


func _ready() -> void:
	_load_safe_config()


func _load_safe_config() -> void:
	if not FileAccess.file_exists(ONLINE_CFG_PATH):
		return
	var f: FileAccess = FileAccess.open(ONLINE_CFG_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d: Dictionary = parsed
		var saved_url: String = str(d.get("server_http_url", "")).strip_edges()
		if saved_url != "":
			server_http_url = saved_url
		username = str(d.get("username", "")).strip_edges()


func save_safe_config(new_url: String, new_username: String = "") -> void:
	server_http_url = new_url.strip_edges().rstrip("/")
	if new_username.strip_edges() != "":
		username = new_username.strip_edges()
	var f: FileAccess = FileAccess.open(ONLINE_CFG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"server_http_url": server_http_url,
			"username": username,
		}, "  "))
		f.close()


func is_online_in_world() -> bool:
	return is_connected_world and _ws_active


func _set_status(msg_fa: String, online: bool) -> void:
	last_status_fa = msg_fa
	status_changed.emit(msg_fa, online)


func _build_ws_url() -> String:
	var base: String = server_http_url.strip_edges().rstrip("/")
	if base.begins_with("https://"):
		base = "wss://" + base.substr(8)
	elif base.begins_with("http://"):
		base = "ws://" + base.substr(7)
	return "%s/ws/v1/world?token=%s&character_id=%s" % [
		base,
		auth_token.uri_encode(),
		active_char_id.uri_encode(),
	]


func _http_call(method: int, path: String, payload: Dictionary, use_auth: bool, cb: Callable) -> void:
	var req := HTTPRequest.new()
	req.timeout = 8.0
	add_child(req)
	req.request_completed.connect(func(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		req.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS:
			cb.call(false, 0, {"detail": {"message_fa": "سرور در دسترس نیست؛ حالت آفلاین بدون اختلال فعال است."}})
			return
		var text: String = body.get_string_from_utf8()
		var parsed: Variant = JSON.parse_string(text)
		var data: Dictionary = parsed if parsed is Dictionary else {"raw": text}
		cb.call(response_code >= 200 and response_code < 300, response_code, data)
	)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if use_auth and auth_token != "":
		headers.append("Authorization: Bearer " + auth_token)
	var url: String = server_http_url.strip_edges().rstrip("/") + path
	var body_str: String = "" if method == HTTPClient.METHOD_GET else JSON.stringify(payload)
	var err: Error = req.request(url, headers, method, body_str)
	if err != OK:
		req.queue_free()
		cb.call(false, 0, {"detail": {"message_fa": "خطا در ارسال درخواست شبکه؛ حالت آفلاین فعال است."}})


func _extract_err_fa(data: Dictionary, fallback: String) -> String:
	var detail: Variant = data.get("detail", null)
	if detail is Dictionary:
		var d: Dictionary = detail
		return str(d.get("message_fa", fallback))
	return fallback


# ---------- Auth & Characters ----------

func check_health() -> void:
	_set_status("در حال بررسی سلامت سرور...", is_connected_world)
	_http_call(HTTPClient.METHOD_GET, "/health", {}, false, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			var online_n: int = int(data.get("online_players", 0))
			var ver: String = str(data.get("version", ""))
			_set_status("سرور %s آماده است (بازیکنان آنلاین: %d)" % [ver, online_n], is_connected_world)
		else:
			_set_status(_extract_err_fa(data, "سرور پاسخ نداد؛ حالت آفلاین فعال است."), false)
	)


func register_account(u_name: String, password: String) -> void:
	save_safe_config(server_http_url, u_name)
	_http_call(HTTPClient.METHOD_POST, "/api/v1/auth/register", {
		"username": u_name.strip_edges(),
		"password": password,
	}, false, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			auth_token = str(data.get("token", ""))
			account_id = str(data.get("account_id", ""))
			username = str(data.get("username", u_name))
			_set_status("ثبت‌نام موفق بود. خوش آمدید %s!" % username, false)
			auth_completed.emit(true, "ثبت‌نام موفق بود.")
			fetch_characters()
		else:
			var msg: String = _extract_err_fa(data, "ثبت‌نام ناموفق بود.")
			_set_status(msg, false)
			auth_completed.emit(false, msg)
	)


func login_account(u_name: String, password: String) -> void:
	save_safe_config(server_http_url, u_name)
	_http_call(HTTPClient.METHOD_POST, "/api/v1/auth/login", {
		"username": u_name.strip_edges(),
		"password": password,
	}, false, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			auth_token = str(data.get("token", ""))
			account_id = str(data.get("account_id", ""))
			username = str(data.get("username", u_name))
			_set_status("ورود موفق بود (%s). شخصیت را انتخاب کنید." % username, false)
			auth_completed.emit(true, "ورود موفق بود.")
			fetch_characters()
		else:
			var msg: String = _extract_err_fa(data, "نام کاربری یا رمز عبور اشتباه است.")
			_set_status(msg, false)
			auth_completed.emit(false, msg)
	)


func fetch_characters() -> void:
	if auth_token == "":
		return
	_http_call(HTTPClient.METHOD_GET, "/api/v1/characters", {}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok and data.get("characters") is Array:
			characters = data["characters"]
			characters_updated.emit(characters)
		else:
			_set_status(_extract_err_fa(data, "دریافت فهرست شخصیت‌ها ناموفق بود."), is_connected_world)
	)


func create_online_character(char_name: String, zone_id: String = "persis") -> void:
	if auth_token == "":
		_set_status("ابتدا وارد حساب کاربری شوید.", false)
		return
	_http_call(HTTPClient.METHOD_POST, "/api/v1/characters", {
		"name": char_name.strip_edges(),
		"zone_id": zone_id,
	}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			_set_status("شخصیت آنلاین ساخته شد.", is_connected_world)
			fetch_characters()
		else:
			_set_status(_extract_err_fa(data, "ساخت شخصیت ناموفق بود."), is_connected_world)
	)


func import_current_offline_save() -> void:
	if auth_token == "":
		_set_status("برای انتقال ذخیره آفلاین، ابتدا وارد حساب آنلاین شوید.", false)
		return
	if not FileAccess.file_exists(OFFLINE_SAVE_PATH):
		_set_status("فایل ذخیره آفلاین یافت نشد. ابتدا در حالت آفلاین ذخیره کنید.", false)
		return
	var f: FileAccess = FileAccess.open(OFFLINE_SAVE_PATH, FileAccess.READ)
	if f == null:
		_set_status("خواندن فایل ذخیره آفلاین ممکن نشد.", false)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		_set_status("قالب فایل ذخیره آفلاین معتبر نیست.", false)
		return
	_set_status("در حال انتقال امن شخصیت آفلاین (بدون تغییر فایل محلی)...", is_connected_world)
	_http_call(HTTPClient.METHOD_POST, "/api/v1/characters/import-offline", {
		"save_payload": parsed,
	}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			_set_status(str(data.get("note_fa", "انتقال شخصیت با موفقیت انجام شد.")), is_connected_world)
			fetch_characters()
		else:
			_set_status(_extract_err_fa(data, "انتقال ذخیره آفلاین ناموفق بود."), is_connected_world)
	)


# ---------- M8 Guild REST Helpers ----------

func refresh_my_guild() -> void:
	if auth_token == "" or active_char_id == "":
		return
	_http_call(HTTPClient.METHOD_GET, "/api/v1/guilds/me/" + active_char_id, {}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			current_guild = data.get("guild", null)
			pending_guild_invites = data.get("pending_invites", []) if data.get("pending_invites") is Array else []
			guild_updated.emit(current_guild, pending_guild_invites)
	)


func create_guild(guild_name: String, tag: String) -> void:
	if auth_token == "" or active_char_id == "":
		return
	_http_call(HTTPClient.METHOD_POST, "/api/v1/guilds", {
		"char_id": active_char_id,
		"name": guild_name.strip_edges(),
		"tag": tag.strip_edges().to_upper(),
	}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			current_guild = data.get("guild", null)
			_set_status("انجمن با موفقیت ساخته شد.", is_connected_world)
			guild_updated.emit(current_guild, pending_guild_invites)
		else:
			_set_status(_extract_err_fa(data, "ساخت انجمن ممکن نشد."), is_connected_world)
	)


func invite_to_guild(target_char_id: String) -> void:
	if not (current_guild is Dictionary):
		return
	var gdict: Dictionary = current_guild
	var gid: String = str(gdict.get("guild_id", ""))
	_http_call(HTTPClient.METHOD_POST, "/api/v1/guilds/%s/invite" % gid, {
		"char_id": active_char_id,
		"target_char_id": target_char_id.strip_edges(),
	}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			_set_status("دعوت‌نامه انجمن ارسال شد.", is_connected_world)
		else:
			_set_status(_extract_err_fa(data, "ارسال دعوت‌نامه ممکن نشد."), is_connected_world)
	)


func respond_guild_invite(invite_id: String, accept: bool) -> void:
	_http_call(HTTPClient.METHOD_POST, "/api/v1/guilds/invites/%s/respond" % invite_id, {
		"char_id": active_char_id,
		"accept": accept,
	}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
		if ok:
			_set_status("پاسخ دعوت‌نامه انجمن ثبت شد.", is_connected_world)
			refresh_my_guild()
		else:
			_set_status(_extract_err_fa(data, "ثبت پاسخ ناموفق بود."), is_connected_world)
	)


func leave_or_dissolve_guild(dissolve: bool) -> void:
	if not (current_guild is Dictionary):
		return
	var gdict: Dictionary = current_guild
	var gid: String = str(gdict.get("guild_id", ""))
	if dissolve:
		_http_call(HTTPClient.METHOD_POST, "/api/v1/guilds/%s/dissolve" % gid, {
			"char_id": active_char_id,
		}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
			if ok:
				current_guild = null
				_set_status("انجمن منحل شد.", is_connected_world)
				guild_updated.emit(null, pending_guild_invites)
			else:
				_set_status(_extract_err_fa(data, "انحلال انجمن مجاز نیست."), is_connected_world)
		)
	else:
		_http_call(HTTPClient.METHOD_POST, "/api/v1/guilds/%s/remove" % gid, {
			"char_id": active_char_id,
			"target_char_id": active_char_id,
		}, true, func(ok: bool, _code: int, data: Dictionary) -> void:
			if ok:
				current_guild = null
				_set_status("از انجمن خارج شدید.", is_connected_world)
				guild_updated.emit(null, pending_guild_invites)
			else:
				_set_status(_extract_err_fa(data, "خروج از انجمن ممکن نشد."), is_connected_world)
		)


# ---------- WebSocket World Connection ----------

func connect_world(char_id: String) -> void:
	if auth_token == "" or char_id == "":
		_set_status("ابتدا وارد حساب شوید و یک شخصیت انتخاب کنید.", false)
		return
	disconnect_world(false)
	active_char_id = char_id
	_want_world_connection = true
	_reconnect_attempts = 0
	_open_ws()


func _open_ws() -> void:
	_ws = WebSocketPeer.new()
	var url: String = _build_ws_url()
	var err: Error = _ws.connect_to_url(url)
	if err != OK:
		_ws_active = false
		is_connected_world = false
		_set_status("اتصال WebSocket برقرار نشد؛ حالت آفلاین فعال است.", false)
		return
	_ws_active = true
	_set_status("در حال اتصال به جهان آنلاین...", false)


func disconnect_world(switch_to_offline_msg: bool = true) -> void:
	_want_world_connection = false
	_reconnect_attempts = 0
	if _ws_active:
		_ws.close(1000, "Client switched to offline")
	_ws_active = false
	is_connected_world = false
	remote_players.clear()
	zone_enemies.clear()
	current_party = null
	current_trade = null
	if switch_to_offline_msg:
		_set_status("اتصال آنلاین قطع شد؛ حالت آفلاین بدون اختلال فعال است.", false)


func _process(delta: float) -> void:
	if not _ws_active:
		if _want_world_connection and _reconnect_timer > 0.0:
			_reconnect_timer -= delta
			if _reconnect_timer <= 0.0:
				_open_ws()
		return

	_ws.poll()
	var st: WebSocketPeer.State = _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not is_connected_world:
			is_connected_world = true
			_reconnect_attempts = 0
			_set_status("متصل به سرور آنلاین هفت مُهر (M8)", true)
			refresh_my_guild()
		while _ws.get_available_packet_count() > 0:
			var raw: String = _ws.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary:
				_handle_server_event(parsed)
	elif st == WebSocketPeer.STATE_CLOSED:
		_ws_active = false
		is_connected_world = false
		remote_players.clear()
		current_trade = null
		if _want_world_connection and _reconnect_attempts < 4:
			_reconnect_attempts += 1
			_reconnect_timer = float(min(10, _reconnect_attempts * 2))
			_set_status("ارتباط قطع شد؛ تلاش مجدد (%d/4)..." % _reconnect_attempts, false)
		else:
			_want_world_connection = false
			_set_status("سرور در دسترس نیست؛ بازگشت خودکار به حالت آفلاین.", false)


func _send_ws(payload: Dictionary) -> void:
	if not is_online_in_world():
		return
	_ws.send_text(JSON.stringify(payload))


func send_movement(pos: Vector2, facing: String, delta: float) -> void:
	if not is_online_in_world():
		return
	_move_accum += delta
	if _move_accum < 0.1:
		return
	if pos.distance_to(_last_sent_pos) < 3.0:
		return
	_move_accum = 0.0
	_last_sent_pos = pos
	_move_seq += 1
	_send_ws({
		"type": "move",
		"seq": _move_seq,
		"x": snapped(pos.x, 0.1),
		"y": snapped(pos.y, 0.1),
		"facing": facing,
	})


func send_zone_transfer(zone_id: String) -> void:
	if not is_online_in_world() or zone_id == current_zone_id:
		return
	_send_ws({"type": "zone_transfer", "target_zone": zone_id})


func send_attack_enemy(enemy_id: String) -> void:
	_send_ws({"type": "attack_enemy", "enemy_id": enemy_id})


func send_party_create() -> void:
	_send_ws({"type": "party_create"})


func send_party_join(party_id: String) -> void:
	_send_ws({"type": "party_join", "party_id": party_id.strip_edges()})


func send_party_leave() -> void:
	_send_ws({"type": "party_leave"})


func send_chat(channel: String, text: String, recipient_char_id: String = "") -> void:
	if text.strip_edges() == "":
		return
	var payload: Dictionary = {"type": "chat_send", "channel": channel, "text": text.strip_edges()}
	if channel == "private":
		payload["recipient_char_id"] = recipient_char_id.strip_edges()
	_send_ws(payload)


func send_pvp_opt_in(opted: bool) -> void:
	_send_ws({"type": "pvp_set_opt_in", "opted_in": opted})


func send_pvp_attack(target_char_id: String) -> void:
	_send_ws({"type": "pvp_attack", "target_char_id": target_char_id.strip_edges()})


func send_trade_invite(target_char_id: String) -> void:
	_send_ws({"type": "trade_invite", "target_char_id": target_char_id.strip_edges()})


func send_trade_accept(trade_id: String) -> void:
	_send_ws({"type": "trade_accept", "trade_id": trade_id})


func send_trade_offer(trade_id: String, siglos: int, items: Dictionary) -> void:
	_send_ws({"type": "trade_set_offer", "trade_id": trade_id, "siglos": siglos, "items": items})


func send_trade_confirm(trade_id: String, ver: int) -> void:
	_send_ws({"type": "trade_confirm", "trade_id": trade_id, "version": ver})


func send_trade_cancel(trade_id: String) -> void:
	_send_ws({"type": "trade_cancel", "trade_id": trade_id})


func send_event_start(event_id: String) -> void:
	_send_ws({"type": "event_start", "event_id": event_id})


func send_event_contribute(instance_id: String, amount: int = 25) -> void:
	_send_ws({"type": "event_contribute", "instance_id": instance_id, "amount": amount})


func send_event_claim(instance_id: String) -> void:
	_send_ws({"type": "event_claim_reward", "instance_id": instance_id})


func _append_chat(msg: Dictionary) -> void:
	chat_log.append(msg)
	if chat_log.size() > 40:
		chat_log.pop_front()
	chat_message_received.emit(msg)


func _handle_server_event(evt: Dictionary) -> void:
	var t: String = str(evt.get("type", ""))
	if t == "zone_snapshot":
		current_zone_id = str(evt.get("zone_id", "persis"))
		current_pvp_mode = str(evt.get("pvp_mode", "safe"))
		if evt.get("region_state") is Dictionary:
			current_region_state = evt["region_state"]
		if evt.get("self") is Dictionary:
			var self_d: Dictionary = evt["self"]
			pvp_opted_in = bool(self_d.get("pvp_opted_in", false))
		remote_players.clear()
		var plist: Variant = evt.get("players", [])
		if plist is Array:
			for p in plist:
				if p is Dictionary:
					remote_players[str(p.get("char_id", ""))] = p
		zone_enemies = evt.get("enemies", []) if evt.get("enemies") is Array else []
		active_world_events = evt.get("active_events", []) if evt.get("active_events") is Array else []
		current_party = evt.get("party", null)
		current_guild = evt.get("guild", null)
		var rc: Variant = evt.get("recent_chat", null)
		if rc is Dictionary:
			var rcd: Dictionary = rc
			for ck in ["region", "party", "guild"]:
				var arr: Variant = rcd.get(ck, [])
				if arr is Array:
					for m in arr:
						if m is Dictionary:
							_append_chat(m)
		_set_status("آنلاین در %s (%d بازیکن دیگر)" % [str(evt.get("zone_name_fa", current_zone_id)), remote_players.size()], true)
		zone_snapshot_received.emit(evt)
		party_updated.emit(current_party)
		guild_updated.emit(current_guild, pending_guild_invites)
	elif t == "player_joined":
		var p: Variant = evt.get("player", null)
		if p is Dictionary:
			var cid: String = str(p.get("char_id", ""))
			remote_players[cid] = p
			remote_player_joined.emit(p)
	elif t == "player_moved":
		var cid: String = str(evt.get("char_id", ""))
		var pos := Vector2(float(evt.get("x", 0.0)), float(evt.get("y", 0.0)))
		var facing: String = str(evt.get("facing", "down"))
		if remote_players.has(cid):
			remote_players[cid]["x"] = pos.x
			remote_players[cid]["y"] = pos.y
			remote_players[cid]["facing"] = facing
		remote_player_moved.emit(cid, pos, facing)
	elif t == "player_left":
		var cid: String = str(evt.get("char_id", ""))
		remote_players.erase(cid)
		remote_player_left.emit(cid)
	elif t == "position_correction":
		position_corrected.emit(Vector2(float(evt.get("x", 960.0)), float(evt.get("y", 860.0))))
	elif t == "combat_result":
		combat_result_received.emit(evt)
	elif t == "party_update":
		current_party = evt.get("party", null)
		party_updated.emit(current_party)
	elif t == "chat_message":
		if evt.get("message") is Dictionary:
			_append_chat(evt["message"])
	elif t == "trade_update":
		if evt.get("trade") is Dictionary:
			var td: Dictionary = evt["trade"]
			current_trade = td
			var st_str: String = str(td.get("status", ""))
			if st_str == "completed":
				_set_status("تجارت اتمیک با موفقیت انجام و در دفترکل ثبت شد.", true)
				fetch_characters()
			elif st_str == "cancelled":
				_set_status("تجارت لغو شد؛ موجودی شما بدون تغییر ماند.", true)
			trade_updated.emit(td)
	elif t == "pvp_status_updated":
		var cid: String = str(evt.get("char_id", ""))
		if cid == active_char_id:
			pvp_opted_in = bool(evt.get("pvp_opted_in", false))
		elif remote_players.has(cid):
			remote_players[cid]["pvp_opted_in"] = bool(evt.get("pvp_opted_in", false))
		pvp_updated.emit(evt)
	elif t == "pvp_combat_result":
		pvp_updated.emit(evt)
	elif t == "world_event_update":
		if evt.get("event") is Dictionary:
			var evd: Dictionary = evt["event"]
			var updated_list: Array = []
			var found: bool = false
			for e in active_world_events:
				if e is Dictionary and str(e.get("instance_id", "")) == str(evd.get("instance_id", "")):
					updated_list.append(evd)
					found = true
				else:
					updated_list.append(e)
			if not found:
				updated_list.append(evd)
			active_world_events = updated_list
			if evt.get("region_state") is Dictionary:
				current_region_state = evt["region_state"]
			world_event_updated.emit(evd)
	elif t == "world_event_reward":
		_set_status("پاداش رویداد مشترک (+%d XP | +%d سکه) دریافت شد." % [int(evt.get("xp_awarded", 0)), int(evt.get("siglos_awarded", 0))], true)
		fetch_characters()
	elif t == "error":
		_set_status(str(evt.get("message_fa", "خطای سرور آنلاین")), is_connected_world)

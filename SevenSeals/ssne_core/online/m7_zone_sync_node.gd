class_name SSNEM7ZoneSyncNode
extends Node
## Bridges the active Book I scene with SSNEOnlineClient.
## Spawns/updates remote player avatars and streams throttled local player movement when online.

var region_key: String = "persis"
var player_node: Node2D = null
var _avatars: Dictionary = {} # char_id -> SSNERemotePlayerAvatar
var _last_pos: Vector2 = Vector2.ZERO


func configure(p_region_key: String, p_player_node: Node) -> void:
	region_key = p_region_key
	if p_player_node is Node2D:
		player_node = p_player_node as Node2D
		_last_pos = player_node.global_position


func _ready() -> void:
	var online: Node = get_tree().root.get_node_or_null("SSNEOnlineClient")
	if online == null:
		return
	online.zone_snapshot_received.connect(_on_zone_snapshot)
	online.remote_player_joined.connect(_on_remote_joined)
	online.remote_player_moved.connect(_on_remote_moved)
	online.remote_player_left.connect(_on_remote_left)
	online.position_corrected.connect(_on_position_corrected)

	if online.call("is_online_in_world"):
		online.call("send_zone_transfer", region_key)
		var existing: Variant = online.get("remote_players")
		if existing is Dictionary:
			for cid in existing.keys():
				_spawn_or_update_avatar(existing[cid])


func _process(delta: float) -> void:
	if player_node == null:
		return
	var online: Node = get_tree().root.get_node_or_null("SSNEOnlineClient")
	if online == null or not online.call("is_online_in_world"):
		return
	var cur := player_node.global_position
	var diff := cur - _last_pos
	var facing := "down"
	if absf(diff.x) > absf(diff.y):
		facing = "right" if diff.x >= 0.0 else "left"
	elif absf(diff.y) > 0.5:
		facing = "down" if diff.y >= 0.0 else "up"
	_last_pos = cur
	online.call("send_movement", cur, facing, delta)


func _clear_avatars() -> void:
	for cid in _avatars.keys():
		var av: Node = _avatars[cid]
		if is_instance_valid(av):
			av.queue_free()
	_avatars.clear()


func _spawn_or_update_avatar(pdata: Dictionary) -> void:
	var cid := str(pdata.get("char_id", ""))
	if cid == "":
		return
	if _avatars.has(cid) and is_instance_valid(_avatars[cid]):
		var pos := Vector2(float(pdata.get("x", 960.0)), float(pdata.get("y", 860.0)))
		_avatars[cid].set_remote_target(pos, str(pdata.get("facing", "down")))
		return
	var av := SSNERemotePlayerAvatar.new()
	av.name = "RemotePlayer_" + cid
	get_parent().add_child(av)
	av.setup(pdata)
	_avatars[cid] = av


func _on_zone_snapshot(snapshot: Dictionary) -> void:
	_clear_avatars()
	var plist: Variant = snapshot.get("players", [])
	if plist is Array:
		for p in plist:
			if p is Dictionary:
				_spawn_or_update_avatar(p)


func _on_remote_joined(pdata: Dictionary) -> void:
	_spawn_or_update_avatar(pdata)


func _on_remote_moved(cid: String, pos: Vector2, facing: String) -> void:
	if _avatars.has(cid) and is_instance_valid(_avatars[cid]):
		_avatars[cid].set_remote_target(pos, facing)


func _on_remote_left(cid: String) -> void:
	if _avatars.has(cid):
		var av: Node = _avatars[cid]
		if is_instance_valid(av):
			av.queue_free()
		_avatars.erase(cid)


func _on_position_corrected(pos: Vector2) -> void:
	if player_node != null:
		player_node.global_position = pos
		_last_pos = pos

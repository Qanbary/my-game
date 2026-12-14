extends Node
## Canonical Book I JSON data loader for SSNE (Phase 01).
## Loads all 9 validated Book I domains (71 records) + 396-entry asset register from res://data/book1/.
## Preserves all canonical IDs, schemas, truth labels, and lifecycle states read-only.

const BOOK1_BASE_DIR: String = "res://data/book1/"

const BOOK1_DOMAINS: Dictionary = {
	"characters": "characters.json",
	"factions": "factions.json",
	"items": "items.json",
	"quests": "quests.json",
	"enemies": "enemies.json",
	"vfx": "vfx.json",
	"narrative_references": "narrative_references.json",
	"historical_references": "historical_references.json",
	"locations": "locations.json",
}

const ASSET_REGISTER_FILE: String = "assets/asset_register_master.json"

var domains: Dictionary = {}
var by_id: Dictionary = {}
var asset_records: Array = []
var asset_by_id: Dictionary = {}
var is_loaded: bool = false
var load_errors: PackedStringArray = PackedStringArray()


func load_book1_data() -> bool:
	domains.clear()
	by_id.clear()
	asset_records.clear()
	asset_by_id.clear()
	load_errors = PackedStringArray()

	var total_book1 := 0
	for domain_key in BOOK1_DOMAINS.keys():
		var rel_path: String = BOOK1_DOMAINS[domain_key]
		var full_path: String = BOOK1_BASE_DIR + rel_path
		var parsed := _load_json_dict(full_path, "Book1/" + domain_key)
		if parsed.is_empty():
			continue
		var records: Variant = parsed.get("records", [])
		if typeof(records) != TYPE_ARRAY:
			var msg := "Missing 'records' array in %s" % full_path
			load_errors.append(msg)
			SSNEDiagnostics.log_error("ContentData", msg)
			continue
		domains[domain_key] = records
		for rec in records:
			if typeof(rec) == TYPE_DICTIONARY and rec.has("id"):
				var rec_id := str(rec["id"])
				by_id[rec_id] = rec
				total_book1 += 1

	var asset_path := BOOK1_BASE_DIR + ASSET_REGISTER_FILE
	var asset_parsed := _load_json_dict(asset_path, "Book1/assets")
	if not asset_parsed.is_empty():
		var arecs: Variant = asset_parsed.get("records", [])
		if typeof(arecs) == TYPE_ARRAY:
			asset_records = arecs
			for ar in asset_records:
				if typeof(ar) == TYPE_DICTIONARY and ar.has("canonical_asset_id"):
					asset_by_id[str(ar["canonical_asset_id"])] = ar
		else:
			var msg := "Missing 'records' array in %s" % asset_path
			load_errors.append(msg)
			SSNEDiagnostics.log_error("ContentData", msg)

	is_loaded = (load_errors.is_empty() and total_book1 > 0 and asset_records.size() > 0)
	var summary := get_summary()
	if is_loaded:
		SSNEDiagnostics.log_info(
			"ContentData",
			"Loaded Book I canonical data: %d records across %d domains + %d registered assets" % [
				total_book1, domains.size(), asset_records.size()
			]
		)
	else:
		SSNEDiagnostics.log_error("ContentData", "Book I data load finished with %d error(s)" % load_errors.size())

	SSNEEventBus.content_data_loaded.emit(summary)
	return is_loaded


func get_domain_records(domain_key: String) -> Array:
	return domains.get(domain_key, [])


func get_record_by_id(canonical_id: String) -> Dictionary:
	return by_id.get(canonical_id, {})


func get_asset_by_id(canonical_asset_id: String) -> Dictionary:
	return asset_by_id.get(canonical_asset_id, {})


func get_summary() -> Dictionary:
	var counts: Dictionary = {}
	var total := 0
	for k in domains.keys():
		var c: int = (domains[k] as Array).size()
		counts[k] = c
		total += c
	return {
		"loaded": is_loaded,
		"book1_domain_count": domains.size(),
		"book1_record_count": total,
		"domain_counts": counts,
		"asset_register_count": asset_records.size(),
		"error_count": load_errors.size(),
	}


func _load_json_dict(res_path: String, label: String) -> Dictionary:
	if not FileAccess.file_exists(res_path):
		var msg := "Missing file (%s): %s" % [label, res_path]
		load_errors.append(msg)
		SSNEDiagnostics.log_error("ContentData", msg)
		return {}
	var raw := FileAccess.get_file_as_string(res_path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		var msg := "Invalid JSON object (%s): %s" % [label, res_path]
		load_errors.append(msg)
		SSNEDiagnostics.log_error("ContentData", msg)
		return {}
	return parsed

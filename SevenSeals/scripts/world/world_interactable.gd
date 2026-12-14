class_name SSNEWorldInteractable
extends Area2D
## Basic world interaction point for Phase 02 (foundation for Phase 03 NPC/object interaction).
## Can bind to a canonical Book I ID in SSNEContentData without modifying source records.

@export var display_name_fa: String = "شیء آزمایشی (TEMP)"
@export var display_name_en: String = "Test Object (TEMP)"
@export var message_fa: String = "تعامل آزمایشی فاز ۲ با موفقیت انجام شد."
@export var message_en: String = "Phase 02 basic interaction triggered successfully."
@export var canonical_id: String = ""

var _highlight_ring: ColorRect


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_display_name() -> String:
	return display_name_fa if SSNELocalization.is_rtl() else display_name_en


func interact(_actor: Node) -> Dictionary:
	var title := get_display_name()
	var body := message_fa if SSNELocalization.is_rtl() else message_en
	if not canonical_id.is_empty():
		var rec := SSNEContentData.get_record_by_id(canonical_id)
		if not rec.is_empty():
			var status := str(rec.get("canon_status", ""))
			body += "\n[%s | %s]" % [canonical_id, status]
	SSNEDiagnostics.log_info("Interaction", "Interacted with '%s' (canonical_id=%s)" % [title, canonical_id])
	return {"title": title, "body": body, "canonical_id": canonical_id}

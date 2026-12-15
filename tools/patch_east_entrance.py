"""Applies the east entrance changes to the Chenar village.

1. Re-routes road RD-01 in the master plan: it now leaves the east gate and stays
   south of the caravanserai (C02) until it turns up to the chenar square.
2. Adds the gate, the paved approach road and the arrival steps to the village world.

Run from the repository root: python3 tools/patch_east_entrance.py
"""

import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAN = ROOT / "SevenSeals/data/book1/chenar_village/chenar_village_master_plan_v2.json"
WORLD = ROOT / "SevenSeals/scripts/world/chenar_village_world.gd"

POINTS = [[220, 74], [210, 74], [200, 74], [190, 74], [180, 74], [170, 74.4],
          [160, 74.8], [152, 76.2], [145, 78.4], [138, 81.0], [131, 84.4],
          [125, 87.4], [121, 89.4]]

CONSTS = """## East entrance of Chenar village: gate, approach road and the steps up to the chenar square.
const EAST_GATE_PLAN: Vector2 = Vector2(206.0, 74.0)
const EAST_TERRACE_PLAN: Vector2 = Vector2(120.3, 90.0)
const EAST_TERRACE_RISE: float = 0.72
const EAST_ROAD_POINTS: Array = [
\tVector2(220.0, 74.0), Vector2(210.0, 74.0), Vector2(200.0, 74.0), Vector2(190.0, 74.0),
\tVector2(180.0, 74.0), Vector2(170.0, 74.4), Vector2(160.0, 74.8), Vector2(152.0, 76.2),
\tVector2(145.0, 78.4), Vector2(138.0, 81.0), Vector2(131.0, 84.4), Vector2(125.0, 87.4),
\tVector2(121.0, 89.4),
]

"""

CALL = """\t# 6b. East gate, paved approach road and the arrival steps onto the chenar square
\t_build_east_gate_and_approach()

"""

FUNCS = """## East approach: gatehouse on the map edge, stone road to the square, and steps up to the tree.
func _build_east_gate_and_approach() -> void:
\tvar road_mat := _make_tiled_material("tex_zagros_packed_road.png", Vector2(2.0, 6.0))
\tvar ribbon: Array = []
\tfor p_var in EAST_ROAD_POINTS:
\t\tvar p: Vector2 = p_var as Vector2
\t\tribbon.append([p.x, p.y])
\t_add_ribbon_path(ribbon, 5.2, road_mat, 0.04, true)

\t# Gatehouse: the model already opens along X, so the road runs straight through it.
\tvar gate_holder := Node3D.new()
\tgate_holder.name = "EastGatehouse"
\tgate_holder.position = _plan_to_world(EAST_GATE_PLAN.x, EAST_GATE_PLAN.y)
\t_world_root.add_child(gate_holder)
\tSSNE3DArchKit.build_east_gatehouse(gate_holder, _world_root, Vector3.ZERO, _fire_lights, _embers)

\t# Low kerb walls on both sides of the gate close the village edge, so the gate reads as a doorway.
\tfor side: float in [-1.0, 1.0]:
\t\tvar wall_pos := _plan_to_world(EAST_GATE_PLAN.x, EAST_GATE_PLAN.y + side * 9.2)
\t\tSSNE3DArchKit.add_box(_world_root, wall_pos + Vector3(0.0, 0.62, 0.0), Vector3(8.4, 1.24, 0.85), "carved_limestone", true)
\t\tSSNE3DArchKit.add_box(_world_root, wall_pos + Vector3(0.0, 1.32, 0.0), Vector3(8.6, 0.16, 1.0), "limestone_plaza", false)

\t# Raised stone terrace on the east rim of the square, with wide steps down to the road.
\tvar rise: float = EAST_TERRACE_RISE
\tvar terrace_pos := _plan_to_world(EAST_TERRACE_PLAN.x, EAST_TERRACE_PLAN.y)
\tSSNE3DArchKit.add_box(_world_root, terrace_pos + Vector3(0.0, rise * 0.5, 0.0), Vector3(5.4, rise, 13.0), "limestone_plaza", true)

\tvar step_count: int = 5
\tvar step_run: float = 0.46
\tvar step_h: float = rise / float(step_count)
\tvar edge_plan_x: float = EAST_TERRACE_PLAN.x + 2.7
\tfor i in range(step_count):
\t\tvar step_center_x: float = edge_plan_x + step_run * (float(i) + 0.5)
\t\tvar step_pos := _plan_to_world(step_center_x, EAST_TERRACE_PLAN.y)
\t\tvar step_top: float = rise - step_h * float(i)
\t\tSSNE3DArchKit.add_box(_world_root, step_pos + Vector3(0.0, step_top - step_h * 0.5, 0.0), Vector3(step_run + 0.06, step_h, 13.0), "carved_limestone", false)

\t# One smooth ramp collider over the steps, so the player never catches on a step edge.
\t# It starts 1.8 m before the first step and 0.35 m under the road, so its lip is already below ground.
\tvar foot := _plan_to_world(edge_plan_x + step_run * float(step_count) + 1.8, EAST_TERRACE_PLAN.y) + Vector3(0.0, -0.35, 0.0)
\tvar head := _plan_to_world(edge_plan_x, EAST_TERRACE_PLAN.y) + Vector3(0.0, rise, 0.0)
\t_add_stair_ramp(foot, head, 13.0)

\t# Two stone lamps and a banner post mark the gate from a distance.
\tARCH3D.build_street_lantern(_world_root, _plan_to_world(EAST_GATE_PLAN.x + 6.0, EAST_GATE_PLAN.y - 5.2), _night_fixtures)
\tARCH3D.build_street_lantern(_world_root, _plan_to_world(EAST_GATE_PLAN.x + 6.0, EAST_GATE_PLAN.y + 5.2), _night_fixtures)
\tARCH3D.build_royal_banner_post(_world_root, _plan_to_world(EAST_GATE_PLAN.x - 5.0, EAST_GATE_PLAN.y - 4.6), true)


## Inclined collider that lets a CharacterBody3D walk up a stair flight.
func _add_stair_ramp(bottom: Vector3, top: Vector3, width: float) -> void:
\tvar flat := Vector3(top.x - bottom.x, 0.0, top.z - bottom.z)
\tvar run: float = flat.length()
\tif run < 0.2:
\t\treturn
\tvar rise: float = top.y - bottom.y
\tvar body := StaticBody3D.new()
\tbody.name = "StairRamp"
\tvar shape := CollisionShape3D.new()
\t# A flat triangle ramp is more reliable than a rotated box, so the collider is built from two triangles.
\tvar across := Vector3(0.0, 0.0, width * 0.5)
\tvar b0: Vector3 = bottom - across + Vector3(0.0, -0.25, 0.0)
\tvar b1: Vector3 = bottom + across + Vector3(0.0, -0.25, 0.0)
\tvar t0: Vector3 = top - across
\tvar t1: Vector3 = top + across
\tvar st := SurfaceTool.new()
\tst.begin(Mesh.PRIMITIVE_TRIANGLES)
\tfor v: Vector3 in [b0, b1, t1, b0, t1, t0]:
\t\tst.add_vertex(v)
\tvar ramp_mesh: ArrayMesh = st.commit()
\tshape.shape = ramp_mesh.create_trimesh_shape()
\tbody.add_child(shape)
\t_world_root.add_child(body)


"""


def patch_plan() -> None:
    data = json.loads(PLAN.read_text(encoding="utf-8"))
    for road in data["roads_and_alleys"]:
        if road["id"] == "RD-01":
            road["width_m"] = 5.2
            road["name_fa"] = "محور اصلی راه شاهی (از دروازه شرقی تا میدان چنار)"
            road["points"] = POINTS
            break
    else:
        sys.exit("RD-01 not found in the master plan")
    PLAN.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def patch_world() -> None:
    text = WORLD.read_text(encoding="utf-8")
    anchors = [
        ("const VILLAGER_SPRITES: Dictionary = {", CONSTS + "const VILLAGER_SPRITES: Dictionary = {"),
        ("\t# 7. Terraced Retaining Walls, Street Lanterns", CALL + "\t# 7. Terraced Retaining Walls, Street Lanterns"),
        ("func _populate_zagros_nature_3d() -> void:", FUNCS + "func _populate_zagros_nature_3d() -> void:"),
    ]
    for old, new in anchors:
        if old not in text:
            sys.exit("anchor not found in chenar_village_world.gd: %s" % old)
        text = text.replace(old, new, 1)
    WORLD.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    patch_plan()
    patch_world()
    print("east entrance applied")

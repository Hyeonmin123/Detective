# 걸을 수 있는 바닥 뽑기: godot --headless --path . -s game/dev/walk.gd [-- 이름들]
# 장소 모델에서 몸이 지나갈 수 있는 바닥만 골라 data/walk/<이름>.res에 담는다. 모델을 고치면 다시 돌린다.
# 문짝처럼 움직이는 것은 빼고 뽑는다 (닫힌 문은 게임이 막는다)
extends SceneTree

const SETS := {
	"bus": {"parts": [["bus", Vector3.ZERO]], "seed": Vector3(0.1, 0.0, 0.7),
		"skip": ["ROAD", "FAR", "STILL", "STOP"], "box": AABB(Vector3(-1.3, -0.1, -5.2), Vector3(2.6, 2.2, 8.9))},
	"alley": {"parts": [["alley_night", Vector3.ZERO]], "seed": Vector3(-2.0, 0.0, 19.0),
		"skip": ["DOOR_STORE", "DOOR_LAUNDRY"], "box": AABB(Vector3(-11, -2, -15), Vector3(22, 6, 37.15))},
	"villa": {"parts": [["villa", Vector3.ZERO], ["room402", Vector3(3.45, 8.22, -7.1)]], "seed": Vector3(9.4, 0.0, 3.3),
		"skip": ["DOOR_OFFICE", "DOOR_402", "BATHDOOR", "FRONTDOOR", "MINE", "BANCHAN", "CHAIR_ME", "FRIDGE_DOOR", "PEN", "CONTRACT"], "box": AABB(Vector3(-4, -0.5, -8), Vector3(16, 12, 16))},
	"villa_all": {"parts": [["villa", Vector3.ZERO], ["room402", Vector3(3.45, 8.22, -7.1)], ["room401", Vector3(0, 8.22, -7.1)], ["room403", Vector3(6.9, 8.22, -7.1)], ["room302", Vector3(3.45, 5.52, -7.1)]], "seed": Vector3(9.4, 0.0, 3.3),
		"skip": ["DOOR_OFFICE", "DOOR_402", "BATHDOOR", "DOOR_401", "DOOR_403", "DOOR_302", "BAT", "FRONTDOOR", "MINE", "BANCHAN", "CHAIR_ME", "CHAIR_MOON", "FRIDGE_DOOR", "PEN", "CONTRACT"], "box": AABB(Vector3(-4, -0.5, -8), Vector3(16, 13.4, 16))},
	"alley_day": {"parts": [["alley_day", Vector3.ZERO]], "seed": Vector3(-2.0, 0.0, 19.0),
		"skip": ["DOOR_STORE", "DOOR_LAUNDRY"], "box": AABB(Vector3(-11, -2, -15), Vector3(22, 6, 37.15))},
	"alley_morning": {"parts": [["alley_morning", Vector3.ZERO]], "seed": Vector3(-2.0, 0.0, 19.0),
		"skip": ["DOOR_STORE", "DOOR_LAUNDRY"], "box": AABB(Vector3(-11, -2, -15), Vector3(22, 6, 37.15))},
	"roof_sunset": {"parts": [["roof_sunset", Vector3.ZERO]], "seed": Vector3(0.5, 0.0, -2.0), "skip": ["DOOR_ROOFOUT", "SHEET1", "SHEET2", "SHEET3", "SHEET4", "SHEET5"], "box": AABB(Vector3(-7, -0.5, -9), Vector3(14, 4, 10))},
	"roof_dawn": {"parts": [["roof_dawn", Vector3.ZERO]], "seed": Vector3(0.5, 0.0, -2.0), "skip": ["DOOR_ROOFOUT", "SHEET1", "SHEET2", "SHEET3", "SHEET4", "SHEET5"], "box": AABB(Vector3(-7, -0.5, -9), Vector3(14, 4, 10))},
	"basement": {"parts": [["basement", Vector3.ZERO]], "seed": Vector3(0.0, 0.0, -2.0), "skip": ["DOOR_DEEP"], "box": AABB(Vector3(-2, -0.5, -26), Vector3(18, 5, 30))},
	# 결말 '빈방': 403호 상자 자리에 402호를 넣은 지하
	"basement_402": {"parts": [["basement", Vector3.ZERO], ["room402", Vector3(2.7, 0.30, -32.02)]], "seed": Vector3(0.0, 0.0, -2.0), "show": ["BOX402__hide"], "cut": AABB(Vector3(2.62, 0.2, -33), Vector3(3.46, 3, 8.02)),
		"skip": ["DOOR_DEEP", "DOOR_BOX", "GLASS_403", "FRONTDOOR", "MINE", "BANCHAN", "FRIDGE_DOOR"], "box": AABB(Vector3(-2, -0.5, -33), Vector3(18, 5, 37))},
	"home": {"parts": [["home", Vector3.ZERO]], "seed": Vector3(2.0, 0.0, 3.4), "skip": ["HOMEDOOR"], "box": AABB(Vector3(-5.35, -1.0, -26.2), Vector3(14, 4, 54.2))},
}

func _init() -> void:
	var names := OS.get_cmdline_user_args()
	for k in SETS:
		if names.is_empty() or k in names:
			bake(k, SETS[k])
	quit()

var show := []
var cut := AABB()

func bake(name: String, s: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var src := NavigationMeshSourceGeometryData3D.new()
	show = s.get("show", [])
	for p in s["parts"]:
		cut = s.get("cut", AABB()) if p[0] == "basement" else AABB()
		var st := GLTFState.new()
		var d := GLTFDocument.new()
		d.append_from_file(ProjectSettings.globalize_path("res://se/place/%s.glb" % p[0]), st)
		var n: Node3D = d.generate_scene(st)
		_add(src, n, Transform3D(Basis(), p[1]), s["skip"])
		n.free()
	var nm := NavigationMesh.new()
	nm.cell_size = 0.05
	nm.cell_height = 0.025
	nm.agent_radius = 0.2
	nm.agent_height = 1.7
	nm.agent_max_climb = 0.2
	nm.agent_max_slope = 48.0
	nm.edge_max_error = 0.8
	nm.edge_max_length = 3.0
	nm.detail_sample_distance = 1.0
	nm.detail_sample_max_error = 0.05
	nm.region_min_size = 4.0
	nm.filter_baking_aabb = s["box"]
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var out := _reach(nm, s["seed"])
	ResourceSaver.save(out, "res://data/walk/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
	print(name, ": 다각형 ", nm.get_polygon_count(), " → ", out.get_polygon_count(), "  ", Time.get_ticks_msec() - t0, "ms")
	# 눈으로 볼 수 있게 삼각형을 적어 둔다
	var f := FileAccess.open(OS.get_environment("WALK_OUT") + "/%s.json" % name, FileAccess.WRITE) if OS.has_environment("WALK_OUT") else null
	if f:
		var ps := []
		for i in out.get_polygon_count():
			var q := []
			for v in out.get_polygon(i):
				var w := out.vertices[v]
				q.append([snappedf(w.x, 0.001), snappedf(w.y, 0.001), snappedf(w.z, 0.001)])
			ps.append(q)
		f.store_string(JSON.stringify(ps))

func _add(src: NavigationMeshSourceGeometryData3D, n: Node, xf: Transform3D, skip: Array) -> void:
	if String(n.name).ends_with("__hide") and not String(n.name) in show or String(n.name) in skip or String(n.name).begins_with("STRAP"):
		return
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and not (cut.has_volume() and cut.has_point((xf * (n as MeshInstance3D).mesh.get_aabb()).get_center())):
		var m := (n as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var mt := m.surface_get_material(i) as BaseMaterial3D
			if mt and mt.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and mt.resource_name.get_slice(".", 0) in ["SKY", "FAR", "SUN"]:
				continue
			var a := m.surface_get_arrays(i)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var fs := PackedVector3Array()
			fs.resize(ix.size())
			for k in ix.size():
				fs[k] = vs[ix[k]]
			src.add_faces(fs, xf)
	for c in n.get_children():
		_add(src, c, xf, skip)

# seed에서 걸어서 닿는 다각형만 남긴다
func _reach(nm: NavigationMesh, seed: Vector3) -> NavigationMesh:
	var by := {}
	var polys := []
	for i in nm.get_polygon_count():
		var p := nm.get_polygon(i)
		polys.append(p)
		for k in p.size():
			var a := p[k]
			var b := p[(k + 1) % p.size()]
			var key := Vector2i(mini(a, b), maxi(a, b))
			if not by.has(key):
				by[key] = []
			by[key].append(i)
	var best := -1
	var bd := 1e9
	for i in polys.size():
		var c := Vector3.ZERO
		for v in polys[i]:
			c += nm.vertices[v]
		c /= polys[i].size()
		var dd := c.distance_to(seed)
		if dd < bd:
			bd = dd
			best = i
	var seen := {best: true}
	var todo := [best]
	while todo.size():
		var i: int = todo.pop_back()
		var p: PackedInt32Array = polys[i]
		for k in p.size():
			var a := p[k]
			var b := p[(k + 1) % p.size()]
			for j in by[Vector2i(mini(a, b), maxi(a, b))]:
				if not seen.has(j):
					seen[j] = true
					todo.append(j)
	var out := NavigationMesh.new()
	out.cell_size = nm.cell_size
	out.cell_height = nm.cell_height
	var re := {}
	var vs := PackedVector3Array()
	for i in seen:
		for v in polys[i]:
			if not re.has(v):
				re[v] = vs.size()
				vs.append(nm.vertices[v])
	out.vertices = vs
	for i in seen:
		var q := PackedInt32Array()
		for v in polys[i]:
			q.append(re[v])
		out.add_polygon(q)
	return out

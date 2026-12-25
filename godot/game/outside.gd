# 창밖: 무상빌라 안에서 창이나 유리문, 채광창으로 내다보면 보이는 진짜 골목.
# 골목 모델(alley_day, alley_night)을 빌라에 맞는 자리에 돌려 이어 붙이고, 제 하늘빛과 안개를 따로 준다 (방의 빛은 닿지 않는다).
# 창이 화면에 들어올 때만 그린다
class_name Outside
extends Node3D

const LAYER := 4096
# 골목의 (x, y, z)는 빌라의 (z + 25.43, y - 2.12, 3.3 - x)다. 빌라 유리문(x 10.35)이 골목 쪽 현관(z -15.08)과 맞는다
static var AT := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(25.43, -2.12, 3.3))
# 때: [모델, 분위기, 반구광 배수, 하늘과 먼 산에 곱할 색, 해의 빛깔과 방향, 안개 색]
const TIME := {
	"night": {"model": "alley_night", "hemi": Color(5.0, 5.4, 6.4), "tint": Color(1, 1, 1)},
	"day": {"model": "alley_day", "hemi": Color(0.80, 0.80, 0.80), "tint": Color(0.86, 0.86, 0.86)},
	"dusk": {"model": "alley_day", "hemi": Color(0.52, 0.36, 0.30), "tint": Color(0.74, 0.44, 0.32), "sun": Color(0.62, 0.27, 0.10), "to": Vector3(0.10, 0.30, 0.95), "fog": Color(0.24, 0.115, 0.065)},
	"dawn": {"model": "alley_day", "hemi": Color(0.42, 0.42, 0.50), "tint": Color(0.52, 0.50, 0.58), "sun": Color(0.30, 0.20, 0.13), "to": Vector3(-0.3, 0.35, 0.9), "fog": Color(0.20, 0.175, 0.17)},
}
# 창: [가운데, 가로 반(벽을 따라), 세로 반, 안쪽을 보는 쪽, 방 번호]
static var HOLES := _holes()

static func _holes() -> Array:
	var o := []
	for f in 4:
		var y := 2.7 * f
		o.append([Vector3(10.35, y + 1.45, 0.75), Vector3(0, 0, 0.47), Vector3(0, 0.5, 0), Vector3.LEFT, ""])
		o.append([Vector3(-3.4, y + 2.27, 3.3), Vector3(0, 0, 0.55), Vector3(0, 0.33, 0), Vector3.RIGHT, ""])
	o.append([Vector3(10.35, 1.16, 3.3), Vector3(0, 0, 1.15), Vector3(0, 1.16, 0), Vector3.LEFT, "gate"])
	for x in [7.85, 3.35]:
		o.append([Vector3(x, 9.55, 6.6), Vector3(0.8, 0, 0), Vector3(0, 0.5, 0), Vector3.FORWARD, ""])
	o.append([Vector3(5.7, 10.9, 3.3), Vector3(2.7, 0, 0), Vector3(0, 0, 1.1), Vector3.DOWN, "sky"])
	for q in [["401", 1.65, 8.22], ["402", 5.10, 8.22], ["403", 8.55, 8.22], ["302", 5.10, 5.52]]:
		o.append([Vector3(q[1], q[2] + 1.45, -7.1), Vector3(0.7, 0, 0), Vector3(0, 0.5, 0), Vector3.BACK, q[0]])
	return o

var when := ""
var drop := 0.0                       # 창밖이 이만큼 아래로 꺼져 있다 (넷째 날 1층 창밖이 4층 높이일 때)
var _models := {}                     # 모델 이름 → Node3D
var _mats := {}                       # 모델 이름 → [[ShaderMaterial, 원래 색]]
var _lamps := {}                      # 모델 이름 → [Light3D]
var _on := false

static func file(t: String) -> String:
	return "res://se/place/%s.glb#out" % TIME[t]["model"]

func _init() -> void:
	name = "OUTSIDE"
	transform = AT

func have(t: String) -> bool:
	return _models.has(TIME[t]["model"])

# 읽어 둔 모델을 붙인다
func add(t: String, n: Node3D) -> void:
	var m: String = TIME[t]["model"]
	if _models.has(m):
		return
	_models[m] = n
	add_child(n)
	n.visible = false
	var ms := {}
	for x in n.find_children("*", "", true, false):
		if String(x.name) in ["VF_BODY", "ENTRY"]:      # 빌라의 겉모습은 안에서 볼 때 창을 막는다. 현관 앞 계단과 차양만 남긴다
			(x as Node3D).visible = false
		if x is MeshInstance3D:
			(x as MeshInstance3D).layers = LAYER
			for s in (x as MeshInstance3D).mesh.get_surface_count():
				var k := (x as MeshInstance3D).get_surface_override_material(s) as ShaderMaterial
				if k:
					ms[k] = k.get_shader_parameter("albedo_color")
	_mats[m] = ms
	var ls := []
	if m == "alley_night":
		var md := Mood.of(m)
		for d0 in (JSON.parse_string(FileAccess.get_file_as_string("res://se/place/%s.json" % m)) as Dictionary)["lights"]:
			if not String(d0["tag"]).begins_with("street") and d0["tag"] != "entry":
				continue
			var l := Lamps.make(Mood.light(md, d0))
			l.light_cull_mask = LAYER
			l.shadow_enabled = false
			n.add_child(l)
			ls.append(l)
	_lamps[m] = ls

func set_time(t: String) -> void:
	when = t
	var q: Dictionary = TIME[t]
	for m in _models:
		(_models[m] as Node3D).visible = m == q["model"]
	if not _mats.has(q["model"]):
		return
	var md := Mood.of(q["model"])
	var hs := []
	for d0 in (JSON.parse_string(FileAccess.get_file_as_string("res://se/place/%s.json" % q["model"])) as Dictionary)["lights"]:
		if d0["type"] == "hemi":
			var d: Dictionary = d0.duplicate()
			d["energy"] = float(d["energy"]) * float(md["hemi"])
			d["color"] = md["sky"]
			d["ground"] = md["ground"]
			hs.append(d)
	var h: Array = Lamps.hemi(hs)
	var c: Color = q["hemi"]
	var kk := Vector3(c.r, c.g, c.b)
	var f: Array = md["fog"]
	var fc: Color = q.get("fog", Color(f[0], f[1], f[2]) * (0.8 if t == "day" else 1.0))
	var sun: Color = q.get("sun", Color(0, 0, 0))
	var to: Vector3 = (AT.basis * (q.get("to", Vector3.UP) as Vector3)).normalized()
	var tint: Color = q["tint"]
	for k: ShaderMaterial in _mats[q["model"]]:
		k.set_shader_parameter("hemi_sky", (h[0] as Vector3) * kk)
		k.set_shader_parameter("hemi_ground", (h[1] as Vector3) * kk)
		k.set_shader_parameter("look_wash", float(md["wash"]))
		k.set_shader_parameter("look_grime", float(md["grime"]))
		k.set_shader_parameter("look_face", 1.0)
		k.set_shader_parameter("look_fog", Vector4(fc.r, fc.g, fc.b, f[3]))
		k.set_shader_parameter("look_fog_from", float(f[4]))
		k.set_shader_parameter("sun_col", Vector3(sun.r, sun.g, sun.b))
		k.set_shader_parameter("sun_dir", to)
		if k.resource_name.get_slice(".", 0) in ["SKY", "FAR", "SUN"]:
			k.set_shader_parameter("albedo_color", (_mats[q["model"]][k] as Color) * tint)

# 창밖을 아래로 꺼뜨린다 (0이면 제자리)
func sink(y: float) -> void:
	drop = y
	position = AT.origin + Vector3.DOWN * y

# 지금 눈에 창이 들어오는가
func peek(cam: Camera3D, place: Place) -> void:
	var on := false
	var e := cam.global_position
	var fr := cam.get_frustum()
	for q in HOLES:
		var c: Vector3 = q[0]
		var v := e - c
		if v.dot(q[3]) < -0.12 or (q[4] != "sky" and (absf(v.y) > 4.2 or v.length() > 17.0)):
			continue
		if q[4] == "gate" and place.has("GLASSWALL__hide") and place.find("GLASSWALL__hide").visible:
			continue
		if String(q[4]).is_valid_int():
			if not place.parts.has("room" + q[4]) or not (place.parts["room" + q[4]] as Node3D).visible:
				continue
			if e.z > 0.0 and Door.is_shut(place.find("DOOR_" + q[4])):
				continue
		for p in fr:                       # 창의 네 귀가 모두 한 면 바깥이면 안 보인다
			var out := true
			for a in [-1.0, 1.0]:
				for b in [-1.0, 1.0]:
					out = out and (p as Plane).is_point_over(c + (q[1] as Vector3) * a + (q[2] as Vector3) * b)
			if out:
				c = Vector3.INF
				break
		if c != Vector3.INF:
			on = true
			break
	if on != visible or not _on:
		_on = true
		visible = on

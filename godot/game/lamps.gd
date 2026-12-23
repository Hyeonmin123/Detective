# three.js에서 넘어온 빛 목록을 고도의 빛으로 바꾼다
class_name Lamps
extends RefCounted

static func v3(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])

# three.js는 확산광에 1/π가 붙는다
static func e(x: float) -> float:
	return x / PI

static func hemi(hs: Array) -> Array:
	var sk := Vector3.ZERO
	var gr := Vector3.ZERO
	for d in hs:
		var c := Color.html(d["color"]).srgb_to_linear()
		var g := Color.html(d["ground"]).srgb_to_linear()
		sk += Vector3(c.r, c.g, c.b) * float(d["energy"])
		gr += Vector3(g.r, g.g, g.b) * float(d["energy"])
	return [sk, gr]

# 등 하나. 그림자를 드리우는 둥근 등은 아래를 보는 넓은 원뿔로 바꾼다 (둥근 등의 그림자는 이 렌더러에서 깨진다)
static func make(d: Dictionary) -> Light3D:
	var l: Light3D
	var pos := v3(d["pos"])
	var rng: float = d.get("range", 0.0)
	if rng <= 0.0:
		rng = 40.0
	match d["type"]:
		"spot":
			var s := SpotLight3D.new()
			s.spot_range = rng
			s.spot_attenuation = d.get("decay", 2.0)
			s.spot_angle = rad_to_deg(d["angle"])
			s.spot_angle_attenuation = lerp(6.0, 0.9, float(d.get("penumbra", 0.0)))
			l = s
		"dir":
			var dl := DirectionalLight3D.new()
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			dl.directional_shadow_max_distance = 30.0
			l = dl
		_:
			var o := OmniLight3D.new()
			o.omni_range = rng
			o.omni_attenuation = d.get("decay", 2.0)
			l = o
	l.light_color = Color.html(d["color"])
	l.light_energy = e(d["energy"])
	l.light_specular = 0.5
	l.shadow_enabled = d["shadow"] and not l is OmniLight3D
	l.shadow_bias = 0.03
	l.position = pos
	if d.has("target"):
		var t := v3(d["target"])
		var up := Vector3.UP if absf((t - pos).normalized().y) < 0.99 else Vector3.FORWARD
		l.transform = Transform3D(Basis.looking_at(t - pos, up), pos)
	return l

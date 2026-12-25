# 집주인. 얼굴은 여섯째 밤까지 까맣기만 하다. 한 걸음마다 신발이 다르다
#   steps  모습 없이 발소리만 옮겨 간다
#   show_  모델을 세운다. 등이 닿지 않는 겹에 두어서 몸은 까만 덩어리로만 보이고, 신발에만 빛이 닿는다
#   black  다른 사람 모델을 같은 까만 덩어리로 만든다 (등 뒤에 선 것, 지하에서 쫓아오는 것)
class_name Lord
extends RefCounted

# [소리, 모델 이름, 크기 더하기, 빠르기]
const SHOES_ := [["step_dress", "DRESS", 0.0, 0.94], ["step_boot", "BOOT", 0.0, 0.92], ["step_bare", "BARE", 1.0, 0.95], ["step_sandal", "SANDAL", -1.0, 1.04], ["step_shoe", "KID", 0.0, 1.22]]

const SQUEAK := ["step_squeak", "KID", -3.0, 0.97]      # 태오의 새 운동화
const SLIP := ["step_floor", "SANDAL", 0.0, 0.96]        # 이설의 걸음
var SHOES: Array = SHOES_
var day := 1:                                   # 둘째 밤부터 태오의 운동화가, 이설을 덮은 뒤로 이설의 걸음이 섞인다
	set(v):
		day = v
		SHOES = SHOES_.duplicate()
		if v >= 2:
			SHOES.insert(2, SQUEAK)
			SHOES.append(SQUEAK)
		if v >= 6:
			SHOES.insert(1, SLIP)

var a: Home
var at := Vector3.ZERO
var n := 0
var body: Person
var bus := "Hall"
var db := -16.0
var _shoe := {}

func _init(act: Home) -> void:
	a = act

# 지금 딛는 발의 신발 소리. 같은 신발이 이어서 나오지 않는다
func step(p: Vector3) -> void:
	at = p
	var s: Array = SHOES[n % SHOES.size()]
	n += 1
	a.sfx.play(s[0], db + s[2], p + Vector3(0, 0.05, 0), bus, s[3])

# 발소리만 간다. to: 지나는 자리들
func steps(to: Array, gap := 0.74, stride := 0.55) -> void:
	for p in to:
		var from := at
		var c := maxi(1, roundi(from.distance_to(p) / stride))
		for i in c:
			step(from.lerp(p, float(i + 1) / c))
			await a.wait(gap * randf_range(0.93, 1.08))

# 모델을 세운다. 얼굴 사진은 여섯째 밤까지 붙이지 않고, 옷은 까맣게만 보인다
#   legs  고개 숙인 내 눈에 바짓단과 신발만 들어오게 한다 (긴 치마는 빼고, 양복바지와 잠옷 바지는 제 빛깔로)
const LEGS := ["LORD_SUIT", "LORD_PAJAMA", "LORD_SOCK"]
const SKIRT := ["LORD_GOWN", "LORD_APRON"]
static var _black: ShaderMaterial
# 등이 닿지 않아도 어둠 속에서 겹겹이 껴입은 옷의 테두리는 희미하게 드러난다. 앞면과 얼굴 자리는 까맣다
const RIM := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tint = vec3(0.30, 0.37, 0.45);
uniform float k = 1.0;                      // 바로 앞에 왔을 때는 테두리를 조금 밝힌다
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float r = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 2.2);
	float side = 0.40 + 0.35 * dot(n, up) + 0.25 * abs(n.x);
	vec3 c = vec3(0.006, 0.008, 0.010) * k + k * tint * r * side + tint * 0.15 * max(0.0, dot(n, normalize(up + vec3(0.7, 0.0, 0.3))));
	ALBEDO = c;
}
"""
static var _none: StandardMaterial3D

static func rim(k: float) -> void:
	if _black:
		_black.set_shader_parameter("k", k)

static func tint(c := Vector3(0.30, 0.37, 0.45)) -> void:
	if _black:
		_black.set_shader_parameter("tint", c)

func show_(p: Vector3, yaw: float, legs := false, left := "DRESS", right := "KID") -> void:
	var g = a.g
	body = await g.bring("lord", g.place.sole(p), yaw)
	body.solid = false
	body.follow = false
	body.set_layer(g.DARK)
	black(body, legs)
	shoe("L", left)
	shoe("R", right)
	if not body.foot.is_connected(_foot):
		body.foot.connect(_foot)

static func black(q: Person, legs := false) -> void:
	if _black == null:
		var sh := Shader.new()
		sh.code = RIM
		_black = ShaderMaterial.new()
		_black.shader = sh
		_none = StandardMaterial3D.new()
		_none.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_none.albedo_color = Color(0, 0, 0, 0)
	for mi: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		var k := String(mi.name)
		if k.contains("PAPER"):                      # 얼굴 자리도 까만 덩어리로만 보인다
			mi.visible = not legs
			mi.transform = Transform3D()
			mi.material_override = _black
			mi.layers = 8
		elif k.contains("SHOE_"):
			mi.layers = 8
		elif k == "LORD_BODY":
			mi.layers = 8
			for i in mi.mesh.get_surface_count():
				if not mi.has_meta("m%d" % i):
					mi.set_meta("m%d" % i, mi.get_surface_override_material(i))
				var m: Material = mi.get_meta("m%d" % i)
				var nm: String = m.resource_name
				mi.set_surface_override_material(i, m if legs and nm in LEGS else (_none if legs and nm in SKIRT else _black))

# 한 짝씩 정해 신긴다 (발소리와 이어지지 않는 모델)
static func shod(q: Person, l := "DRESS", r := "KID") -> void:
	for e in [["L", l], ["R", r]]:
		for mi: MeshInstance3D in q.find_children("LORD_SHOE_" + e[0] + "_*", "MeshInstance3D", true, false):
			mi.visible = String(mi.name).ends_with("_" + e[1])

# 옷과 얼굴 사진까지 다 보이게 세운다 (여섯째 밤부터)
func seen(p: Vector3, yaw: float, layer: int) -> void:
	var g = a.g
	body = await g.bring("lord", g.place.sole(p), yaw)
	body.solid = false
	body.follow = false
	body.set_layer(layer)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var k := String(mi.name)
		if k.contains("PAPER"):
			mi.visible = true
			mi.material_override = null
			mi.transform = Transform3D()
		elif k == "LORD_BODY":
			for i in mi.mesh.get_surface_count():
				if mi.has_meta("m%d" % i):
					mi.set_surface_override_material(i, mi.get_meta("m%d" % i))
	shoe("L", "DRESS")
	shoe("R", "KID")
	if not body.foot.is_connected(_foot):
		body.foot.connect(_foot)

# 얼굴에 겹쳐 붙은 사진이 숨에 들썩인다. k: 세기
var paper_k := 0.0
var _pt := 0.0
func papers(dt: float) -> void:
	if body == null or not body in a.g.cast:
		return
	_pt += dt
	var h: Transform3D = body.sk.get_bone_global_pose(body.bone[Person.B + "C_Head"])
	var fw := body._head_fwd()
	var side := Vector3.UP.cross(fw).normalized()
	var piv := h.origin + Vector3(0, 0.20, 0) + fw * 0.10
	for i in 9:
		var n: Node3D = body.find_child("LORD_PAPER%d" % i, true, false)
		if n:
			var b := maxf(0.0, sin(_pt * 1.65 - i * 0.16)) * (0.020 + 0.010 * (8 - i) / 8.0) * paper_k + 0.004 * sin(_pt * 7.3 + i) * paper_k
			n.transform = Transform3D(Basis(), piv) * Transform3D(Basis(side, -b * 3.0), fw * b * 0.4) * Transform3D(Basis(), -piv)

func shoe(side: String, k: String) -> void:
	_shoe[side] = k
	for mi: MeshInstance3D in body.find_children("LORD_SHOE_" + side + "_*", "MeshInstance3D", true, false):
		mi.visible = String(mi.name).ends_with("_" + k)

# 발을 디딜 때마다 소리를 내고, 뒤에 남아 이제 뜰 발의 신발을 바꾼다
var _side := "L"
func _foot(p: Vector3) -> void:
	step(p)
	_side = "R" if _side == "L" else "L"
	shoe(_side, SHOES[(n + 1) % SHOES.size()][1])

func hide_() -> void:
	if body and body in a.g.cast:
		body.foot.disconnect(_foot)
		a.g.send_off(body)
	body = null

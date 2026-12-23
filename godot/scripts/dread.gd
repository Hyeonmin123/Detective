class_name Dread
extends Node3D
# 문밖의 기척. 문 밑의 빛과 발 그림자, 센서등, 문고리, 두드리는 문, 지나가는 전조등, 어두워지는 화면을 맡는다.
#
# [확정] 모든 기척에는 주인이 있다. 그 주인은 앞선 밤의 나다. 언제 무엇이 일어나는지는 장마다의 코드가 정하고
# 여기서는 보여 주기만 한다. 갑자기 튀어나오는 것은 없다: 늘 소리나 빛이 먼저 온다.

const DOOR_X := 2.35
const FLOOR_Y := -0.12
const STAND := 0.02                  # 서 있는 자리 (문 가운데에서 x)
const AWAY := -1.3                   # 계단 쪽으로 벗어난 자리

var m                                # main.gd
var lamp := 0.0                      # 문 앞 센서등이 꺼지기까지 남은 시간 (초)
var hold_lamp := false               # 켜 둔다
var glow := 0.0
var out := Feet.new()                # 문밖에 선 사람 (방에서 본다)
var ins := Feet.new()                # 문 안쪽에 선 사람 (복도에서 본다)
var walk_in := 0.0                   # 걸어오는 중: 남은 시간
var fear := 0.0
var fear_to := 0.0
var jolt := 0.0                      # 잠깐 치솟는 겁
var lever_t := -1.0
var lever_k := 1.0                   # 문고리를 돌리는 빠르기
var beam: SpotLight3D
var beam_t := -1.0
var beam_len := 5.0
var shakes: Array = []               # 철문이 맞아 떨릴 차례 [남은 시간, 세기]
var jar := 0.0                       # 문짝이 떨리는 정도
var spill: OmniLight3D
var drip_in := 3.0
var rng := RandomNumberGenerator.new()

# 문 밑에 비치는 두 발
class Feet:
	var at := -1.3
	var to := -1.3
	var near := 0.0
	var near_to := 0.0
	var gap: ShaderMaterial          # 문 밑 틈
	var floor_m: ShaderMaterial      # 바닥에 번진 빛
	var flip := 1.0

	func step(delta: float, lit: float) -> void:
		at = move_toward(at, to, delta * (1.5 if absf(to - at) > 0.3 else 0.22))
		near = move_toward(near, near_to, delta * 1.2)
		for q in [[gap, 1.0], [floor_m, flip]]:
			var mt: ShaderMaterial = q[0]
			mt.set_shader_parameter("lit", lit)
			mt.set_shader_parameter("foot", at * float(q[1]))
			mt.set_shader_parameter("near", near)
			mt.set_shader_parameter("there", 1.0 if absf(at) < 1.0 else 0.0)

	func put(on: bool) -> void:
		to = Dread.STAND if on else Dread.AWAY
		at = to
		near = 0.0
		near_to = 0.0

func setup(main) -> void:
	m = main
	rng.randomize()
	_feet(out, 6.953, 6.92 - 0.45, 0.0)
	_feet(ins, 7.004, 7.03 + 0.45, PI)
	ins.flip = -1.0
	spill = OmniLight3D.new()
	spill.light_color = Color.html("#ffdca8")
	spill.omni_range = 1.1
	spill.omni_attenuation = 1.4
	spill.position = Vector3(DOOR_X, FLOOR_Y + 0.05, 6.86)
	spill.light_cull_mask &= ~2
	spill.visible = false
	add_child(spill)
	# 창밖을 지나는 차의 전조등: 블라인드를 지나 천장을 훑는다
	beam = SpotLight3D.new()
	beam.light_color = Color.html("#dfe8ff")
	beam.spot_range = 24.0
	beam.spot_attenuation = 1.0
	beam.spot_angle = 13.0
	beam.spot_angle_attenuation = 0.8
	beam.light_specular = 0.2
	beam.shadow_enabled = true
	beam.shadow_bias = 0.03
	beam.light_cull_mask &= ~2
	beam.visible = false
	add_child(beam)

func _feet(f: Feet, z_gap: float, z_floor: float, turn: float) -> void:
	var sh: Shader = load("res://shaders/gap.gdshader")
	f.gap = ShaderMaterial.new()
	f.gap.shader = sh
	f.gap.set_shader_parameter("size", Vector2(0.88, 0.016))
	f.gap.set_shader_parameter("floor_k", 0.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.88, 0.016)
	_plate(q, f.gap, Vector3(DOOR_X, FLOOR_Y + 0.021, z_gap), 0.0)
	f.floor_m = ShaderMaterial.new()
	f.floor_m.shader = sh
	f.floor_m.set_shader_parameter("size", Vector2(1.7, 0.9))
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.7, 0.9)
	_plate(pl, f.floor_m, Vector3(DOOR_X, FLOOR_Y + 0.004, z_floor), turn)

func _plate(mesh: Mesh, mt: Material, at: Vector3, turn: float) -> void:
	var g := MeshInstance3D.new()
	g.mesh = mesh
	g.material_override = mt
	g.position = at
	g.rotation.y = turn
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

# ---------- 장의 코드가 시키는 것 ----------
# 처음으로 되돌린다: 문밖에 아무도 없다
func calm() -> void:
	out.put(false)
	ins.put(false)
	lamp = 0.0
	hold_lamp = false
	walk_in = 0.0
	fear_to = 0.0
	jolt = 0.0
	shakes = []
	jar = 0.0
	lever_t = -1.0

# 계단에서 올라와 문 앞에 선다. 발소리가 문 앞에 닿을 때 빛과 그림자가 같이 온다
func come(quick := false) -> void:
	walk_in = 3.4 if not quick else 2.9
	if quick:
		m.sfx.steps(10, 0.29, -15.0, 2.0, 0.0, false, "stair", "front")
	else:
		m.sfx.steps(7, 0.5, -15.0, 2.0, 0.0, false, "stair", "front")

func leave() -> void:
	out.to = AWAY
	out.near_to = 0.0

# 문 앞의 사람이 움직였다: 센서등이 켜진다
func stir(sec := 6.5) -> void:
	if lamp <= 0.0:
		m.sfx.play("relay", -17.0, 1.0, Vector3(2.9, 2.2, 7.9), "Out")
	lamp = maxf(lamp, sec)

# 발을 옮긴다
func shuffle(near: float) -> void:
	out.to = STAND + rng.randf_range(-0.08, 0.08)
	out.near_to = near
	m.sfx.play("scuff", -18.0, rng.randf_range(0.9, 1.05), "front", "Out")
	stir()

# 문고리가 내려갔다가 올라온다. k가 작을수록 느리다
func lever(k := 1.0, db := -10.0) -> void:
	lever_k = k
	lever_t = 0.0
	m.sfx.play("lever", db, k, "lever")

# 쾅쾅쾅쾅쾅 (때는 steel_door.py가 찍어 준다)
func pound(db := 1.0) -> void:
	m.sfx.play("pound", db, rng.randf_range(0.97, 1.03), "door")
	for q in [[0.0, 1.0], [0.23, 1.2], [0.48, 1.3], [0.70, 1.4], [0.94, 1.5]]:
		shakes.append(q.duplicate())
	jolt = maxf(jolt, 0.4)
	stir()

func sweep(sec := 4.2) -> void:
	beam_t = 0.0
	beam_len = sec

# ---------- 매 프레임 ----------
func _process(delta: float) -> void:
	if m == null:
		return
	if walk_in > 0.0:
		walk_in -= delta
		if walk_in < 1.5 and lamp <= 0.0:
			stir(7.5)
		if walk_in < 1.0:
			out.to = STAND
	lamp = maxf(0.0, lamp - delta) if not hold_lamp else maxf(lamp, 0.5)
	glow = move_toward(glow, 1.0 if lamp > 0.0 else 0.0, delta * (9.0 if lamp > 0.0 else 5.0))
	var k: float = 0.0 if m.place != "room" or m.door_a > 0.0 or m.ui.title else glow
	out.step(delta, k)
	ins.step(delta, 1.0 if m.place == "hall" and m.door_a <= 0.0 else 0.0)
	spill.visible = k > 0.02
	spill.light_energy = m._e(0.5 * k * (0.7 if absf(out.at) < 0.4 else 1.0))
	if m.cam_feed:
		# 문 앞 카메라: 센서등이 꺼지면 복도도 어둡다
		(m.sens[2][0] as Light3D).visible = lamp > 0.0
		m._glow("GLOW_SENS2", lamp > 0.0)
	_shake(delta)
	_lever(delta)
	_beam(delta)
	_fear(delta)

# 맞은 철문이 떤다. 손잡이도 같이 달그락거린다
func _shake(delta: float) -> void:
	for q in shakes:
		q[0] -= delta
	while shakes.size() and shakes[0][0] <= 0.0:
		jar = shakes[0][1]
		shakes.pop_front()
	if jar <= 0.0:
		return
	jar = maxf(0.0, jar - delta * (5.0 + jar * 4.0))
	m.jar = jar
	var w := sin(Time.get_ticks_msec() * 0.19) * jar
	if m.door_a <= 0.0:
		m._find(m.room, "DoorPivot").rotation.y = -absf(w) * 0.0065
		if lever_t < 0.0:
			_turn(w * 0.06)

func _turn(z: float) -> void:
	for n in ["DoorLever", "DoorLeverOut"]:
		(m._find(m.room, n) as Node3D).rotation.z = z

func _lever(delta: float) -> void:
	if lever_t < 0.0:
		return
	lever_t += delta * lever_k
	# 0.55에 다 내려가고, 잠깐 멈췄다가, 1.33에 제자리로 온다 (소리 "lever"와 같은 때)
	_turn(-0.62 * (smoothstep(0.0, 0.55, lever_t) - smoothstep(0.92, 1.33, lever_t)))
	if lever_t > 1.4:
		lever_t = -1.0

func _beam(delta: float) -> void:
	if beam_t < 0.0:
		return
	beam_t += delta
	var k := beam_t / beam_len
	beam.visible = k < 1.0 and m.place == "room" and not m.ui.title
	if k >= 1.0:
		beam_t = -1.0
		return
	# 아래 길에서 창을 올려다보며 옆으로 지나간다
	var from := Vector3(lerpf(-5.5, 7.5, k), -2.0, -8.5)
	beam.position = from
	beam.basis = Basis.looking_at(Vector3(1.65, 1.35, 0.0) - from)
	beam.light_energy = m._e(26.0 * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.88, 1.0, k)))

func _fear(delta: float) -> void:
	jolt = maxf(0.0, jolt - delta * 0.16)
	var to := 0.0 if m.ui.title else clampf(fear_to + jolt, 0.0, 1.0)
	fear = move_toward(fear, to, delta * (0.34 if to > fear else 0.13))
	m.sfx.fear = fear
	m.sfx.ajar = m.door_a > 0.0 or m.place != "room" or m.cam_feed
	m.post.material.set_shader_parameter("dread", fear * (0.0 if m.cam_feed else 1.0))
	# 냉장고가 멎었을 때만 들리는 욕실 수도꼭지
	if m.place == "room" and not m.sfx.fridge and not m.ui.title and m.ui.black < 0.5:
		drip_in -= delta
		if drip_in <= 0.0:
			drip_in = rng.randf_range(2.6, 4.4)
			m.sfx.play("drip", -25.0, rng.randf_range(0.94, 1.06), "bath")

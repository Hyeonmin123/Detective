extends Node3D
class_name Dread
# 문밖의 기척. 문 밑의 빛과 발 그림자, 센서등, 문고리, 인터폰, 전조등, 멎는 냉장고, 정전, 어두워지는 화면을 맡는다.
#
# [확정] 모든 기척에는 주인이 있다. 까닭 없는 소리와 그림자는 넣지 않는다. 누가 문 앞에 있는지는 이야기의 깃발이
# 정하고(who_now), 여기서는 보여 주기만 한다. 갑자기 튀어나오는 것은 없다: 늘 소리나 빛이 먼저 온다.

const DOOR_X := 2.35
const FLOOR_Y := -0.12
const STAND := 0.02                  # 서 있는 자리 (문 가운데에서 x)
const AWAY := -1.3                   # 계단 쪽으로 벗어난 자리
# 냉장고가 멎는 때: [멎는 시각, 다시 도는 시각]. 조용해진 뒤에 발소리가 들린다
const QUIET := [["01:27", "01:37"], ["02:54", "03:17"], ["04:03", "04:33"], ["05:30:20", "05:52"]]
# 창밖을 지나가는 차와 집의 잔소리: [시각, 소리]
const AMBIENT := [["01:17", "pipe"], ["01:30", "pass"], ["01:45", "gust"], ["02:12", "pass"], ["02:27", "pipe"], ["02:46", "gust"],
	["03:36", "pass"], ["03:58", "gust"], ["04:08", "pipe"], ["04:15", "pass"], ["04:47", "gust"], ["05:10", "pass"]]
# 도겸이 노트북 앞에 있는 때: 이때만 '입력 중'이 뜬다 (시나리오 13-2의 연표와 같다)
const AT_LAPTOP := [["01:07", "01:50"], ["02:35", "03:50"], ["04:36", "04:45"]]

var m                                # main.gd
var S: Story
var who := ""                        # 문 앞에 선 사람: "" | mj | det | dg | box
var lamp := 0.0                      # 센서등이 꺼지기까지 남은 시간 (초)
var glow := 0.0
var foot := AWAY
var foot_to := AWAY
var near := 0.0
var near_to := 0.0
var walk_in := 0.0                   # 걸어오는 중: 남은 시간
var shift_in := 8.0                  # 다음에 발을 옮길 때까지
var noise := 0.0                     # 문 가까이에서 낸 발소리
var heed := 0.0                      # 다시 알아들을 수 있을 때까지
var fear := 0.0
var jolt := 0.0                      # 잠깐 치솟는 겁
var lever_q: Array = []              # 문고리를 돌릴 차례 [남은 시간, 소리 크기]
var lever_t := -1.0
var gap_m: ShaderMaterial
var spill_m: ShaderMaterial
var spill: OmniLight3D
var beam: SpotLight3D
var beam_t := -1.0
var beam_len := 5.0
var beam_stop := false
var power_out := false               # 복도 두꺼비집이 내려가 이 집만 불이 나갔다
var shakes: Array = []               # 철문이 맞아 떨릴 차례 [남은 시간, 세기]
var jar := 0.0                       # 문짝이 떨리는 정도
var silent := false                  # 누가 말없이 문 앞에 서 있다: 화면의 표시를 걷는다
var type_in := 4.0                   # '입력 중'이 뜨거나 사라질 때까지
var drip_in := 3.0
var last_t := -1.0
var rng := RandomNumberGenerator.new()

func setup(main) -> void:
	m = main
	S = m.story
	rng.randomize()
	var sh: Shader = load("res://shaders/gap.gdshader")
	gap_m = ShaderMaterial.new()
	gap_m.shader = sh
	gap_m.set_shader_parameter("size", Vector2(0.88, 0.016))
	gap_m.set_shader_parameter("floor_k", 0.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.88, 0.016)
	var g := MeshInstance3D.new()
	g.mesh = q
	g.material_override = gap_m
	g.position = Vector3(DOOR_X, FLOOR_Y + 0.021, 6.953)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	spill_m = ShaderMaterial.new()
	spill_m.shader = sh
	spill_m.set_shader_parameter("size", Vector2(1.7, 0.9))
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.7, 0.9)
	var f := MeshInstance3D.new()
	f.mesh = pl
	f.material_override = spill_m
	f.position = Vector3(DOOR_X, FLOOR_Y + 0.004, 6.92 - 0.45)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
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
	S.sfx.connect(_on_sound)
	S.world_changed.connect(_on_world)
	S.cue.connect(_on_cue)

# 저장한 자리에서 이어 한다: 문 앞에 누가 있었으면 걸어오는 것 없이 이미 서 있다
func restore() -> void:
	who = who_now()
	foot = STAND if who != "" else AWAY
	foot_to = foot
	near = 0.0
	near_to = 0.0
	walk_in = 0.0
	lamp = 0.0
	last_t = -1.0
	shakes = []
	lever_q = []
	lever_t = -1.0
	jar = 0.0

func who_now() -> String:
	if m.place != "room" or S.pro != "" or m.ui.title or not S.ending.is_empty():
		return ""
	var f: Dictionary = S.flags
	if f.has("det_waiting"):
		return "det"
	if f.has("dg_early") or (f.has("dg_door") and not f.has("dg_gone")):
		return "dg"
	if f.has("mj_door") or f.has("mj_early") or f.has("mj_up"):
		return "mj"
	return "box" if f.has("box_man") else ""

# ---------- 이야기의 소리와 맞춘다 ----------
func _on_sound(s: String) -> void:
	if s.contains("문고리"):
		jolt = 0.35
		if s.contains("소리 없이"):
			lever_q = [[0.2, -16.0]]
		else:
			lever_q = [[0.0, 0.0], [1.9, 0.0], [4.0, 0.0]]
			m.sfx.later("rattle", 6.0, -13.0, "lever")
	if s.contains("도어락 번호") or s.contains("오류음"):
		jolt = 0.3
	if s.contains("차가 멈춘다"):
		sweep(5.0, true)
	var kd := 3.6 if s.contains("복도 발소리") else 0.0
	if s.contains("노크 세 번"):
		shakes = [[kd, 0.5], [kd + 0.46, 0.6], [kd + 0.93, 0.7]]
	elif s.contains("노크 두 번"):
		shakes = [[kd, 0.5], [kd + 0.27, 0.5]]
	for w in ["노크", "도어락", "오류음", "문고리", "초인종", "철컥", "툭"]:
		if s.contains(w):
			stir()
			near_to = 1.0
			foot_to = STAND
			break

# 자막 없는 기척
func _on_cue(k: String) -> void:
	match k:
		"lid":                       # 옆으로 비켜서서 두꺼비집 뚜껑을 연다
			foot_to = -0.62
			lamp = maxf(lamp, 6.0)
			m.sfx.play("lid", -7.0, 1.0, Vector3(1.55, 1.5, 7.4), "Out")
		"cut":                       # 탁. 이 집만 불이 나간다
			m.sfx.play("cut", -5.0, 1.0, Vector3(1.55, 1.5, 7.4), "Out")
			m.sfx.play("fridge_off", -11.0, 1.0, "fridge")
			lamp = maxf(lamp, 3.2)
			foot_to = STAND
			jolt = 0.3
		"lever":                     # 캄캄한 방에서 빛은 문 밑뿐이다. 바짝 다가선 두 발, 천천히 내려가는 문고리
			near_to = 1.0
			foot_to = STAND
			m.sfx.play("press", -8.0, 1.0, "door")
			stir()
			lever_q = [[1.1, -14.0]]
			jolt = 0.35
		"back":
			m.sfx.play("cut", -7.0, 1.08, Vector3(1.55, 1.5, 7.4), "Out")
		"pound":                     # 쾅쾅쾅쾅쾅! (때는 steel_door.py가 찍어 준다)
			m.sfx.play("pound", 1.0, 1.0, "door")
			shakes = [[0.0, 1.0], [0.23, 1.2], [0.48, 1.3], [0.70, 1.4], [0.94, 1.5]]
			near_to = 1.0
			foot_to = STAND
			stir()
			jolt = 0.5

func _on_world(w: Dictionary) -> void:
	if w.get("car", "") == "juwon":
		sweep(4.5, true)

# 문 앞의 사람이 움직였다: 센서등이 켜진다
func stir() -> void:
	if who == "" or walk_in > 0.0:
		return
	if lamp <= 0.0:
		m.sfx.play("relay", -17.0, 1.0, Vector3(2.9, 2.2, 7.9), "Out")
	lamp = 6.5
	shift_in = rng.randf_range(5.0, 13.0)

func sweep(sec: float, stop := false) -> void:
	beam_t = 0.0
	beam_len = sec
	beam_stop = stop

# ---------- 매 프레임 ----------
func _process(delta: float) -> void:
	if m == null:
		return
	_power()
	_clock()
	_presence(delta)
	_shake(delta)
	_lever(delta)
	_beam(delta)
	_monitor()
	_typing(delta)
	_fear(delta)

func _power() -> void:
	var out: bool = S.flags.has("power_cut") and S.flags.has("dg_early") and m.place == "room"
	if out == power_out:
		return
	power_out = out
	m.power_out = out
	m.apply_state()

# 맞은 철문이 떤다. 손잡이도 같이 달그락거린다
func _shake(delta: float) -> void:
	for q in shakes:
		q[0] -= delta
	if shakes.size() and shakes[0][0] <= 0.0:
		jar = shakes[0][1]
		shakes.pop_front()
	if jar <= 0.0:
		return
	jar = maxf(0.0, jar - delta * (5.0 + jar * 4.0))
	var w := sin(Time.get_ticks_msec() * 0.19) * jar
	m.jar = jar
	if m.state["door"] == "closed" and m.door_a <= 0.0:
		m._find(m.room, "DoorPivot").rotation.y = -absf(w) * 0.0065
		if lever_t < 0.0:
			for n in ["DoorLever", "DoorLeverOut"]:
				(m._find(m.room, n) as Node3D).rotation.z = w * 0.06

static func _in(t: float, list: Array) -> bool:
	for q in list:
		if t >= Story.sec(q[0]) and t < Story.sec(q[1]):
			return true
	return false

# 이야기의 시각을 따라 냉장고가 멎고, 밖에 차가 지나간다
func _clock() -> void:
	if m.place != "room" or m.ui.title or S.pro != "":
		m.sfx.fridge = true
		last_t = -1.0
		return
	var on := not _in(S.t, QUIET) and not power_out
	if on != m.sfx.fridge:
		m.sfx.fridge = on
		if last_t >= 0.0:
			if on or not power_out:
				m.sfx.play("fridge_on" if on else "fridge_off", -15.0, 1.0, "fridge")
	if last_t >= 0.0 and S.t - last_t < 60.0:
		for a in AMBIENT:
			var at := Story.sec(a[0])
			if last_t < at and S.t >= at:
				match a[1]:
					"pass":
						m.sfx.play("pass", -17.0, rng.randf_range(0.92, 1.08), "window", "Win")
						sweep(4.2)
					"gust": m.sfx.play("gust", -17.0, rng.randf_range(0.9, 1.1), "window", "Win")
					"pipe": m.sfx.play("pipe", -20.0, 1.0, "bath")
	last_t = S.t

func _presence(delta: float) -> void:
	var w := who_now()
	silent = w != "" and S.talk.is_empty() and not (S.flags.has("dg_door") or S.flags.has("mj_door") or S.flags.has("det_waiting"))
	# 노크한 뒤 잠깐, 쾅쾅 두드린 뒤 한동안도 화면을 비워 둔다
	if who == "dg" and S.talk.is_empty() and (S.t - float(S.flags.get("dg_at", -1e9)) < 36.0 or S.t - float(S.flags.get("dg_pound", -1e9)) < 75.0):
		silent = true
	m.ui.hush = move_toward(m.ui.hush, 1.0 if silent else 0.0, delta * 0.7)
	if w != who:
		var was := who
		who = w
		if w != "" and was == "":
			# 걸어온다: 발소리(sound.gd의 WALK_IN)가 문 앞에 닿을 때 빛과 그림자가 같이 온다
			walk_in = m.sfx.WALK_IN
			foot = AWAY
			foot_to = AWAY
			near = 0.0
			near_to = 0.0
			if m.time_scale > 6.0:
				m.time_scale = 6.0     # 빨리 돌리던 시간이 제 빠르기로 돌아온다
		elif w == "":
			foot_to = AWAY
			near_to = 0.0
			walk_in = 0.0
			lamp = maxf(lamp, 5.0)
	if walk_in > 0.0:
		walk_in -= delta
		if walk_in < 1.5 and lamp <= 0.0:
			m.sfx.play("relay", -19.0, 1.0, Vector3(2.9, 2.2, 7.9), "Out")
			lamp = 7.5
		if walk_in < 1.0:
			foot_to = STAND
		if walk_in <= 0.0:
			shift_in = rng.randf_range(9.0, 15.0)
	elif who != "":
		if not S.talk.is_empty():
			lamp = maxf(lamp, 4.0)        # 이야기하는 동안에는 손짓이 센서등을 켜 둔다
		# 가만히 서 있으면 센서등이 먼저 꺼진다. 한참 뒤에 발을 옮기면 다시 켜진다
		if lamp <= 0.0 and not S.flags.has("dg_early"):
			shift_in -= delta
			if shift_in <= 0.0:
				foot_to = STAND + rng.randf_range(-0.1, 0.1)
				near_to = rng.randf_range(0.0, 0.7)
				m.sfx.play("scuff", -20.0, rng.randf_range(0.9, 1.1), "front", "Out")
				stir()
		_listen(delta)
	lamp = maxf(0.0, lamp - delta)
	glow = move_toward(glow, 1.0 if lamp > 0.0 else 0.0, delta * (9.0 if lamp > 0.0 else 5.0))
	foot = move_toward(foot, foot_to, delta * (1.5 if absf(foot_to - foot) > 0.3 else 0.22))
	near = move_toward(near, near_to, delta * 1.2)
	var open: bool = m.state["door"] == "crack" or m.door_a > 0.0
	var k := 0.0 if m.place != "room" or open else glow
	for mt in [gap_m, spill_m]:
		mt.set_shader_parameter("lit", k)
		mt.set_shader_parameter("foot", foot)
		mt.set_shader_parameter("near", near)
		mt.set_shader_parameter("there", 1.0 if absf(foot) < 1.0 else 0.0)
	spill.visible = k > 0.02
	spill.light_energy = m._e(0.5 * k * (0.7 if absf(foot) < 0.4 else 1.0))

# 초아가 문 가까이에서 걸으면 밖에서도 들린다: 그림자가 문 앞으로 다가선다
func _listen(delta: float) -> void:
	heed = maxf(0.0, heed - delta)
	var loud: bool = m.view == "W" and m.vel.length() > 0.6 and m.pp.z > 3.9
	noise = noise + delta if loud else maxf(0.0, noise - delta * 0.5)
	if noise > 0.8 and heed <= 0.0 and S.talk.is_empty() and who in ["mj", "dg"]:
		heard_me()

func heard_me() -> void:
	noise = 0.0
	heed = 14.0
	near_to = 1.0
	foot_to = STAND + rng.randf_range(-0.04, 0.04)
	jolt = maxf(jolt, 0.2)
	m.sfx.play("scuff", -16.0, 0.95, "door", "Out")
	stir()
	if not S.seen_think.has("heard_me"):
		S.seen_think["heard_me"] = true
		S.say("내 발소리 들었나 봐. 문 앞으로 더 가까이 왔어.")

func _lever(delta: float) -> void:
	for q in lever_q:
		q[0] -= delta
	if lever_q.size() and lever_q[0][0] <= 0.0 and lever_t < 0.0:
		m.sfx.play("lever", lever_q[0][1], 1.0, "lever")
		lever_t = 0.0
		lever_q.pop_front()
	if lever_t < 0.0:
		return
	lever_t += delta
	# 0.55초 동안 내려가고, 잠깐 멈췄다가, 1.33초에 제자리로 온다 (소리 "lever"와 같은 때)
	var a := smoothstep(0.0, 0.55, lever_t) - smoothstep(0.92, 1.33, lever_t)
	for n in ["DoorLever", "DoorLeverOut"]:
		(m._find(m.room, n) as Node3D).rotation.z = -0.62 * a
	if lever_t > 1.4:
		lever_t = -1.0

func _beam(delta: float) -> void:
	if beam_t < 0.0:
		return
	beam_t += delta
	var k := beam_t / beam_len
	var on: bool = k < 1.0 and m.place == "room" and not m.ui.title
	beam.visible = on
	if k >= 1.0:
		beam_t = -1.0
		return
	# 아래 길에서 창을 올려다보며 옆으로 지나간다. 멈추는 차는 느려지다가 꺼진다
	var e := 1.0 - pow(1.0 - k, 2.2) if beam_stop else k
	var from := Vector3(lerpf(-5.5, 7.5 if not beam_stop else 2.6, e), -2.0, -8.5)
	beam.position = from
	beam.basis = Basis.looking_at(Vector3(1.65, 1.35, 0.0) - from)
	var env := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.88, 1.0, k))
	beam.light_energy = m._e(26.0 * env)

# 아무도 벨을 누르지 않아도, 인터폰 앞에 서면 모니터 버튼을 눌러 복도를 본다. 센서등이 꺼지면 화면도 어둡다
var _mon := ""

func _monitor() -> void:
	var rung := String(m.state["intercom"]) != "0"
	if m.view != "C3" or m.place != "room" or power_out:
		if power_out:
			_mon = "off"     # 전기가 나가면 인터폰도 죽는다
		if _mon != "" and not rung:
			m._screen("SCREEN_INTERCOM", false, null)
		_mon = ""
		return
	var here := who != "" and absf(foot) < 0.6
	var k := "empty"
	if here and who == "dg":
		k = "dark" if lamp <= 0.0 else "suit"
	elif rung:
		k = String(m.state["intercom"])
	elif here and who == "mj":
		k = "tall"
	if here and who != "dg":
		lamp = maxf(lamp, 1.0)
	if k == _mon:
		return
	if _mon == "" and not rung:
		m.sfx.play("click", -20.0, 1.3, "bell")
	_mon = k
	if m.tex.has("intercom_" + k):
		m._screen("SCREEN_INTERCOM", true, m.tex["intercom_" + k])

# 초아 폰의 '언니' 대화방: 입력 중… 이 떴다가, 아무 말도 오지 않는다
func _typing(delta: float) -> void:
	var nav: Dictionary = m.ui.nav["choa"]
	var watching: bool = m.ui.up == "choa" and nav["view"] == "chat" and nav["chat"] == "unni"
	var f: Dictionary = S.flags
	var there := _in(S.t, AT_LAPTOP) and f.has("first_seen") and not f.has("locked") and not (f.has("laptop_quiet") and not f.has("sundol_in"))
	if not watching or not there or not S.choice_for("choa", "unni").is_empty():
		S.typing = false
		type_in = rng.randf_range(2.5, 6.0)
		return
	type_in -= delta
	if type_in > 0.0:
		return
	if S.typing:
		S.typing = false
		type_in = rng.randf_range(9.0, 26.0)
		if not S.seen_think.has("typing"):
			S.seen_think["typing"] = true
			S.say("방금 뭐 쓰다가 지웠어. 저쪽에서도 지금 이 대화방을 보고 있는 거야.")
	else:
		S.typing = true
		type_in = rng.randf_range(2.2, 4.6)

func _fear(delta: float) -> void:
	var to := 0.0
	var room: bool = m.place == "room" and not m.ui.title and S.ending.is_empty() and m.ui.cine.is_empty()
	if room and who != "":
		var talk := String(S.talk.get("id", ""))
		if talk == "":
			to = {"mj": 0.5, "dg": 0.62, "det": 0.3, "box": 0.46}[who]
			to += 0.18 * (1.0 - smoothstep(1.0, 3.2, Vector2(m.pp.x - DOOR_X, m.pp.z - 7.0).length()))
			if lamp <= 0.0 and walk_in <= 0.0:
				to += 0.1           # 불은 꺼졌는데 아직 거기 있다
			if m.view == "V7G":
				to += 0.12
			if power_out:
				to += 0.1
			if who in ["det", "box"] and (S.flags.has("det_done") or S.flags.has("box_in")):
				to *= 0.5
		elif talk == "dg":
			to = 0.42
		elif talk == "mj":
			to = 0.12
	jolt = maxf(0.0, jolt - delta * 0.16)
	if room:
		to = clampf(to + jolt, 0.0, 1.0)
	fear = move_toward(fear, to, delta * (0.34 if to > fear else 0.13))
	m.sfx.fear = fear
	m.sfx.shut_in = m.view == "V7G"
	m.sfx.ajar = m.state["door"] == "crack" or m.door_a > 0.0 or m.place != "room" or m.cam_feed
	m.sfx.phone_desk = m.state["phone"] == "desk"
	m.post.material.set_shader_parameter("dread", fear * (0.15 if m.view == "C3" else 1.0))   # 인터폰 화면은 또렷이 보여야 한다
	# 조용할 때만 들리는 욕실 수도꼭지
	if room and not m.sfx.fridge and m.ui.cards.is_empty():
		drip_in -= delta
		if drip_in <= 0.0:
			drip_in = rng.randf_range(2.6, 4.4)
			m.sfx.play("drip", -25.0, rng.randf_range(0.94, 1.06), "bath")

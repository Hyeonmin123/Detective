# 종이 위에서 글씨를 쓰는 내 손. 작은 화면에 손과 펜을 따로 그려서, 펜 끝이 hud.nib에 오게 종이 위에 얹는다
class_name PenHand
extends Node

const SIDE := 0.30                       # 그림 한 변의 실제 길이 (m)
var g
var vp: SubViewport
var cam: Camera3D
var hand: Hands
var pen: Node3D
var tip := Vector2(0.5, 0.5)             # 그림 안에서 펜 끝의 자리 (0~1)
var at := Vector2.INF                    # 펜 끝이 지금 있는 자리 (화면 좌표)
var k := 0.0                             # 0 화면 밖 1 종이 위
var tt := 0.0
var visible := false
var rect := Rect2()                      # 화면에 얹을 자리
var size_k := 900.0                      # 1 m가 화면에서 몇 칸인지

func setup(game) -> PenHand:
	g = game
	name = "PenHand"
	return self

func _build() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1440, 1440)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	cam = Camera3D.new()
	cam.fov = rad_to_deg(2.0 * atan(SIDE * 0.5 / 0.75))
	cam.near = 0.05
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, -0.5, 0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 0.62
	vp.add_child(sun)
	var env := WorldEnvironment.new()                         # 그늘진 쪽이 새까맣게 죽지 않게 은은한 빛을 깐다
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.86, 0.72, 0.60)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	hand = Hands.new().setup(Place.read("res://se/people/me.glb", true))
	vp.add_child(hand)
	# 새끼손가락 쪽을 종이에 대고 엄지, 검지, 중지로 펜을 쥔다. 세 손끝이 펜대에 닿게 계산해 둔 자세다
	var u := [0.019, 1.879, -0.79, -0.789, -0.294, -0.27, 0.399, 0.512, 0.523, 0.61, 0.695, 1.341, 0.034]
	var p := Hands.pose("R", Vector3(0.075, -0.105, -0.70), Vector3(u[0], u[1], u[2]), Vector3(u[3], u[4], u[5]), u.slice(6, 11), Vector2(u[11], u[12]))
	hand.pin["R"] = p
	hand.now["R"] = p
	hand.now["L"] = Hands.away("L")
	hand.tick(0.001, Transform3D(), Transform3D())
	hand.set_shoulder(Vector3(0.36, -0.52, -0.30))
	hand.tick(0.001, Transform3D(), Transform3D())
	pen = g.prop("Pen")
	vp.add_child(pen)
	var bp := func(n: String) -> Vector3: return Hands.Y * hand.sk.get_bone_global_pose(hand.bone["J_Bip_R_" + n]).origin
	var c := (hand.tip("R", "Index") + hand.tip("R", "Thumb")) * 0.5
	var web: Vector3 = (bp.call("Index1") + bp.call("Thumb2")) * 0.5 + (bp.call("Index1") - bp.call("Middle1")) * 0.25 + Vector3(0, 0, 0.016)      # 손등에 얹힌다
	var d := (web - c).normalized()                          # 펜대가 누운 쪽: 엄지와 검지 사이
	var nib := c - d * 0.030
	var up := Vector3(0, 1, 0)
	pen.transform = Transform3D(Basis(-d, (up - d * up.dot(d)).normalized() * 0.72, -d.cross(up - d * up.dot(d)).normalized() * 0.72), nib + d * 0.075)
	var q := cam.unproject_position(nib)
	tip = q / Vector2(vp.size)

# 화면이 어두운 동안 미리 만들고 한 번 그려 둔다. 처음 쓸 때 멈칫하지 않게
func warm() -> void:
	if vp == null:
		_build()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

# 창에 보일 크기에 맞춰 또렷하게 그린다
func _sharp() -> void:
	var px := clampi(int(SIDE * size_k * g.hud.WS), 720, 1800)
	if absi(vp.size.x - px) > 8:
		vp.size = Vector2i(px, px)

func _process(delta: float) -> void:
	var on: bool = g.hud.nib != null and not g.hud.pause and not g.hud.title
	if on and vp == null:
		_build()
	if vp == null:
		return
	k = move_toward(k, 1.0 if on else 0.0, delta / 0.28)
	var was := visible
	visible = k > 0.0 and not g.hud.pause and g.hud.black < 0.9 and not g.hud.paper.is_empty()
	if visible != was:
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if not visible:
		at = Vector2.INF
		return
	tt += delta
	if on:
		size_k = g.hud.nib_k
		_sharp()
		var to: Vector2 = g.hud.nib
		var mv: float = g.hud.nib_move                         # 글씨를 쓰는 동안은 펜 끝이 잘게 돈다
		to += Vector2(sin(tt * 23.0) * 0.9, sin(tt * 31.0 + 0.7) * 2.4) * mv * size_k / 900.0
		at = to if at == Vector2.INF else at.lerp(to, 1.0 - exp(-delta * 22.0))
	var e := smoothstep(0.0, 1.0, k)
	var size := Vector2.ONE * SIDE * size_k
	rect = Rect2(at - tip * size + Vector2(70, 130) * (1.0 - e), size)

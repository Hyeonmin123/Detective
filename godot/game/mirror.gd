# 칠이 반들반들한 철문에 흐리게 비친 모습. 문 너머로 뒤집어 세운 카메라가 MIRROR 겹의 사람만 찍고, 문에는 그 그림자만 번져 보인다
class_name Mirror
extends MeshInstance3D

const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
uniform float k = 0.0;
uniform float blur = 0.011;
varying vec2 at;
void vertex() { at = UV; }
void fragment() {
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y);
	float a = 0.0;
	float m = 0.0;                              // 나 (보라색으로 칠해 둔 사람)는 조금 밝게 비친다
	for (int i = 0; i < 20; i++) {
		float f = (float(i) + 0.5) / 20.0;
		float r = float(i) * 2.399963;
		vec4 c = texture(tex, uv + vec2(cos(r) * 0.75, sin(r)) * sqrt(f) * blur);
		a += c.a;
		m += step(0.35, c.r - c.g) * c.a;
	}
	a /= 20.0;
	m /= 20.0;
	vec2 e = min(at, 1.0 - at) * vec2(0.88, 2.0);
	float rim = smoothstep(0.0, 0.10, min(e.x, e.y));
	ALBEDO = mix(vec3(0.105, 0.125, 0.150), mix(vec3(0.004, 0.005, 0.008), vec3(0.052, 0.062, 0.078), m), a);
	ALPHA = mix(0.30, 0.86, a) * k * rim;
}
"""

var g
var vp: SubViewport
var eye: Camera3D
var plane := 0.0
var mt: ShaderMaterial

# mid: 비치는 면의 가운데 (바깥에서 문을 볼 때 앞면). z가 plane인 면이다
func setup(game, mid: Vector3, size: Vector2) -> Mirror:
	g = game
	plane = mid.z
	vp = SubViewport.new()
	vp.size = Vector2i(320, 240)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(vp)
	eye = Camera3D.new()
	eye.cull_mask = g.MIRROR
	eye.near = 0.03
	eye.far = 12.0
	vp.add_child(eye)
	var q := QuadMesh.new()
	q.size = size
	mesh = q
	mt = ShaderMaterial.new()
	var s := Shader.new()
	s.code = CODE
	mt.shader = s
	mt.render_priority = 2
	mt.set_shader_parameter("tex", vp.get_texture())
	material_override = mt
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = 1
	g.place.add_child(self)
	global_position = mid
	eye.make_current()
	g.ticked.connect(_follow)
	_follow()
	return self

# 비친 나. 빛을 받지 않는 보라색으로 칠해 두면 위의 그림자가 알아본다
static func mark(p: Node) -> void:
	var v := StandardMaterial3D.new()
	v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	v.albedo_color = Color(1, 0, 1)
	for x in p.find_children("*", "MeshInstance3D", true, false):
		(x as MeshInstance3D).material_override = v

func strength(k: float) -> void:
	mt.set_shader_parameter("k", k)

func _follow() -> void:
	if not is_inside_tree():
		return
	var c: Transform3D = g.cam.global_transform
	var p := c.origin
	p.z = 2.0 * plane - p.z
	var f := -c.basis.z
	var u := c.basis.y
	f.z = -f.z
	u.z = -u.z
	eye.global_transform = Transform3D(Basis(f.cross(u), u, -f), p)
	eye.fov = g.cam.fov

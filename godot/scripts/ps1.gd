# PS1식 재질: 불러온 glb의 재질을 이 셰이더로 바꿔 끼운다.
# - 정점을 화면 격자에 붙이지 않는다: 꼭짓점이 카메라 뒤로 넘어가는 큰 면(천장, 벽)이 둘러볼 때 크게 어긋나고
#   벽에 붙은 달력 같은 얇은 물건이 벽 속으로 사라졌다
# - 반구광(three.js HemisphereLight와 같은 계산)을 직접 더한다
# - 텍스처는 확대할 때 픽셀 그대로
class_name PS1
extends RefCounted

const CODE := """
shader_type spatial;
render_mode {MODES};

global uniform vec3 hemi_sky;
global uniform vec3 hemi_ground;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 1.0;
uniform sampler2D emission_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform float roughness = 1.0;
uniform float vcol = 0.0;     // 정점 색(사람 모델의 구석 그늘)을 곱하는 정도
uniform float hemi_k = 1.0;   // 반구광을 받는 정도 (복도는 방의 빛을 거의 받지 않는다)

void fragment() {
	vec4 a = albedo_color * texture(albedo_tex, UV);
	a.rgb *= mix(vec3(1.0), COLOR.rgb, vcol);
	ALBEDO = a.rgb;
	{ALPHA}
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	vec3 e = emission_color * emission_energy * texture(emission_tex, UV).rgb;
	{HEMI}
	EMISSION = e;
}
{LIGHT}
"""

# 등에서 아주 가까운 벽(욕실 문, 옷장)이 하얗게 타지 않게 가까운 곳만 부드럽게 줄인다. 이 렌더러는 등을 하나씩
# 더해 그리므로 화면 전체 톤 매핑으로는 안 되고 등마다 줄여야 한다. 먼 곳과 해(방향광)는 거의 그대로다
const LIGHT := """
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float at = LIGHT_IS_DIRECTIONAL ? ATTENUATION : ATTENUATION / (1.0 + ATTENUATION * 1.2);
	vec3 e = LIGHT_COLOR * at * nl / PI;
	DIFFUSE_LIGHT += e;
	float sh = 2.0 / max(pow(ROUGHNESS, 4.0), 0.002) - 2.0;
	float sp = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), max(sh, 1.0)) * (sh + 8.0) * 0.005 * SPECULAR_AMOUNT;
	SPECULAR_LIGHT += min(e * sp, vec3(0.3));
}
"""

static var _cache := {}

# person: 사람은 무늬를 부드럽게 늘리고, 빛이 살을 감싸듯 조금 돌아 들어간다
static func shader(unshaded: bool, alpha: bool, double_sided: bool, person := false) -> Shader:
	var key := "%s%s%s%s" % [unshaded, alpha, double_sided, person]
	if _cache.has(key):
		return _cache[key]
	var modes := PackedStringArray()
	if unshaded:
		modes.append("unshaded")
	else:
		modes.append("diffuse_lambert")
		modes.append("specular_schlick_ggx")
	modes.append("cull_disabled" if double_sided else "cull_back")
	if alpha:
		modes.append("blend_mix")
		modes.append("depth_draw_opaque")
	var code := CODE.replace("{MODES}", ", ".join(modes))
	code = code.replace("{ALPHA}", ("ALPHA = a.a;\n\tALPHA_SCISSOR_THRESHOLD = 0.4;" if person else "ALPHA = a.a;") if alpha else "")   # 사람의 머리카락은 비치지 않게 잘라 그린다
	if unshaded:
		code = code.replace("{HEMI}", "e += a.rgb;")
	else:
		# 반구광: 하늘색과 땅색을 법선의 위아래로 섞는다. three.js처럼 1/π
		code = code.replace("{HEMI}", "vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);\n\te += a.rgb * mix(hemi_ground, hemi_sky, wn.y * 0.5 + 0.5) * hemi_k / 3.14159265;")
	code = code.replace("{LIGHT}", "" if unshaded else LIGHT)
	if person:
		# 검은 머리카락과 눈썹이 허옇게 번들거리지 않게 어두운 데는 윤기를 뺀다
		code = code.replace("ROUGHNESS = roughness;", "ROUGHNESS = roughness < 0.2 ? roughness : mix(1.0, roughness, smoothstep(0.03, 0.25, dot(a.rgb, vec3(0.3, 0.6, 0.1))));")
		code = code.replace("filter_nearest_mipmap", "filter_linear_mipmap").replace("float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);", "float nl = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);")
	var s := Shader.new()
	s.code = code
	_cache[key] = s
	return s

# StandardMaterial3D(glb에서 온 것) → PS1 ShaderMaterial
static func convert(m: Material, person := false) -> ShaderMaterial:
	if m is ShaderMaterial:
		return m
	var sm := m as BaseMaterial3D
	if sm == null:
		return null
	var unshaded := sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	var alpha := sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var ds := sm.cull_mode == BaseMaterial3D.CULL_DISABLED
	var out := ShaderMaterial.new()
	out.shader = shader(unshaded, alpha, ds, person)
	out.resource_name = sm.resource_name
	out.set_shader_parameter("albedo_color", sm.albedo_color)
	if sm.albedo_texture:
		out.set_shader_parameter("albedo_tex", sm.albedo_texture)
	out.set_shader_parameter("roughness", sm.roughness)
	if sm.emission_enabled:
		out.set_shader_parameter("emission_color", sm.emission)
		out.set_shader_parameter("emission_energy", sm.emission_energy_multiplier)
		if sm.emission_texture:
			out.set_shader_parameter("emission_tex", sm.emission_texture)
			# glTF로 읽으면 빛나는 무늬가 있을 때 빛 색이 검정으로 남는다 (SCREEN_은 게임이 직접 켠다)
			if sm.emission == Color.BLACK and not sm.resource_name.begins_with("SCREEN_"):
				out.set_shader_parameter("emission_color", Color.WHITE)
	if alpha:
		out.render_priority = 1
	return out

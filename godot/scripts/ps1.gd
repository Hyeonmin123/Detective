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
// 화면 전체의 낡은 정도 (data/mood.json, scripts/mood.gd). 모두 0이면 아무 일도 하지 않는다
global uniform float look_wash;   // 물건의 색이 바랜 정도
global uniform float look_grime;  // 벽과 바닥의 때
global uniform float look_face;   // 사람이 받는 반구광 (천장등 밑에서 얼굴이 새까매지지 않게)
global uniform vec4 look_fog;     // 먼 곳이 묻히는 색과 진하기
global uniform float look_fog_from;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 1.0;
uniform sampler2D emission_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform float roughness = 1.0;
uniform float vcol = 0.0;     // 정점 색(사람 모델의 구석 그늘)을 곱하는 정도
uniform float hemi_k = 1.0;   // 반구광을 받는 정도 (복도는 방의 빛을 거의 받지 않는다)
uniform float fog_k = 1.0;   // 하늘, 해, 먼 건물은 이미 뿌옇게 그려 두었으니 안개를 겹치지 않는다
uniform float grime_k = 0.35;   // 벽과 바닥은 1, 물건은 조금만
uniform sampler2D grime_tex : filter_linear_mipmap, repeat_enable, hint_default_black;
varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec4 a = albedo_color * texture(albedo_tex, UV);
	a.rgb *= mix(vec3(1.0), COLOR.rgb, vcol);
	{LOOK}
	float fog = 1.0 - exp(-max(length(VERTEX) - look_fog_from, 0.0) * look_fog.a);
	fog *= fog_k;
	a.rgb *= 1.0 - fog;
	ALBEDO = a.rgb;
	{ALPHA}
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	vec3 e = emission_color * emission_energy * texture(emission_tex, UV).rgb * (1.0 - fog);
	e = mix(e, vec3(dot(e, vec3(0.3, 0.59, 0.11))), look_wash * 0.75);   // 간판과 화면의 색도 바랜다
	{HEMI}
	e += look_fog.rgb * fog;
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

# 바래고 더러워진 겉면: 색을 빼고, 큰 얼룩과 잔 때와 물때를 물건 자리에 맞춰 덧입힌다
const LOOK := """
	float lum = dot(a.rgb, vec3(0.3, 0.59, 0.11));
	a.rgb = mix(a.rgb, vec3(lum) * vec3(1.02, 1.0, 0.94), look_wash * {WASH}) * (1.0 - look_wash * {DIM});
	if (look_grime > 0.0 && {GRIME}) {
		vec3 an = abs(ln);
		bool flat_ = an.y > 0.7;
		vec2 q = flat_ ? lp.xz : (an.x > an.z ? lp.zy : lp.xy);
		vec3 g1 = texture(grime_tex, q * vec2(0.24, -0.24)).rgb;
		vec3 g2 = texture(grime_tex, q * vec2(1.3, -1.3) + 0.37).rgb;
		float drip = flat_ ? 0.0 : texture(grime_tex, q * vec2(0.42, -0.30) + 0.61).b;
		float dirt = clamp(0.62 * g1.r + 0.55 * drip + 0.18 * g2.r, 0.0, 1.0) * look_grime * grime_k;
		a.rgb *= mix(vec3(1.0), vec3(0.34, 0.29, 0.22), dirt);
		a.rgb *= 1.0 + (g2.g - 0.5) * 0.75 * look_grime * mix(0.5, 1.0, grime_k);
	}
"""

static var _cache := {}
static var _grime: Texture2D

# person: 사람은 무늬를 부드럽게 늘리고, 빛이 살을 감싸듯 조금 돌아 들어간다
# out: 창밖의 골목. 방과 다른 하늘빛과 안개를 재질마다 따로 받고, 해는 여기서 바로 더한다
static func shader(unshaded: bool, alpha: bool, double_sided: bool, person := false, out := false) -> Shader:
	var key := "%s%s%s%s%s" % [unshaded, alpha, double_sided, person, out]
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
		code = code.replace("{HEMI}", "vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);\n\te += a.rgb * mix(hemi_ground, hemi_sky, wn.y * 0.5 + 0.5) * hemi_k%s / 3.14159265;" % (" * look_face" if person else ""))
	if out:
		code = code.replace("global uniform", "uniform").replace("varying vec3 lp;", "uniform vec3 sun_col = vec3(0.0);\nuniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);\nvarying vec3 lp;")
		if not unshaded:
			code = code.replace("hemi_k / 3.14159265;", "hemi_k / 3.14159265;\n\te += a.rgb * sun_col * max(dot(wn, sun_dir), 0.0);")
	code = code.replace("{LIGHT}", "" if unshaded else LIGHT)
	code = code.replace("{LOOK}", LOOK.replace("{WASH}", "0.7" if person else "1.0").replace("{DIM}", "0.36" if person else "0.0").replace("{GRIME}", "false" if person or unshaded else "true"))
	if person:
		# 검은 머리카락과 눈썹이 허옇게 번들거리지 않게 어두운 데는 윤기를 뺀다
		code = code.replace("ROUGHNESS = roughness;", "ROUGHNESS = roughness < 0.2 ? roughness : mix(1.0, roughness, smoothstep(0.03, 0.25, dot(a.rgb, vec3(0.3, 0.6, 0.1))));")
		code = code.replace("filter_nearest_mipmap", "filter_linear_mipmap").replace("float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);", "float nl = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);")
	var s := Shader.new()
	s.code = code
	_cache[key] = s
	return s

# StandardMaterial3D(glb에서 온 것) → PS1 ShaderMaterial
static func convert(m: Material, person := false, outdoor := false) -> ShaderMaterial:
	if m is ShaderMaterial:
		return m
	var sm := m as BaseMaterial3D
	if sm == null:
		return null
	var unshaded := sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	var alpha := sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var ds := sm.cull_mode == BaseMaterial3D.CULL_DISABLED
	var out := ShaderMaterial.new()
	out.shader = shader(unshaded, alpha, ds, person, outdoor)
	out.resource_name = sm.resource_name
	if unshaded and sm.resource_name.get_slice(".", 0) in ["SKY", "SUN", "FAR"]:
		out.set_shader_parameter("fog_k", 0.0)
	if not person and not unshaded:
		if _grime == null:
			_grime = load("res://assets/tex/grime.png")
		out.set_shader_parameter("grime_tex", _grime)
		if sm.resource_name.begins_with("WALL"):
			out.set_shader_parameter("grime_k", 1.0)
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

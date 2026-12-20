# PS1식 재질: 불러온 glb의 재질을 이 셰이더로 바꿔 끼운다.
# - 정점을 320×240 화면 격자에 붙인다(모서리가 살짝 흔들리는 느낌)
# - 반구광(three.js HemisphereLight와 같은 계산)을 직접 더한다
# - 텍스처는 확대할 때 픽셀 그대로
class_name PS1
extends RefCounted

const CODE := """
shader_type spatial;
render_mode {MODES};

global uniform vec2 ps1_res;
global uniform vec3 hemi_sky;
global uniform vec3 hemi_ground;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 1.0;
uniform sampler2D emission_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform float roughness = 1.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {
		vec2 g = ps1_res * 0.5;
		clip.xy = round(clip.xy / clip.w * g) / g * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec4 a = albedo_color * texture(albedo_tex, UV);
	ALBEDO = a.rgb;
	{ALPHA}
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	vec3 e = emission_color * emission_energy * texture(emission_tex, UV).rgb;
	{HEMI}
	EMISSION = e;
}
"""

static var _cache := {}

static func shader(unshaded: bool, alpha: bool, double_sided: bool) -> Shader:
	var key := "%s%s%s" % [unshaded, alpha, double_sided]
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
	code = code.replace("{ALPHA}", "ALPHA = a.a;" if alpha else "")
	if unshaded:
		code = code.replace("{HEMI}", "e += a.rgb;")
	else:
		# 반구광: 하늘색과 땅색을 법선의 위아래로 섞는다. three.js처럼 1/π
		code = code.replace("{HEMI}", "vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);\n\te += a.rgb * mix(hemi_ground, hemi_sky, wn.y * 0.5 + 0.5) / 3.14159265;")
	var s := Shader.new()
	s.code = code
	_cache[key] = s
	return s

# StandardMaterial3D(glb에서 온 것) → PS1 ShaderMaterial
static func convert(m: Material) -> ShaderMaterial:
	if m is ShaderMaterial:
		return m
	var sm := m as BaseMaterial3D
	if sm == null:
		return null
	var unshaded := sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	var alpha := sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var ds := sm.cull_mode == BaseMaterial3D.CULL_DISABLED
	var out := ShaderMaterial.new()
	out.shader = shader(unshaded, alpha, ds)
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
	if alpha:
		out.render_priority = 1
	return out

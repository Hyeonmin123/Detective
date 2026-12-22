// 도겸의 안경알: 뿌연 유리처럼 눈을 흐리게 가린다. opacity를 올릴수록 눈이 안 보인다
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
uniform float opacity = 0.7;
uniform float lit = 1.0;        // 비치는 불빛의 세기
uniform vec3 tint : source_color = vec3(0.86, 0.88, 0.86);
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	// 비스듬한 빛줄기: 한쪽 알은 밝고 다른 쪽은 옅다
	float d = p.y * 14.0 + p.x * 7.0;
	float band = 0.5 + 0.5 * sin(d * 3.0 + 0.6);
	float k = mix(0.55, 1.0, smoothstep(0.15, 0.85, band));
	ALBEDO = tint * k * lit;
	ALPHA = clamp(opacity * mix(0.9, 1.05, band), 0.0, 1.0);
}

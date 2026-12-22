// PS1식 후처리: 채널당 5비트(15비트 색) + 4x4 순서 디더링. art/post.py와 같은 계산
// 휴대폰이나 수첩을 들면 방을 흐리게(blur), 문 앞 카메라를 볼 때는 감시 카메라처럼(cctv)
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float fade = 0.0;   // 0 = 그대로, 1 = 검정 (장면 전환)
uniform float blur = 0.0;
uniform float cctv = 0.0;
uniform float dread = 0.0;  // 겁: 가장자리가 어두워지고 색이 빠진다 (dread.gd)

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
const float CAM_H = 140.0 / 240.0;   // 카메라 화면의 높이 (phone_ui.gd의 CAM_H)

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 fearful(vec3 c, vec2 uv) {
	vec2 q = (uv - 0.5) * vec2(1.12, 1.0);
	float v = smoothstep(0.24, 0.80, length(q));
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l) * vec3(0.94, 0.98, 1.04), dread * 0.38);
	return c * (1.0 - v * dread * 0.66);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (cctv > 0.5) {
		// 넓은 렌즈: 가장자리가 휘고 어두워진다
		vec2 q = vec2(uv.x, uv.y / CAM_H) * 2.0 - 1.0;
		float r2 = dot(q, q);
		vec2 d = q * (0.86 + 0.09 * r2);
		vec2 s = (d + 1.0) * 0.5;
		vec2 px = SCREEN_PIXEL_SIZE * 1.5;
		vec2 at = vec2(s.x, s.y * CAM_H);
		vec3 c = (texture(screen_tex, at).rgb + texture(screen_tex, at + vec2(px.x, 0)).rgb + texture(screen_tex, at - vec2(px.x, 0)).rgb + texture(screen_tex, at + vec2(0, px.y)).rgb) * 0.25;
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		l = pow(l, 0.85) * 1.15;
		vec3 g = mix(vec3(l), c, 0.12) * vec3(0.86, 1.0, 0.9) + vec3(0.012, 0.02, 0.016);
		float line = uv.y / SCREEN_PIXEL_SIZE.y / 4.0;
		g *= 0.9 + 0.1 * step(0.5, fract(line));
		g += (rnd(floor(uv / SCREEN_PIXEL_SIZE / 2.0) + floor(TIME * 12.0)) - 0.5) * 0.045;
		g *= 1.0 - 0.42 * smoothstep(0.5, 2.0, r2);
		COLOR = vec4(g * (1.0 - fade), 1.0);
	} else if (blur > 0.01) {
		// 24번 찍어 섞는다 (휴대폰이나 수첩을 든 동안만)
		vec3 c = vec3(0.0);
		for (int i = 0; i < 24; i++) {
			float f = float(i) + 0.5;
			float a = f * 2.39996;
			vec2 o = vec2(cos(a), sin(a)) * sqrt(f / 24.0) * 0.016 * blur;
			c += texture(screen_tex, uv + vec2(o.x * 0.75, o.y)).rgb;
		}
		COLOR = vec4(fearful(c / 24.0, uv) * (1.0 - fade), 1.0);
	} else {
		vec3 c = fearful(texture(screen_tex, uv).rgb, uv) * (1.0 - fade);
		ivec2 p = ivec2(FRAGCOORD.xy) % 4;
		float t = BAYER[p.y * 4 + p.x] / 16.0 - 0.5;
		vec3 q = clamp(floor(c * 31.0 + 0.5 + t), 0.0, 31.0);
		COLOR = vec4(q / 31.0, 1.0);
	}
}

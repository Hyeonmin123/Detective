// PS1식 후처리: 채널당 5비트(15비트 색) + 4x4 순서 디더링. art/post.py와 같은 계산
// 휴대폰을 들면 방을 흐리게(blur), 문 앞 카메라를 볼 때는 감시 카메라처럼(cctv)
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float fade = 0.0;   // 0 = 그대로, 1 = 검정 (장면 전환)
uniform float blur = 0.0;
uniform float cctv = 0.0;
uniform float film = 0.0;   // 낡은 필름처럼: 검은 데는 더 검게, 빛깔을 한쪽으로, 입자 (data/mood.json)
uniform vec3 film_lo = vec3(0.86, 1.0, 0.98);   // 어두운 곳의 빛깔
uniform vec3 film_hi = vec3(1.04, 1.0, 0.88);   // 밝은 곳의 빛깔
uniform float film_sat = 0.8;
uniform float film_toe = 0.05;
uniform float film_gain = 1.0;
uniform float film_grain = 0.042;
uniform float film_vign = 0.5;
uniform float film_steps = 52.0;   // 색 단계. 클수록 점무늬가 옅어진다
uniform float gray = 0.0;   // 색깔을 낸 뒤: 흑백
uniform vec4 keep = vec4(0.0);   // 흑백 화면에서 색이 남는 자리 (가운데 x y, 반지름 x y)
uniform float lift = 1.0;   // 밝기 (설정). 1보다 크면 어두운 데가 더 잘 보인다
uniform float dread = 0.0;  // 겁: 가장자리가 어두워지고 색이 빠진다 (dread.gd)

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
const float CAM_H = 1.0;             // 카메라 화면의 높이 (화면 전체)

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

vec3 filmic(vec3 c, vec2 uv, vec2 px) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float sat = film_sat;
	if (gray > 0.5 && keep.z > 0.0) {
		vec2 k = (uv - keep.xy) / keep.zw;
		sat = 1.15 * (1.0 - smoothstep(0.80, 1.0, max(abs(k.x), abs(k.y))));
	}
	c = mix(vec3(l), c, sat);
	c = max(c - film_toe, 0.0) / (1.0 - film_toe) * film_gain;
	c = mix(c, c * c * (3.0 - 2.0 * clamp(c, 0.0, 1.0)), 0.45);
	c = c / (1.0 + max(c - 0.72, 0.0) * 0.9);                      // 밝은 데가 하얗게 타지 않게 누른다
	c *= mix(film_lo, film_hi, smoothstep(0.05, 0.6, l));
	vec2 q = (uv - 0.5) * vec2(1.10, 1.0);
	c *= 1.0 - film_vign * smoothstep(0.22, 0.82, length(q));
	float n = rnd(floor(uv / px / 1.5) + fract(floor(TIME * 12.0) * 0.137) * 91.0) + rnd(floor(uv / px / 3.0) - fract(floor(TIME * 12.0) * 0.211) * 57.0) - 1.0;
	c += n * film_grain * (0.35 + 0.65 * smoothstep(0.0, 0.25, l)) * (1.0 - 0.6 * l);
	return max(c, vec3(0.0));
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
		// 24번 찍어 섞는다 (휴대폰을 든 동안과 졸릴 때만)
		vec3 c = vec3(0.0);
		for (int i = 0; i < 24; i++) {
			float f = float(i) + 0.5;
			float a = f * 2.39996;
			vec2 o = vec2(cos(a), sin(a)) * sqrt(f / 24.0) * 0.016 * blur;
			c += texture(screen_tex, uv + vec2(o.x * 0.75, o.y)).rgb;
		}
		COLOR = vec4(pow(max(fearful(c / 24.0, uv), vec3(0.0)), vec3(1.0 / lift)) * (1.0 - fade), 1.0);
	} else {
		vec3 c = texture(screen_tex, uv).rgb;
		if (film > 0.0) {
			// 가장자리로 갈수록 빛깔이 조금 어긋나고 번진다
			vec2 r = uv - 0.5;
			vec2 o = r * dot(r, r) * 0.010;
			vec3 f = vec3(texture(screen_tex, uv + o).r, c.g, texture(screen_tex, uv - o).b);
			c = mix(c, filmic(f, uv, SCREEN_PIXEL_SIZE), film);
		}
		c = pow(max(fearful(c, uv), vec3(0.0)), vec3(1.0 / lift)) * (1.0 - fade);
		ivec2 p = ivec2(FRAGCOORD.xy) % 4;
		float t = BAYER[p.y * 4 + p.x] / 16.0 - 0.5;
		vec3 q = clamp(floor(c * film_steps + 0.5 + t), 0.0, film_steps);
		COLOR = vec4(q / film_steps, 1.0);
	}
}

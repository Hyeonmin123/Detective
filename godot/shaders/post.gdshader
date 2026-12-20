// PS1식 후처리: 채널당 5비트(15비트 색) + 4x4 순서 디더링. art/post.py와 같은 계산
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float fade = 0.0;   // 0 = 그대로, 1 = 검정 (장면 전환)

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * (1.0 - fade);
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float t = BAYER[p.y * 4 + p.x] / 16.0 - 0.5;
	vec3 q = clamp(floor(c * 31.0 + 0.5 + t), 0.0, 31.0);
	COLOR = vec4(q / 31.0, 1.0);
}

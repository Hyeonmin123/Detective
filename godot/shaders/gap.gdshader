// 문 밑 틈으로 새는 복도 불빛. 문 앞에 누가 서 있으면 두 발의 그림자가 진다 (dread.gd)
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec2 size = vec2(1.6, 1.0);   // 판의 크기 (m)
uniform float floor_k = 1.0;          // 1 = 바닥에 번진 빛, 0 = 문 밑 틈 그 자체
uniform float lit = 0.0;              // 센서등 (0~1)
uniform float foot = 0.0;             // 선 자리: 문 가운데에서 x (m)
uniform float near = 0.0;             // 문에 바짝 다가선 정도
uniform float there = 0.0;            // 사람이 있으면 1
uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.64);

void fragment() {
	float x = (UV.x - 0.5) * size.x;
	float d = (1.0 - UV.y) * size.y * floor_k;      // 문에서 방 안쪽으로 떨어진 거리
	float hw = 0.42 + d * 0.30;
	float a = 1.0 - smoothstep(hw - 0.02 - d * 0.25, hw + 0.01 + d * 0.12, abs(x));
	a *= mix(1.0, exp(-d * 4.2) * 0.42, floor_k);
	float sh = 0.0;
	for (int i = 0; i < 2; i++) {
		float fx = (foot + (i == 0 ? -0.085 : 0.085)) * (1.0 + d * 0.45);
		float w = 0.046 + near * 0.012 + d * 0.05;
		float pen = 0.012 + (1.0 - near * 0.5) * (0.012 + d * 0.16);
		sh = max(sh, 1.0 - smoothstep(w, w + pen, abs(x - fx)));
	}
	a *= 1.0 - sh * there * mix(0.97, 0.72, clamp(d * 1.6, 0.0, 1.0));
	ALBEDO = tint * a * lit;
}

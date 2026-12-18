shader_type canvas_item;
render_mode unshaded;

// 序章片头：老胶片 / 老照片观感叠加层（全屏 ColorRect 使用，原图不受影响）
// 全部噪点均为静态（不随 TIME 刷新）：只保留颗粒、稀疏雪花点、扫描线与暗角，
// 不闪烁、不滚动、不位移，避免进场时出现抖动/跳动感。
uniform float grain_strength : hint_range(0.0, 0.5) = 0.06; // 胶片颗粒
uniform float snow_strength : hint_range(0.0, 0.3) = 0.03; // 稀疏雪花亮点（静态）
uniform float scanline_strength : hint_range(0.0, 0.4) = 0.055; // 扫描线
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36; // 暗角

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 px = FRAGCOORD.xy;

	// 静态 2px 块状颗粒 + 细颗粒：-1..1（不做逐帧变化，画面完全稳定）
	float block = hash(floor(px / 2.0) + vec2(13.7, 5.3));
	float fine = hash(px + vec2(31.1, 17.9));
	float g = (block - 0.5) * 2.0 * 0.8 + (fine - 0.5) * 2.0 * 0.2;

	// 稀疏的静态雪花亮点（只占少量像素，像老照片上的银盐噪点）
	float spark = step(0.997, fine) * snow_strength * 2.4;

	// 扫描线：每 2px 一道很淡的暗线
	float scan = (0.5 + 0.5 * sin(px.y * 3.14159265)) * scanline_strength;

	// 暗角
	float r = length((UV - 0.5) * vec2(1.08, 1.22));
	float vig = smoothstep(0.34, 0.78, r) * vignette_strength;

	float bright = max(g, 0.0) * grain_strength + spark;
	float dark = max(-g, 0.0) * grain_strength + scan + vig;

	float sum = bright + dark;
	float lum = bright / max(sum, 0.0001);
	COLOR = vec4(vec3(lum), clamp(sum, 0.0, 0.85));
}
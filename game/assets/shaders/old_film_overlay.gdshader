shader_type canvas_item;
render_mode unshaded;

// 序章片头：老胶片 / 老电视观感叠加层（全屏 ColorRect 使用，原图不受影响）
// 颗粒、雪花点、滚动亮带、扫描线与暗角都只做叠加，不位移、不抖动整张画面。
uniform float grain_strength : hint_range(0.0, 0.5) = 0.085; // 胶片颗粒
uniform float snow_strength : hint_range(0.0, 0.3) = 0.045;  // 稀疏雪花亮点
uniform float scanline_strength : hint_range(0.0, 0.4) = 0.07; // 扫描线
uniform float roll_strength : hint_range(0.0, 0.2) = 0.03; // 缓慢滚动亮带
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.38; // 暗角
uniform float flicker_strength : hint_range(0.0, 0.2) = 0.025; // 轻微亮度呼吸
uniform float grain_fps : hint_range(1.0, 30.0) = 12.0; // 颗粒刷新帧率（低帧率更像老胶片）

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 px = FRAGCOORD.xy;
	float t = floor(TIME * grain_fps);

	// 2px 块状胶片颗粒 + 细颗粒：-1..1
	float block = hash(floor(px / 2.0) + vec2(t * 1.37, t * 0.91));
	float fine = hash(px + vec2(t * 3.1, t * 1.7));
	float g = (block - 0.5) * 2.0 * 0.8 + (fine - 0.5) * 2.0 * 0.2;

	// 稀疏的雪花亮点（老电视信号噪点），少量整行噪点偶尔闪一下
	float spark = step(0.9965, fine) * snow_strength * 2.6;
	float row_noise = step(0.997, hash(vec2(floor(px.y), t))) * 0.05;

	// 扫描线：每 2px 一道暗线
	float scan = (0.5 + 0.5 * sin(px.y * 3.14159265)) * scanline_strength;

	// 缓慢向上滚动的亮带
	float roll = smoothstep(0.93, 1.0, sin((px.y / 360.0) * 6.2831853 + TIME * 0.55)) * roll_strength;

	// 画面轻微亮度呼吸（整屏统一变化，不来回跳动）
	float flicker = (hash(vec2(t, 7.0)) - 0.5) * 2.0 * flicker_strength;

	// 暗角
	float r = length((UV - 0.5) * vec2(1.08, 1.22));
	float vig = smoothstep(0.34, 0.78, r) * vignette_strength;

	float bright = max(g, 0.0) * grain_strength + spark + roll + row_noise + max(flicker, 0.0);
	float dark = max(-g, 0.0) * grain_strength + scan + vig + max(-flicker, 0.0);

	float sum = bright + dark;
	float lum = bright / max(sum, 0.0001);
	COLOR = vec4(vec3(lum), clamp(sum, 0.0, 0.85));
}
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
// Staubteufel: ein Schlauch, der sich nach oben weitet und dreht.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(0.88, 0.62, 0.42);
uniform float staerke = 1.0;
varying mediump float a_;
void vertex() {
	float h = UV.y;
	float w = spielzeit * 1.3;
	vec2 bieg = vec2(sin(h * 3.0 + w), cos(h * 2.4 + w * 0.8)) * h * 0.55;
	VERTEX.xz = VERTEX.xz * (0.30 + 0.95 * h * h) + bieg;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	a_ = abs(dot(n, v)) * (1.0 - h) * smoothstep(0.0, 0.06, h) * staerke;
}
void fragment() {
	float g = texture(korn, vec2(UV.x * 2.0 + UV.y * 1.2 - spielzeit * 0.9, UV.y * 1.1 - spielzeit * 0.22)).g;
	ALBEDO = farbe * (0.75 + 0.5 * g);
	ALPHA = clamp(a_ * (0.25 + 1.3 * g), 0.0, 0.85);
}

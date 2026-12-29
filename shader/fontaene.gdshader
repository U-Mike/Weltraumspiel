shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Leuchtender Strom auf dem Netz "saeule": Geysire, Rauch, Kometenschweif, Lichtstrahlen.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(0.55, 0.80, 1.0);
uniform float staerke = 1.0;
uniform float weite = 1.0;  // 1 = weitet sich nach oben, 0 = ueberall gleich dick
uniform float oben = 1.0;   // 1 = laeuft nach oben aus
uniform float fluss = 1.4;
varying mediump vec3 f;
void vertex() {
	float h = UV.y;
	VERTEX.xz *= mix(1.0, 0.16 + 1.05 * pow(h, 1.3), weite);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float a = abs(dot(n, v));
	f = farbe * a * a * mix(1.0, (1.0 - h) * (1.0 - h * 0.4), oben) * staerke;
}
void fragment() {
	mediump float g = texture(korn, vec2(UV.x * 2.0, UV.y * 0.55 - spielzeit * fluss * 0.35)).g;
	ALBEDO = f * (0.15 + 1.5 * g * g + 0.35 * g);
}

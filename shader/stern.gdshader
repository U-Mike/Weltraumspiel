shader_type spatial;
render_mode unshaded, fog_disabled;
// Oberflaeche eines Sterns: heisse Koerner, zum Rand hin roeter. Alles leuchtet selbst.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D korn : filter_linear_mipmap, repeat_enable; // R = Koerner, G = grosse Flecken
uniform vec3 farbe : source_color = vec3(1.0, 0.8, 0.5);
uniform float weiss = 0.0; // 1 = nur eine helle Scheibe
varying mediump vec3 heiss;
varying mediump vec3 kuehl;
varying highp vec2 a;
varying highp vec2 b;
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float m = smoothstep(0.0, 0.85, max(dot(n, v), 0.0));
	heiss = mix(farbe * 0.95, mix(farbe, vec3(1.0), 0.5) * 1.15, m);
	kuehl = mix(farbe * farbe * farbe * 0.75, farbe * farbe * 1.05, m);
	heiss = mix(heiss, mix(farbe, vec3(1.0), 0.8) * 1.3, weiss);
	kuehl = mix(kuehl, mix(farbe, vec3(1.0), 0.8) * 1.3, weiss);
	float t = mod(spielzeit, 2000.0);
	a = UV * vec2(12.0, 6.0) + vec2(t * 0.004, 0.0);
	b = UV * vec2(3.0, 1.5) - vec2(t * 0.002, 0.0);
}
void fragment() {
	mediump float k = texture(korn, a).r * 0.55 + texture(korn, b).g * 0.75;
	ALBEDO = mix(kuehl, heiss, clamp(k, 0.0, 1.0));
}

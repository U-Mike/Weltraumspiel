shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Gewitter auf der Nachtseite: Jede Stelle zuckt ab und zu zwei- oder dreimal kurz auf. INSTANCE_CUSTOM = Abstand der Blitze in Sekunden, Versatz
#include "res://shader/licht.gdshaderinc"
varying mediump vec2 p;
varying mediump float hell;
void vertex() {
	highp float z = spielzeit / INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y;
	highp float runde = floor(z);
	float seit = (z - runde) * INSTANCE_CUSTOM.x; // Sekunden seit dem Blitz
	float wuerfel = fract(sin(runde * 12.9898 + INSTANCE_CUSTOM.y * 78.233) * 437.585);
	hell = exp(-seit * 16.0) + step(0.13, seit) * exp(-(seit - 0.13) * 20.0) * 0.8 + step(0.30, seit) * exp(-(seit - 0.30) * 11.0) * wuerfel;
	float nacht = 1.0 - smoothstep(-0.12, 0.02, dot(normalize(MODEL_MATRIX[1].xyz), sonne));
	hell *= nacht * (0.5 + 0.5 * wuerfel);
	p = VERTEX.xz;
	VERTEX *= (0.55 + 0.9 * wuerfel) * step(0.004, hell);
}
void fragment() {
	mediump float d = max(1.0 - dot(p, p), 0.0);
	ALBEDO = vec3(0.72, 0.82, 1.0) * (d * d * d * hell);
}

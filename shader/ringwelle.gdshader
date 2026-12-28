shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// Rand der Keeler-Luecke: Der kleine Mond Daphnis zieht das Ringmaterial zu Wellen hoch.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform float hoehe = 46.0;
varying vec3 welt;
varying mediump float hell;
varying mediump float da;

float welle(vec2 p) { // p: x = Abstand vom Rand, y = Weg entlang der Luecke ab dem Mond
	float a = p.y * 0.0262 + p.x * 0.012;
	return sin(a) * hoehe * smoothstep(0.0, 90.0, p.y) * exp(-p.y * 0.0016) * exp(-p.x * 0.011);
}

void vertex() {
	vec2 p = VERTEX.xz;
	float h = welle(p);
	float dx = (welle(p + vec2(2.0, 0.0)) - h) * 0.5;
	float dz = (welle(p + vec2(0.0, 2.0)) - h) * 0.5;
	VERTEX.y = h;
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * normalize(vec3(-dx, 1.0, -dz)));
	hell = 0.18 + 1.05 * max(dot(n, sonne), 0.0);
	da = smoothstep(170.0, 90.0, p.x) * smoothstep(0.0, 12.0, p.x) * smoothstep(1180.0, 800.0, p.y) * smoothstep(0.0, 60.0, p.y);
}

void fragment() {
	float g = texture(korn, welt.xz * 0.021 + welt.y * 0.01).g;
	float nah = smoothstep(14.0, 70.0, distance(CAMERA_POSITION_WORLD, welt));
	ALBEDO = vec3(0.80, 0.74, 0.66) * hell * (0.55 + 0.9 * g);
	ALPHA = da * nah * clamp(0.35 + g * 0.9, 0.0, 0.92);
}

shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, fog_disabled;
// Leuchtender Luftsaum ausserhalb der Planetenscheibe.
#include "res://shader/licht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.30, 0.60, 1.0);
uniform float schaerfe = 3.2; // je groesser die Huelle, desto kleiner
varying mediump vec3 n_welt;
varying mediump vec3 blick;

void vertex() {
	n_welt = mat3(MODEL_MATRIX) * NORMAL;
	blick = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(n_welt);
	float a = clamp(-dot(n, normalize(blick)) * schaerfe, 0.0, 1.0);
	ALBEDO = farbe * a * a * a * smoothstep(-0.25, 0.35, dot(n, sonne)) * 1.1;
}

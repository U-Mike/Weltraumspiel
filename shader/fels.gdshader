shader_type spatial;
render_mode unshaded;
// Asteroiden. Bei feld > 0 wird jeder Brocken rechnerisch um das Schiff herum gespiegelt,
// so entsteht ein endloses Feld. Dieselbe Rechnung steht in skripte/flug/felder.gd.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D oberflaeche : filter_linear_mipmap, repeat_enable;
uniform vec3 mitte;
uniform float feld = 0.0;
uniform vec4 frei = vec4(0.0); // Kugel ohne Asteroiden (Station)
uniform vec3 gluehen = vec3(0.0);
varying vec3 n_welt;
varying vec3 ton;

void vertex() {
	vec3 ort = MODEL_MATRIX[3].xyz;
	float sichtbar = 1.0;
	if (feld > 0.0) {
		vec3 rel = mod(ort - mitte + feld * 0.5, feld) - feld * 0.5;
		// Am Feldrand auf null schrumpfen, damit nichts aufploppt.
		sichtbar = smoothstep(feld * 0.5, feld * 0.40, length(rel)) * step(frei.w, distance(mitte + rel, frei.xyz));
		ort = mitte + rel;
	}
	vec3 a = normalize(INSTANCE_CUSTOM.xyz - 0.5);
	float w = spielzeit * (INSTANCE_CUSTOM.w - 0.5) * 1.1 + INSTANCE_CUSTOM.x * 6.28;
	float s = sin(w);
	float c = cos(w);
	vec3 p = VERTEX;
	p = p * c + cross(a, p) * s + a * dot(a, p) * (1.0 - c);
	vec3 n = NORMAL * c + cross(a, NORMAL) * s + a * dot(a, NORMAL) * (1.0 - c);
	n_welt = n;
	ton = COLOR.rgb * mix(vec3(0.50, 0.43, 0.37), vec3(0.40, 0.42, 0.46), INSTANCE_CUSTOM.y) * (0.75 + 0.55 * INSTANCE_CUSTOM.z);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(ort + p * length(MODEL_MATRIX[0].xyz) * sichtbar, 1.0);
}

void fragment() {
	float d = texture(oberflaeche, UV).g;
	vec3 f = ton * (0.25 + d * 1.5);
	ALBEDO = beleuchten(f, normalize(n_welt), 0.012) + gluehen * (0.3 + d);
}

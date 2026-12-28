shader_type spatial;
render_mode unshaded, fog_disabled;
// Viele kleine Brocken in einem Zug (MultiMesh). Bei feld > 0 wird jeder rechnerisch um das
// Schiff herum gespiegelt, so entsteht ein endloses Feld.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D oberflaeche : filter_linear_mipmap, repeat_enable;
uniform vec3 mitte;
uniform float feld = 0.0;
uniform float flach = 0.0; // 1 = Hoehe steht fest (Ringebene), nur seitlich endlos
uniform vec4 frei = vec4(0.0); // Kugel ohne Asteroiden (Station)
uniform vec3 gluehen = vec3(0.0);
varying mediump vec3 sonnig;
varying mediump vec3 grund;
varying mediump float s_;

void vertex() {
	vec3 ort = MODEL_MATRIX[3].xyz;
	float sichtbar = 1.0;
	if (feld > 0.0) {
		vec3 rel = mod(ort - mitte + feld * 0.5, feld) - feld * 0.5;
		rel.y = mix(rel.y, ort.y - mitte.y, flach);
		// Am Feldrand auf null schrumpfen, damit nichts aufploppt.
		sichtbar = smoothstep(feld * 0.5, feld * 0.40, length(rel)) * step(frei.w, distance(mitte + rel, frei.xyz));
		ort = mitte + rel;
	}
	vec3 a = normalize(INSTANCE_CUSTOM.xyz - 0.5);
	float w = spielzeit * (INSTANCE_CUSTOM.w - 0.5) * 1.1 + INSTANCE_CUSTOM.x * 6.28;
	vec3 n = drehen(NORMAL, a, w);
	vec3 hell;
	vec3 dunkel;
	fels_licht(COLOR.rgb, INSTANCE_CUSTOM.yz, n, hell, dunkel);
	dunkel += gluehen * 0.8;
	sonnig = hell;
	grund = dunkel;
	s_ = dot(n, sonne);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(ort + drehen(VERTEX, a, w) * length(MODEL_MATRIX[0].xyz) * sichtbar, 1.0);
}

void fragment() { ALBEDO = (sonnig * max(s_, 0.0) + grund) * (0.25 + 1.5 * texture(oberflaeche, UV).g); }

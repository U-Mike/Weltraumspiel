shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Sterne, die beim Warpflug zu langen Strichen werden. Jeder Strich ist ein Viereck laengs der Flugachse.
// INSTANCE_CUSTOM = Winkel, Abstand, Startplatz, Farbton. Die Achse ist -Z des Knotens.
#include "res://shader/licht.gdshaderinc"
uniform float lauf = 0.0;    // zurueckgelegter Weg, laeuft im Kreis 0 bis STRECKE
uniform float laenge = 60.0;
uniform float staerke = 1.0;
uniform float scheibe = 0.0; // So gross ist der Planet in der Mitte (Tangens). Vor ihm ziehen keine Striche vorbei.
const float STRECKE = 900.0;
varying mediump vec3 farbe;
void vertex() {
	float w = INSTANCE_CUSTOM.x * 6.2831853;
	float r = 9.0 + 95.0 * INSTANCE_CUSTOM.y;
	float z = mod(INSTANCE_CUSTOM.z * STRECKE + lauf, STRECKE) - 780.0;
	vec3 mitte = (MODEL_MATRIX * vec4(cos(w) * r, sin(w) * r, z + VERTEX.y * laenge, 1.0)).xyz;
	vec3 achse = normalize(MODEL_MATRIX[2].xyz);
	vec3 zu = CAMERA_POSITION_WORLD - mitte;
	vec3 quer = normalize(cross(achse, zu) + vec3(1e-4, 0.0, 0.0));
	float dick = 0.05 + length(zu) * 0.0016;
	farbe = mix(mix(vec3(0.45, 0.65, 1.0), vec3(1.0), INSTANCE_CUSTOM.w), vec3(0.75, 0.55, 1.0), step(0.86, INSTANCE_CUSTOM.w))
		* smoothstep(-780.0, -520.0, z) * smoothstep(120.0, 20.0, z) * staerke
		* step(scheibe * max(-z, 0.0), r - 2.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mitte + quer * VERTEX.x * dick * 2.0, 1.0);
}
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float k = (1.0 - p.x) * (1.0 - p.y);
	ALBEDO = farbe * k * (1.0 + (1.0 - p.x));
}

shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;
// Unendliches Feld: Jeder Brocken wird rechnerisch um das Schiff herum
// gespiegelt. Das kostet auf der CPU nichts.

uniform vec3 mitte;
uniform float feld = 240.0;
uniform vec3 farbe_a : source_color = vec3(0.46, 0.41, 0.36);
uniform vec3 farbe_b : source_color = vec3(0.24, 0.22, 0.22);
varying vec3 ton;

mat3 drehung(vec3 a, float w) {
	float s = sin(w);
	float c = cos(w);
	float k = 1.0 - c;
	return mat3(
		vec3(c + a.x * a.x * k, a.x * a.y * k + a.z * s, a.x * a.z * k - a.y * s),
		vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.y * a.z * k + a.x * s),
		vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k));
}

void vertex() {
	vec3 ort = MODEL_MATRIX[3].xyz;
	vec3 rel = mod(ort - mitte + feld * 0.5, feld) - feld * 0.5;
	// Am Feldrand auf null schrumpfen, damit nichts aufploppt.
	float sichtbar = smoothstep(feld * 0.5, feld * 0.40, length(rel));
	mat3 d = drehung(normalize(INSTANCE_CUSTOM.xyz - 0.5), TIME * (INSTANCE_CUSTOM.w - 0.5) * 0.8 + INSTANCE_CUSTOM.x * 6.28);
	float groesse = length(MODEL_MATRIX[0].xyz);
	vec3 welt = mitte + rel + d * (VERTEX * groesse) * sichtbar;
	VERTEX = (VIEW_MATRIX * vec4(welt, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (d * NORMAL));
	ton = mix(farbe_b, farbe_a, COLOR.r) * (0.75 + 0.5 * INSTANCE_CUSTOM.y);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	ALBEDO = ton;
	EMISSION = ton * 0.07;
}

shader_type spatial;
render_mode unshaded, fog_disabled;
// Eistunnel von innen. Das Schiff leuchtet die Waende an, in der Ferne glimmt das Eis blau.
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec3 eis : source_color = vec3(0.45, 0.75, 0.90);
uniform vec3 ferne : source_color = vec3(0.02, 0.16, 0.30);
uniform vec3 mitte;
varying mediump vec3 nah;
varying mediump vec3 glimm;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 z = mitte - w;
	float d = length(z);
	float l = max(dot(normalize(mat3(MODEL_MATRIX) * NORMAL), z / d), 0.0);
	nah = eis * COLOR.r * (0.35 + 0.65 * l) * 1.7 / (1.0 + d * d * 0.0011);
	// In Baendern schimmert Licht durch das Eis.
	glimm = ferne * (0.35 + 1.3 * COLOR.g) * smoothstep(420.0, 60.0, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	mediump float g = texture(korn, UV).g;
	mediump float k = texture(korn, UV * 0.27).g;
	ALBEDO = (nah + glimm) * (0.2 + 0.95 * g + 0.7 * k);
}

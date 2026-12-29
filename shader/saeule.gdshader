shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Lichtsaeule ueber einem Ziel oder dort, wo gleich ein Blitz einschlaegt.
uniform vec3 farbe : source_color = vec3(0.2, 1.0, 0.5);
uniform float staerke = 1.0;
varying mediump vec3 f;
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v.y = 0.0;
	float mitte = abs(dot(normalize(n * vec3(1.0, 0.0, 1.0)), normalize(v)));
	float weg = smoothstep(4.0, 40.0, length(v)); // Nah am Schiff verblasst sie.
	f = farbe * mitte * mitte * (1.0 - UV.y) * (1.0 - UV.y) * staerke * weg;
}
void fragment() { ALBEDO = f; }

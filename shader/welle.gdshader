shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Druckwelle beim Neuanfang: durchsichtige Kugel, nur am Rand sichtbar.
uniform float staerke = 1.0;
varying mediump vec3 n_welt;
varying mediump vec3 blick;
void vertex() {
	n_welt = mat3(MODEL_MATRIX) * NORMAL;
	blick = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float r = 1.0 - abs(dot(normalize(n_welt), normalize(blick)));
	ALBEDO = vec3(0.25, 0.75, 1.0) * (r * r * 0.9 + 0.05) * staerke;
}

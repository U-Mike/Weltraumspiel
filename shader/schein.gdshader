shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Runder Lichtschein, immer zur Kamera gedreht (Sonne, Triebwerke).
uniform vec3 farbe : source_color = vec3(1.0, 0.85, 0.6);
uniform float kern = 0.12;
uniform float staerke = 1.0;
void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * g, INV_VIEW_MATRIX[1] * g, INV_VIEW_MATRIX[2] * g, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float g = clamp(1.0 - r, 0.0, 1.0);
	float strahl = pow(clamp(1.0 - abs(p.y) * 14.0, 0.0, 1.0), 2.0) * g + pow(clamp(1.0 - abs(p.x) * 20.0, 0.0, 1.0), 2.0) * g * 0.5;
	ALBEDO = (farbe * (g * g * g * 0.6 + strahl * 0.25) + mix(farbe, vec3(1.0), 0.8) * smoothstep(kern + 0.03, kern, r) * 2.0) * staerke;
}

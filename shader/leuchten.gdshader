shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Runder Lichtschein, immer zur Kamera gedreht.

uniform vec3 farbe : source_color = vec3(1.0, 0.85, 0.6);
uniform float kern = 0.12;

void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * g, INV_VIEW_MATRIX[1] * g, INV_VIEW_MATRIX[2] * g, MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float schein = pow(clamp(1.0 - r, 0.0, 1.0), 3.0) * 0.55;
	float scheibe = smoothstep(kern + 0.02, kern, r) * 2.0;
	ALBEDO = farbe * (schein + scheibe);
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Runder Lichtschein, immer zur Kamera gedreht (Sonne, Triebwerke).
uniform vec3 farbe : source_color = vec3(1.0, 0.85, 0.6);
uniform float kern = 0.12;
uniform float staerke = 1.0;
uniform float strahlen = 1.0;
uniform float weiss = 0.8; // so weiss ist die Scheibe in der Mitte
uniform float hinter = 0.0; // so weit hinter seine Mitte rueckt der Schein, damit er nicht vor dem Koerper liegt
void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * g, INV_VIEW_MATRIX[1] * g, INV_VIEW_MATRIX[2] * g, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].xyz += normalize(MODELVIEW_MATRIX[3].xyz) * hinter * g;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float g = clamp(1.0 - r, 0.0, 1.0);
	vec2 q = clamp(1.0 - abs(p) * vec2(20.0, 14.0), 0.0, 1.0);
	float strahl = (q.y * q.y + q.x * q.x * 0.5) * g;
	ALBEDO = (farbe * (g * g * g * 0.6 + strahl * 0.25 * strahlen) + mix(farbe, vec3(1.0), weiss) * smoothstep(kern + 0.03, kern, r) * 2.0) * staerke;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Jeder Stern ist ein kleines Viereck mit fester Groesse auf dem Bild, so flimmert nichts.
uniform float groesse = 0.0055;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	p.xy += (UV * 2.0 - 1.0) * UV2.x * vec2(0.5625, 1.0) * p.w * groesse;
	POSITION = p;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float g = clamp(1.0 - r, 0.0, 1.0);
	ALBEDO = COLOR.rgb * COLOR.a * 2.0 * g * g;
}

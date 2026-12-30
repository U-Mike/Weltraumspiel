shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Ferne Planeten als leuchtende Punkte und die Striche von dort zu ihrem Namen.
// INSTANCE_CUSTOM = halbe Breite, halbe Hoehe, Verschiebung nach oben, Art (0 Punkt, 1 Strich). Masse in halben Bildhoehen.
uniform float ferne = 1.0;
varying mediump vec3 farbe;
varying mediump float strich;
void vertex() {
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	v.xy += (VERTEX.xy * 2.0 * INSTANCE_CUSTOM.xy + vec2(0.0, INSTANCE_CUSTOM.z)) * -v.z * 0.4663;
	POSITION = PROJECTION_MATRIX * v;
	farbe = COLOR.rgb * ferne;
	strich = INSTANCE_CUSTOM.w;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float g = clamp(1.0 - r, 0.0, 1.0);
	ALBEDO = farbe * mix(g * g * 0.8 + smoothstep(0.36, 0.26, r) * 1.6, 0.35, strich);
}

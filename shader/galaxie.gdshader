shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Die Milchstrasse von aussen, drei leuchtende Schichten uebereinander. COLOR.r = Leuchtkraft der Schicht.
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_disable;
varying mediump float licht;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 zu = CAMERA_POSITION_WORLD - w;
	float d = length(zu) / length(MODEL_MATRIX[0].xyz);
	// Genau von der Seite stuende hier ein greller Strich, und wer hindurchfliegt, saehe eine Wand.
	licht = COLOR.r * smoothstep(40.0, 700.0, d) * smoothstep(0.0, 0.22, abs(dot(normalize(MODEL_MATRIX[1].xyz), normalize(zu))));
}
void fragment() {
	vec3 t = texture(bild, UV).rgb;
	ALBEDO = t * (0.35 + 0.85 * max(t.r, t.b)) * licht;
}

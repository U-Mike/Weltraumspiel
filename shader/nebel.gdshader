shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled;
// Leuchtender Nebel: ein Foto auf raeumlich gewoelbten Schleiern. COLOR.r = Leuchtkraft, COLOR.g = Deckkraft (Staub vor hellem Himmel).
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_disable;
uniform float hell = 1.0;
varying mediump float licht;
varying mediump float deckt;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gross = length(MODEL_MATRIX[0].xyz);
	vec3 zu = CAMERA_POSITION_WORLD - w;
	float d = length(zu);
	// Wer hindurchfliegt, soll keine Wand sehen: Ganz nah und genau von der Seite wird der Schleier durchsichtig.
	float da = smoothstep(120.0, 900.0, d / gross) * smoothstep(0.02, 0.30, abs(dot(normalize(mat3(MODEL_MATRIX) * NORMAL), zu / d)));
	licht = COLOR.r * da * hell;
	deckt = COLOR.g * da;
}
void fragment() {
	vec4 t = texture(bild, UV);
	ALBEDO = t.rgb * licht;
	ALPHA = t.a * deckt;
}

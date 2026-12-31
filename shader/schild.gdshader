shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// Namen der Himmelskoerper, immer aufrecht und immer gleich gross im Bild. Alle in einem Durchgang.
// INSTANCE_CUSTOM = Nummer im Bild, Hoehe ueber dem Ort, Groesse, Deckkraft. Masse in halben Bildhoehen.
uniform sampler2D tafel : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D neue : source_color, filter_linear, repeat_disable; // Namen, die erst im Flug entstehen, ab Nummer 200
uniform float ferne = 1.0;
varying mediump vec4 farbe;
varying flat mediump float neu;
void vertex() {
	float nr = floor(INSTANCE_CUSTOM.x + 0.5);
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec2 weg = VERTEX.xy * vec2(0.5120, 0.1020) * INSTANCE_CUSTOM.z + vec2(0.0, INSTANCE_CUSTOM.y);
	v.xy += weg * -v.z * 0.4663; // Tangens des halben Sichtfelds
	POSITION = PROJECTION_MATRIX * v;
	neu = step(199.5, nr);
	UV = neu > 0.5 ? (vec2(mod(nr, 4.0), floor((nr - 200.0) * 0.25)) + UV) * vec2(0.25, 0.1992188) : (vec2(mod(nr, 4.0), floor(nr * 0.25)) + UV) * vec2(0.25, 0.0332031);
	farbe = vec4(COLOR.rgb, INSTANCE_CUSTOM.w * ferne);
}
void fragment() {
	vec4 t = neu > 0.5 ? texture(neue, UV) : texture(tafel, UV);
	ALBEDO = t.rgb * farbe.rgb;
	ALPHA = t.a * farbe.a;
}

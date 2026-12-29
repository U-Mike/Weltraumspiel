shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// Saturnringe auf der Karrierekarte: nur Farbe und Dichte nach dem Abstand von der Mitte.
uniform sampler2D ringe : source_color, filter_linear_mipmap, repeat_disable;
varying mediump vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	vec4 f = texture(ringe, vec2((length(p) - 1.20) / 1.15, 0.5));
	ALBEDO = f.rgb * 1.1;
	ALPHA = f.a;
}

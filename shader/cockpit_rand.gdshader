shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;
// Nur die Kaesten, durch die ein Umriss laeuft. Dort blendet das Bild weich ins Weltall ueber.
#include "res://shader/cockpit.gdshaderinc"
void fragment() {
	mediump vec4 f = texture(farbe, UV);
	ALBEDO = cockpit(UV, f.rgb);
	ALPHA = f.a;
}

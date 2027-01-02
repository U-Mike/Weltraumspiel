shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, cull_front;
// Himmel einer Welt mit Luft im freien Flug. Nachts wird er durchsichtig, dann scheinen die Sterne hindurch.
#include "res://shader/abend.gdshaderinc"
uniform float deckung = 1.0;
varying mediump vec3 f;
void vertex() { f = himmelston(normalize(VERTEX)); }
void fragment() {
	ALBEDO = f;
	ALPHA = deckung;
}

shader_type spatial;
render_mode unshaded, fog_disabled;
// Leuchtendes Tor oder schlichter Leuchtkoerper in einer Farbe.
#include "res://shader/licht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.2, 1.0, 0.4);
uniform float staerke = 1.0;
void fragment() { ALBEDO = farbe * staerke * (1.25 + 0.35 * sin(spielzeit * 6.0)); }

shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shader/cockpit.gdshaderinc"
void fragment() { ALBEDO = cockpit(UV, texture(farbe, UV).rgb); }

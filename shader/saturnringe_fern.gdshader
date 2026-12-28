shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// Der ferne Teil der Ringe, ohne Koernung und Loch: halb so viel Arbeit je Bildpunkt.
#include "res://shader/ringe.gdshaderinc"

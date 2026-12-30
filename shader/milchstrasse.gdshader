shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Muss die Tiefe schreiben: Sonst zeichnet Godot sie erst nach Sternen und Lichtern und verdeckt diese.
// Das Netz (werkzeuge/milchstrasse_bauen.gd) laesst schwarze Teile des Himmels weg, COLOR.r blendet zum Rand aus.
uniform sampler2D bild : source_color, filter_linear, repeat_enable;
uniform float staerke = 1.0;
varying mediump float hell;
void vertex() { hell = COLOR.r * 0.75 * staerke; }
void fragment() { ALBEDO = texture(bild, vec2(0.75 - UV.x, UV.y)).rgb * hell; }

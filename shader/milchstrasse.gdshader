shader_type spatial;
render_mode unshaded, cull_disabled;
// Muss die Tiefe schreiben: Sonst zeichnet Godot sie erst nach Sternen und Lichtern und verdeckt diese.
uniform sampler2D bild : source_color, filter_linear, repeat_enable;
void fragment() { ALBEDO = texture(bild, vec2(0.75 - UV.x, UV.y)).rgb * 0.75 + vec3(0.0015, 0.002, 0.004); }

shader_type canvas_item;
render_mode blend_add;
// Ein Stern auf dem Bildschirm "Umlaufbahnen": helle Scheibe mit Schein. Die Scheibe nimmt ein Viertel der Breite ein.
uniform vec3 farbe : source_color = vec3(1.0, 0.84, 0.62);
uniform float loch = 0.0; // 1 = Schwarzes Loch: nur ein leuchtender Ring
void fragment() {
	float r = length(UV * 2.0 - 1.0) * 4.0;
	float s = smoothstep(1.05, 0.93, r);
	float schein = max(1.0 - r / 4.0, 0.0);
	if (loch > 0.5) {
		float ring = smoothstep(0.92, 1.0, r) * max(1.0 - (r - 1.0) / 1.1, 0.0);
		COLOR = vec4(farbe * (ring * ring * 1.5), COLOR.a);
	} else
	COLOR = vec4(mix(farbe * (schein * schein * schein * 0.85), mix(farbe * 1.1, vec3(1.0), 0.75 - 0.55 * r * r), s), COLOR.a);
}

shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Zielzeichen im Raum: art 0 Fadenkreuz, 1 Zielrahmen, 2 Pfeil zum naechsten Ziel, 3 Zielmarke (Raute).
uniform int art = 0;
uniform vec4 farbe : source_color = vec4(0.5, 0.9, 1.0, 0.9);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 q = abs(p);
	float a = 0.0;
	if (art == 0) {
		float r = length(p);
		a = smoothstep(0.07, 0.03, abs(r - 0.62)) * step(0.30, min(q.x, q.y) + 0.12) + smoothstep(0.10, 0.05, r);
		a += smoothstep(0.045, 0.02, min(q.x, q.y)) * step(0.62, max(q.x, q.y)) * step(max(q.x, q.y), 0.95);
	} else if (art == 1) {
		float k = max(q.x, q.y);
		a = smoothstep(0.80, 0.84, k) * smoothstep(0.97, 0.93, k) * step(0.52, min(q.x, q.y));
	} else if (art == 3) {
		float r = q.x + q.y;
		a = smoothstep(0.70, 0.76, r) * smoothstep(0.96, 0.90, r) * step(0.16, min(q.x, q.y));
	} else {
		// Spitze nach oben (UV zaehlt nach unten), so dreht ihn flugwelt.gd zum Ziel.
		float d = q.x * 0.9 - p.y * 0.5;
		a = smoothstep(0.42, 0.36, d) * smoothstep(-0.02, 0.05, d) * step(-0.75, p.y);
	}
	ALBEDO = farbe.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * farbe.a;
}

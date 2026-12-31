shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
// Kleine Pfeile am Bildrand (randpfeile.gd). Die Spitze zeigt nach rechts, gedreht wird das ganze Viereck.
varying mediump vec4 farbe;
void vertex() { farbe = COLOR; }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = abs(p.y);
	// Abstand zum Rand eines Keils mit eingekerbtem Ende
	float d = max(dot(p - vec2(0.80, 0.0), vec2(0.447, 0.894)), dot(p - vec2(-0.28, 0.0), vec2(-0.894, -0.447)));
	float e = max(fwidth(d), 0.02);
	float innen = smoothstep(e, -e, d);
	float rand = smoothstep(e, -e, d - 0.13);
	ALBEDO = farbe.rgb * innen;
	ALPHA = farbe.a * mix(rand * 0.75, 1.0, innen);
}

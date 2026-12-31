shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Sterne hinter einem Schwarzen Loch. Sonst wie sterne.gdshader.
uniform float groesse = 0.0055;
// Beim Warp werden aus denselben Sternen Striche, die nach aussen vorbeiziehen. Masse in Sternabstaenden.
uniform vec3 achse = vec3(0.0, 0.0, -1.0); // Flugrichtung
uniform float lang = 0.0;
uniform float weg = 0.0;
uniform float hell = 1.0;
uniform vec4 loch = vec4(0.0, 0.0, -1.0, 0.0); // Richtung und Staerke (Ringwinkel zum Quadrat)
void vertex() {
	if (lang + weg > 0.0) {
		vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float r = distance(m, CAMERA_POSITION_WORLD);
		vec3 o = m - achse * r * (weg + lang * UV.x);
		vec3 zu = CAMERA_POSITION_WORLD - o;
		float d = length(zu);
		zu /= d;
		vec3 aussen = normalize(zu * dot(achse, zu) - achse + vec3(1e-4, 0.0, 0.0));
		float dick = groesse * UV2.x * d * 0.4663;
		o += (cross(aussen, zu) * (UV.y * 2.0 - 1.0) + aussen * (UV.x * 2.0 - 1.0)) * dick;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0);
	} else {
		vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
		// Das Schwarze Loch biegt das Licht: Sterne dahinter ruecken nach aussen auf einen Ring zu.
		vec3 hin = normalize(m);
		float nah = dot(hin, loch.xyz);
		vec3 quer = hin - loch.xyz * nah;
		float s = max(length(quer), 1e-4);
		float w = atan(s, nah);
		float neu = 0.5 * (w + sqrt(w * w + 4.0 * loch.w));
		m = (loch.xyz * cos(neu) + quer / s * sin(neu)) * length(m);
		vec4 p = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m + CAMERA_POSITION_WORLD, 1.0);
		p.xy += (UV * 2.0 - 1.0) * UV2.x * vec2(0.5625, 1.0) * p.w * groesse;
		POSITION = p;
	}
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float g = clamp(1.0 - r, 0.0, 1.0);
	ALBEDO = COLOR.rgb * COLOR.a * 2.0 * g * g * hell;
}

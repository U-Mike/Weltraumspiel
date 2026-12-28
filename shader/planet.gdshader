shader_type spatial;
render_mode unshaded;
// Planet mit Tag/Nacht-Grenze, Wolken und Atmosphaerensaum in einem Durchgang.

uniform sampler2D oberflaeche : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wolken : filter_linear_mipmap, repeat_enable;
uniform vec3 sonne = vec3(0.6, 0.3, 0.7);
uniform vec3 saum : source_color = vec3(0.30, 0.58, 1.0);
uniform float wolken_staerke = 1.0;
varying vec3 n_welt;

void vertex() {
	n_welt = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(n_welt);
	float licht = dot(n, normalize(sonne));
	float tag = smoothstep(-0.08, 0.35, licht);
	vec3 f = texture(oberflaeche, UV + vec2(TIME * 0.0006, 0.0)).rgb;
	float w = texture(wolken, UV + vec2(TIME * 0.0010, 0.0)).r * wolken_staerke;
	f = mix(f, vec3(0.95), w);
	float rand = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 luft = saum * pow(rand, 3.0) * 1.4 * smoothstep(-0.25, 0.3, licht);
	ALBEDO = f * (0.012 + tag * clamp(licht + 0.15, 0.0, 1.0)) + luft;
}

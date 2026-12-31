shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled;
// Schwarzes Loch mit Gasscheibe. Das Licht laeuft auf den Bahnen, die Einsteins Formeln vorgeben. Sie sind vorher ausgerechnet
// (werkzeuge/nebel_backen.py) und stecken in einem Bild. 1 Einheit = Schwarzschildradius = Radius des Lochs.
uniform sampler2D bahnen : filter_linear, repeat_disable;
uniform sampler2D gas : filter_linear_mipmap, repeat_disable;
uniform float zeit = 0.0;
const float AUSSEN = 6.5;
varying highp vec3 strahl;
varying flat highp vec3 zu; // vom Loch zur Kamera
varying flat highp float weit;
varying flat highp float dehnung;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	float g = length(m[0]);
	vec3 k = transpose(m) * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) / (g * g);
	weit = max(length(k), 6.8);
	zu = normalize(k);
	dehnung = weit / sqrt(1.0 - 1.0 / weit);
	// Das Viereck steht quer zum Blick und umschliesst eine Kugel um die ganze Scheibe.
	vec3 x = normalize(cross(abs(zu.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), zu));
	vec3 y = cross(zu, x);
	float h = AUSSEN * weit / sqrt(weit * weit - AUSSEN * AUSSEN);
	VERTEX = (x * VERTEX.x + y * VERTEX.y) * 2.0 * h;
	strahl = VERTEX - zu * weit;
}
// Licht der Scheibe, dort wo die Bahn sie kreuzt. p = Richtung vom Loch aus, u = 1 / Abstand
vec4 scheibe(vec3 p, highp float u) {
	float da = smoothstep(0.154, 0.200, u) * (1.0 - smoothstep(0.320, 0.345, u));
	float r = 1.0 / max(u, 0.05);
	vec2 q = p.xz * r / AUSSEN;
	float w = zeit;
	float s = sin(w);
	float c = cos(w);
	mediump float t = texture(gas, vec2(q.x * c - q.y * s, q.x * s + q.y * c) * 0.5 + 0.5).r;
	// Gas, das auf uns zukommt, leuchtet heller.
	float v = (zu.x * p.z - zu.z * p.x) * 0.62 * sqrt(u * 3.0);
	float f = 1.0 / (1.0 - v * 0.62);
	float heiss = u * 3.0;
	heiss = heiss * heiss;
	vec3 farbe = mix(vec3(0.95, 0.27, 0.05), vec3(1.0, 0.80, 0.52), clamp(heiss * f, 0.0, 1.0));
	float l = (0.25 + 1.0 * t) * (0.35 + 1.25 * heiss) * f * f * f;
	float a = da * (0.45 + 0.5 * t);
	return vec4(farbe * l * da, a);
}
void fragment() {
	highp vec3 d = normalize(strahl);
	highp float c = -dot(d, zu);
	highp vec3 quer = d + zu * c;
	highp float s = max(length(quer), 1e-5);
	quer /= s;
	highp float b = s * dehnung; // so weit ginge das Licht ohne Schwerkraft am Loch vorbei
	const float B0 = 2.598;
	highp float zeile = b < B0 ? 0.5 - 0.5 * sqrt(1.0 - b / B0) : 0.5 + 0.5 * sqrt((b - B0) / (12.0 - B0));
	highp float w0 = asin(min(s, 1.0));
	highp float w1 = atan(-zu.y, quer.y);
	w1 += w1 < 0.0 ? PI : 0.0;
	vec3 p1 = zu * cos(w1) + quer * sin(w1);
	highp float u1 = texture(bahnen, vec2((w1 + w0) / 8.0, zeile)).r;
	highp float u2 = texture(bahnen, vec2((w1 + w0 + PI) / 8.0, zeile)).r;
	vec4 vorn = scheibe(p1, u1);
	vec4 hinten = scheibe(-p1, u2);
	float schwarz = 1.0 - smoothstep(B0 - 0.05, B0 + 0.02, b);
	// Der schmale Ring aus Licht, das mehrmals um das Loch gelaufen ist
	float ring = exp(-abs(b - B0 - 0.03) * 26.0) * 0.9;
	vec3 farbe = hinten.rgb + vec3(1.0, 0.78, 0.50) * ring;
	ALBEDO = vorn.rgb + farbe * (1.0 - vorn.a);
	ALPHA = 1.0 - (1.0 - vorn.a) * (1.0 - max(hinten.a, schwarz));
}

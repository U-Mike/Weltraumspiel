shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Setzt das fertige Bild zusammen: 3D-Bild eines Auges und darueber die Bedienoberflaeche.
// Jede Bildhaelfte besteht aus Streifen (skripte/stereo.gd), jeder mit dieser Datei gezeichnet.

uniform sampler2D szene : filter_linear, repeat_disable;
uniform sampler2D oberflaeche : filter_linear, repeat_disable;
uniform vec2 schirm = vec2(1.0); // 1 / Bildgroesse
uniform vec2 teil = vec2(1.0, 0.0); // Zahl der Haelften, Nummer dieser Haelfte
uniform float versatz = 0.0; // Tiefe der Oberflaeche
uniform vec2 stimmung = vec2(0.0); // Randabdunklung, Sonnenblendung
uniform float schleier = 0.0; // 1 = alles schwarz
uniform bool kopfueber = false;
varying vec2 uv;

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy * schirm;
	uv = vec2(p.x * teil.x - teil.y, kopfueber ? 1.0 - p.y : p.y);
}

void fragment() {
	vec3 farbe = mix(vec3(0.010, 0.016, 0.040), vec3(0.020, 0.040, 0.085), uv.y);
#ifdef MIT_SZENE
	farbe = textureLod(szene, uv, 0.0).rgb;
	if (stimmung.x + stimmung.y > 0.0) {
		vec2 m = uv - 0.5;
		farbe = farbe * (1.0 - stimmung.x * smoothstep(0.06, 0.42, dot(m, m))) + vec3(1.0, 0.86, 0.66) * stimmung.y;
	}
#endif
#ifdef MIT_UI
	vec4 ui = textureLod(oberflaeche, vec2(uv.x + versatz, uv.y), 0.0);
	ui *= step(0.0, uv.x + versatz) * step(uv.x + versatz, 1.0);
	farbe = ui.rgb + farbe * (1.0 - ui.a);
#endif
	COLOR = vec4(farbe * (1.0 - schleier), 1.0);
}

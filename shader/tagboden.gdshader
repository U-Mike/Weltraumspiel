shader_type spatial;
render_mode unshaded, fog_disabled;
// Landschaft im freien Flug. Die Sonne wandert, und die Schatten wandern mit. Was sonst je Bildpunkt teuer waere, steht fertig in der
// Karte licht (werkzeuge/gelaende_backen.py): ab welchem Winkel die Sonne morgens (r) und abends (g) hierher scheint, und die Neigung (b, a).
#include "res://shader/abend.gdshaderinc"
uniform sampler2D grund : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D licht : filter_linear_mipmap, repeat_enable;
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec2 groesse = vec2(2560.0);
uniform vec3 mitte;
uniform float kruemmung = 0.00008;
uniform vec2 rand = vec2(950.0, 1250.0);
uniform vec2 dunst = vec2(1e6, 2e6);
uniform float dunstkraft = 1.0;
uniform vec3 ton = vec3(1.0);
uniform float kornmass = 41.0;
uniform float kornkraft = 1.0;
uniform vec2 bahn = vec2(0.0, 1.0);   // Cosinus und Sinus des Sonnenwinkels
uniform vec2 stand = vec2(1.0);       // Wurzel aus Winkel / 90 Grad, von morgens und von abends her gezaehlt
uniform vec3 sonnenschein = vec3(1.0);
uniform vec3 umgebung = vec3(0.1);
uniform float glut = 0.0;             // 1 = Lava, sie leuchtet von selbst
uniform float meer = 0.0;             // 1 = flacher Grund ist Wasser und spiegelt
varying highp vec2 uv1;
varying highp vec2 uv2;
varying mediump vec4 fern;
varying mediump vec4 spiegel;
varying mediump vec2 glitzer; // Lichtbahn der Sonne auf dem Wasser, und wie sehr sie in einzelne Funken zerfaellt

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uv1 = w.xz / groesse;
	uv2 = w.xz / kornmass;
	float d = distance(w.xz, mitte.xz);
	w.y -= d * d * kruemmung + 170.0 * smoothstep(rand.x, rand.y, d);
	vec3 v = normalize(w - CAMERA_POSITION_WORLD);
	fern = vec4(himmelston(normalize(vec3(v.x, max(v.y, -kimm) + 0.02, v.z))), smoothstep(dunst.x, dunst.y, d) * dunstkraft);
	spiegel = vec4(0.0);
	glitzer = vec2(0.0);
	if (meer > 0.0) {
		float nass = smoothstep(-59.3, -59.9, VERTEX.y);
		vec3 r = vec3(v.x, abs(v.y), v.z);
		spiegel = vec4(himmelston(r), nass * (0.10 + 0.75 * pow(1.0 - r.y, 4.0)));
		glitzer.y = 1.0 - smoothstep(60.0, 420.0, d);
		glitzer.x = nass * pow(max(dot(normalize(r.xz), normalize(sonne.xz)), 0.0), 60.0) * exp(-abs(r.y - sonne.y) * 4.0) * 1.6;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	mediump vec4 l = texture(licht, uv1);
	mediump float k = texture(korn, uv2).g;
	mediump vec3 f = texture(grund, uv1).rgb;
	f *= f;
	mediump vec3 eigen = vec3(1.0, 0.24, 0.03) * (glut * max(f.r - 1.52 * f.b, 0.0)); // Was roeter ist als der Fels, ist Lava.
	mediump float hell = max(dot(bahn, l.ba * 2.0 - 1.0), 0.0);
	mediump vec2 frei = clamp((stand - l.rg) * 12.0 + 0.5, 0.0, 1.0);
	// Karten und Bildschirm sind abgestuft (siehe wie_am_schirm), gerechnet wird mit echten Lichtmengen. Quadrat und Wurzel genuegen dafuer.
	f = sqrt(max(f - eigen, 0.0) * (sonnenschein * (hell * frei.x * frei.y) + umgebung) + eigen);
	f *= ton * (1.0 + kornkraft * (k * 1.5 - 0.75));
	f = mix(f, spiegel.rgb, spiegel.a) + sonnenschein * (glitzer.x * mix(0.30, smoothstep(0.35, 0.9, k), glitzer.y));
	ALBEDO = mix(f, fern.rgb, fern.a);
}

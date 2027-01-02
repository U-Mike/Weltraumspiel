// Farbe des Himmels in eine Richtung, fuer den Himmel selbst, den Dunst ueber der Landschaft und das Spiegeln im Meer.
// Die Farben stellt skripte/flug/tageszeit.gd nach dem Stand der Sonne ein.
#include "res://shader/licht.gdshaderinc"
uniform vec3 horizont : source_color = vec3(0.0);
uniform vec3 zenit : source_color = vec3(0.0);
uniform vec3 unten : source_color = vec3(0.0);
uniform vec3 schein : source_color = vec3(0.0);    // heller um die Sonne herum
uniform vec3 abendrot : source_color = vec3(0.0);  // Streifen am Horizont auf der Seite der Sonne
uniform vec3 gegenrot : source_color = vec3(0.0);  // zarter Streifen gegenueber
uniform float rotkraft = 0.0;
uniform float kimm = 0.0; // so viel tiefer als waagerecht sieht man das Ende des Bodens
uniform vec2 sonnenseite = vec2(0.0, -1.0);

vec3 himmelston(vec3 r) {
	float y = r.y + kimm;
	vec3 f = mix(horizont, zenit, smoothstep(0.02, 0.62, y));
	f = mix(f, unten, smoothstep(0.0, -0.25, y));
	float hin = dot(r.xz, sonnenseite) / max(length(r.xz), 0.001) * 0.5 + 0.5;
	float band = exp(-abs(y - 0.02) * 6.5);
	f = mix(f, mix(gegenrot, abendrot, smoothstep(0.25, 0.95, hin)), rotkraft * band * mix(0.45, 1.0, hin * hin * hin));
	float s = max(dot(r, sonne), 0.0);
	return f + schein * (s * s * s * s * 0.35 + pow(s, 40.0) * 0.6);
}

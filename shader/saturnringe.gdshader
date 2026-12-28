shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Saturns Ringe als flache Scheibe. Farbe und Dichte stammen aus einem Schwenk der Sonde Cassini.
// Nahe am Schiff wird die Scheibe durchsichtig, dort uebernehmen echte Eisbrocken.
// Die Scheibe fuellt oft das halbe Bild. Darum rechnet fast alles der Eckpunkt: Auf jedem Feld des Netzes
// (zwei parallele Kanten) aendern sich Abstand, Schattenlage und Koernung geradlinig.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D ringe : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform float nah = 210.0;
uniform vec4 spalt = vec4(0.0, -1.0, 0.0, 1.0); // Luecke: Mitte x, halbe Breite, Mitte z, halbe Laenge
varying float bahn;    // Lage zwischen Innen- und Aussenrand
varying vec4 schatten; // Abstand von der Schattenachse, dazu die Lage laengs der Sonnenrichtung
varying vec2 koernung;
varying vec3 blick;
varying vec2 luecke;

void vertex() {
	bahn = (length(VERTEX.xz) - 1.20) / 1.15;
	float d = dot(VERTEX, sonne);
	schatten = vec4(VERTEX - sonne * d, d);
	vec3 welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Feine Streifen laengs der Umlaufbahn, quer dazu eng: So ziehen sie beim Fliegen sichtbar vorbei.
	vec2 hin = normalize(VERTEX.xz);
	koernung = vec2(dot(welt.xz, hin) * 0.016, dot(welt.xz, vec2(-hin.y, hin.x)) * 0.0022);
	blick = CAMERA_POSITION_WORLD - welt;
	luecke = (welt.xz - spalt.xz) / spalt.yw;
}

void fragment() {
	vec4 c = texture(ringe, vec2(bahn, 0.5));
	// Schatten des Planeten: hinter ihm, innerhalb der Saeule in Sonnenrichtung.
	float licht = max(step(0.0, schatten.w), smoothstep(0.922, 0.980, dot(schatten.xyz, schatten.xyz)));
	float weit = dot(blick, blick); // Quadrat des Abstands, spart die Wurzel
	float g = (texture(korn, koernung).g - 0.5) * 1.3;
	c.a *= smoothstep(nah * nah * 0.09, nah * nah, weit) * (1.0 + g * clamp(1.05 - weit * 4.6e-7, 0.0, 1.0));
	if (spalt.y > 0.0) {
		vec2 s = abs(luecke);
		c.a *= max(smoothstep(0.96, 1.04, s.x), smoothstep(0.8, 1.0, s.y));
	}
	// Von unten sieht man die Schattenseite: Dichtes ist dunkel, Duennes leuchtet durch.
	float seite = blick.y > 0.0 ? 0.92 : 0.85 - 0.75 * c.a;
	ALBEDO = c.rgb * (licht * seite + 0.012);
	ALPHA = min(c.a, 1.0);
}

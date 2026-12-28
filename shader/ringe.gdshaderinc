// Saturns Ringe als flache Scheibe. Farbe und Dichte stammen aus einem Schwenk der Sonde Cassini.
// Mit NAH: der Teil um das Schiff. Er bekommt Koernung und wird ganz nah durchsichtig, dort uebernehmen Eisbrocken.
// Die Scheibe fuellt oft das halbe Bild. Darum rechnet fast alles der Eckpunkt: Auf jedem Feld des Netzes
// aendern sich Abstand, Schattenlage und Koernung praktisch geradlinig.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D ringe : source_color, filter_linear_mipmap, repeat_disable;
#ifdef NAH
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform float nah = 230.0;
uniform vec4 spalt = vec4(0.0, -1.0, 0.0, 1.0); // Luecke: Mitte x, halbe Breite, Mitte z, halbe Laenge
varying vec3 bahn_korn; // Lage zwischen Innen- und Aussenrand, dazu die Koernung
varying mediump vec3 blick; // in Einheiten von nah
varying mediump vec2 luecke;
#else
varying float bahn;
#endif
varying mediump vec4 schatten; // Abstand von der Schattenachse, dazu die Lage laengs der Sonnenrichtung
varying mediump float unten; // 1 = Blick auf die Schattenseite

void vertex() {
	vec3 welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	unten = step(CAMERA_POSITION_WORLD.y, welt.y);
#ifdef NAH
	// Ganz nah ist die Scheibe unsichtbar. Dort bekommt das Netz ein rundes Loch, statt Unsichtbares zu rechnen:
	// Ecken im Kreis unter der Kamera rutschen auf seinen Rand.
	vec3 weg = welt - CAMERA_POSITION_WORLD;
	float loch2 = nah * nah * 0.25 - weg.y * weg.y;
	float l = max(length(weg.xz), 0.01);
	if (loch2 > 0.0 && l * l < loch2) {
		welt.xz = CAMERA_POSITION_WORLD.xz + weg.xz / l * sqrt(loch2);
		VERTEX.xz = (welt.xz - MODEL_MATRIX[3].xz) / MODEL_MATRIX[0].x;
	}
	// Feine Streifen laengs der Umlaufbahn, quer dazu eng: So ziehen sie beim Fliegen sichtbar vorbei.
	vec2 hin = normalize(VERTEX.xz);
	bahn_korn = vec3((length(VERTEX.xz) - 1.20) / 1.15, dot(welt.xz, hin) * 0.016, dot(welt.xz, vec2(-hin.y, hin.x)) * 0.0022);
	blick = (CAMERA_POSITION_WORLD - welt) / nah;
	luecke = (welt.xz - spalt.xz) / spalt.yw;
#else
	bahn = (length(VERTEX.xz) - 1.20) / 1.15;
#endif
	float d = dot(VERTEX, sonne);
	schatten = vec4(VERTEX - sonne * d, d);
}

void fragment() {
#ifdef NAH
	vec4 c = texture(ringe, vec2(bahn_korn.x, 0.5));
	float weit = dot(blick, blick); // Quadrat des Abstands, spart die Wurzel
	float g = (texture(korn, bahn_korn.yz).g - 0.5) * 1.3;
	c.a *= smoothstep(0.25, 1.0, weit) * (1.0 + g * clamp(1.05 - weit * 0.066, 0.0, 1.0));
	if (spalt.y > 0.0) {
		vec2 s = abs(luecke);
		c.a *= max(smoothstep(0.96, 1.04, s.x), smoothstep(0.8, 1.0, s.y));
	}
#else
	vec4 c = texture(ringe, vec2(bahn, 0.5));
#endif
	// Schatten des Planeten: hinter ihm, innerhalb der Saeule in Sonnenrichtung.
	float licht = max(step(0.0, schatten.w), smoothstep(0.922, 0.980, dot(schatten.xyz, schatten.xyz)));
	// Von unten sieht man die Schattenseite: Dichtes ist dunkel, Duennes leuchtet durch.
	float seite = mix(0.92, 0.85 - 0.75 * c.a, unten);
	ALBEDO = c.rgb * (licht * seite + 0.012);
	ALPHA = min(c.a, 1.0);
}

// Gemeinsame Beleuchtung: eine Sonne, Erdschein als Aufhellung. Bewusst ohne Godots
// Lichtsystem, das spart auf dem schwachen Grafikchip viel Rechenzeit.
global uniform vec3 sonne;      // Richtung zur Sonne
global uniform vec3 erdschein;  // Richtung zum Planeten
global uniform float spielzeit;
global uniform vec3 scheinfarbe;  // Licht, das der Planet zurueckwirft
global uniform vec3 stein_a;      // Farben der Brocken: Fels an der Erde, Eis am Saturn
global uniform vec3 stein_b;
global uniform vec3 sonnenlicht;  // Farbe des Sterns, meist unsere Sonne

// Planeten drehen sich nach Osten. umlauf = Umdrehungen je Sekunde, unter 0 = andersherum. Verschoben wird nur die Karte:
// Licht, Luftsaum und Ringe bleiben stehen, und es kostet je Bildpunkt nichts. Im freien Flug laeuft die Zeit verschieden schnell,
// dort ist umlauf 0 und das Spiel setzt drehung selbst (0 bis 1, siehe drehen in himmel.gd).
vec2 gedreht(highp vec2 uv, highp float umlauf, highp float drehung) {
	return vec2(uv.x - fract(spielzeit * umlauf) - drehung, uv.y);
}

// Ein Mond im Schatten seines Planeten. finster: Abstand des Monds von der Schattenachse und Radius des Kernschattens in Mondradien, w = 0: kein Schatten.
vec3 verfinstern(vec3 n, vec4 finster, float aussen, vec3 rest) {
	if (finster.w <= 0.0) return vec3(1.0);
	float d = length(n - sonne * dot(n, sonne) + finster.xyz);
	return mix(rest, vec3(1.0), smoothstep(finster.w * 0.97, aussen, d));
}

// Farben und Karten sind hier schon so abgestuft wie auf dem Bildschirm. Echte Lichtmengen muessen erst umgerechnet werden,
// danach darf man sie mit der Karte malnehmen.
vec3 wie_am_schirm(vec3 menge) { return pow(max(menge, vec3(0.0)), vec3(1.0 / 2.2)); }

vec3 beleuchten(vec3 farbe, vec3 n, float streu) {
	float s = max(dot(n, sonne), 0.0);
	float e = max(dot(n, erdschein) * 0.6 + 0.4, 0.0);
	return farbe * (sonnenlicht * s + scheinfarbe * e + streu);
}

vec3 drehen(vec3 p, vec3 achse, float w) {
	float s = sin(w);
	float c = cos(w);
	return p * c + cross(achse, p) * s + achse * dot(achse, p) * (1.0 - c);
}

// Teilt das Licht auf: Anteil der Sonne und Grundhelligkeit. Je Eckpunkt gerechnet, das ist
// viel billiger als je Bildpunkt. Nur die Schattengrenze bleibt im Bildpunkt scharf.
void fels_licht(vec3 farbe, vec2 zufall, vec3 n, out vec3 sonnig, out vec3 grund) {
	vec3 ton = farbe * mix(stein_a, stein_b, zufall.x) * (0.75 + 0.55 * zufall.y);
	sonnig = ton * sonnenlicht;
	grund = ton * (scheinfarbe * max(dot(n, erdschein) * 0.6 + 0.4, 0.0) + 0.012);
}

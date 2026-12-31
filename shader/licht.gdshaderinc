// Gemeinsame Beleuchtung: eine Sonne, Erdschein als Aufhellung. Bewusst ohne Godots
// Lichtsystem, das spart auf dem schwachen Grafikchip viel Rechenzeit.
global uniform vec3 sonne;      // Richtung zur Sonne
global uniform vec3 erdschein;  // Richtung zum Planeten
global uniform float spielzeit;
global uniform vec3 scheinfarbe;  // Licht, das der Planet zurueckwirft
global uniform vec3 stein_a;      // Farben der Brocken: Fels an der Erde, Eis am Saturn
global uniform vec3 stein_b;
global uniform vec3 sonnenlicht;  // Farbe des Sterns, meist unsere Sonne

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

// Gemeinsame Beleuchtung: eine Sonne, Erdschein als Aufhellung. Bewusst ohne Godots
// Lichtsystem, das spart auf dem schwachen Grafikchip viel Rechenzeit.
global uniform vec3 sonne;      // Richtung zur Sonne
global uniform vec3 erdschein;  // Richtung zum Planeten
global uniform float spielzeit;

vec3 beleuchten(vec3 farbe, vec3 n, float streu) {
	float s = max(dot(n, sonne), 0.0);
	float e = max(dot(n, erdschein) * 0.6 + 0.4, 0.0);
	return farbe * (vec3(1.45, 1.36, 1.24) * s + vec3(0.11, 0.17, 0.27) * e + streu);
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Kurzlebige Lichter (Laser, Blitze). Bewegung und Alter rechnet der Grafikchip:
// INSTANCE_CUSTOM = Startzeit, Dauer, Art (0 Laser, 1 Blitz), Tempo.
#include "res://shader/licht.gdshaderinc"
varying mediump float alter;
varying mediump float art;
void vertex() {
	alter = (spielzeit - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001);
	art = INSTANCE_CUSTOM.z;
	float lebt = step(0.0, alter) * step(alter, 1.0);
	if (art < 0.5) {
		// Laser: langes Viereck, um die Flugachse zur Kamera gedreht.
		vec3 vorn = normalize(MODEL_MATRIX[2].xyz);
		vec3 o = MODEL_MATRIX[3].xyz + vorn * (spielzeit - INSTANCE_CUSTOM.x) * INSTANCE_CUSTOM.w;
		vec3 quer = normalize(cross(vorn, CAMERA_POSITION_WORLD - o));
		VERTEX = o + (quer * VERTEX.x * 0.55 + vorn * VERTEX.y * 7.0) * lebt;
	} else {
		float g = length(MODEL_MATRIX[0].xyz) * (0.35 + 0.65 * sqrt(clamp(alter, 0.0, 1.0)));
		VERTEX = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * 2.0 * g * lebt;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float g = clamp(1.0 - length(p), 0.0, 1.0);
	float aus = 1.0 - alter;
	float laser = pow(clamp(1.0 - abs(p.x), 0.0, 1.0), 2.0) * clamp(1.0 - abs(p.y), 0.0, 1.0);
	ALBEDO = art < 0.5 ? COLOR.rgb * laser * 2.0 + vec3(laser * laser * laser) : (COLOR.rgb * g * g + vec3(g * g * g * g)) * aus * aus * 2.2;
}

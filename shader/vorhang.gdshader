shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Polarlicht: ein wehender Vorhang aus Licht. Netz: senkrechte Flaeche mit vielen Spalten.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec3 unten : source_color = vec3(0.15, 1.0, 0.55);
uniform vec3 oben : source_color = vec3(0.45, 0.20, 1.0);
uniform float staerke = 1.0;
varying mediump vec3 f;
void vertex() {
	float w = UV.x * 9.0 + spielzeit * 0.35;
	VERTEX.z += (sin(w) + 0.5 * sin(w * 2.3 + 1.0)) * 0.10;
	float h = 1.0 - UV.y;
	float rand = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float weg = smoothstep(30.0, 140.0, distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz));
	f = mix(unten, oben, smoothstep(0.1, 0.8, h)) * rand * weg * smoothstep(0.0, 0.08, h) * (1.0 - h) * (1.0 - h) * staerke;
}
void fragment() {
	mediump float g = texture(korn, vec2(UV.x * 1.7 + spielzeit * 0.012, UV.y * 0.06 + spielzeit * 0.004)).g;
	ALBEDO = f * (0.1 + 2.2 * g * g);
}

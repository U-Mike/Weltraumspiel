shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shader/licht.gdshaderinc"
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable;
uniform float hell = 1.9;
uniform float nacht = 0.012; // Resthelligkeit der Nachtseite
varying mediump vec3 n_welt;
void vertex() { n_welt = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	float s = dot(normalize(n_welt), sonne);
	ALBEDO = texture(bild, UV).rgb * (hell * smoothstep(-0.03, 0.5, s) + nacht);
}

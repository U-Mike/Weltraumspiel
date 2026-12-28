shader_type spatial;
render_mode unshaded;
#include "res://shader/licht.gdshaderinc"
uniform sampler2D bild : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 n_welt;
void vertex() { n_welt = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	float s = dot(normalize(n_welt), sonne);
	ALBEDO = texture(bild, UV).rgb * (1.9 * smoothstep(-0.03, 0.5, s) + 0.012);
}

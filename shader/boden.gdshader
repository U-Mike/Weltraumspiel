shader_type spatial;
render_mode unshaded, fog_disabled;
// Landschaft. Licht und Schatten stecken fertig in der Karte (werkzeuge/gelaende_backen.py).
// Mit der Entfernung sinkt der Boden wie auf einer kleinen Kugel ab, so entsteht ein echter Horizont.
uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec2 groesse = vec2(2560.0);
uniform vec2 treiben = vec2(0.0);
uniform vec3 mitte;
uniform float kruemmung = 0.00008;
uniform vec2 rand = vec2(950.0, 1250.0);
uniform vec2 dunst = vec2(1e6, 2e6);
uniform vec3 dunstfarbe : source_color = vec3(0.0);
uniform vec3 ton = vec3(1.0); // faerbt die Karte um, fuer Monde ohne eigene Landschaft
uniform float kornmass = 41.0;
uniform float kornkraft = 1.0;
varying highp vec2 uv1;
varying highp vec2 uv2;
varying mediump float d_;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uv1 = (w.xz + treiben) / groesse;
	uv2 = w.xz / kornmass;
	float d = distance(w.xz, mitte.xz);
	w.y -= d * d * kruemmung + 170.0 * smoothstep(rand.x, rand.y, d);
	d_ = smoothstep(dunst.x, dunst.y, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	mediump vec3 f = texture(karte, uv1).rgb * ton * (1.0 + kornkraft * (texture(korn, uv2).g * 1.5 - 0.75));
	ALBEDO = mix(f, dunstfarbe, d_);
}

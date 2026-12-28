shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Setzt das fertige Bild in einem einzigen Durchgang zusammen:
// 3D-Bild je Auge und darueber die Bedienoberflaeche.

uniform sampler2D auge_links : filter_linear, repeat_disable;
uniform sampler2D auge_rechts : filter_linear, repeat_disable;
uniform sampler2D oberflaeche : filter_linear, repeat_disable;
uniform bool stereo = false;
uniform bool szene = false;
uniform bool tauschen = false;
// Tiefe der Oberflaeche als Anteil der Bildbreite, positiv = hinter der Bildebene.
uniform float ui_tiefe = 0.0;

void fragment() {
	vec2 uv = UV;
	float auge = 0.0;
	if (stereo) {
		auge = step(0.5, uv.x);
		uv.x = uv.x * 2.0 - auge;
		if (tauschen) {
			auge = 1.0 - auge;
		}
	}
	vec3 farbe = mix(vec3(0.010, 0.016, 0.040), vec3(0.020, 0.040, 0.085), uv.y);
	if (szene) {
		if (auge > 0.5) {
			farbe = textureLod(auge_rechts, uv, 0.0).rgb;
		} else {
			farbe = textureLod(auge_links, uv, 0.0).rgb;
		}
	}
	vec2 ui_uv = uv;
	if (stereo) {
		ui_uv.x += (0.5 - auge) * ui_tiefe;
	}
	vec4 ui = textureLod(oberflaeche, ui_uv, 0.0);
	ui *= step(0.0, ui_uv.x) * step(ui_uv.x, 1.0);
	COLOR = vec4(ui.rgb + farbe * (1.0 - ui.a), 1.0);
}

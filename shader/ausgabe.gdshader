shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Setzt das fertige Bild in einem einzigen Durchgang zusammen:
// 3D-Bild je Auge und darueber die Bedienoberflaeche.

uniform sampler2D auge_links : filter_linear, repeat_disable;
uniform sampler2D auge_rechts : filter_linear, repeat_disable;
uniform sampler2D oberflaeche : filter_linear, repeat_disable;
// x = zwei Bildhaelften, y = 3D-Szene zeigen, z = Augen tauschen (je 0 oder 1),
// w = Tiefe der Oberflaeche als Anteil der Bildbreite, positiv = hinter der Bildebene.
uniform vec4 modus = vec4(0.0);
uniform vec2 stimmung = vec2(0.0); // Randabdunklung, Sonnenblendung

uniform bool kopfueber = false;

void vertex() {
	if (kopfueber) {
		UV.y = 1.0 - UV.y;
	}
}

void fragment() {
	vec2 uv = UV;
	float auge = 0.0;
	if (modus.x > 0.5) {
		auge = step(0.5, uv.x);
		uv.x = uv.x * 2.0 - auge;
		if (modus.z > 0.5) {
			auge = 1.0 - auge;
		}
	}
	vec3 farbe = mix(vec3(0.010, 0.016, 0.040), vec3(0.020, 0.040, 0.085), uv.y);
	if (modus.y > 0.5) {
		if (auge > 0.5) {
			farbe = textureLod(auge_rechts, uv, 0.0).rgb;
		} else {
			farbe = textureLod(auge_links, uv, 0.0).rgb;
		}
		vec2 m = uv - 0.5;
		farbe = farbe * (1.0 - stimmung.x * smoothstep(0.06, 0.42, dot(m, m))) + vec3(1.0, 0.86, 0.66) * stimmung.y;
	}
	vec2 ui_uv = uv;
	if (modus.x > 0.5) {
		ui_uv.x += (0.5 - auge) * modus.w;
	}
	vec4 ui = textureLod(oberflaeche, ui_uv, 0.0);
	ui *= step(0.0, ui_uv.x) * step(ui_uv.x, 1.0);
	COLOR = vec4(ui.rgb + farbe * (1.0 - ui.a), 1.0);
}

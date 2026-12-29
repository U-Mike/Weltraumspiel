// Wand des Riesensturms am Neptun: ein drehender Zylinder aus Wolkenstreifen, der sich nach oben oeffnet.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D korn : filter_linear_mipmap, repeat_enable;
uniform vec3 dunkel : source_color = vec3(0.05, 0.11, 0.36);
uniform vec3 hell : source_color = vec3(0.50, 0.70, 0.98);
uniform vec3 dunst : source_color = vec3(0.20, 0.38, 0.76);
uniform float staerke = 1.0;
uniform float blitz = 0.0;
varying mediump float a_;
varying mediump float licht_;
varying mediump float weg;
varying vec2 muster;
void vertex() {
	float h = VERTEX.y + 0.5;
	float w = UV.x * 6.2831853;
	float beule = 1.0 + 0.05 * sin(w * 3.0 + h * 5.0 - spielzeit * 0.5) + 0.03 * sin(w * 7.0 - h * 9.0 - spielzeit * 0.8);
	VERTEX.xz *= beule * (1.0 + 0.45 * h * h);
	vec3 wo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	licht_ = 0.55 + 0.45 * dot(n, sonne) + 0.25 * (beule - 1.0) * 10.0;
	weg = smoothstep(500.0, 2300.0, distance(CAMERA_POSITION_WORLD, wo)) * 0.75;
	// Am Rand laeuft die Wand weich aus, sonst saehe sie wie Fels aus.
	float rand = abs(dot(n, normalize(CAMERA_POSITION_WORLD - wo)));
	a_ = smoothstep(1.0, 0.45, h) * smoothstep(0.0, 0.12, h) * smoothstep(0.02, 0.40, rand) * staerke;
	// Die Streifen laufen schraeg nach oben um den Sturm herum.
	muster = vec2(UV.x * 2.0 + h * 0.5 + spielzeit * 0.022, h * 2.6 - UV.x * 1.0);
}
void fragment() {
	mediump float g = textureLod(korn, muster, 1.5).g;
	mediump float k = textureLod(korn, muster * vec2(0.5, 0.6) + vec2(spielzeit * 0.014, 0.3), 2.0).g;
	mediump float s = smoothstep(0.20, 0.85, g * 0.5 + k * 0.6);
	ALBEDO = mix(mix(dunkel, hell, s * clamp(licht_, 0.15, 1.1)) + hell * blitz * s, dunst, weg);
	ALPHA = a_ * (0.80 + 0.20 * s);
}

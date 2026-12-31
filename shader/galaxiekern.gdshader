shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Der dicke Bauch in der Mitte der Milchstrasse, immer zur Kamera gedreht. Von der Seite gesehen ist er flacher als von oben.
varying mediump float flach;
varying mediump float da;
void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	vec3 zu = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 n = normalize(MODEL_MATRIX[1].xyz);
	vec3 z = normalize(zu);
	flach = mix(0.55, 1.0, abs(dot(n, z)));
	vec3 y = normalize(n - z * dot(n, z) + vec3(1e-4, 0.0, 0.0));
	vec3 x = cross(y, z);
	da = smoothstep(0.15, 1.2, length(zu) / g);
	vec3 o = MODEL_MATRIX[3].xyz + (x * VERTEX.x + y * VERTEX.y * flach) * g;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float g = clamp(1.0 - r, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.84, 0.58) * (g * g * g * 0.42 + pow(g, 9.0) * 0.6) * da;
}

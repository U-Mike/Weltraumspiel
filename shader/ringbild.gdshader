shader_type canvas_item;
// Die Ringe des Saturn auf dem Bildschirm "Umlaufbahnen". Liegt ueber der Kugel und laesst frei, was hinter ihr ist.
uniform sampler2D ringe : source_color, filter_linear_mipmap;
uniform vec3 achse = vec3(0.0, 1.0, 0.0);
uniform vec3 licht;
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(2.35, -2.35);
	float tief = (achse.z < 0.0 ? -1.0 : 1.0) * max(abs(achse.z), 0.12);
	vec3 q = vec3(p, -(achse.x * p.x + achse.y * p.y) / tief);
	float r = length(q);
	vec4 f = textureLod(ringe, vec2((r - 1.20) / 1.15, 0.5), 3.0);
	float vorn = dot(q, licht);
	float schatten = vorn < 0.0 ? smoothstep(0.94, 1.02, length(q - licht * vorn)) : 1.0;
	float da = step(1.20, r) * step(r, 2.35) * (q.z < 0.0 ? smoothstep(0.98, 1.0, length(p)) : 1.0);
	COLOR = vec4(f.rgb * (0.12 + 0.95 * schatten), f.a * da * COLOR.a);
}

// Mlha na konci mapy: bílá, lehce průhledná a pomalu se převaluje. Za ní vznikne další kus krajiny.
shader_type canvas_item;

uniform sampler2D clouds : repeat_enable, filter_linear;
// Velikost masky v polích.
uniform vec2 cells;

void fragment() {
	vec2 at = UV * cells;
	float a = texture(clouds, at / 24.0 + vec2(TIME * 0.0060, TIME * 0.0022)).r;
	float b = texture(clouds, at / 10.0 - vec2(TIME * 0.0125, TIME * 0.0041)).r;
	// Okraj se vlní, ať není hranatý.
	float mask = texture(TEXTURE, UV + (vec2(a, b) - 0.5) * 1.5 / cells).a;
	float thick = smoothstep(0.3, 0.72, a * 0.6 + b * 0.4);
	COLOR = vec4(mix(vec3(0.76, 0.80, 0.84), vec3(0.97, 0.98, 0.99), thick), mask * mix(0.68, 0.90, thick));
}

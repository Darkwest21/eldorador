// Mlha na konci mapy: bílá, lehce průhledná a pomalu se převaluje. Za ní vznikne další kus krajiny.
shader_type canvas_item;

uniform sampler2D clouds : repeat_enable, filter_linear;
// Velikost masky v polích.
uniform vec2 cells;
// Maska před rozšířením mapy, do nové se pomalu prolne.
uniform sampler2D before : repeat_disable, filter_linear;
uniform vec2 before_cells = vec2(1.0);
uniform vec2 shift;
uniform float blend = 1.0;

void fragment() {
	vec2 at = UV * cells;
	float a = texture(clouds, at / 24.0 + vec2(TIME * 0.0060, TIME * 0.0022)).r;
	float b = texture(clouds, at / 10.0 - vec2(TIME * 0.0125, TIME * 0.0041)).r;
	// Okraj se vlní, ať není hranatý.
	vec2 wobble = (vec2(a, b) - 0.5) * 1.5;
	float now = texture(TEXTURE, UV + wobble / cells).a;
	float was = texture(before, (at + shift + wobble) / before_cells).a;
	float mask = mix(was, now, smoothstep(0.0, 1.0, blend));
	float thick = smoothstep(0.3, 0.72, a * 0.6 + b * 0.4);
	COLOR = vec4(mix(vec3(0.76, 0.80, 0.84), vec3(0.97, 0.98, 0.99), thick), mask * mix(0.68, 0.90, thick));
}

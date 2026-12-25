// Neprozkoumaná zem: černá, s měkkým nepravidelným okrajem.
shader_type canvas_item;

uniform sampler2D clouds : repeat_enable, filter_linear;
// Velikost masky v polích.
uniform vec2 cells;

void fragment() {
	vec2 at = UV * cells;
	float a = texture(clouds, at / 16.0).r;
	float b = texture(clouds, at / 7.0).r;
	float mask = texture(TEXTURE, UV + (vec2(a, b) - 0.5) * 1.6 / cells).a;
	COLOR = vec4(0.035, 0.040, 0.047, smoothstep(0.04, 0.96, mask));
}

// Neprozkoumaná zem: černá, s měkkým nepravidelným okrajem.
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
	float a = texture(clouds, at / 16.0).r;
	float b = texture(clouds, at / 7.0).r;
	vec2 wobble = (vec2(a, b) - 0.5) * 1.6;
	float now = texture(TEXTURE, UV + wobble / cells).a;
	float was = texture(before, (at + shift + wobble) / before_cells).a;
	float mask = mix(was, now, smoothstep(0.0, 1.0, blend));
	COLOR = vec4(0.035, 0.040, 0.047, smoothstep(0.04, 0.96, mask));
}

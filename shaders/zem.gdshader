shader_type canvas_item;
// Zem osady: ostrůvky trávy na hlíně s hladkými okraji. Stejný šum čte i osada_kresba.gd,
// aby tráva a kytky rostly tam, kde je opravdu tráva.
render_mode unshaded;

uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec3 grass_main;
uniform vec3 grass_light;
uniform vec3 grass_dark;
uniform vec3 soil;
uniform float limit;
uniform vec2 camp;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	float value = texture(noise, world / 2048.0).r * 0.74 + texture(noise, world.yx / 3100.0 + vec2(0.37, 0.11)).r * 0.26
			+ (texture(noise, world / 430.0).r - 0.5) * 0.07;
	float shade = texture(noise, world / 3700.0 + vec2(0.5, 0.2)).r - 0.5;
	vec3 grass = mix(grass_main, grass_light, clamp(shade * 2.6, 0.0, 0.85));
	grass = mix(grass, grass_dark, clamp(-shade * 2.4, 0.0, 0.7));
	float edge = value - limit;
	vec3 color = mix(grass, grass * 0.7, smoothstep(-0.035, -0.006, edge));
	float soft = max(fwidth(edge), 0.002);
	color = mix(color, soil, smoothstep(-soft, soft + 0.003, edge));
	float near = length((world - camp) * vec2(1.0, 1.5));
	color = mix(color, vec3(0.62, 0.5, 0.3), 0.6 * (1.0 - smoothstep(60.0, 190.0, near)));
	COLOR = vec4(color, 1.0);
}

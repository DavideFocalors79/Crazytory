shader_type canvas_item;

// Sfondo Balatro: gradiente conico rosso/blu/teal che ruota lentamente.
uniform vec3 base_color = vec3(0.0627, 0.1020, 0.1098);
uniform float strength = 0.75;
uniform float period = 40.0;

const vec3 COLS[7] = vec3[](
	vec3(0.690, 0.149, 0.180),
	vec3(0.102, 0.165, 0.471),
	vec3(0.043, 0.290, 0.322),
	vec3(0.690, 0.149, 0.180),
	vec3(0.102, 0.165, 0.471),
	vec3(0.478, 0.122, 0.169),
	vec3(0.690, 0.149, 0.180)
);

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = (UV - 0.5) * aspect;
	float t = fract(atan(p.x, -p.y) / TAU - TIME / period);
	float x = t * 6.0;
	int i = clamp(int(floor(x)), 0, 5);
	vec3 col = mix(COLS[i], COLS[i + 1], x - float(i));
	// il blur del CSS elimina la singolarità al centro
	col = mix(vec3(0.36, 0.16, 0.31), col, smoothstep(0.0, 0.15, length(p)));
	COLOR = vec4(mix(base_color, col, strength), 1.0);
}

shader_type canvas_item;

// Scanline + vignettatura sopra a tutto, come il body::after dell'HTML.
void fragment() {
	float scan = step(mod(floor(FRAGCOORD.y), 3.0), 0.5) * 0.2;
	vec2 q = (UV - 0.5) * 2.0 / 1.41421356;
	float vig = clamp((length(q) - 0.5) / 0.5, 0.0, 1.0) * 0.6;
	COLOR = vec4(0.0, 0.0, 0.0, 1.0 - (1.0 - scan) * (1.0 - vig));
}

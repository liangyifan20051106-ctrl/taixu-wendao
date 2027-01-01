shader_type canvas_item;
render_mode unshaded;

// Artwork remains fixed outside independent masks. Source-coordinate masks
// are deliberately separate from interactive UI, which must never deform.
uniform sampler2D atmosphere_masks : filter_linear, repeat_disable;
uniform sampler2D detail_masks : filter_linear, repeat_disable;
uniform sampler2D ink_noise : filter_linear, repeat_enable;
uniform float animation_time = 0.0;
uniform float motion_strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float t = animation_time;
	vec4 fog = texture(atmosphere_masks, uv);
	vec3 detail = texture(detail_masks, uv).rgb;
	// Horizontal clouds move at different speeds and spatial frequencies.
	float n1 = (texture(ink_noise, uv * vec2(2.6, 1.5) + vec2(t * 0.042, 0.1)).r - 0.5) * 2.0;
	float n2 = (texture(ink_noise, uv * vec2(3.7, 2.8) + vec2(t * 0.061, 0.53)).g - 0.5) * 2.0;
	float n3 = (texture(ink_noise, uv * vec2(4.1, 3.7) + vec2(t * 0.091, 0.4)).r - 0.5) * 2.0;
	// Water only flows down its own mask; no deformation of rock or bridge.
	float wet1 = (texture(ink_noise, uv * vec2(11.0, 2.2) - vec2(0.0, t * 0.21)).b - 0.5) * 2.0;
	float wet2 = (texture(ink_noise, uv * vec2(13.0, 4.0) - vec2(0.0, t * 0.32)).g - 0.5) * 2.0;
	float wind = sin(t * 1.0 + 0.8) + 0.4 * sin(t * 1.55 - 0.9);
	vec2 delta = vec2(0.0);
	delta.x += (2.8 * n1 * fog.r + 6.4 * n1 * fog.g + 7.5 * n2 * fog.b + 3.3 * n2 * fog.a);
	delta.y += (1.0 * n2 * fog.r + 2.3 * n3 * fog.g + 3.0 * n3 * fog.b + 2.1 * n1 * fog.a);
	delta.x += 0.6 * wet1 * detail.r;
	delta.y += 5.0 * wet2 * detail.r;
	delta.x += 4.0 * (sin(t * 1.55 + uv.x * 62.0) + 0.4 * sin(t * 2.1)) * detail.g;
	delta.y += 2.1 * sin(t * 1.55 + uv.y * 38.0) * detail.g;
	delta.x += 6.0 * wind * detail.b;
	delta.y += 3.0 * sin(t * 1.0 + uv.x * 70.0) * detail.b;
	vec4 painted = texture(TEXTURE, clamp(uv + delta * TEXTURE_PIXEL_SIZE * motion_strength, vec2(0.0), vec2(1.0)));
	float haze = fog.r * (0.065 * n2 + 0.027 * n3) + fog.g * (0.120 * n1 + 0.055 * n3) + fog.b * (0.101 * n2 + 0.035 * n3);
	painted.rgb += haze * (vec3(0.75,0.80,0.84) - painted.rgb) * motion_strength;
	float light = fog.r * (0.020 * n1) + fog.g * (0.045 * n2 + 0.021 * n3) + fog.b * (0.041 * n1 + 0.017 * n3) + fog.a * (0.022 * n2);
	light += detail.r * (0.040 * wet1 + 0.022 * wet2);
	painted.rgb = clamp(painted.rgb + light * motion_strength, vec3(0.0), vec3(1.0));
	COLOR = painted;
}

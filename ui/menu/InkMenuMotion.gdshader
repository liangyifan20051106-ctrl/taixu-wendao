shader_type canvas_item;
render_mode unshaded;

// R/G/B = distant/valley/foreground fog. Keep this texture opaque:
// alpha-border processing must not replace numerical mask channels.
uniform sampler2D atmosphere_masks : filter_linear, repeat_disable;
uniform sampler2D detail_masks : filter_linear, repeat_disable;
uniform sampler2D ink_noise : filter_linear, repeat_enable;
uniform float animation_time = 0.0;
uniform float motion_strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	float t = animation_time;
	vec3 fog = texture(atmosphere_masks, uv).rgb;
	vec3 detail = texture(detail_masks, uv).rgb;
	// Only unlettered high clouds, tapering before the mountain silhouette.
	float sky = smoothstep(0.355, 0.415, uv.x)
		* (1.0 - smoothstep(0.600, 0.650, uv.x))
		* (1.0 - smoothstep(0.130, 0.245, uv.y));

	// Noticeable leftward translation at different speeds, with nested
	// ripples instead of a whole-image camera shake.
	float cloud_near = texture(ink_noise, uv * vec2(2.8, 1.5) + vec2(t * 0.100, 0.10)).r;
	float cloud_mid = texture(ink_noise, uv * vec2(3.7, 2.6) + vec2(t * 0.074, 0.53)).g;
	float cloud_edge = texture(ink_noise, uv * vec2(4.1, 3.4) + vec2(t * 0.155, 0.40)).r;
	float n1 = (cloud_near - 0.5) * 2.0;
	float n2 = (cloud_mid - 0.5) * 2.0;
	float n3 = (cloud_edge - 0.5) * 2.0;

	float wet1 = (texture(ink_noise, uv * vec2(13.0, 2.2) - vec2(0.0, t * 0.41)).b - 0.5) * 2.0;
	float wet2 = (texture(ink_noise, uv * vec2(18.0, 3.8) - vec2(0.0, t * 0.59)).g - 0.5) * 2.0;
	float wind = sin(t * 1.5 + 0.8) + 0.48 * sin(t * 2.45 - 0.9);

	vec2 displacement = vec2(0.0);
	displacement.x += 5.0 * n1 * fog.r + 15.0 * n1 * fog.g + 22.0 * n2 * fog.b + 5.0 * n2 * sky;
	displacement.y += 1.7 * n2 * fog.r + 5.0 * n3 * fog.g + 6.0 * n3 * fog.b + 2.2 * n1 * sky;
	// Downward flow and subtle shimmering inside the waterfall only.
	displacement.x += 0.7 * wet1 * detail.r;
	displacement.y += 11.0 * wet2 * detail.r;
	// Rooted shoulders / head stay still: only the painted loose hair and robe.
	displacement.x += 7.5 * (sin(t * 2.1 + uv.x * 62.0) + 0.4 * sin(t * 3.1)) * detail.g;
	displacement.y += 3.8 * sin(t * 2.1 + uv.y * 38.0) * detail.g;
	displacement.x += 10.0 * wind * detail.b;
	displacement.y += 4.9 * sin(t * 1.5 + uv.x * 70.0) * detail.b;

	vec4 painted = texture(TEXTURE, clamp(uv + displacement * TEXTURE_PIXEL_SIZE * motion_strength, vec2(0.0), vec2(1.0)));
	// Moving fog silhouettes are visible even when the base illustration is
	// very smooth. The three masks exclude the menu and hard foreground.
	float bank = smoothstep(0.34, 0.73, cloud_near * 0.75 + cloud_edge * 0.25);
	float drift = smoothstep(0.32, 0.72, cloud_mid);
	float haze = fog.r * (0.045 + 0.10 * drift)
		+ fog.g * (0.05 + 0.26 * bank)
		+ fog.b * (0.04 + 0.29 * drift);
	painted.rgb = mix(painted.rgb, vec3(0.76, 0.82, 0.86), clamp(haze * motion_strength, 0.0, 0.30));
	float light = fog.r * 0.024 * n1
		+ fog.g * (0.072 * n2 + 0.036 * n3)
		+ fog.b * (0.061 * n1 + 0.032 * n3)
		+ sky * (0.042 * n2 + 0.018 * n3)
		+ detail.r * (0.062 * wet1 + 0.037 * wet2);
	painted.rgb = clamp(painted.rgb + light * motion_strength, vec3(0.0), vec3(1.0));

	// Cold shafts breathe through the painted break in the clouds.
	// Soft, downward-spreading beams hit light mist, not dark rock / buildings.
	float vy = uv.y - 0.112;
	float vx = uv.x - 0.541;
	float light_window = smoothstep(-0.025, 0.043, vy) * (1.0 - smoothstep(0.255, 0.405, vy));
	float beam_width = 0.015 + max(vy, 0.0) * 0.078;
	float bx1 = (vx + vy * 0.41 + 0.014) / beam_width;
	float bx2 = (vx + vy * 0.15 - 0.026) / (beam_width * 0.78);
	float bx3 = (vx + vy * 0.65 + 0.041) / (beam_width * 0.67);
	float ray1 = exp(-bx1 * bx1);
	float ray2 = exp(-bx2 * bx2);
	float ray3 = exp(-bx3 * bx3);
	float source_luma = dot(texture(TEXTURE, uv).rgb, vec3(0.2126, 0.7152, 0.0722));
	float airy_only = smoothstep(0.30, 0.72, source_luma);
	float breathing = 0.36 + 0.42 * (0.5 + 0.5 * sin(t * 0.76)) + 0.20 * (0.5 + 0.5 * sin(t * 1.09 + 1.3));
	float light_rays = light_window * airy_only * breathing * (0.075 * ray1 + 0.061 * ray2 + 0.043 * ray3);
	painted.rgb = clamp(painted.rgb + vec3(0.87, 0.96, 1.0) * light_rays * motion_strength, vec3(0.0), vec3(1.0));

	// The title's taiji brush circle is painted into the approved concept.
	// Move the unoccluded upper and lower rim ONLY: no sampling across glyphs.
	// A tiny angular sweep and travelling ink pulse give the rim independent life.
	vec2 source_pixels = uv / TEXTURE_PIXEL_SIZE;
	vec2 ring_center = vec2(295.0, 135.0);
	vec2 ring_vector = source_pixels - ring_center;
	float radius = length(ring_vector);
	float annulus = smoothstep(87.0, 103.0, radius) * (1.0 - smoothstep(135.0, 150.0, radius));
	float ring_x = smoothstep(170.0, 200.0, source_pixels.x) * (1.0 - smoothstep(377.0, 411.0, source_pixels.x));
	float top_arc = 1.0 - smoothstep(45.0, 65.0, source_pixels.y);
	float bottom_arc = smoothstep(194.0, 215.0, source_pixels.y) * (1.0 - smoothstep(248.0, 270.0, source_pixels.y));
	float arc_mask = annulus * ring_x * max(top_arc, bottom_arc);
	float angle = 0.082 * sin(t * 0.57) + 0.029 * sin(t * 0.89 + 0.3);
	vec2 rotated = vec2(ring_vector.x * cos(angle) - ring_vector.y * sin(angle),
		ring_vector.x * sin(angle) + ring_vector.y * cos(angle));
	vec2 ring_uv = (ring_center + rotated) * TEXTURE_PIXEL_SIZE;
	vec3 ink_rim = texture(TEXTURE, clamp(ring_uv, vec2(0.0), vec2(1.0))).rgb;
	float rim_luma = dot(ink_rim, vec3(0.2126, 0.7152, 0.0722));
	float sweep = 0.5 + 0.5 * sin(atan(ring_vector.y, ring_vector.x) * 2.0 - t * 0.53);
	ink_rim *= 1.0 - (1.0 - smoothstep(0.26, 0.72, rim_luma)) * 0.15 * sweep;
	painted.rgb = mix(painted.rgb, ink_rim, arc_mask * motion_strength);
	COLOR = painted;
}

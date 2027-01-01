shader_type canvas_item;
render_mode unshaded;
uniform float amplitude = 3.0;
void vertex() {
	// TextureRect quad has a local top anchor; move only lower section.
	float weight = clamp(VERTEX.y / 420.0, 0.0, 1.0);
	VERTEX.x += sin(TIME * 1.25) * amplitude * weight * weight;
}

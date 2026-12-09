shader_type canvas_item;
// SOU-194: sway of the floor plants (style sheet 25.4), around their base.
// Two parts, both zero at the base and largest at the top:
// - lean: the quad's top edge slides sideways by `lean_px` × sin(phase), the
//   base stays put (a near piece swaying about its bottom-centre pivot);
// - ripple: a small sideways wave inside the texture whose phase changes
//   along x, so the plants of a wide layer (the mid layer) move out of step.
// `base_v` and `top_v` are the texture rows of the base and of the top of
// what sways (a Sprite2D: 1 and 0; the mid band: its own rows). The clock
// `t` is set by `PoolBackground`, never TIME, so it stops with Pause; with
// `amount` 0 (Reduce Motion) nothing moves.

uniform float t = 0.0;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float lean_px = 0.0;
uniform float ripple_uv = 0.0;
uniform float period_s = 3.2;
uniform float phase = 0.0;
// Ripple phase change per texture column (UV x): out-of-step plants.
uniform float ripple_spread = 9.0;
uniform float base_v = 1.0;
uniform float top_v = 0.0;

// The vertex colour with the node's modulate (the tint), without the texture.
varying vec4 tint_colour;

float height_of(float v) {
	return clamp((base_v - v) / max(base_v - top_v, 0.0001), 0.0, 1.0);
}

void vertex() {
	float wave = sin(t * TAU / period_s + phase);
	VERTEX.x += lean_px * amount * wave * height_of(UV.y);
	tint_colour = COLOR;
}

void fragment() {
	float h = height_of(UV.y);
	float wave = sin(t * TAU / (period_s * 1.37) + phase + UV.x * ripple_spread);
	vec2 uv = UV;
	uv.x -= ripple_uv * amount * wave * h * h;
	COLOR = texture(TEXTURE, uv) * tint_colour;
}

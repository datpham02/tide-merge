shader_type canvas_item;
// SOU-194: caustics on the sand and the lower water (style sheet 25.2 layer 7).
// The white caustics tile (`assets/pool_bg/light/caustics.svg`, tiles in x and
// y) is drawn tiled over the band (the node has texture repeat on). Two copies
// of it scroll slowly apart; where both are bright the light is strongest.
// The band fades in over its top `fade_uv` (140 px of the 512 tile). The
// clock `t` is set by `PoolBackground`, never TIME, so it stops with Pause
// and holds still under Reduce Motion. One texture, two samples: cheap.

uniform float t = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.35;
// The band's fade-in height, in tile UV (140 / 512).
uniform float fade_uv = 0.2734375;
// Scroll of each copy, in tiles per second.
uniform vec2 drift_a = vec2(0.010, 0.004);
uniform vec2 drift_b = vec2(-0.008, 0.006);

void fragment() {
	vec2 uv_a = UV + drift_a * t;
	vec2 uv_b = UV * 1.13 + vec2(0.37, 0.21) + drift_b * t;
	float a = texture(TEXTURE, uv_a).a;
	float b = texture(TEXTURE, uv_b).a;
	// The mean of the two plus their overlap: soft lines, brighter crossings.
	float light = clamp(0.5 * (a + b) + 0.5 * a * b, 0.0, 1.0);
	float ramp = clamp(UV.y / fade_uv, 0.0, 1.0);
	COLOR = vec4(tint.rgb, light * strength * ramp * tint.a);
}

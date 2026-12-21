// A ready-made floor and rock material: every triangle shades as one flat face, with caustics.
shader_type spatial;

#include "caustics.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.42, 0.4, 0.38);
uniform bool use_vertex_color = false;
// The floor gets darker with depth, down to this share of its colour.
uniform float darken_start = 15.0;
uniform float darken_end = 90.0;
uniform float darkest = 0.35;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// One normal per triangle, facing the camera.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, -VERTEX) < 0.0) {
		n = -n;
	}
	NORMAL = n;
	vec3 col = use_vertex_color ? COLOR.rgb : base_color;
	col *= mix(1.0, darkest, smoothstep(darken_start, darken_end, caustic_sea_level - world_pos.y));
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = col * facet_caustics(world_pos, mat3(INV_VIEW_MATRIX) * n, TIME);
}

// Triangle caustics for any floor or rock shader:
//
//   #include "res://addons/facet_sea/shaders/caustics.gdshaderinc"
//   ...in fragment():
//   EMISSION += ALBEDO * facet_caustics(world_position, world_normal, TIME);
//
// Add the material to the FacetSea node's "Caustic Materials" list to have the sea fill these in.
#include "noise.gdshaderinc"

group_uniforms caustics;
uniform float caustic_sea_level = 0.0;
uniform vec3 caustic_color : source_color = vec3(0.8, 0.97, 1.0);
uniform float caustic_strength = 0.75;
uniform float caustic_scale = 0.2;
// The light falls to about a third every this many meters of depth.
uniform float caustic_fade_depth = 14.0;
uniform float caustic_speed = 1.15;
// Width of the light lines, as a share of a triangle's side.
uniform float caustic_line_width = 0.07;
// How brightly whole triangles light up, next to the lines (0: lines only).
uniform float caustic_glow = 0.65;
group_uniforms;

// A slowly moving net of triangles, a faceted take on caustics.
// The corners sit on a triangle grid and each drifts in its own small circle, so the triangles keep
// changing shape but never fold over. Returns x: the light lines along the edges, y: the soft glow of
// whole triangles that light up and fade in turn.
vec2 facet_caustic_net(vec2 p, float t, float line_width) {
	// Never thinner than about a pixel, so far-off lines fade instead of flickering.
	float pixel = length(fwidth(p));
	vec2 base = floor(vec2(p.x - p.y * 0.57735, p.y * 1.1547));
	// The corners around this spot (4 by 4), as places on the floor relative to p.
	vec2 corner[16];
	float bright[16]; // how strongly the light gathers at each corner right now
	for (int j = 0; j < 4; j++) {
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i - 1), float(j - 1));
			vec2 h = facet_random(id);
			float a = 6.2831 * h.x + t * (0.5 + 0.7 * h.y);
			corner[j * 4 + i] = vec2(id.x + id.y * 0.5, id.y * 0.866) + 0.34 * vec2(cos(a), sin(a)) - p;
			float b = 0.5 + 0.5 * sin(t * (0.4 + 0.6 * h.x) + 6.2831 * fract(h.x * 7.0 + h.y * 13.0));
			bright[j * 4 + i] = b * b;
		}
	}
	// Find the triangle this spot is in: each grid cell is two triangles.
	for (int j = 0; j < 3; j++) {
		for (int i = 0; i < 3; i++) {
			vec2 right = corner[j * 4 + i + 1];
			vec2 up = corner[j * 4 + i + 4];
			for (int half_cell = 0; half_cell < 2; half_cell++) {
				vec2 a = half_cell == 0 ? corner[j * 4 + i] : corner[j * 4 + i + 5];
				vec2 b = half_cell == 0 ? right : up;
				vec2 c = half_cell == 0 ? up : right;
				// Distance to each edge, positive on the inside.
				vec2 ab = normalize(b - a);
				vec2 bc = normalize(c - b);
				vec2 ca = normalize(a - c);
				vec3 d = vec3(ab.y * a.x - ab.x * a.y, bc.y * b.x - bc.x * b.y, ca.y * c.x - ca.x * c.y);
				float nearest = min(d.x, min(d.y, d.z));
				if (nearest >= 0.0) {
					vec2 h = facet_random(base + vec2(float(i), float(j)) + float(half_cell) * 37.0);
					// Blend the three corners' brightness across the triangle, so a line swells and thins on its
					// way from one corner to the next and is almost gone where little light gathers.
					vec3 share = d.yzx * vec3(length(c - b), length(a - c), length(b - a));
					float bright_a = bright[half_cell == 0 ? j * 4 + i : j * 4 + i + 5];
					float bright_b = bright[half_cell == 0 ? j * 4 + i + 1 : j * 4 + i + 4];
					float bright_c = bright[half_cell == 0 ? j * 4 + i + 4 : j * 4 + i + 1];
					float gathered = dot(share, vec3(bright_a, bright_b, bright_c)) / max(share.x + share.y + share.z, 0.0001);
					float width = line_width * (0.35 + 1.3 * gathered);
					float w = max(width, pixel);
					float line = (1.0 - smoothstep(0.0, w, nearest)) * (width / w) * (0.08 + 1.6 * gathered);
					float glow = max(sin(t * (0.5 + 0.5 * h.x) + 6.2831 * h.y), 0.0);
					return vec2(line, glow * glow * glow);
				}
			}
		}
	}
	return vec2(0.0);
}

// The light the water throws on a surface at world_pos that faces world_normal. Only faces that
// look up catch it, and there is none above the water.
vec3 facet_caustics(vec3 world_pos, vec3 world_normal, float time) {
	float depth = caustic_sea_level - world_pos.y;
	float fade = smoothstep(0.0, 1.5, depth) * exp(-max(depth, 0.0) / caustic_fade_depth);
	float up = clamp(world_normal.y, 0.0, 1.0);
	vec2 net = facet_caustic_net(world_pos.xz * caustic_scale, time * caustic_speed, caustic_line_width);
	return caustic_color * (net.x + net.y * caustic_glow) * caustic_strength * fade * up;
}

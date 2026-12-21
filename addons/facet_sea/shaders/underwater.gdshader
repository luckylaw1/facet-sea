// Underwater look, drawn by a screen-filling quad in front of the camera (a "post effect": it
// recolours the finished picture).
// Waterline: each pixel checks whether its point on the camera's near plane is under the drawn
// water faces (found by FacetSea each frame), so when the camera straddles the waterline the screen splits cleanly along the
// water you see.
// Under water: fog that thickens and turns from bright teal to near black with depth, and light
// soaked up (red first) along the way.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "noise.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 shallow_color : source_color = vec3(0.13, 0.62, 0.64);
uniform vec3 deep_color : source_color = vec3(0.0, 0.02, 0.035);
uniform float color_depth = 100.0;
uniform float darkness = 1.0; // higher: the fog turns dark sooner on the way down
uniform float fog_shallow = 0.02;
uniform float fog_deep = 0.065;
uniform vec3 absorption = vec3(0.04, 0.014, 0.009);
uniform vec3 waterline_color : source_color = vec3(0.02, 0.1, 0.12);
uniform float waterline_width = 0.004;
// Fine noise against colour stripes (banding), in screen shades (of 255).
uniform float dither = 1.5;

uniform float sea_level = 0.0;
// The drawn faces near the camera, three corners each, relative to faces_origin. None when the whole
// screen is on one side of the surface; camera_under then says which.
uniform int face_count = 0;
uniform vec3 face_corners[54];
uniform vec3 faces_origin;
uniform bool camera_under = false;

float cross2(vec2 a, vec2 b) {
	return a.x * b.y - a.y * b.x;
}

// How far world point p is under the drawn face above or below it (negative: over it).
float water_above(vec3 p) {
	p -= faces_origin;
	for (int i = 0; i < face_count; i++) {
		vec3 a = face_corners[i * 3];
		vec3 ab = face_corners[i * 3 + 1] - a;
		vec3 ac = face_corners[i * 3 + 2] - a;
		vec2 ap = p.xz - a.xz;
		float area = cross2(ab.xz, ac.xz);
		float u = cross2(ap, ac.xz) / area;
		float v = cross2(ab.xz, ap) / area;
		if (u >= -0.0001 && v >= -0.0001 && u + v <= 1.0001) {
			return a.y + u * ab.y + v * ac.y - p.y;
		}
	}
	return camera_under ? 1000.0 : -1000.0;
}

// Two random numbers per pixel, summed so small values are more likely than large ones. Added in
// display-brightness terms (roughly sRGB), so the dark deep water, where the screen has the fewest
// shades and stripes show most, gets as much as the bright shallows.
float dither_noise(vec2 pixel) {
	vec2 r = facet_random(floor(pixel));
	return r.x + r.y - 1.0;
}

vec3 add_dither(vec3 c, vec2 p) {
	vec3 s = pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
	s += dither_noise(p) * dither / 255.0;
	return pow(max(s, vec3(0.0)), vec3(2.2));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 ndc = SCREEN_UV * 2.0 - 1.0;
	vec4 nv = INV_PROJECTION_MATRIX * vec4(ndc, 1.0, 1.0);
	nv.xyz /= nv.w;
	vec3 near_w = (INV_VIEW_MATRIX * vec4(nv.xyz, 1.0)).xyz;
	float below = water_above(near_w); // > 0: under water

	float line = 1.0 - smoothstep(0.0, max(waterline_width, 0.0001), abs(below));
	if (below < 0.0) {
		// Above water: leave the picture alone, apart from a thin waterline.
		ALBEDO = waterline_color;
		ALPHA = line * 0.7;
	} else {
		vec3 scene = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
		float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
		vec3 world;
		if (depth <= 0.000001) {
			// Nothing drawn here (open water): treat it as very far away.
			vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * nv.xyz);
			world = near_w + dir * 3000.0;
		} else {
			vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, depth, 1.0);
			v.xyz /= v.w;
			world = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
		}
		float dist = length(world - near_w);
		float cam_depth = max(sea_level - near_w.y, 0.0);
		float pt_depth = clamp(sea_level - world.y, 0.0, 400.0);
		// Fog colour comes from the depth of what you can actually see: past the point where the
		// fog is nearly full (95%), farther water adds nothing. Without this, open water looking
		// slightly down counted as hundreds of metres deep and drew a black band.
		float seen = min(dist, 3.0 / fog_shallow);
		float seen_depth = clamp(sea_level - (near_w.y + (world.y - near_w.y) * seen / max(dist, 0.001)), 0.0, 400.0);
		float k = clamp(0.5 * (cam_depth + seen_depth) / color_depth, 0.0, 1.0);
		vec3 fog_col = mix(shallow_color, deep_color, pow(k, 0.6 / max(darkness, 0.05)));
		float fog = 1.0 - exp(-mix(fog_shallow, fog_deep, k) * dist);
		vec3 col = scene * exp(-absorption * (dist + pt_depth));
		col = mix(col, fog_col, fog);
		ALBEDO = add_dither(mix(col, waterline_color, line * 0.7), FRAGCOORD.xy);
		ALPHA = 1.0;
	}
}

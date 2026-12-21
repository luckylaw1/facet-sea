// The faceted ocean surface (the carved, low-poly look).
// Every triangle shades as one flat face, tilted by the waves, taking the sky colour its tilt would
// reflect plus a small tone of its own (a cheap fake reflection: no mirror camera).
// Faces settle flat and lose their tone with distance, so the far water doesn't flicker.
// Seen from below, the same faces show a bright "window" straight up and darkness to the sides.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "waves.gdshaderinc"

uniform vec3 sky_zenith : source_color = vec3(0.22, 0.42, 0.75);
uniform vec3 sky_horizon : source_color = vec3(0.65, 0.78, 0.9);
uniform vec3 water_body : source_color = vec3(0.03, 0.2, 0.26);
uniform vec3 under_dark : source_color = vec3(0.03, 0.2, 0.24);
uniform vec3 under_window : source_color = vec3(0.6, 0.88, 0.92);
uniform vec3 sun_direction = vec3(0.3, 0.7, -0.6);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float tone_amount = 0.035;
uniform float facet_shading = 0.3;
uniform float glint_sharpness = 23.0;
uniform float glint_strength = 3.4;
uniform float settle_start = 40.0;
uniform float settle_end = 220.0;

varying vec3 world_pos;
// One corner of the face, the same for every pixel of it ("flat"), so each face
// is coloured once, from one place, and never fades across itself.
varying flat vec3 face_pos;
varying flat float face_tone;

void vertex() {
	// The mesh is a flat grid; corners that meet share a rest position, so the waves move them
	// together and the faces tilt without cracks.
	vec2 rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 o = facet_wave_offset(rest);
	VERTEX += o;
	world_pos = vec3(rest.x, MODEL_MATRIX[3].y, rest.y) + o;
	face_pos = world_pos;
	face_tone = COLOR.r - 0.5; // the same for all three corners of a face
}

vec3 sky_color(vec3 dir) {
	float e = clamp(dir.y, 0.0, 1.0);
	return mix(sky_horizon, sky_zenith, pow(e, 0.5));
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	// One normal per triangle: the slope of the face itself.
	vec3 n = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	if (n.y < 0.0) {
		n = -n;
	}
	float dist = length(cam - face_pos);
	float settle = smoothstep(settle_start, settle_end, dist);
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), settle * 0.8));
	float tone = face_tone * tone_amount * (1.0 - settle);
	vec3 sun = normalize(sun_direction);

	vec3 to_cam = normalize(cam - face_pos);
	vec3 col;
	// Which side of the face the camera sees comes from the face itself, not from one of its corners: with
	// the camera close under the water, a corner's answer could be wrong and draw a face from the wrong side.
	if (FRONT_FACING) {
		// From above: the sky this face would reflect, mixed with the water's own colour.
		vec3 r = reflect(-to_cam, n);
		r.y = abs(r.y);
		float ndv = clamp(dot(n, to_cam), 0.0, 1.0);
		float fres = 0.3 + 0.7 * pow(1.0 - ndv, 3.0);
		col = mix(water_body, sky_color(r), fres);
		// Sun glint. Each face takes it as one colour, so a tight glint snaps whole faces on and off as
		// the camera moves; a wider one fades them in and out and spreads over more of the sea.
		col += sun_color * pow(max(dot(r, sun), 0.0), glint_sharpness) * glint_strength;
		// Faces turned toward the sun a little lighter, away a little darker.
		float lit = dot(n, sun) - sun.y;
		col *= 1.0 + lit * facet_shading * 2.0 * (1.0 - settle);
	} else {
		// From below: bright where light comes straight through, dark elsewhere.
		// Close by, a face is bigger than the bright window, so asking only its corner made whole faces flip
		// between bright and dark. There, ask each pixel instead; farther off, one answer per face again.
		vec3 spot = mix(world_pos, face_pos, smoothstep(6.0, 18.0, length(cam - world_pos)));
		// Far off, long swells tilt whole rows of faces the same way, which cut the window's edge into long
		// straight lines. So with distance the faces' tilt counts less and the edge gets softer.
		float far = smoothstep(15.0, 60.0, dist);
		vec3 edge_n = normalize(mix(n, vec3(0.0, 1.0, 0.0), far * 0.85));
		float c = dot(normalize(cam - spot), -edge_n);
		float soft = mix(0.08, 0.20, far);
		float window = smoothstep(0.7 - soft, 0.7 + soft, c);
		col = mix(under_dark, under_window, window);
	}
	col *= 1.0 + tone * 2.0;
	ALBEDO = col;
}

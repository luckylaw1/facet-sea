// The wave formula, shader half. GDScript half: facet_sea_waves.gd. Change the two together.
// FacetSeaWaves.update_material() fills in these numbers.

uniform vec4 wave_a[8]; // direction x, direction z, wave number, height
uniform vec4 wave_b[8]; // angular speed, sideways movement, phase, unused
uniform float wave_time;
uniform vec2 wave_center;
uniform float wave_sea_level;
uniform float wave_fade_start = 170.0;
uniform float wave_fade_end = 420.0;

// How far the water that rests at p0 (world XZ) is moved by the waves now.
vec3 facet_wave_offset(vec2 p0) {
	float fade = 1.0 - smoothstep(wave_fade_start, wave_fade_end, distance(p0, wave_center));
	vec3 o = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec2 d = wave_a[i].xy;
		float f = wave_a[i].z * dot(d, p0) - wave_b[i].x * wave_time + wave_b[i].z;
		o.xz += d * (wave_b[i].y * cos(f));
		o.y += wave_a[i].w * sin(f);
	}
	return o * fade;
}

// World height (Y) of the water straight above or below world point xz.
float facet_wave_height(vec2 xz) {
	vec2 p0 = xz;
	for (int i = 0; i < 5; i++) {
		p0 = xz - facet_wave_offset(p0).xz;
	}
	return wave_sea_level + facet_wave_offset(p0).y;
}

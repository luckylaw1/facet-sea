// Two random numbers from 0 to 1 for a whole-number cell: stir the bits of the cell's position
// until neighbouring cells have nothing in common.
vec2 facet_random(vec2 cell) {
	uvec2 c = uvec2(ivec2(cell));
	uint h = c.x * 0x9A3C71E5u + c.y * 0x5D21B8C7u + 0x3B9F4A11u;
	h ^= h >> 15u;
	h *= 0x6B43A9D3u;
	h ^= h >> 13u;
	h *= 0xC5E7281Bu;
	h ^= h >> 16u;
	return vec2(float(h & 0xFFFFu), float(h >> 16u)) / 65536.0;
}

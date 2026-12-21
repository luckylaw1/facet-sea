@tool
extends MeshInstance3D
## The sea's surface mesh, built in code: one big grid where every triangle has its own three
## corners, so each can shade as one flat face. Faces are small near the middle and grow outward.
## Made and owned by FacetSea; you don't need to add it yourself.

const Shader_ := preload("shaders/surface.gdshader")
## How much bigger each ring of faces is than the one inside it, past the detailed area.
const GROWTH := 1.18
## The same random layout every run.
const LAYOUT_SEED := 7

var material := ShaderMaterial.new()
var _built_for := []
# The resting layout, kept to look up the drawn face at a point.
var _lines := PackedFloat32Array()
var _corners := PackedVector3Array()
var _flips := PackedByteArray()


func _init() -> void:
	material.shader = Shader_
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


func apply(s: FacetSeaSettings) -> void:
	material.set_shader_parameter(&"water_body", s.water_color)
	material.set_shader_parameter(&"tone_amount", s.face_tone)
	material.set_shader_parameter(&"facet_shading", s.face_sun_shading)
	material.set_shader_parameter(&"glint_sharpness", s.glint_sharpness)
	material.set_shader_parameter(&"glint_strength", s.glint_strength)
	material.set_shader_parameter(&"settle_start", s.settle_start)
	material.set_shader_parameter(&"settle_end", maxf(s.settle_end, s.settle_start + 0.1))
	material.set_shader_parameter(&"under_window", s.window_color)
	material.set_shader_parameter(&"under_dark", s.underside_color)
	var layout := [s.face_size, s.face_jitter, s.detail_half_size, s.half_size]
	if layout != _built_for:
		_built_for = layout
		_build_mesh(s.face_size, s.face_jitter, s.detail_half_size, s.half_size)


## The corners of the 18 drawn faces nearest world point p at time t, three per face, relative to p.
func faces_near(p: Vector3, t: float, waves: FacetSeaWaves) -> PackedVector3Array:
	var out := PackedVector3Array()
	var middle := Vector3(waves.center.x, waves.sea_level, waves.center.y)
	var rest := waves.rest_point(Vector2(p.x, p.z), t) - waves.center
	var n := _lines.size()
	var i0 := clampi(_lines.bsearch(rest.x) - 2, 0, n - 4)
	var j0 := clampi(_lines.bsearch(rest.y) - 2, 0, n - 4)
	var moved := PackedVector3Array()
	for j in 4:
		for i in 4:
			var c := _corners[(j0 + j) * n + i0 + i] + middle
			moved.append(c + waves.offset(Vector2(c.x, c.z), t) - p)
	for j in 3:
		for i in 3:
			var k := j * 4 + i
			out.append_array(_square(moved[k], moved[k + 1], moved[k + 5], moved[k + 4], _flips[(j0 + j) * (n - 1) + i0 + i] == 1))
	return out


## The two faces of one grid square, split along one diagonal or the other.
static func _square(a: Vector3, b: Vector3, c: Vector3, d: Vector3, flip: bool) -> PackedVector3Array:
	return PackedVector3Array([a, b, c, a, c, d] if flip else [a, b, d, b, c, d])


## Grid line positions along one axis: even steps near the middle, growing steps beyond.
static func _grid_lines(step: float, inner: float, outer: float) -> PackedFloat32Array:
	var half := PackedFloat32Array()
	for i in int(inner / step) + 1:
		half.append(i * step)
	var x := half[-1]
	var s := step
	while x < outer:
		s *= GROWTH
		x += s
		half.append(x)
	var out := PackedFloat32Array()
	for i in range(half.size() - 1, 0, -1):
		out.append(-half[i])
	out.append_array(half)
	return out


func _build_mesh(step: float, jitter: float, inner: float, outer: float) -> void:
	var lines := _grid_lines(step, inner, outer)
	var n := lines.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	# Resting corners. Near the middle each is nudged off the grid so the faces are uneven. A corner
	# shared by several faces moves once, so no cracks open.
	var corners := PackedVector3Array()
	corners.resize(n * n)
	for j in n:
		for i in n:
			var p := Vector3(lines[i], 0.0, lines[j])
			if absf(p.x) < inner and absf(p.z) < inner:
				p.x += rng.randf_range(-jitter, jitter) * step
				p.z += rng.randf_range(-jitter, jitter) * step
			corners[j * n + i] = p
	var count := (n - 1) * (n - 1) * 6
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(count)
	cols.resize(count)
	var flips := PackedByteArray()
	var w := 0
	for j in n - 1:
		for i in n - 1:
			var a := corners[j * n + i]
			var b := corners[j * n + i + 1]
			var c := corners[(j + 1) * n + i + 1]
			var d := corners[(j + 1) * n + i]
			# Pick each square's diagonal at random; a regular pattern reads as a quilt.
			var flip := rng.randf() < 0.5
			flips.append(int(flip))
			var tris := _square(a, b, c, d, flip)
			for k in 6:
				if k % 3 == 0:
					# A random tone per face, stored in the red channel of the corner colour.
					cols[w] = Color(rng.randf(), 0.0, 0.0)
				else:
					cols[w] = cols[w - 1]
				verts[w] = tris[k]
				w += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# The waves move the corners on the graphics card, so tell Godot how far the surface can reach.
	var h := lines[-1] + 20.0
	m.custom_aabb = AABB(Vector3(-h, -20.0, -h), Vector3(2.0 * h, 40.0, 2.0 * h))
	mesh = m
	_lines = lines
	_corners = corners
	_flips = flips

extends MeshInstance3D
## The underwater look: a screen-filling quad that draws the waterline and the fog, and dims the
## sun and the sky's light as the camera goes deeper. Made and owned by FacetSea.

const Shader_ := preload("shaders/underwater.gdshader")

var material := ShaderMaterial.new()

var _sun: DirectionalLight3D
var _env: Environment
# For each dimmed value: what the game wants it to be, and what we last wrote. If someone else
# changed it since (a day and night cycle, say), their value becomes the new full brightness.
var _full := {}
var _wrote := {}


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	material.shader = Shader_
	material.render_priority = Material.RENDER_PRIORITY_MAX
	material_override = material
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


func apply(s: FacetSeaSettings) -> void:
	material.set_shader_parameter(&"shallow_color", s.fog_shallow_color)
	material.set_shader_parameter(&"deep_color", s.fog_deep_color)
	material.set_shader_parameter(&"color_depth", s.fog_full_depth)
	material.set_shader_parameter(&"darkness", s.fog_darkness)
	material.set_shader_parameter(&"fog_shallow", s.fog_density_shallow)
	material.set_shader_parameter(&"fog_deep", s.fog_density_deep)
	material.set_shader_parameter(&"absorption", s.absorption)
	material.set_shader_parameter(&"dither", s.dither)
	material.set_shader_parameter(&"waterline_color", s.waterline_color)
	material.set_shader_parameter(&"waterline_width", s.waterline_width)


## Where the water is around the camera: the drawn faces near it (three corners each, relative to eye),
## or none when the whole screen is on one side of the surface.
func set_water(eye: Vector3, under: bool, sea_level: float, faces: PackedVector3Array) -> void:
	material.set_shader_parameter(&"sea_level", sea_level)
	material.set_shader_parameter(&"camera_under", under)
	material.set_shader_parameter(&"faces_origin", eye)
	material.set_shader_parameter(&"face_count", faces.size() / 3)
	if not faces.is_empty():
		material.set_shader_parameter(&"face_corners", faces)


## Called every frame by FacetSea. depth: how far the camera is under the water (negative: above).
func update(cam: Camera3D, depth: float, s: FacetSeaSettings, sun: DirectionalLight3D, env: Environment) -> void:
	global_transform = cam.global_transform
	if sun != _sun or env != _env:
		restore_light()
		_sun = sun
		_env = env
	var k := smoothstep(0.0, s.light_fade_depth, maxf(depth, 0.0))
	if _sun:
		_dim(_sun, &"light_energy", lerpf(1.0, s.sun_left_deep, k))
	if _env:
		_dim(_env, &"ambient_light_energy", lerpf(1.0, s.sky_light_left_deep, k))
		# The haze above water fades out just under the surface; our own fog takes over there.
		_dim(_env, &"fog_density", 1.0 - smoothstep(-0.5, 1.0, depth))


## Put the sun and the sky's light back to full.
func restore_light() -> void:
	if is_instance_valid(_sun):
		_undim(_sun, &"light_energy")
	if _env:
		_undim(_env, &"ambient_light_energy")
		_undim(_env, &"fog_density")
	_full.clear()
	_wrote.clear()
	_sun = null
	_env = null


func _dim(o: Object, key: StringName, share: float) -> void:
	var now: float = o.get(key)
	if not _wrote.has(key) or now != _wrote[key]:
		_full[key] = now
	o.set(key, _full[key] * share)
	_wrote[key] = o.get(key)


func _undim(o: Object, key: StringName) -> void:
	if _wrote.has(key) and o.get(key) == _wrote[key]:
		o.set(key, _full[key])

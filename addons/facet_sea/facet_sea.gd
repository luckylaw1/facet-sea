@tool
@icon("icon.svg")
class_name FacetSea
extends Node3D
## A faceted low poly sea. Add it to a scene, point it at your sun and WorldEnvironment, and press
## play. The node's position is the middle of the sea and its resting height; turning or scaling
## the node does nothing.
##
## To float things, read height_at() every physics step.

enum SeaState { CALM, NORMAL, ROUGH, VERY_ROUGH, CUSTOM }

## Size of the swells and of the chop for each sea state (custom uses the two values below).
const STATE_SIZES := {
	SeaState.CALM: Vector2(0.35, 0.3),
	SeaState.NORMAL: Vector2(1.0, 0.9),
	SeaState.ROUGH: Vector2(2.0, 1.9),
	SeaState.VERY_ROUGH: Vector2(3.0, 2.9),
}

const Surface := preload("facet_sea_surface.gd")
const Underwater := preload("facet_sea_underwater.gd")

## How rough the sea is. Changing it while the game runs eases over to the new waves.
@export var sea_state: SeaState = SeaState.NORMAL:
	set(v):
		sea_state = v
		notify_property_list_changed()
		_start_easing()
## Custom sea: size of the long rolling swells (1 is a normal sea).
@export_range(0.0, 3.0, 0.05) var custom_swell := 1.0:
	set(v):
		custom_swell = v
		_start_easing()
## Custom sea: size of the short choppy waves (1 is a normal sea).
@export_range(0.0, 3.0, 0.05) var custom_chop := 1.0:
	set(v):
		custom_chop = v
		_start_easing()
## How it all looks.
@export var settings: FacetSeaSettings:
	set(v):
		if settings and settings.changed.is_connected(_apply_settings):
			settings.changed.disconnect(_apply_settings)
		settings = v
		if settings == null and is_inside_tree():
			settings = FacetSeaSettings.new()
		if settings:
			settings.changed.connect(_apply_settings)
		_apply_settings()

@export_group("Scene")
## Your sun. The glint and the shading of the faces follow it.
@export var sun: DirectionalLight3D
## Your sky. If it uses a ProceduralSkyMaterial, the water reflects its colours.
@export var world_environment: WorldEnvironment
## Floor and rock materials that show caustics. The sea fills in their caustic settings.
@export var caustic_materials: Array[ShaderMaterial]:
	set(v):
		caustic_materials = v
		_apply_settings()

@export_group("Underwater")
## Draw the waterline and the underwater fog.
@export var underwater_enabled := true
## Dim the sun and the sky's light as the camera goes deeper.
@export var dim_light_with_depth := true

## The wave formula and clock. Most games only need height_at() and depth_of().
var waves := FacetSeaWaves.new()

var _surface: Surface
var _underwater: Underwater
var _ease_from := Vector2.ZERO
var _ease_time := INF


func _init() -> void:
	# Move the waves before anything reads them in the same physics step, and draw after the
	# camera has moved.
	process_physics_priority = -100
	process_priority = 100


func _enter_tree() -> void:
	if settings == null:
		settings = FacetSeaSettings.new()
	if _surface == null:
		_surface = Surface.new()
		add_child(_surface, false, Node.INTERNAL_MODE_BACK)
	if _underwater == null and not Engine.is_editor_hint():
		_underwater = Underwater.new()
		_underwater.visible = false
		add_child(_underwater, false, Node.INTERNAL_MODE_BACK)
	var size := _target_size()
	waves.set_size(size.x, size.y)
	_ease_time = INF
	_follow_node()
	_apply_settings()


func _exit_tree() -> void:
	if _underwater:
		_underwater.restore_light()


func _validate_property(property: Dictionary) -> void:
	if property.name in ["custom_swell", "custom_chop"] and sea_state != SeaState.CUSTOM:
		property.usage &= ~PROPERTY_USAGE_EDITOR


func _physics_process(delta: float) -> void:
	waves.time += delta
	_follow_node()
	if _ease_time != INF:
		_ease_time += delta
		var k := clampf(_ease_time / maxf(settings.sea_state_change_seconds, 0.001), 0.0, 1.0)
		var size := _ease_from.lerp(_target_size(), k)
		waves.set_size(size.x, size.y)
		if k >= 1.0:
			_ease_time = INF


func _process(_delta: float) -> void:
	waves.update_material(_surface.material)
	_match_sky()
	if _underwater == null:
		return
	var cam := get_viewport().get_camera_3d()
	var on := underwater_enabled and cam != null and is_visible_in_tree()
	_underwater.visible = on
	if not on:
		_underwater.restore_light()
		return
	var env: Environment = world_environment.environment if world_environment else null
	var t := waves.visual_time()
	var eye := cam.global_position
	var depth := height_at(eye, t) - eye.y
	# Close to the surface, hand over the drawn faces themselves, so the waterline fits them exactly.
	# Farther away the whole screen is on one side of the water.
	var near_surface := absf(depth) < maxf(3.0, settings.face_size) + cam.near * 3.0
	_underwater.set_water(eye, depth > 0.0, waves.sea_level,
			_surface.faces_near(eye, t, waves) if near_surface else PackedVector3Array())
	_underwater.update(cam, depth, settings, sun if dim_light_with_depth else null,
			env if dim_light_with_depth else null)


## World height (Y) of the water straight above or below a world point.
## Leave t alone for "now". Pass waves.visual_time() for something placed in _process().
func height_at(world_position: Vector3, t := NAN) -> float:
	return waves.height_at(world_position, waves.time if is_nan(t) else t)


## World height (Y) of the flat face drawn at a world point. height_at() is the smooth wave the faces
## are cut from, and costs less; use this one when something must sit exactly on what you see.
func drawn_height_at(world_position: Vector3, t := NAN) -> float:
	var when := waves.time if is_nan(t) else t
	var faces := _surface.faces_near(world_position, when, waves)
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(
				Vector3(0.0, 1000.0, 0.0), Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			return world_position.y + hit.y
	return height_at(world_position, when)


## How far a world point is under the water (negative: above it).
func depth_of(world_position: Vector3) -> float:
	return height_at(world_position) - world_position.y


func _target_size() -> Vector2:
	return STATE_SIZES.get(sea_state, Vector2(custom_swell, custom_chop))


func _start_easing() -> void:
	if not is_inside_tree():
		return
	if Engine.is_editor_hint():
		var size := _target_size()
		waves.set_size(size.x, size.y)
	else:
		_ease_from = Vector2(waves.swell, waves.chop)
		_ease_time = 0.0


func _follow_node() -> void:
	var p := global_position
	if waves.center != Vector2(p.x, p.z) or waves.sea_level != p.y:
		waves.center = Vector2(p.x, p.z)
		waves.sea_level = p.y
		for m in caustic_materials:
			if m:
				m.set_shader_parameter(&"caustic_sea_level", p.y)
	_surface.global_transform = Transform3D(Basis.IDENTITY, p)


func _apply_settings() -> void:
	if settings == null or _surface == null:
		return
	waves.set_direction(settings.wave_direction)
	waves.fade_start = settings.wave_fade_start
	waves.fade_end = maxf(settings.wave_fade_end, settings.wave_fade_start + 1.0)
	_surface.apply(settings)
	if _underwater:
		_underwater.apply(settings)
	for m in caustic_materials:
		if m:
			_apply_caustics(m)


func _apply_caustics(m: ShaderMaterial) -> void:
	m.set_shader_parameter(&"caustic_sea_level", waves.sea_level)
	m.set_shader_parameter(&"caustic_color", settings.caustic_color)
	m.set_shader_parameter(&"caustic_strength", settings.caustic_strength)
	m.set_shader_parameter(&"caustic_scale", settings.caustic_scale)
	m.set_shader_parameter(&"caustic_fade_depth", settings.caustic_fade_depth)
	m.set_shader_parameter(&"caustic_speed", settings.caustic_speed)
	m.set_shader_parameter(&"caustic_line_width", settings.caustic_line_width)
	m.set_shader_parameter(&"caustic_glow", settings.caustic_glow)


## Copy the sky's colours and the sun's direction, so the simple reflection matches them.
func _match_sky() -> void:
	var zenith := settings.sky_zenith_color
	var horizon := settings.sky_horizon_color
	if world_environment and world_environment.environment and world_environment.environment.sky:
		var sky := world_environment.environment.sky.sky_material as ProceduralSkyMaterial
		if sky:
			zenith = sky.sky_top_color
			horizon = sky.sky_horizon_color
	var m := _surface.material
	m.set_shader_parameter(&"sky_zenith", zenith)
	m.set_shader_parameter(&"sky_horizon", horizon)
	if sun:
		m.set_shader_parameter(&"sun_direction", sun.global_basis.z)
		m.set_shader_parameter(&"sun_color", sun.light_color if sun.is_visible_in_tree() else Color.BLACK)

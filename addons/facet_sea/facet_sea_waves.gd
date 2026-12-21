@tool
class_name FacetSeaWaves
extends RefCounted
## The wave formula and the wave clock of one FacetSea.
##
## GDScript half of a pair: the shader half is shaders/waves.gdshaderinc. Change the two together.
##
## These are "Gerstner" waves: each one moves the water in a small circle as it passes, so crests
## are a little sharp and troughs a little flat. Four long swells roll the sea; four shorter "chop"
## waves make neighbouring faces tilt differently.

const GRAVITY := 9.81
## Number of waves. The shader's arrays have exactly this many.
const COUNT := 8
## Each wave: direction (degrees), wavelength (m), height (m), steepness (0 to 1), phase, chop?
const TRAINS := [
	[0.0, 64.0, 0.85, 0.6, 0.0, false],
	[28.0, 41.0, 0.55, 0.6, 1.7, false],
	[-37.0, 23.0, 0.3, 0.55, 4.1, false],
	[71.0, 12.5, 0.14, 0.5, 2.6, false],
	[112.0, 15.0, 0.32, 0.45, 0.9, true],
	[-74.0, 10.5, 0.22, 0.45, 3.3, true],
	[151.0, 18.0, 0.3, 0.45, 5.2, true],
	[43.0, 8.5, 0.13, 0.4, 1.1, true],
]
## Steps used to find which water ends up above a point (the waves move water sideways).
const SOLVE_STEPS := 5
## Past this size waves grow taller but push the water no farther sideways. Any more and crests would
## fold over themselves, and height_at() would no longer have one answer.
const MAX_SIDEWAYS_SIZE := 2.0

## Wave clock in seconds. Save and restore it to bring back the same sea.
var time := 0.0
## Middle of the sea (world X and Z) and its resting height (world Y).
var center := Vector2.ZERO
var sea_level := 0.0
## Waves fade to calm between these distances from the middle.
var fade_start := 170.0
var fade_end := 420.0
## Size of the long swells and of the short chop. Change them with set_size().
var swell := 1.0
var chop := 0.9
## Turns every wave, in degrees.
var direction := 0.0

var _a: Array[Vector4] = []
var _b: Array[Vector4] = []
var _version := 0
# Shared by every sea, so a material handed from one sea to another always gets the new numbers.
static var _last_version := 0


func _init() -> void:
	_build()


func set_size(new_swell: float, new_chop: float) -> void:
	if new_swell != swell or new_chop != chop:
		swell = new_swell
		chop = new_chop
		_build()


func set_direction(degrees: float) -> void:
	if degrees != direction:
		direction = degrees
		_build()


## The clock for drawing: the physics clock plus the part of a step since the last one, so the
## water moves smoothly when the screen draws faster than physics runs.
func visual_time() -> float:
	return time + Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)


## How far the water that rests at world point p0 (X and Z) is moved by the waves at time t.
func offset(p0: Vector2, t: float) -> Vector3:
	var fade := 1.0 - smoothstep(fade_start, fade_end, p0.distance_to(center))
	if fade <= 0.0:
		return Vector3.ZERO
	var o := Vector3.ZERO
	for i in COUNT:
		var a := _a[i]
		var b := _b[i]
		var f := a.z * (a.x * p0.x + a.y * p0.y) - b.x * t + b.z
		var c := cos(f)
		o.x += a.x * b.y * c
		o.z += a.y * b.y * c
		o.y += a.w * sin(f)
	return o * fade


## Where the water that is above or below world point xz (X and Z) at time t rests when calm.
func rest_point(xz: Vector2, t: float) -> Vector2:
	var p0 := xz
	for i in SOLVE_STEPS:
		var o := offset(p0, t)
		p0 = xz - Vector2(o.x, o.z)
	return p0


## World height (Y) of the water straight above or below world point p, at time t.
func height_at(p: Vector3, t: float) -> float:
	return sea_level + offset(rest_point(Vector2(p.x, p.z), t), t).y


## Fill in the wave numbers of a material whose shader includes shaders/waves.gdshaderinc.
## Call it every frame.
func update_material(mat: ShaderMaterial) -> void:
	if mat.get_meta(&"facet_wave_version", -1) != _version:
		mat.set_meta(&"facet_wave_version", _version)
		mat.set_shader_parameter(&"wave_a", _a)
		mat.set_shader_parameter(&"wave_b", _b)
	mat.set_shader_parameter(&"wave_time", visual_time())
	mat.set_shader_parameter(&"wave_center", center)
	mat.set_shader_parameter(&"wave_sea_level", sea_level)
	mat.set_shader_parameter(&"wave_fade_start", fade_start)
	mat.set_shader_parameter(&"wave_fade_end", fade_end)


func _build() -> void:
	_a.clear()
	_b.clear()
	for s: Array in TRAINS:
		var size := chop if s[5] else swell
		var ang := deg_to_rad(float(s[0]) + direction)
		var k := TAU / float(s[1])
		var side := float(s[3]) / (k * COUNT) * minf(size, MAX_SIDEWAYS_SIZE)
		_a.append(Vector4(cos(ang), sin(ang), k, float(s[2]) * size))
		_b.append(Vector4(sqrt(GRAVITY * k), side, float(s[4]), 0.0))
	_last_version += 1
	_version = _last_version

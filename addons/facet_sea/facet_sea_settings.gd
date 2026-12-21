@tool
class_name FacetSeaSettings
extends Resource
## How a FacetSea looks. Save it as a .tres file to share one look between scenes.


@export_group("Waves")
## Turns the whole sea, in degrees.
@export_range(-180.0, 180.0, 1.0) var wave_direction: float = 0.0:
	set(v): wave_direction = v; emit_changed()
## Seconds a change of sea state takes.
@export_range(0.0, 60.0, 0.1, "suffix:s") var sea_state_change_seconds: float = 4.0:
	set(v): sea_state_change_seconds = v; emit_changed()
## Distance from the middle of the sea where waves start to calm down.
@export_range(1.0, 2000.0, 1.0, "suffix:m") var wave_fade_start: float = 170.0:
	set(v): wave_fade_start = v; emit_changed()
## Distance from the middle where the sea is flat, so the horizon stays still.
@export_range(2.0, 4000.0, 1.0, "suffix:m") var wave_fade_end: float = 420.0:
	set(v): wave_fade_end = v; emit_changed()

@export_group("Mesh")
## Width of one face near the middle. Smaller costs more.
@export_range(1.0, 12.0, 0.5, "suffix:m") var face_size: float = 4.0:
	set(v): face_size = v; emit_changed()
## How uneven the faces are (0: a regular grid).
@export_range(0.0, 0.45, 0.01) var face_jitter: float = 0.3:
	set(v): face_jitter = v; emit_changed()
## Half the width of the detailed area. Faces grow larger outside it.
@export_range(20.0, 500.0, 1.0, "suffix:m") var detail_half_size: float = 150.0:
	set(v): detail_half_size = v; emit_changed()
## Half the width of the whole surface.
@export_range(100.0, 8000.0, 10.0, "suffix:m") var half_size: float = 2000.0:
	set(v): half_size = v; emit_changed()

@export_group("Surface")
## The water's own colour, seen from above.
@export var water_color: Color = Color(0.03, 0.2, 0.26):
	set(v): water_color = v; emit_changed()
## Reflected sky straight up. Used when the sea has no ProceduralSkyMaterial to copy.
@export var sky_zenith_color: Color = Color(0.22, 0.42, 0.75):
	set(v): sky_zenith_color = v; emit_changed()
## Reflected sky at the horizon. Used when the sea has no ProceduralSkyMaterial to copy.
@export var sky_horizon_color: Color = Color(0.65, 0.78, 0.9):
	set(v): sky_horizon_color = v; emit_changed()
## How different neighbouring faces are in brightness.
@export_range(0.0, 0.2, 0.005) var face_tone: float = 0.035:
	set(v): face_tone = v; emit_changed()
## How much faces brighten toward the sun and darken away from it.
@export_range(0.0, 1.0, 0.01) var face_sun_shading: float = 0.3:
	set(v): face_sun_shading = v; emit_changed()
## Sun glint: higher is tighter and flickers more.
@export_range(5.0, 500.0, 1.0) var glint_sharpness: float = 23.0:
	set(v): glint_sharpness = v; emit_changed()
## Sun glint: brightness.
@export_range(0.0, 5.0, 0.05) var glint_strength: float = 3.4:
	set(v): glint_strength = v; emit_changed()
## Camera distance where faces start to settle flat, which stops far flicker.
@export_range(0.0, 500.0, 1.0, "suffix:m") var settle_start: float = 40.0:
	set(v): settle_start = v; emit_changed()
## Camera distance where faces have settled.
@export_range(1.0, 2000.0, 1.0, "suffix:m") var settle_end: float = 220.0:
	set(v): settle_end = v; emit_changed()

@export_group("Surface from below")
## The bright window straight up.
@export var window_color: Color = Color(0.6, 0.88, 0.92):
	set(v): window_color = v; emit_changed()
## The dark surface around the window.
@export var underside_color: Color = Color(0.03, 0.2, 0.24):
	set(v): underside_color = v; emit_changed()

@export_group("Underwater")
## Fog colour near the surface.
@export var fog_shallow_color: Color = Color(0.13, 0.62, 0.64):
	set(v): fog_shallow_color = v; emit_changed()
## Fog colour in the deep.
@export var fog_deep_color: Color = Color(0.0, 0.02, 0.035):
	set(v): fog_deep_color = v; emit_changed()
## Depth where the fog has fully turned to the deep colour.
@export_range(5.0, 400.0, 1.0, "suffix:m") var fog_full_depth: float = 100.0:
	set(v): fog_full_depth = v; emit_changed()
## Higher: the fog turns dark sooner on the way down.
@export_range(0.2, 4.0, 0.05) var fog_darkness: float = 1.0:
	set(v): fog_darkness = v; emit_changed()
## Fog thickness near the surface.
@export_range(0.001, 0.5, 0.001) var fog_density_shallow: float = 0.02:
	set(v): fog_density_shallow = v; emit_changed()
## Fog thickness in the deep.
@export_range(0.001, 0.5, 0.001) var fog_density_deep: float = 0.065:
	set(v): fog_density_deep = v; emit_changed()
## How fast the water soaks up red, green and blue light, per meter.
@export var absorption: Vector3 = Vector3(0.04, 0.014, 0.009):
	set(v): absorption = v; emit_changed()
## Fine noise that hides colour stripes in dark water.
@export_range(0.0, 4.0, 0.1) var dither: float = 1.5:
	set(v): dither = v; emit_changed()
## Colour of the line where the water cuts the screen.
@export var waterline_color: Color = Color(0.02, 0.1, 0.12):
	set(v): waterline_color = v; emit_changed()
## Thickness of that line.
@export_range(0.0, 0.1, 0.001, "suffix:m") var waterline_width: float = 0.004:
	set(v): waterline_width = v; emit_changed()

@export_group("Light with depth")
## Depth of the camera where the sun and sky light are at their dimmest.
@export_range(5.0, 400.0, 1.0, "suffix:m") var light_fade_depth: float = 100.0:
	set(v): light_fade_depth = v; emit_changed()
## Share of the sun light left at that depth.
@export_range(0.0, 1.0, 0.01) var sun_left_deep: float = 0.15:
	set(v): sun_left_deep = v; emit_changed()
## Share of the sky light left at that depth.
@export_range(0.0, 1.0, 0.01) var sky_light_left_deep: float = 0.12:
	set(v): sky_light_left_deep = v; emit_changed()

@export_group("Caustics")
## Colour of the light net on the floor.
@export var caustic_color: Color = Color(0.8, 0.97, 1.0):
	set(v): caustic_color = v; emit_changed()
## Brightness.
@export_range(0.0, 5.0, 0.05) var caustic_strength: float = 0.75:
	set(v): caustic_strength = v; emit_changed()
## Pattern scale (higher: smaller triangles).
@export_range(0.02, 2.0, 0.01) var caustic_scale: float = 0.2:
	set(v): caustic_scale = v; emit_changed()
## Every this many meters of depth, the light falls to about a third.
@export_range(1.0, 100.0, 0.5, "suffix:m") var caustic_fade_depth: float = 14.0:
	set(v): caustic_fade_depth = v; emit_changed()
## How fast the net drifts.
@export_range(0.0, 5.0, 0.05) var caustic_speed: float = 1.15:
	set(v): caustic_speed = v; emit_changed()
## Width of the light lines, as a share of a triangle's side.
@export_range(0.01, 0.4, 0.01) var caustic_line_width: float = 0.07:
	set(v): caustic_line_width = v; emit_changed()
## How brightly whole triangles light up next to the lines.
@export_range(0.0, 1.0, 0.05) var caustic_glow: float = 0.65:
	set(v): caustic_glow = v; emit_changed()

extends Node3D
## The Facet Sea demo: builds a sandy floor with a few rocks, and shows help text and frame rate.

const STATES := ["Calm", "Normal", "Rough", "Very rough"]
const FLOOR_HALF := 160
const FLOOR_STEP := 4

@export var sea: FacetSea
@export var floor_material: ShaderMaterial
@export var rock_material: ShaderMaterial

var _label := Label.new()


func _ready() -> void:
	_build_floor()
	_place_rocks()
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(20, 16)
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.1, 0.15))
	_label.add_theme_constant_override(&"outline_size", 6)
	layer.add_child(_label)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	_label.text = "%d fps    Sea: %s (keys 1 to 4)    Camera depth: %.1f m\nHold right mouse to look, WASD to move, Q / E down / up, Shift faster, H hides this" % [
		Engine.get_frames_per_second(), STATES[sea.sea_state] if sea.sea_state < 4 else "Custom", sea.depth_of(cam.global_position)]


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if key >= KEY_1 and key <= KEY_4:
		sea.sea_state = key - KEY_1 as FacetSea.SeaState
	elif key == KEY_H:
		_label.visible = not _label.visible


## Depth grows away from the start, from a bright shelf to dark water.
static func floor_height(x: float, z: float) -> float:
	var depth := 9.0 + 45.0 * smoothstep(-20.0, -140.0, z)
	return -depth + 0.7 * sin(x * 0.11 + z * 0.07) + 0.5 * sin(x * 0.23 - z * 0.19) + 0.3 * sin(x * 0.41 + z * 0.37)


func _build_floor() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-FLOOR_HALF, FLOOR_HALF, FLOOR_STEP):
		for x in range(-FLOOR_HALF, FLOOR_HALF, FLOOR_STEP):
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var p := Vector2(x, z) + Vector2(corner * FLOOR_STEP)
				st.add_vertex(Vector3(p.x, floor_height(p.x, p.y), p.y))
	st.generate_normals()
	_add_mesh(st.commit(), floor_material)


func _place_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 26:
		var rock := SphereMesh.new()
		rock.radial_segments = rng.randi_range(5, 7)
		rock.rings = 3
		rock.radius = rng.randf_range(0.8, 2.6)
		rock.height = rock.radius * rng.randf_range(1.4, 2.8)
		var part := _add_mesh(rock, rock_material)
		var x := rng.randf_range(-35.0, 35.0)
		var z := rng.randf_range(-70.0, 5.0)
		part.position = Vector3(x, floor_height(x, z) + rock.radius * 0.3, z)
		part.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))


func _add_mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	add_child(part)
	return part

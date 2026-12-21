extends Node
## Needs a window: godot --path . --resolution 1920x1080 res://tests/gpu_check.tscn
## Compares the shader's wave heights with GDScript's, takes screenshots, and measures frame rate.

const SIZE := 128
const SPAN := 700.0
var out := ProjectSettings.globalize_path("res://tests/out/")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	FileAccess.open(out + ".gdignore", FileAccess.WRITE)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _compare_heights()
	await _pictures()
	get_tree().quit()


func _compare_heights() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var shader := Shader.new()
	# Height split into a coarse and a fine part, so half-precision pixels keep it exact enough.
	shader.code = """shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://addons/facet_sea/shaders/waves.gdshaderinc"
uniform float span; uniform float size;
void fragment() {
	vec2 xz = wave_center + (floor(UV * size) + 0.5) / size * span - span * 0.5;
	float h = facet_wave_height(xz) - wave_sea_level + 16.0;
	COLOR = vec4(floor(h), fract(h), 0.0, 1.0);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("span", SPAN)
	mat.set_shader_parameter("size", float(SIZE))
	var rect := ColorRect.new()
	rect.size = Vector2(SIZE, SIZE)
	rect.material = mat
	view.add_child(rect)
	for state in 4:
		var w := FacetSeaWaves.new()
		w.center = Vector2(37.0, -12.0)
		w.sea_level = 3.0
		w.set_direction(25.0)
		var s: Vector2 = FacetSea.STATE_SIZES[state]
		w.set_size(s.x, s.y)
		w.time = 123.4
		w.update_material(mat)
		mat.set_shader_parameter("wave_time", w.time)
		for i in 4: await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		var worst := 0.0
		var top := -100.0
		for y in SIZE:
			for x in SIZE:
				var c := img.get_pixel(x, y)
				var xz := w.center + (Vector2(x, y) + Vector2(0.5, 0.5)) / SIZE * SPAN - Vector2.ONE * SPAN * 0.5
				var gd := w.height_at(Vector3(xz.x, 0, xz.y), w.time) - w.sea_level
				worst = maxf(worst, absf(c.r + c.g - 16.0 - gd))
				top = maxf(top, gd)
		print("HEIGHTS state %d: %d points, worst difference %.5f m, highest %.2f m, format %d" % [state, SIZE * SIZE, worst, top, img.get_format()])
	view.queue_free()


func _pictures() -> void:
	var demo: Node3D = load("res://addons/facet_sea/demo/demo.tscn").instantiate()
	add_child(demo)
	var cam: Camera3D = demo.get_node("Camera")
	var sea: FacetSea = demo.get_node("FacetSea")
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var shots := [
		["above", Vector3(0, 4, 4), Vector3(-8, 0, 0), 1],
		["above_glint", Vector3(0, 6, 4), Vector3(-10, 210, 0), 1],
		["waterline_a", Vector3(0, INF, 0), Vector3(0, 0, 0), 1, 0.0],
		["waterline_b", Vector3(0, INF, 0), Vector3(0, 90, 0), 1, 0.02],
		["waterline_c", Vector3(6, INF, 0), Vector3(-5, 180, 0), 1, -0.01],
		["waterline_d", Vector3(-9, INF, 5), Vector3(0, 40, 15), 2, 0.01],
		["waterline_e", Vector3(20, INF, 3), Vector3(5, -60, 0), 3, 0.0],
		["under_floor", Vector3(0, -4, 4), Vector3(-22, 0, 0), 1],
		["under_up", Vector3(0, -6, 0), Vector3(50, 0, 0), 1],
		["deep", Vector3(0, -30, -90), Vector3(5, 0, 0), 1],
		["rough", Vector3(0, 9, 10), Vector3(-10, 0, 0), 2],
		["very_rough", Vector3(0, 11, 10), Vector3(-10, 0, 0), 3],
	]
	demo._label.visible = false
	sea.settings.sea_state_change_seconds = 0.0
	for s in shots:
		sea.sea_state = s[3]
		cam.position = s[1] if s[1].y != INF else Vector3(0, 0, 0)
		cam.rotation_degrees = s[2]
		for i in 40:
			if s[1].y == INF: cam.position.y = sea.drawn_height_at(cam.position, sea.waves.visual_time()) + s[4]
			await get_tree().process_frame
		var gpu := 0.0
		var from := Time.get_ticks_usec()
		for i in 200:
			if s[1].y == INF: cam.position.y = sea.drawn_height_at(cam.position, sea.waves.visual_time()) + s[4]
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var fps := 200.0 / ((Time.get_ticks_usec() - from) / 1e6)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(out + s[0] + ".png")
		print("SHOT %s: %dx%d, %.0f fps, GPU %.2f ms" % [s[0], img.get_width(), img.get_height(), fps, gpu / 200.0])

extends SceneTree
## Run: godot --headless --fixed-fps 60 --path . -s tests/headless_check.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	fails += int(not ok)


func _initialize() -> void:
	_run()


func _run() -> void:
	var demo: Node3D = load("res://addons/facet_sea/demo/demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	var sea: FacetSea = demo.get_node("FacetSea")
	var sun: DirectionalLight3D = demo.get_node("Sun")
	var env: Environment = demo.get_node("WorldEnvironment").environment
	var cam: Camera3D = demo.get_node("Camera")
	for i in 5: await physics_frame
	check(sea.waves.time > 0.0, "clock runs")
	check(sea.get_child_count() == 0 and sea.get_child_count(true) == 2, "surface and underwater are internal children")
	var rng := RandomNumberGenerator.new()
	# Does the solver really land on the asked point? Leftover sideways error per sea state.
	for s in 4:
		var size: Vector2 = FacetSea.STATE_SIZES[s]
		var w := FacetSeaWaves.new()
		w.set_size(size.x, size.y)
		var worst := 0.0
		var top := 0.0
		for i in 20000:
			var q := Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 150))
			var t := rng.randf() * 600.0
			var p0 := q
			for k in FacetSeaWaves.SOLVE_STEPS:
				var o := w.offset(p0, t)
				p0 = q - Vector2(o.x, o.z)
			var e := w.offset(p0, t)
			var h2 := p0
			for k in 60:
				var o := w.offset(h2, t)
				h2 = h2.lerp(q - Vector2(o.x, o.z), 0.5)
			worst = maxf(worst, absf(e.y - w.offset(h2, t).y))
			top = maxf(top, e.y)
		print("  state %d: worst height error %.4f m, highest crest %.2f m" % [s, worst, top])
		check(worst < 0.05, "height solver is within 5 cm")
	# The drawn faces: every corner lies on the wave, and the looked-up face is close to it.
	for s in 4:
		var size: Vector2 = FacetSea.STATE_SIZES[s]
		sea.waves.set_size(size.x, size.y)
		var gap := 0.0
		var misses := 0
		var corner := 0.0
		for i in 1500:
			var q := Vector3(rng.randf_range(-300, 300), rng.randf_range(-5, 5), rng.randf_range(-300, 300))
			var near := absf(q.x) < 140.0 and absf(q.z) < 140.0
			var t := rng.randf() * 600.0
			var faces: PackedVector3Array = sea._surface.faces_near(q, t, sea.waves)
			var inside := 0
			for k in range(0, faces.size(), 3):
				if Geometry2D.point_is_inside_triangle(Vector2.ZERO, Vector2(faces[k].x, faces[k].z), Vector2(faces[k + 1].x, faces[k + 1].z), Vector2(faces[k + 2].x, faces[k + 2].z)): inside += 1
			if inside == 0: misses += 1
			if near:
				gap = maxf(gap, absf(sea.drawn_height_at(q, t) - sea.height_at(q, t)))
				corner = maxf(corner, absf(faces[0].y + q.y - sea.height_at(q + faces[0], t)))
		print("  state %d: drawn face vs smooth wave up to %.2f m apart, corners off by %.3f m, %d misses" % [s, gap, corner, misses])
		check(misses == 0, "a drawn face is found at every point")
	var normal: Vector2 = FacetSea.STATE_SIZES[1]
	sea.waves.set_size(normal.x, normal.y)
	var t0 := Time.get_ticks_usec()
	for i in 1000: sea._surface.faces_near(Vector3(i * 0.1, 0, 0), 5.0, sea.waves)
	print("  looking up faces: %.0f us" % ((Time.get_ticks_usec() - t0) / 1000.0))
	t0 = Time.get_ticks_usec()
	for i in 1000: sea.height_at(Vector3(i * 0.1, 0, 0), 5.0)
	print("  height_at: %.0f us" % ((Time.get_ticks_usec() - t0) / 1000.0))
	# Moving the node moves the sea.
	var before := sea.height_at(Vector3(3, 0, 4), 10.0)
	sea.position.y = 12.0
	await physics_frame
	await physics_frame
	check(absf(sea.height_at(Vector3(3, 0, 4), 10.0) - before - 12.0) < 0.001, "sea level follows the node")
	check(is_equal_approx(demo.floor_material.get_shader_parameter("caustic_sea_level"), 12.0), "caustics follow the sea level")
	sea.position = Vector3(1000, 0, 0)
	await physics_frame
	await physics_frame
	check(sea.height_at(Vector3(0, 0, 0)) == 0.0 and sea.height_at(Vector3(1000, 0, 0)) != 0.0, "waves are around the node")
	sea.position = Vector3.ZERO
	# Easing.
	sea.sea_state = FacetSea.SeaState.ROUGH
	await physics_frame
	await physics_frame
	check(sea.waves.swell > 1.0 and sea.waves.swell < 1.1, "sea state eases")
	for i in 250: await physics_frame
	check(is_equal_approx(sea.waves.swell, 2.0) and is_equal_approx(sea.waves.chop, 1.9), "sea state arrives")
	# Light dimming.
	cam.position.y = -50.0
	await process_frame
	await process_frame
	check(sun.light_energy < 0.9 and env.fog_density == 0.0, "light dims with depth")
	sun.light_energy = 2.0
	await process_frame
	await process_frame
	check(sun.light_energy < 1.9 and sun.light_energy > 0.6, "someone else's sun change is kept")
	cam.position.y = 20.0
	await process_frame
	await process_frame
	check(is_equal_approx(sun.light_energy, 2.0) and is_equal_approx(env.fog_density, 0.0012), "light comes back above water")
	cam.position.y = -50.0
	await process_frame
	await process_frame
	demo.remove_child(sea)
	check(is_equal_approx(sun.light_energy, 2.0) and is_equal_approx(env.ambient_light_energy, 1.0), "removing the sea restores the light")
	demo.add_child(sea)
	await process_frame
	check(sea.get_child_count(true) == 2, "adding it again works")
	# A bare sea with nothing assigned, and settings changes.
	var bare := FacetSea.new()
	root.add_child(bare)
	bare.settings.face_size = 8.0
	bare.settings.glint_strength = 1.0
	bare.settings = FacetSeaSettings.new()
	bare.settings = null
	await physics_frame
	await process_frame
	check(true, "bare sea ran")
	print("RESULT: %d failed" % fails)
	quit(fails)

extends Node3D
## The simplest way to float something: read the water height at three spots around it, then sit at
## the average height and lean with the slope. It is small, so it reads the drawn faces; a ship could
## use height_at(), which costs less.

@export var sea: FacetSea
## Distance from the middle to each spot. Larger things should read farther apart.
@export var reach := 1.2


func _ready() -> void:
	_add_part(1.0, 1.0, 0.7, Color(0.85, 0.25, 0.15), 0.0)
	_add_part(0.55, 0.12, 1.8, Color(0.95, 0.9, 0.8), 1.2)


func _physics_process(_delta: float) -> void:
	var p := global_position
	var a := p + Vector3(0.0, 0.0, -reach)
	var b := p + Vector3(-reach, 0.0, reach)
	var c := p + Vector3(reach, 0.0, reach)
	a.y = sea.drawn_height_at(a)
	b.y = sea.drawn_height_at(b)
	c.y = sea.drawn_height_at(c)
	var up := (b - a).cross(c - a).normalized()
	var side := up.cross(Vector3.BACK).normalized()
	global_basis = Basis(side, up, side.cross(up))
	global_position.y = (a.y + b.y + c.y) / 3.0


func _add_part(bottom: float, top: float, height: float, color: Color, y: float) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 8
	shape.rings = 1
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	shape.material = paint
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.position.y = y
	add_child(part)

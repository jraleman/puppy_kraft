extends Node3D

## Original soft-edged toy puppy; its silhouette never becomes a collision source.

const Body = preload("res://games/puppy_kraft/sim/puppy_body.gd")
const Builder = preload("res://games/puppy_kraft/world/mesh_builder.gd")
const Mesher = preload("res://games/puppy_kraft/world/chunk_mesher.gd")

var reduced_motion := false
var _tail: Node3D
var _time := 0.0
var _material: StandardMaterial3D
var _nose_glow: MeshInstance3D


func _ready() -> void:
	var builder := Builder.new()
	var fur := Color("d9b283")
	var cream := Color("fff0d4")
	var dark := Color("423e3b")
	builder.soft_box(Vector3(-0.035, 0.015, 0), Vector3(0.35, 0.24, 0.25), 0.07, fur)
	builder.soft_box(Vector3(0.15, 0.11, 0), Vector3(0.21, 0.22, 0.25), 0.06, cream)
	builder.soft_box(Vector3(0.245, 0.075, 0), Vector3(0.10, 0.09, 0.17), 0.03, cream)
	builder.soft_box(Vector3(0.292, 0.087, 0), Vector3(0.045, 0.045, 0.09), 0.018, dark)
	for side: float in [-1.0, 1.0]:
		builder.soft_box(Vector3(0.105, 0.13, side * 0.13),
			Vector3(0.10, 0.22, 0.06), 0.025, Color("997354"))
		builder.soft_box(Vector3(0.207, 0.155, side * 0.12),
			Vector3(0.043, 0.051, 0.025), 0.01, dark)
		builder.soft_box(Vector3(0.218, 0.168, side * 0.135),
			Vector3(0.011, 0.013, 0.009), 0.003, Color.WHITE)
		builder.soft_box(Vector3(0.197, 0.192, side * 0.119),
			Vector3(0.049, 0.017, 0.02), 0.006, fur)
		for leg: float in [-0.135, 0.09]:
			builder.soft_box(Vector3(leg, -0.125, side * 0.085),
				Vector3(0.08, 0.15, 0.085), 0.025, cream)
			builder.soft_box(Vector3(leg + 0.015, -0.18, side * 0.085),
				Vector3(0.105, 0.06, 0.09), 0.022, cream)
	builder.soft_box(Vector3(0.075, 0.015, 0), Vector3(0.04, 0.23, 0.26),
		0.018, Color("639b9b"))
	builder.soft_box(Vector3(0.09, -0.065, 0.135), Vector3(0.04, 0.045, 0.018),
		0.007, Color("e1c385"))
	var material := StandardMaterial3D.new()
	_material = material
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.82
	var mesh := MeshInstance3D.new()
	mesh.mesh = builder.finish()
	mesh.material_override = material
	add_child(mesh)
	_tail = Node3D.new()
	_tail.position = Vector3(-0.20, 0.055, 0)
	add_child(_tail)
	var tail_builder := Builder.new()
	tail_builder.soft_box(Vector3(-0.04, 0.04, 0), Vector3(0.07, 0.16, 0.075), 0.025, fur)
	tail_builder.soft_box(Vector3(-0.065, 0.11, 0), Vector3(0.08, 0.065, 0.075), 0.025, cream)
	var tail_mesh := MeshInstance3D.new()
	tail_mesh.mesh = tail_builder.finish()
	tail_mesh.material_override = material
	_tail.add_child(tail_mesh)
	var nose := Builder.new()
	nose.box(Vector3(0.309, 0.085, 0.015), Vector3(0.012, 0.024, 0.035), Color("f5dfa4"))
	_nose_glow = MeshInstance3D.new()
	_nose_glow.mesh = nose.finish()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	_nose_glow.material_override = glow
	add_child(_nose_glow)


func set_illumination(color: Color, dark: bool) -> void:
	_material.albedo_color = color
	_nose_glow.visible = dark


func present(body: Body, delta: float) -> void:
	position = Vector3(body.position.x * Mesher.CELL_METRES,
		-body.position.y * Mesher.CELL_METRES, 0.30)
	rotation.y = 0.0 if body.facing > 0 else PI
	if not reduced_motion:
		_time += delta
	if _tail != null:
		_tail.rotation.z = 0.0 if reduced_motion else sin(_time * 9.0) * 0.22

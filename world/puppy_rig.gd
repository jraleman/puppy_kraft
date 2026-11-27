extends Node3D

## A bevelled block-world mascot; its silhouette never becomes a collision source.

const Body = preload("res://games/puppy_kraft/sim/puppy_body.gd")
const Builder = preload("res://games/puppy_kraft/world/mesh_builder.gd")
const Mesher = preload("res://games/puppy_kraft/world/chunk_mesher.gd")
const Detail = preload("res://scripts/miniature_detail.gd")

var reduced_motion := false
var _tail: Node3D
var _neck: Node3D
var _time := 0.0
var _material: ShaderMaterial
var _nose_glow: MeshInstance3D


func _ready() -> void:
	var builder := Builder.new()
	var fur := Color("dd995c")
	var cream := Color("fff0d4")
	var dark := Color("393346")
	builder.soft_box(Vector3(-0.035, 0.015, 0), Vector3(0.35, 0.24, 0.25), 0.07, fur)
	var face := Builder.new()
	face.soft_box(Vector3(0.15, 0.112, 0), Vector3(0.227, 0.241, 0.255), 0.058, cream)
	face.soft_box(Vector3(0.245, 0.075, 0), Vector3(0.10, 0.09, 0.17), 0.03, cream)
	face.soft_box(Vector3(0.292, 0.087, 0), Vector3(0.045, 0.045, 0.09), 0.018, dark)
	face.soft_box(Vector3(0.247, 0.044, 0), Vector3(0.092, 0.043, 0.142), 0.012, dark)
	face.soft_box(Vector3(0.262, 0.024, 0.012), Vector3(0.071, 0.030, 0.077), 0.012,
		Color("d18e86"))
	for side: float in [-1.0, 1.0]:
		face.soft_box(Vector3(0.095, 0.119, side * 0.127),
			Vector3(0.105, 0.219, 0.091), 0.038, Color("9c644f"))
		face.soft_box(Vector3(0.089, 0.120, side * 0.168),
			Vector3(0.055, 0.121, 0.018), 0.008, Color("774f49"))
		face.soft_box(Vector3(0.192, 0.156, side * 0.122),
			Vector3(0.087, 0.084, 0.032), 0.016, Color.WHITE)
		face.soft_box(Vector3(0.206, 0.155, side * 0.137),
			Vector3(0.052, 0.059, 0.017), 0.009, dark)
		face.box(Vector3(0.217, 0.169, side * 0.147),
			Vector3(0.016, 0.016, 0.006), Color.WHITE)
		face.soft_box(Vector3(0.195, 0.201 + 0.007 * side, side * 0.119),
			Vector3(0.063, 0.019, 0.024), 0.007, Color("ae714e"))
		for fleck in 3:
			builder.box(Vector3(-0.147 + fleck * 0.031, 0.060 + (fleck % 2) * 0.023, side * 0.123),
				Vector3(0.035, 0.027, 0.010), Color("bc7c52"))
		for leg: float in [-0.135, 0.09]:
			builder.soft_box(Vector3(leg, -0.075, side * 0.092),
				Vector3(0.114, 0.141, 0.088), 0.035, fur)
			builder.soft_box(Vector3(leg, -0.125, side * 0.085),
				Vector3(0.08, 0.15, 0.085), 0.025, cream)
			builder.soft_box(Vector3(leg + 0.015, -0.18, side * 0.085),
				Vector3(0.105, 0.06, 0.09), 0.022, cream)
		for spot in 2:
			face.box(Vector3(0.238 + spot * 0.025, 0.069, side * 0.085),
				Vector3(0.014, 0.014, 0.006), dark)
	builder.soft_box(Vector3(0.075, 0.015, 0), Vector3(0.04, 0.23, 0.26),
		0.018, Color("32a5a5"))
	builder.soft_box(Vector3(0.076, -0.002, 0.139), Vector3(0.038, 0.047, 0.018),
		0.007, Color("e1c385"))
	_material = Detail.ink().duplicate() as ShaderMaterial
	var mesh := MeshInstance3D.new()
	mesh.mesh = builder.finish()
	mesh.material_override = _material
	add_child(mesh)
	_neck = Node3D.new()
	_neck.position = Vector3(0.073, 0.077, 0)
	add_child(_neck)
	var portrait := MeshInstance3D.new()
	portrait.mesh = face.finish()
	portrait.position = -_neck.position
	portrait.material_override = _material
	_neck.add_child(portrait)
	_tail = Node3D.new()
	_tail.position = Vector3(-0.20, 0.055, 0)
	add_child(_tail)
	var tail_builder := Builder.new()
	tail_builder.soft_box(Vector3(-0.04, 0.04, 0), Vector3(0.07, 0.16, 0.075), 0.025, fur)
	tail_builder.soft_box(Vector3(-0.065, 0.11, 0), Vector3(0.08, 0.065, 0.075), 0.025, cream)
	var tail_mesh := MeshInstance3D.new()
	tail_mesh.mesh = tail_builder.finish()
	tail_mesh.material_override = _material
	_tail.add_child(tail_mesh)
	var nose := Builder.new()
	nose.box(Vector3(0.309, 0.085, 0.015), Vector3(0.012, 0.024, 0.035), Color("f5dfa4"))
	_nose_glow = MeshInstance3D.new()
	_nose_glow.mesh = nose.finish()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	_nose_glow.material_override = glow
	_nose_glow.position = -_neck.position
	_neck.add_child(_nose_glow)


func set_illumination(color: Color, dark: bool) -> void:
	_material.set_shader_parameter("tint", color)
	_nose_glow.visible = dark


func present(body: Body, delta: float, sniffing := false) -> void:
	position = Vector3(body.position.x * Mesher.CELL_METRES,
		-body.position.y * Mesher.CELL_METRES, 0.30)
	rotation.y = 0.0 if body.facing > 0 else PI
	if not reduced_motion:
		_time += delta
	if _tail != null:
		_neck.rotation.z = -0.33 if sniffing else (0.22 if body.climbing else 0.0)
		_neck.rotation.x = -0.12 if sniffing else 0.0
		_tail.rotation.z = 0.0 if reduced_motion else sin(_time * 9.0) * 0.22

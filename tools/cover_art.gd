extends RefCounted

## The actual puppy and block mesher, staged without loading or saving a world.
const Helpers = preload("res://tools/cover_art_helpers.gd")
const Puppy = preload("res://games/puppy_kraft/world/puppy_rig.gd")
const Grid = preload("res://games/puppy_kraft/sim/world_grid.gd")
const Blocks = preload("res://games/puppy_kraft/sim/blocks.gd")
const Mesher = preload("res://games/puppy_kraft/world/chunk_mesher.gd")


## A warm meadow cutaway, not the planned bosses, survival campaign or multiplayer.
static func design() -> Dictionary:
	return {
		"paper": Color("f1dfbd"), "ink": Color("38564b"), "accent": Color("89b56e"),
		"motif": "blocks", "camera": Vector3(18, 12, -4),
		"photo": Rect2(-5, 325, 1034, 595),
		"lettering": [
			{"text": "PUPPY", "at": Vector2(54, 179), "size": 188, "font": "round"},
			{"text": "KRAFT", "at": Vector2(58, 344), "size": 199},
			{"text": "DIG. SNIFF. BUILD.", "at": Vector2(62, 975), "size": 45, "font": "round"},
		],
	}


## This small staged block arrangement uses the real mesher, not a second voxel style.
static func build(parent: Node) -> Node:
	var root := Helpers.group(parent)
	var grid := Grid.new(42)
	for x in range(37, 41):
		for y in range(3, 5):
			var block := Blocks.GRASS if y == 3 else Blocks.MEADOW_SOIL
			if x == 40 and y == 4:
				block = Blocks.CRYSTAL
			assert(grid.set_block(Vector2i(x, y), block) == OK)
	var terrain := Helpers.mesh(root, Mesher.build(grid, Vector2i(1, 0)), Helpers.paint())
	terrain.position = Vector3(-19.5, 3, 0)
	var puppy := Puppy.new()
	Helpers.place(root, puppy, Vector3(0, 2.39, 0.25), Vector3(0, 0, 0), 4.3)
	puppy.set_illumination(Color.WHITE, false)
	return root

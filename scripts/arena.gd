extends Node2D

const Grid = preload("res://scripts/grid_manager.gd")

const VERGES := {
	"court": [
		[Vector2(75,266), 0.92, false], [Vector2(1529,264), 1.0, true],
		[Vector2(49,555), 0.72, false], [Vector2(1553,598), 0.78, true],
		[Vector2(59,795), 1.06, false], [Vector2(1535,800), 1.10, true]
	],
	"wood": [
		[Vector2(86,265), 1.20, false], [Vector2(1536,271), 1.21, true],
		[Vector2(60,498), 0.75, true], [Vector2(1550,603), 0.91, false],
		[Vector2(68,808), 1.05, false], [Vector2(1540,803), 1.04, true]
	],
	"yard": [
		[Vector2(85,267), 1.22, false], [Vector2(1525,270), 1.24, true],
		[Vector2(45,563), 0.78, false], [Vector2(1547,600), 0.90, true],
		[Vector2(69,803), 1.10, false], [Vector2(1530,795), 1.12, true]
	],
	"rime": [
		[Vector2(80,268), 1.01, false], [Vector2(1532,266), 1.03, true],
		[Vector2(52,560), 0.76, true], [Vector2(1550,602), 0.84, false],
		[Vector2(64,800), 1.06, false], [Vector2(1536,798), 1.09, true]
	]
}
var world := ""
var grid
var moving_barrier: Sprite2D

@onready var ground: TileMapLayer = $Ground
@onready var horizon: TextureRect = $Horizon
@onready var scenery: Node2D = $Scenery
@onready var fixtures: Node2D = $GroundFixtures

func setup(world_id: String, stage_grid) -> void:
	if world_id != world:
		world = world_id
		var panorama: Texture2D = load("res://assets/terrain/" + world + ".png")
		var skyline := AtlasTexture.new()
		skyline.atlas = panorama
		skyline.region = Rect2(0,0,panorama.get_width(),panorama.get_width() * 255.0 / 1600.0)
		horizon.texture = skyline
		rebuild_ground()
		rebuild_scenery()
	grid = stage_grid
	rebuild_fixtures()
	show()

func tile_at(point: Vector2) -> Vector2i:
	return ground.local_to_map(point - ground.position)

func sync_fixtures() -> void:
	if moving_barrier == null or moving_barrier.get_meta("tile") == grid.rail:
		return
	locate_fixture(moving_barrier, grid.rail)

func rebuild_ground() -> void:
	var pixels := Vector2i(Grid.CELL)
	var terrain_atlas := TileSetAtlasSource.new()
	terrain_atlas.texture = load("res://assets/terrain/tiles/" + world + ".png")
	terrain_atlas.texture_region_size = pixels
	for row in range(3):
		for column in range(4):
			terrain_atlas.create_tile(Vector2i(column, row))
	var atlas := TileSet.new()
	atlas.tile_size = pixels
	var source := atlas.add_source(terrain_atlas)
	ground.clear()
	ground.tile_set = atlas
	ground.position = Grid.center(Vector2i.ZERO) - ground.map_to_local(Vector2i.ZERO)
	for row in range(-1, Grid.ROWS + 2):
		for column in range(-3, Grid.COLS + 4):
			var cell := Vector2i(column, row)
			var texture_row := 0
			if row >= 0 and row < Grid.ROWS:
				texture_row = 1 if Grid.inside(cell) else 2
			var variation := posmod(column * 7 + row * 13 + column * row, 4)
			ground.set_cell(cell,source,Vector2i(variation,texture_row))

func rebuild_scenery() -> void:
	clear_children(scenery)
	var props := [
		load("res://assets/terrain/props/" + world + ".svg"),
		load("res://assets/terrain/props/" + world + "_low.svg")
	]
	var placements: Array = VERGES[world]
	for index in range(placements.size()):
		var placement: Array = placements[index]
		var prop: Texture2D = props[0 if index < 2 else 1]
		var sprite := Sprite2D.new()
		sprite.texture = prop
		sprite.position = placement[0]
		sprite.scale = Vector2.ONE * float(placement[1])
		sprite.offset.y = -prop.get_height() * 0.38
		sprite.flip_h = placement[2]
		scenery.add_child(sprite)

func rebuild_fixtures() -> void:
	clear_children(fixtures)
	moving_barrier = null
	if Grid.inside(grid.rail):
		lay_service_track()
	for tile in grid.blocked:
		add_fixture("root" if world == "wood" else "barrier", tile, 104.0)
	if Grid.inside(grid.trap):
		add_fixture("coil", grid.trap, 98.0)
	if Grid.inside(grid.rail):
		moving_barrier = add_fixture("barrier", grid.rail, 114.0)

func add_fixture(id: String, tile: Vector2i, width: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/terrain/props/" + id + ".svg")
	sprite.scale = Vector2.ONE * width / sprite.texture.get_width()
	locate_fixture(sprite, tile)
	fixtures.add_child(sprite)
	return sprite

func locate_fixture(sprite: Sprite2D, tile: Vector2i) -> void:
	sprite.set_meta("tile", tile)
	sprite.position = Grid.center(tile) + Vector2(0,12)

func lay_service_track() -> void:
	var center := Grid.center(Vector2i(6, 0)).x
	var top := Grid.ORIGIN.y + 2
	var bottom := Grid.ORIGIN.y + Grid.CELL.y * Grid.ROWS - 3
	for y in range(int(top + 7),int(bottom),28):
		track_segment(Vector2(center-27,y),Vector2(center+27,y+2),Color(0.20,0.21,0.20,0.51),7)
	for offset in [-18,18]:
		var x: float = center + offset
		track_segment(Vector2(x,top),Vector2(x,bottom),Color(0.24,0.26,0.25,0.64),4.5)
		track_segment(Vector2(x-1,top),Vector2(x-1,bottom),Color(0.81,0.72,0.55,0.29),1.5)

func track_segment(start: Vector2, finish: Vector2, tint: Color, width: float) -> void:
	var segment := Line2D.new()
	segment.points = PackedVector2Array([start,finish])
	segment.width = width
	segment.default_color = tint
	segment.antialiased = true
	fixtures.add_child(segment)

func clear_children(parent: Node) -> void:
	for old in parent.get_children():
		parent.remove_child(old)
		old.queue_free()

extends RefCounted

## Free-placement build field. Every cell is a potential plot; cells that sit
## on an approach route or the core plaza are excluded.

const ROWS := 9
const COLS := 15
const ORIGIN := Vector2(-11.2, -7.2)
const CELL := Vector2(1.6, 1.6)
const CORE := Vector2(-10.8, 0.0)
const CORE_CLEARANCE := 2.1

var plots: Dictionary = {}
var blocked: Array[Vector2i] = []
var path_tiles: Dictionary = {}

func _init(level: Dictionary, routes = null) -> void:
	for pair in level.get("blocked", []):
		var row := clampi(int(round(float(pair[0]) * 1.8)), 0, ROWS - 1)
		var column := clampi(int(pair[1]), 0, COLS - 1)
		blocked.append(Vector2i(column, row))
	if routes != null:
		for row in range(ROWS):
			for column in range(COLS):
				var tile := Vector2i(column, row)
				if routes.distance_to(center(tile)) < 1.15:
					path_tiles[tile] = true

static func center(tile: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(tile) + Vector2(0.5, 0.5)) * CELL

static func at(point: Vector2) -> Vector2i:
	return Vector2i(((point - ORIGIN) / CELL).floor())

static func inside(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.x < COLS and tile.y >= 0 and tile.y < ROWS

func plantable(tile: Vector2i) -> bool:
	return inside(tile) and not plots.has(tile) and not blocked.has(tile) \
		and not path_tiles.has(tile) and center(tile).distance_to(CORE) > CORE_CLEARANCE

func random_open_tile(rng: RandomNumberGenerator) -> Vector2i:
	for _attempt in range(24):
		var tile := Vector2i(rng.randi_range(0, COLS - 1), rng.randi_range(0, ROWS - 1))
		if plantable(tile):
			return tile
	return Vector2i(COLS - 1, ROWS / 2)

func open_ratio() -> float:
	var open := 0
	for row in range(ROWS):
		for column in range(COLS):
			if plantable(Vector2i(column, row)):
				open += 1
	return float(open) / float(ROWS * COLS)

extends RefCounted

const ROWS := 5
const COLS := 9
const ORIGIN := Vector2(247, 275)
const CELL := Vector2(119, 101)
const EXIT := 184.0
const ENTRY := 1430.0

var plots: Dictionary = {}
var blocked: Array[Vector2i] = []
var rail := Vector2i(-1, -1)
var trap := Vector2i(-1, -1)
var defenses: Array[bool] = [true, true, true, true, true]

func _init(level: Dictionary) -> void:
	for pair in level.blocked:
		blocked.append(Vector2i(int(pair[1]), int(pair[0])))
	if level.rail:
		rail = Vector2i(6, 2)
		trap = Vector2i(7, 2)

static func center(tile: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(tile) + Vector2(0.5, 0.5)) * CELL

static func at(point: Vector2) -> Vector2i:
	return Vector2i(((point - ORIGIN) / CELL).floor())

static func inside(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.x < COLS and tile.y >= 0 and tile.y < ROWS

func plantable(tile: Vector2i) -> bool:
	return inside(tile) and not plots.has(tile) and not blocked.has(tile) and tile != rail

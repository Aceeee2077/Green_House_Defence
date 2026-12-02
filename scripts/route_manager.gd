extends RefCounted

## Five winding approach routes shared by the simulation and the 3D arena.
## Route progress is measured in metres from the spawn edge towards the core.

const CORE := Vector2(-10.8, 0.0)
const FIELD_MIN := Vector2(-12.8, -7.8)
const FIELD_MAX := Vector2(13.2, 7.8)
const STEP := 0.45
const PATH_WIDTH := 1.15

static var _source: Dictionary = {}

var routes: Array = []

func _init(world_index: int) -> void:
	var raw := _load_source()
	var controls: Array = raw.get("routes", [])
	for route_index in range(controls.size()):
		var points := PackedVector2Array()
		var raw_points: Array = controls[route_index]
		for index in range(raw_points.size()):
			var pair: Array = raw_points[index]
			var point := Vector2(float(pair[0]), float(pair[1]))
			if index > 0 and index < raw_points.size() - 1:
				point = _warp(point, index, route_index, world_index)
			points.append(point)
		points[points.size() - 1] = CORE
		routes.append(_sample(points))

func route_count() -> int:
	return routes.size()

func length(route: int) -> float:
	return float(routes[clampi(route, 0, routes.size() - 1)].length)

func pos(route: int, distance: float) -> Vector2:
	if routes.is_empty():
		return CORE
	var data: Dictionary = routes[clampi(route, 0, routes.size() - 1)]
	var points: PackedVector2Array = data.points
	var cumulative: PackedFloat32Array = data.cum
	var total: float = data.length
	var d := clampf(distance, 0.0, total)
	var low := 0
	var high := cumulative.size() - 1
	while low + 1 < high:
		var middle := (low + high) / 2
		if cumulative[middle] <= d:
			low = middle
		else:
			high = middle
	var span := maxf(0.001, cumulative[high] - cumulative[low])
	var t := (d - cumulative[low]) / span
	return points[low].lerp(points[high], t)

func heading(route: int, distance: float) -> Vector2:
	var before := pos(route, distance - 0.25)
	var after := pos(route, distance + 0.25)
	var direction := after - before
	return direction.normalized() if direction.length() > 0.001 else Vector2.LEFT

func distance_to(point: Vector2) -> float:
	var best := 100000.0
	for data in routes:
		var points: PackedVector2Array = data.points
		for index in range(points.size() - 1):
			var closest := Geometry2D.get_closest_point_to_segment(point, points[index], points[index + 1])
			best = minf(best, point.distance_to(closest))
	return best

func distance_to_route(point: Vector2, route: int) -> float:
	if routes.is_empty():
		return 100000.0
	var data: Dictionary = routes[clampi(route, 0, routes.size() - 1)]
	var points: PackedVector2Array = data.points
	var best := 100000.0
	for index in range(points.size() - 1):
		var closest := Geometry2D.get_closest_point_to_segment(point, points[index], points[index + 1])
		best = minf(best, point.distance_to(closest))
	return best

func spawn_point(route: int) -> Vector2:
	return pos(route, 0.0)

func _warp(point: Vector2, index: int, route: int, world: int) -> Vector2:
	var amount := 0.28 + 0.22 * float(world)
	var phase := float(world) * 1.7 + float(route) * 0.9
	var moved := point + Vector2(sin(float(index) * 0.85 + phase), cos(float(index) * 0.7 + phase * 1.3)) * amount
	return Vector2(
		clampf(moved.x, FIELD_MIN.x + 0.6, FIELD_MAX.x - 0.6),
		clampf(moved.y, FIELD_MIN.y + 0.9, FIELD_MAX.y - 0.9)
	)

func _sample(control: PackedVector2Array) -> Dictionary:
	var points := PackedVector2Array()
	var count := control.size()
	if count < 2:
		points.append(CORE)
		return {"points": points, "cum": PackedFloat32Array([0.0]), "length": 0.0}
	for index in range(count - 1):
		var p0 := control[maxi(index - 1, 0)]
		var p1 := control[index]
		var p2 := control[index + 1]
		var p3 := control[mini(index + 2, count - 1)]
		var steps := maxi(3, ceili(p1.distance_to(p2) / STEP))
		for step in range(steps):
			var t := float(step) / float(steps)
			var point := _catmull(p0, p1, p2, p3, t)
			if points.is_empty() or points[points.size() - 1].distance_to(point) > 0.02:
				points.append(point)
	points.append(control[count - 1])
	var cumulative := PackedFloat32Array()
	cumulative.append(0.0)
	var total := 0.0
	for index in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
		cumulative.append(total)
	return {"points": points, "cum": cumulative, "length": total}

static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return (p1 * 2.0
		+ (p2 - p0) * t
		+ (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2
		+ (p1 * 3.0 - p0 - p2 * 3.0 + p3) * t3) * 0.5

static func _load_source() -> Dictionary:
	if _source.is_empty():
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/routes.json"))
		_source = raw if raw is Dictionary else {}
	return _source

extends RefCounted

const PICKUP_RADIUS := 1.6

var sun := 0
var energy := 0
var drops: Array = []
var sky := 3.0
var serial := 0

func _init(starting_sun: int) -> void:
	sun = starting_sun

func drop(point: Vector2, value: int, kind: String = "sun") -> void:
	serial += 1
	drops.append({"uid": serial, "p": point, "t": 0.0, "value": value, "kind": kind})

func collect(b, point: Vector2) -> bool:
	for i in range(drops.size() - 1, -1, -1):
		var item: Dictionary = drops[i]
		if point.distance_to(item.p) > PICKUP_RADIUS:
			continue
		if item.kind == "energy":
			if energy >= 5:
				b.notice("脉能已满")
				return true
			energy += item.value
			b.energy_collected += int(item.value)
		else:
			sun += item.value
			b.sun_collected += int(item.value)
		b.fx(item.p, "heal" if item.kind == "energy" else "gold", 30.0)
		b.sound("collect")
		drops.remove_at(i)
		return true
	return false

func step(b, dt: float) -> void:
	sky -= dt
	if sky <= 0.0:
		sky += 8.8 if b.level.get("fog", false) else 6.2
		var tile: Vector2i = b.grid.random_open_tile(b.rng)
		drop(b.grid.center(tile) + Vector2(0.3, -0.35), 25)
	for i in range(drops.size() - 1, -1, -1):
		drops[i].t += dt
		if b.auto_collect and drops[i].t >= 1.4 and (drops[i].kind != "energy" or energy < 5):
			var item: Dictionary = drops[i]
			if item.kind == "energy":
				energy += item.value
				b.energy_collected += int(item.value)
			else:
				sun += item.value
				b.sun_collected += int(item.value)
			b.fx(item.p, "heal" if item.kind == "energy" else "gold", 26)
			b.sound("collect")
			drops.remove_at(i)
		elif drops[i].t > 17.0:
			drops.remove_at(i)

static func position(item: Dictionary) -> Vector2:
	return item.p + Vector2(0, -0.62 * (1.0 - minf(item.t * 2.0, 1.0)) + sin(item.t * 4.0) * 0.05)

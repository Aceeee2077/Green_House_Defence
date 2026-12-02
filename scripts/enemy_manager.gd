extends RefCounted

const Combat = preload("res://scripts/combat_system.gd")
const Status = preload("res://scripts/status_effect_system.gd")
const SPEED_SCALE := 1.0 / 40.0

var actors: Array = []
var serial := 0

static func leak_damage(e: Dictionary) -> int:
	match e.d.mode:
		"boss": return 24
		"split": return 6
		"armor", "fortify": return 7
		"shard": return 1
		_: return 4

func spawn(b, id: String, route: int, origin: float = -1.0) -> void:
	var d: Dictionary = b.data.enemies[id]
	serial += 1
	var line := clampi(route, 0, b.routes.route_count() - 1)
	var start := 0.0 if origin < 0.0 else minf(origin, b.routes.length(line) - 0.4)
	actors.append({"d": d, "uid": serial, "row": line, "x": start,
		"hp": d.hp, "shield": 150.0 if d.mode == "shield" else 0.0, "effects": {},
		"age": 0.0, "hit": 0.0, "dead": 0.0, "attack": 0.0, "cool": 0.65,
		"special": 3.0 if d.mode == "heal" else 8.0,
		"jumped": false, "jump": 0.0, "jump_target": 0.0, "moving": true, "rezeal": 0.0,
		"revealed": d.mode != "stealth"})
	if d.mode == "boss":
		b.notice(d.name + " 出动")
		b.sound("shatter" if id == "frostlord" else "flag")

func alive() -> int:
	var count := 0
	for e in actors:
		if e.hp > 0:
			count += 1
	return count

func target(b, e: Dictionary, reach: float) -> Dictionary:
	var result: Dictionary = {}
	var place := Combat.enemy_pos(b, e)
	var nearest := reach
	for plot in b.grid.plots.values():
		var distance: float = place.distance_to(b.grid.center(plot.tile))
		if distance < nearest:
			result = plot
			nearest = distance
	return result

func special(b, e: Dictionary, dt: float) -> void:
	var place := Combat.enemy_pos(b, e)
	if e.d.mode in ["summon", "boss"]:
		e.special -= dt
		if e.special <= 0.0:
			e.special += 12.0 if e.d.mode == "boss" else 14.0
			spawn(b, "dart", e.row, maxf(0.6, e.x - 0.9))
			if e.d.mode == "boss":
				spawn(b, "ward", posmod(e.row + 1, b.routes.route_count()), e.x + 1.2)
			b.fx(place, "violet", 73)
	if e.d.mode == "heal":
		e.special -= dt
		if e.special <= 0.0:
			e.special += 3.8
			var healed := false
			for other in b.enemies.actors:
				if other == e or other.hp <= 0 or other.hp >= other.d.hp:
					continue
				if Combat.enemy_pos(b, other).distance_to(place) <= 4.8:
					other.hp = minf(other.d.hp, other.hp + e.d.damage)
					b.fx(Combat.enemy_pos(b, other), "heal", 30.0)
					healed = true
			if healed:
				b.fx(place, "heal", 68.0)
	if e.d.mode == "blink":
		e.special -= dt
		if e.special <= 0.0:
			e.special += 8.0
			if e.x < b.routes.length(e.row) * 0.78:
				var origin := place
				e.x = minf(b.routes.length(e.row) - 0.5, e.x + 4.6)
				e.revealed = true
				b.fx(origin, "violet", 42.0)
				b.fx(Combat.enemy_pos(b, e), "violet", 50.0)
	if e.d.mode == "boss":
		e.rezeal -= dt
		if e.rezeal <= 0.0 and e.x > b.routes.length(e.row) * 0.35:
			e.rezeal = 9.0
			for plot in b.grid.plots.values().duplicate():
				if b.grid.center(plot.tile).distance_to(place) <= 6.4:
					Combat.plant_hit(b, plot, e.d.damage * 0.75 * b.damage_scale)
			b.fx(place, "fire", 170)

func step(b, dt: float) -> void:
	for i in range(actors.size() - 1, -1, -1):
		var e: Dictionary = actors[i]
		e.age += dt
		e.hit = maxf(0, e.hit - dt)
		e.attack = maxf(0, e.attack - dt)
		if e.hp <= 0:
			e.dead -= dt
			if e.dead <= 0:
				actors.remove_at(i)
			continue
		var dot := Status.step(e, dt)
		if dot > 0:
			Combat.enemy_hit(b, e, dot, "", false)
			if e.hp <= 0:
				continue
		if e.jump > 0:
			e.jump = maxf(0, e.jump - dt)
			e.x = move_toward(e.x, e.jump_target, dt * 4.2)
			continue
		var pace := Status.pace(e)
		e.moving = false
		if e.effects.has("freeze"):
			continue
		special(b, e, dt)
		var reach := 2.2
		if e.d.mode == "ranged":
			reach = 5.6
		elif e.d.mode == "heal":
			reach = 0.0
		var plot := target(b, e, reach)
		if not plot.is_empty():
			e.revealed = true
			if e.d.mode == "jump" and not e.jumped and pace > 0.0:
				e.jumped = true
				e.jump = 0.61
				e.jump_target = minf(b.routes.length(e.row) - 0.2, e.x + 2.6)
				continue
			e.cool -= dt
			if e.cool <= 0.0:
				e.cool = e.d.interval
				e.attack = 0.36
				var plant_point: Vector2 = b.grid.center(plot.tile)
				if e.d.mode == "ranged":
					b.fx(plant_point, "scrap", 46)
				if e.d.mode == "smash":
					for other in b.grid.plots.values().duplicate():
						if other != plot and b.grid.center(other.tile).distance_to(plant_point) <= 3.1:
							Combat.plant_hit(b, other, e.d.damage * 0.55 * b.damage_scale)
					b.fx(plant_point, "fire", 95)
				if e.d.mode == "corrode":
					plot.acid = 4.0
					b.fx(plant_point, "violet", 34)
				Combat.plant_hit(b, plot, e.d.damage * b.damage_scale)
			continue
		if e.x > b.routes.length(e.row) * 0.72 or not target(b, e, 5.0).is_empty():
			e.revealed = true
		e.moving = pace > 0.0
		var frenzy := 1.85 if e.d.mode == "boss" and e.hp < e.d.hp * 0.42 else 1.0
		e.x += e.d.speed * SPEED_SCALE * pace * frenzy * dt * b.speed_scale
		if e.x >= maxf(0.0, b.routes.length(e.row) - 2.8):
			b.breach(e)
			actors.remove_at(i)

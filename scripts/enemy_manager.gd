extends RefCounted

const Combat = preload("res://scripts/combat_system.gd")
const Status = preload("res://scripts/status_effect_system.gd")
var actors: Array = []
var serial := 0

func spawn(b, id: String, row: int, origin: float = -1.0) -> void:
	var d: Dictionary = b.data.enemies[id]
	serial += 1
	actors.append({"d": d, "uid": serial, "row": row, "x": b.grid.ENTRY if origin < 0 else origin,
		"hp": d.hp, "shield": 150.0 if d.mode == "shield" else 0.0, "effects": {},
		"age": 0.0, "hit": 0.0, "dead": 0.0, "attack": 0.0, "cool": 0.65,
		"special": 3.0 if d.mode == "heal" else 8.0,
		"jumped": false, "jump": 0.0, "jump_target": 0.0, "moving": true, "rezeal": 0.0, "revealed": d.mode != "stealth"})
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
	var nearest := reach
	for p in b.grid.plots.values():
		if p.tile.y != e.row:
			continue
		var dist: float = e.x - b.grid.center(p.tile).x
		if dist > -27.0 and dist < nearest:
			result = p
			nearest = dist
	return result

func special(b, e: Dictionary, dt: float) -> void:
	if e.d.mode in ["summon", "boss"]:
		e.special -= dt
		if e.special <= 0.0:
			e.special += 12.0 if e.d.mode == "boss" else 14.0
			spawn(b, "dart", e.row, e.x + 43)
			if e.d.mode == "boss":
				spawn(b, "ward", posmod(e.row + 1, 5), e.x + 80)
			b.fx(Combat.enemy_pos(b, e), "violet", 73)
	if e.d.mode == "heal":
		e.special -= dt
		if e.special <= 0.0:
			e.special += 3.4
			var healed := false
			for other in b.enemies.actors:
				if other == e or other.hp <= 0 or other.hp >= other.d.hp:
					continue
				if Combat.enemy_pos(b, other).distance_to(Combat.enemy_pos(b, e)) <= 190.0:
					other.hp = minf(other.d.hp, other.hp + e.d.damage)
					b.fx(Combat.enemy_pos(b, other), "heal", 30.0)
					healed = true
			if healed:
				b.fx(Combat.enemy_pos(b, e), "heal", 68.0)
	if e.d.mode == "blink":
		e.special -= dt
		if e.special <= 0.0:
			e.special += 7.0
			if e.x > 360.0:
				var origin: Vector2 = Combat.enemy_pos(b, e)
				e.x = maxf(210.0, e.x - 150.0)
				e.revealed = true
				b.fx(origin, "violet", 42.0)
				b.fx(Combat.enemy_pos(b, e), "violet", 50.0)
	if e.d.mode == "boss":
		e.rezeal -= dt
		if e.rezeal <= 0.0 and e.x < 1350:
			e.rezeal = 9.0
			for p in b.grid.plots.values():
				var dx: float = e.x - b.grid.center(p.tile).x
				if absi(p.tile.y - e.row) <= 1 and dx >= 0 and dx < 285:
					Combat.plant_hit(b, p, e.d.damage * 0.75 * b.damage_scale)
			b.fx(Combat.enemy_pos(b, e), "fire", 170)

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
			e.x = move_toward(e.x, e.jump_target, dt * 250.0)
			continue
		var pace := Status.pace(e)
		e.moving = false
		if e.effects.has("freeze"):
			continue
		special(b, e, dt)
		var reach := 46.0
		if e.d.mode == "ranged":
			reach = 235.0
		elif e.d.mode == "heal":
			reach = 0.0
		var p := target(b, e, reach)
		if not p.is_empty():
			e.revealed = true
			if e.d.mode == "jump" and not e.jumped and pace > 0:
				e.jumped = true
				e.jump = 0.61
				e.jump_target = e.x - 145.0
				continue
			e.cool -= dt
			if e.cool <= 0:
				e.cool = e.d.interval
				e.attack = 0.36
				if e.d.mode == "ranged":
					b.fx(b.grid.center(p.tile), "scrap", 46)
				if e.d.mode == "smash":
					for other in b.grid.plots.values():
						if other != p and b.grid.center(other.tile).distance_to(b.grid.center(p.tile)) <= 125:
							Combat.plant_hit(b, other, e.d.damage * 0.55 * b.damage_scale)
					b.fx(b.grid.center(p.tile), "fire", 95)
				if e.d.mode == "corrode":
					p.acid = 4.0
					b.fx(b.grid.center(p.tile), "violet", 34)
				Combat.plant_hit(b, p, e.d.damage * b.damage_scale)
			continue
		if e.x < 1050 or not target(b, e, 145.0).is_empty():
			e.revealed = true
		e.moving = pace > 0.0
		var frenzy := 1.85 if e.d.mode == "boss" and e.hp < e.d.hp * 0.42 else 1.0
		e.x -= e.d.speed * pace * frenzy * dt * b.speed_scale
		if e.x <= b.grid.EXIT:
			if b.grid.defenses[e.row]:
				b.grid.defenses[e.row] = false
				b.sweeps.append({"row": e.row, "x": b.grid.EXIT})
				b.fx(Combat.enemy_pos(b, e), "gold", 70)
				b.sound("blast")
			else:
				var protected := false
				for sweep in b.sweeps:
					if sweep.row == e.row and e.x >= sweep.x - 22:
						protected = true
				if not protected:
					b.result = "loss"

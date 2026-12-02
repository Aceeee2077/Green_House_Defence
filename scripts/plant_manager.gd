extends RefCounted

const Combat = preload("res://scripts/combat_system.gd")
const Status = preload("res://scripts/status_effect_system.gd")
const RANGE_SCALE := 1.0 / 40.0

var cooldowns: Dictionary = {}
var size_cache: Dictionary = {}

func invalidate() -> void:
	size_cache.clear()

func plantable(b, id: String, tile: Vector2i) -> bool:
	return b.deck.has(id) and b.grid.plantable(tile) and cooldowns.get(id, 0.0) <= 0.0 and b.resources.sun >= b.data.plants[id].cost

func add(b, id: String, tile: Vector2i) -> bool:
	if not plantable(b, id, tile):
		b.notice("地块不可种植" if not b.grid.plantable(tile) else "光露不足" if b.resources.sun < b.data.plants[id].cost else "卡片恢复中")
		return false
	var d: Dictionary = b.data.plants[id]
	var timers: Array = []
	for a in d.actions:
		timers.append(1.0 if a.type == "produce" else float(d.interval) if a.type == "bomb" else 0.12)
	b.grid.plots[tile] = {"tile": tile, "d": d, "hp": d.hp, "timers": timers,
		"age": 0.0, "pulse": 0.3, "hit": 0.0, "armor": 0.0, "acid": 0.0}
	invalidate()
	cooldowns[id] = d.cooldown
	b.resources.sun -= int(d.cost)
	b.plants_planted += 1
	b.fx(b.grid.center(tile) + Vector2(0, 0.7), "mint", 45)
	b.sound("plant")
	return true

func shovel(b, tile: Vector2i) -> bool:
	if not b.grid.plots.has(tile):
		return false
	b.grid.plots.erase(tile)
	invalidate()
	b.fx(b.grid.center(tile), "scrap", 48)
	b.sound("plant")
	return true

func targets(b, point: Vector2, radius: float, visible_only: bool = false, limit: int = 0) -> Array:
	var result: Array = []
	for e in b.enemies.actors:
		if e.hp <= 0 or (visible_only and not e.revealed):
			continue
		if point.distance_to(Combat.enemy_pos(b, e)) <= radius:
			result.append(e)
	result.sort_custom(func(a, z):
		return a.x / maxf(0.001, b.routes.length(a.row)) > z.x / maxf(0.001, b.routes.length(z.row))
	)
	if limit > 0 and result.size() > limit:
		result = result.slice(0, limit)
	return result

func shot_range(p: Dictionary, action: Dictionary) -> float:
	var reach := 5.2
	if p.d.role in ["穿透", "终极"]:
		reach = 6.4
	elif p.d.role in ["双发", "连射"]:
		reach = 5.1
	if action.has("pierce"):
		reach += 0.6
	if action.has("splash"):
		reach += 0.4
	return reach

func linked(b, tile: Vector2i) -> int:
	var count := 0
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if b.grid.plots.has(tile + offset):
			count += 1
	return count

func network_size(b, tile: Vector2i) -> int:
	if size_cache.has(tile):
		return int(size_cache[tile])
	var seen := {}
	var stack: Array = [tile]
	while not stack.is_empty():
		var current: Vector2i = stack.pop_back()
		if seen.has(current) or not b.grid.plots.has(current):
			continue
		seen[current] = true
		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = current + offset
			if b.grid.plots.has(next) and not seen.has(next):
				stack.append(next)
	for member in seen:
		size_cache[member] = seen.size()
	return seen.size()

func root_pulse(b, dt: float) -> void:
	b.root_clock -= dt
	if b.root_clock > 0.0:
		return
	b.root_clock += 12.0
	if b.resources.energy >= 5:
		return
	for tile in b.grid.plots:
		if network_size(b, tile) >= 3:
			b.resources.energy += 1
			b.fx(b.grid.center(tile), "heal", 48)
			b.sound("link")
			b.notice("根系共鸣 · 脉能 +1")
			return

func step(b, dt: float) -> void:
	for id in cooldowns:
		cooldowns[id] = maxf(0, cooldowns[id] - dt)
	for p in b.grid.plots.values().duplicate():
		p.age += dt
		p.pulse = maxf(0, p.pulse - dt)
		p.hit = maxf(0, p.hit - dt)
		p.armor = maxf(0, p.armor - dt)
		p.acid = maxf(0, p.acid - dt)
		if p.hp < p.d.hp and linked(b, p.tile) >= 1:
			p.hp = minf(p.d.hp, p.hp + 2.5 * dt)
		for n in range(p.d.actions.size()):
			p.timers[n] -= dt
			if p.timers[n] <= 0:
				var action: Dictionary = p.d.actions[n]
				if act(b, p, action):
					p.timers[n] = float(action.get("interval", p.d.interval))
					p.pulse = 0.23
				else:
					p.timers[n] = 0.13
	root_pulse(b, dt)

func act(b, p: Dictionary, a: Dictionary) -> bool:
	var point: Vector2 = b.grid.center(p.tile)
	var damage: float = p.d.damage * (1.0 + 0.08 * linked(b, p.tile))
	var effect: String = a.get("status", "")
	match a.type:
		"shot":
			var found := targets(b, point, shot_range(p, a), not a.has("splash"))
			if found.is_empty():
				return false
			b.projectiles.fire(b, point, found[0], damage, a, int(a.get("burst", 1)), shot_range(p, a))
		"produce":
			b.resources.drop(point + Vector2(0.8, -0.45), int(a.value))
			b.fx(point, "gold", 42)
		"charge":
			b.resources.drop(point + Vector2(0.75, -0.5), int(a.value), "energy")
			b.fx(point, "heal", 42)
		"bomb":
			explode(b, p, point, float(a.range) * RANGE_SCALE, damage)
		"melee":
			var nearby := targets(b, point, float(a.range) * RANGE_SCALE, false, 1)
			if nearby.is_empty():
				return false
			Combat.enemy_hit(b, nearby[0], damage, effect)
			b.fx(Combat.enemy_pos(b, nearby[0]), "violet" if effect == "push" else "mint", 40)
			b.sound("hit")
		"aura":
			return Combat.area(b, point, float(a.range) * RANGE_SCALE, damage, effect, "fire" if effect == "burn" else "violet", a.get("extra", ""))
		"heal":
			return Combat.repair(b, p, float(a.range) * RANGE_SCALE, a.value, a.get("self", false))
		"rally":
			return rally(b, p, float(a.range) * RANGE_SCALE, a.value)
		_: return false
	return true

func rally(b, p, radius: float, amount: float) -> bool:
	var point: Vector2 = b.grid.center(p.tile)
	var touched := false
	for other in b.grid.plots.values():
		if other.hp <= 0 or point.distance_to(b.grid.center(other.tile)) > radius:
			continue
		other.armor = maxf(other.armor, 3.0)
		if other.hp < other.d.hp:
			other.hp = minf(other.d.hp, other.hp + amount)
		b.fx(b.grid.center(other.tile), "heal", 30)
		touched = true
	return touched

func explode(b, p: Dictionary, point: Vector2, radius: float, damage: float) -> void:
	Combat.area(b, point, radius, damage)
	b.grid.plots.erase(p.tile)
	invalidate()
	b.fx(point, "fire", radius * 40.0)
	b.sound("blast")

func near_plants(b, point: Vector2, radius: float) -> Array:
	var result: Array = []
	for other in b.grid.plots.values():
		if other.hp > 0 and point.distance_to(b.grid.center(other.tile)) <= radius:
			result.append(other)
	return result

func buff_plants(b, point: Vector2, radius: float, healing: float, armor: float) -> void:
	for other in near_plants(b, point, radius):
		other.armor = maxf(other.armor, armor)
		other.hp = minf(other.d.hp, other.hp + healing)
		b.fx(b.grid.center(other.tile), "heal", 36)

func shoot_at(b, point: Vector2, targets_list: Array, damage: float, spec: Dictionary, count: int = 1) -> void:
	for target in targets_list:
		if target.hp <= 0:
			continue
		b.projectiles.fire(b, point, target, damage, spec, count, 8.5)

func boost(b, tile: Vector2i) -> bool:
	if b.resources.energy <= 0 or not b.grid.plots.has(tile):
		b.notice("需要脉能和一株场上植物")
		return false
	var p: Dictionary = b.grid.plots[tile]
	var point: Vector2 = b.grid.center(tile)
	var id: String = p.d.id
	b.resources.energy -= 1
	p.pulse = 0.45
	b.fx(point, "heal", 78)
	b.sound("boost")
	var nearby: Array = targets(b, point, 9.0, false)
	match id:
		"glow":
			b.resources.drop(point + Vector2(0.8, -0.5), 125)
		"bark", "bloom", "forge":
			p.hp = p.d.hp
			p.armor = 9.0
			if id == "bloom":
				Combat.repair(b, p, 5.8, 155, true)
			if id == "forge":
				Combat.area(b, point, 5.5, 155, "burn", "fire")
		"blast":
			explode(b, p, point, 7.3, 420)
		"bud", "fang":
			Combat.area(b, point, 4.7, 160 if id == "fang" else 75, "push", "violet", "root")
		"frost", "cryo", "ember", "bind", "nova":
			var status: String = {"frost": "freeze", "cryo": "freeze", "ember": "burn", "bind": "root", "nova": ""}[id]
			var effect: String = {"frost": "ice", "cryo": "ice", "ember": "fire", "bind": "mint", "nova": "gold"}[id]
			for e in b.enemies.actors:
				if e.hp <= 0:
					continue
				if id != "nova" and point.distance_to(Combat.enemy_pos(b, e)) > (6.4 if id == "cryo" else 5.2):
					continue
				Combat.enemy_hit(b, e, 270 if id == "nova" else 55, status, false)
				Status.apply(e, status, 1.45)
				b.fx(Combat.enemy_pos(b, e), effect, 65)
			if id == "cryo" and not nearby.is_empty():
				b.projectiles.fire(b, point, nearby[0], 68, {"pierce": 14, "color": "ice", "status": "slow"}, 2, 8.5)
		"mist", "snare":
			Combat.area(b, point, 7.9, 105, "poison", "violet", "root" if id == "snare" else "slow")
		"heal":
			Combat.repair(b, p, 6.1, 210, true)
		"spike":
			shoot_at(b, point, nearby.slice(0, 2), 160, {"pierce": 8, "color": "violet"}, 2)
		"twin", "rapid", "meteor":
			var spec := {"color": "fire", "splash": 128} if id == "meteor" else {"color": "mint", "pierce": 2}
			shoot_at(b, point, nearby.slice(0, 3), 46, spec, 6)
		"lumen":
			for i in range(2):
				b.resources.drop(point + Vector2(-0.6 + i * 1.2, -0.55), 1, "energy")
			b.fx(point, "heal", 82)
		"temper":
			Combat.area(b, point, 4.9, 150, "push", "fire", "burn")
		"choir":
			buff_plants(b, point, 4.8, 140, 5.0)
		"anthem":
			p.hp = p.d.hp
			p.armor = 8.0
			rally(b, p, 7.5, 150)
			Combat.area(b, point, 5.5, 150, "burn", "fire")
		"bramble":
			Combat.area(b, point, 5.1, 130, "push", "violet", "root")
		"drift":
			for e in b.enemies.actors:
				if e.hp > 0 and point.distance_to(Combat.enemy_pos(b, e)) <= 6.5:
					Combat.enemy_hit(b, e, 35, "freeze", false)
					Status.apply(e, "freeze", 1.2)
					b.fx(Combat.enemy_pos(b, e), "ice", 60)
		"thornstone":
			p.hp = p.d.hp
			p.armor = 7.0
			Combat.area(b, point, 5.8, 190, "push", "fire", "burn")
		"aurora":
			for e in b.enemies.actors:
				if e.hp > 0:
					Combat.enemy_hit(b, e, 45, "freeze", false)
					Status.apply(e, "freeze", 1.0)
					b.fx(Combat.enemy_pos(b, e), "ice", 55)
			b.resources.drop(point + Vector2(0.75, -0.55), 1, "energy")
			if not nearby.is_empty():
				b.projectiles.fire(b, point, nearby[0], 60, {"color": "ice", "pierce": 9, "status": "slow"}, 2, 8.5)
		_:
			shoot_at(b, point, nearby.slice(0, 1), 55, {"color": "gold", "pierce": 2}, 9)
			if id == "sol":
				b.resources.drop(point + Vector2(0.75, -0.52), 75)
	return true

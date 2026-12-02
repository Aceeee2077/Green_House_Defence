extends RefCounted

const Status = preload("res://scripts/status_effect_system.gd")

static func enemy_pos(b, e: Dictionary) -> Vector2:
	return b.routes.pos(e.row, e.x)

static func enemy_hit(b, e: Dictionary, damage: float, status: String = "", direct: bool = true) -> void:
	if e.hp <= 0:
		return
	if direct and e.d.mode == "armor":
		damage = maxf(damage * 0.65, damage - 12.0)
	if direct and e.d.mode == "fortify" and e.hp > e.d.hp * 0.5:
		damage *= 0.6
	if e.shield > 0:
		var absorbed := minf(e.shield, damage)
		e.shield -= absorbed
		damage -= absorbed
	e.hp -= damage
	if direct or not status.is_empty():
		e.hit = 0.17
		e.revealed = true
	Status.apply(e, status)
	if e.hp <= 0:
		var point := enemy_pos(b, e)
		e.dead = 0.55
		b.kills += 1
		b.fx(point, "scrap", 52)
		b.sound("death")
		if b.kills == 2 or b.kills % 6 == 0 or e.d.mode == "boss":
			b.resources.drop(point, 1, "energy")
		if e.d.mode == "split":
			b.enemies.spawn(b, "shard", e.row, maxf(0.0, e.x - 0.8))
			b.enemies.spawn(b, "shard", e.row, e.x + 0.8)
			b.fx(point, "scrap", 74)

static func plant_hit(b, plant: Dictionary, damage: float) -> void:
	if plant.hp <= 0:
		return
	var acid := 1.25 if plant.get("acid", 0.0) > 0.0 else 1.0
	plant.hp -= damage * acid * (0.25 if plant.armor > 0.0 else 1.0)
	plant.hit = 0.20
	b.fx(b.grid.center(plant.tile), "scrap", 26)
	if plant.hp <= 0:
		b.grid.plots.erase(plant.tile)
		b.plants.invalidate()
		b.sound("death")

static func area(b, point: Vector2, radius: float, damage: float, status: String = "", effect: String = "gold", extra: String = "") -> bool:
	var hit := false
	for e in b.enemies.actors.duplicate():
		if e.hp > 0 and point.distance_to(enemy_pos(b, e)) <= radius:
			e.revealed = true
			enemy_hit(b, e, damage, status, false)
			Status.apply(e, extra)
			hit = true
	if hit:
		b.fx(point, effect, radius * 40.0)
	return hit

static func repair(b, plant: Dictionary, radius: float, amount: float, includes_self: bool) -> bool:
	var changed := false
	var point: Vector2 = b.grid.center(plant.tile)
	for other in b.grid.plots.values():
		if not includes_self and other == plant:
			continue
		if other.hp < other.d.hp and point.distance_to(b.grid.center(other.tile)) <= radius:
			other.hp = minf(other.d.hp, other.hp + amount)
			b.fx(b.grid.center(other.tile), "heal", 38)
			changed = true
	return changed

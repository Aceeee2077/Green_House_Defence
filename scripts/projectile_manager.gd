extends RefCounted

const Combat = preload("res://scripts/combat_system.gd")
const SPEED := 9.0
const MAX_LIFE := 3.2

var shots: Array = []
var serial := 0

func fire(b, origin: Vector2, target, damage: float, spec: Dictionary, count: int = 1, reach: float = 5.6) -> void:
	if target == null or target.is_empty():
		return
	serial += 1
	for n in range(count):
		shots.append({
			"uid": serial * 10 + n, "pos": origin + Vector2(0.32, 0.28), "target": int(target.uid),
			"dir": Vector2.RIGHT, "delay": n * 0.105, "speed": SPEED, "damage": damage,
			"color": spec.get("color", "mint"), "status": spec.get("status", ""),
			"pierce": int(spec.get("pierce", 1)), "splash": float(spec.get("splash", 0.0)) / 40.0,
			"reach": reach, "hit": {}, "life": 0.0
		})
	b.sound("fire")

func step(b, dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		if shot.delay > 0.0:
			shot.delay -= dt
			continue
		shot.life += dt
		var target = _find(b, int(shot.target))
		if target == null:
			target = _nearest(b, shot.pos, 4.5, shot.hit)
			if target != null:
				shot.target = int(target.uid)
		if target == null or shot.life > MAX_LIFE:
			shots.remove_at(i)
			continue
		var goal: Vector2 = Combat.enemy_pos(b, target)
		var to: Vector2 = goal - shot.pos
		var distance: float = to.length()
		if distance <= maxf(0.34, shot.speed * dt):
			shot.pos = goal
			_impact(b, shot, target)
			if shot.pierce <= 0:
				shots.remove_at(i)
			else:
				var next = _nearest(b, shot.pos, 3.0, shot.hit)
				if next == null:
					shots.remove_at(i)
				else:
					shot.target = int(next.uid)
			continue
		shot.dir = to / maxf(distance, 0.001)
		shot.pos += shot.dir * minf(shot.speed * dt, distance)

func _impact(b, shot: Dictionary, target: Dictionary) -> void:
	if target.hp <= 0:
		return
	shot.hit[int(target.uid)] = true
	target.revealed = true
	var point: Vector2 = Combat.enemy_pos(b, target)
	Combat.enemy_hit(b, target, shot.damage, shot.status)
	b.fx(point, shot.color, 25)
	b.sound("hit")
	if shot.splash > 0.0:
		for other in b.enemies.actors.duplicate():
			if other.hp <= 0 or other.uid == target.uid or shot.hit.has(other.uid):
				continue
			if point.distance_to(Combat.enemy_pos(b, other)) <= shot.splash:
				other.revealed = true
				shot.hit[other.uid] = true
				Combat.enemy_hit(b, other, shot.damage * 0.60, shot.status, false)
		b.fx(point, "fire", shot.splash * 40.0)
	shot.pierce -= 1

func _find(b, uid: int) -> Variant:
	for e in b.enemies.actors:
		if e.uid == uid and e.hp > 0:
			return e
	return null

func _nearest(b, point: Vector2, reach: float, already: Dictionary) -> Variant:
	var best = null
	var nearest := reach
	for e in b.enemies.actors:
		if e.hp <= 0 or already.has(e.uid):
			continue
		var distance: float = point.distance_to(Combat.enemy_pos(b, e))
		if distance < nearest:
			best = e
			nearest = distance
	return best

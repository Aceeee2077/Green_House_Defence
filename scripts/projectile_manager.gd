extends RefCounted

const Combat = preload("res://scripts/combat_system.gd")
var shots: Array = []

func fire(b, point: Vector2, row: int, damage: float, spec: Dictionary, count: int = 1) -> void:
	for n in range(count):
		shots.append({"x": point.x + 18, "y": point.y - 13.0, "row": row,
			"delay": n * 0.105, "speed": 620.0, "damage": damage, "color": spec.get("color", "mint"),
			"status": spec.get("status", ""), "pierce": int(spec.get("pierce", 1)), "splash": float(spec.get("splash", 0)), "hit": {}})
	b.sound("fire")

func step(b, dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		if shot.delay > 0:
			shot.delay -= dt
			continue
		var end: float = shot.x + shot.speed * dt
		var targets: Array = []
		for e in b.enemies.actors:
			if e.hp > 0 and e.row == shot.row and e.x >= shot.x - 24 and e.x <= end + 24 and not shot.hit.has(e.uid):
				if e.revealed or shot.splash > 0.0:
					targets.append(e)
		targets.sort_custom(func(a, z): return a.x < z.x)
		for e in targets:
			if e.hp <= 0:
				continue
			shot.hit[e.uid] = true
			var p := Combat.enemy_pos(b, e)
			Combat.enemy_hit(b, e, shot.damage, shot.status)
			b.fx(p - Vector2(0, 9), shot.color, 25)
			b.sound("hit")
			if shot.splash > 0:
				for other in b.enemies.actors:
					if other.uid != e.uid and other.hp > 0 and p.distance_to(Combat.enemy_pos(b, other)) <= shot.splash:
						other.revealed = true
						Combat.enemy_hit(b, other, shot.damage * 0.60, shot.status, false)
				b.fx(p, "fire", shot.splash)
			shot.pierce -= 1
			if shot.pierce <= 0:
				break
		shot.x = end
		if shot.pierce <= 0 or shot.x > 1510:
			shots.remove_at(i)

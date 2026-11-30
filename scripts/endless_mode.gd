extends RefCounted

const WAVES := 40

static func build(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var waves: Array = []
	for index in range(1, WAVES + 1):
		var count: int = mini(14, 2 + ceili(index * 0.55))
		var spawns: Array = []
		for _slot in range(count):
			spawns.append([pick(rng, index), rng.randi_range(0, 4)])
		if index % 10 == 0:
			spawns.append(["boss" if index == WAVES else "maul", rng.randi_range(0, 4)])
		waves.append({
			"spawns": spawns,
			"gap": maxf(1.15, 3.4 - index * 0.05),
			"prep": 11.0 if index == 1 else 5.0,
			"flag": index == WAVES
		})
	return {
		"id": 900 + posmod(seed_value, 97), "world": 0, "name": "无尽试炼",
		"brief": "抵挡尽可能多的波次，铜铁军团会不断加速并加入新的兵种。",
		"sun": 475, "blocked": [], "waves": waves, "fog": false, "rail": false,
		"endless": true
	}

static func pick(rng: RandomNumberGenerator, wave: int) -> String:
	var pool := ["skiff", "dart"]
	if wave >= 3:
		pool.append_array(["plate", "ward"])
	if wave >= 6:
		pool.append_array(["vault", "corroder"])
	if wave >= 9:
		pool.append_array(["sling", "splitter"])
	if wave >= 12:
		pool.append_array(["nest", "veil", "moth"])
	if wave >= 16:
		pool.append("maul")
	return pool[rng.randi_range(0, pool.size() - 1)]

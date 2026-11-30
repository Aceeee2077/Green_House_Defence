extends RefCounted

const WAVES := 40
const DAILY_WAVES := 20

static func build_daily(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + 13
	var waves: Array = []
	for index in range(1, DAILY_WAVES + 1):
		var count: int = mini(10, 2 + ceili(index * 0.5))
		var spawns: Array = []
		for _slot in range(count):
			spawns.append([pick(rng, index), rng.randi_range(0, 4)])
		if index % 5 == 0:
			spawns.append(["boss" if index == DAILY_WAVES else "maul", rng.randi_range(0, 4)])
		waves.append({
			"spawns": spawns,
			"gap": maxf(1.3, 3.0 - index * 0.04),
			"prep": 10.0 if index == 1 else 4.5,
			"flag": index == DAILY_WAVES
		})
	return {
		"id": 1200 + posmod(seed_value, 97), "world": 1, "name": "每日挑战",
		"brief": "每天固定的 20 波试炼，记录当天最好的成绩。",
		"sun": 450, "blocked": [], "waves": waves, "fog": false, "rail": false,
		"daily": true
	}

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
	if wave >= 14:
		pool.append_array(["wisp", "bastion"])
	return pool[rng.randi_range(0, pool.size() - 1)]

extends RefCounted

var waves: Array
var index := 0
var cursor := 0
var clock := 0.0
var announced := false
var finished := false
var spawned := 0
var total := 0

func _init(entries: Array) -> void:
	waves = entries
	clock = waves[0].prep
	for wave in waves:
		total += wave.spawns.size()

func preview(limit: int = 4) -> Array:
	if finished or waves.is_empty():
		return []
	var ids: Array = []
	for order in waves[index].spawns:
		if ids.size() >= limit:
			break
		if not ids.has(order[0]):
			ids.append(order[0])
	return ids

func step(b, dt: float) -> void:
	if finished:
		return
	clock -= dt
	if clock > 0.0:
		return
	var wave: Dictionary = waves[index]
	if not announced:
		b.notice("最终攻势" if wave.flag else "第 %d 波来袭" % (index + 1))
		if wave.flag:
			b.sound("flag")
		announced = true
	var order: Array = wave.spawns[cursor]
	b.enemies.spawn(b, order[0], order[1])
	cursor += 1
	spawned += 1
	clock += float(wave.gap)
	if cursor == wave.spawns.size():
		if index + 1 == waves.size():
			finished = true
		else:
			cursor = 0
			index += 1
			announced = false
			clock = waves[index].prep + float(wave.gap)

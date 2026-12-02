extends RefCounted

static func apply(e: Dictionary, status: String, scale: float = 1.0) -> void:
	var duration: float
	match status:
		"slow": duration = 3.0
		"freeze": duration = 3.2
		"root": duration = 1.8
		"burn": duration = 3.5
		"poison": duration = 4.1
		"push":
			e.x = maxf(0.0, e.x - 0.55 * scale)
			e.revealed = true
			return
		_: return
	if e.d.mode == "boss" and status in ["root", "freeze"]:
		duration *= 0.5
	e.effects[status] = maxf(e.effects.get(status, 0.0), duration * scale)

static func step(e: Dictionary, dt: float) -> float:
	var damage := 0.0
	for status in e.effects.keys():
		var elapsed := minf(dt, e.effects[status])
		if status == "burn":
			damage += elapsed * 14.0
		elif status == "poison":
			damage += elapsed * 11.0
		e.effects[status] -= dt
		if e.effects[status] <= 0:
			e.effects.erase(status)
	return damage

static func pace(e: Dictionary) -> float:
	if e.effects.has("freeze") or e.effects.has("root"):
		return 0.0
	return 0.5 if e.effects.has("slow") else 1.0

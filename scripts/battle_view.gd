extends RefCounted

## Battle HUD drawn on the 2D canvas above the 3D battlefield.

const GOLD := Color("#ffd280")
const MINT := Color("#d6edb1")
const EDGE := Color("#4b766a")
const PALE := Color("#f5f2d9")
const HUD := Color("#163631")
const HUD_RIM := Color("#6a8975")
const ENERGY := Color("#b5ffcf")
const WARNING := Color("#ffc49c")
const MUTED := Color("#a9c2ae")

var v

func _init(canvas) -> void:
	v = canvas

func draw_field(g) -> void:
	var b = g.battle
	var region: Dictionary = g.data.worlds[b.level.world]
	hud(g, b, region)
	if g.modal.is_empty() and g.selection in ["shovel", "boost"]:
		var icon := "tool_shovel" if g.selection == "shovel" else "tool_pulse"
		v.texture(icon, Rect2(v.pointer + Vector2(12, -43), Vector2(45, 45)))
	if b.message_time > 0.0 and not b.message.is_empty():
		var area := Rect2(569, 244, 462, 52)
		v.box(area, Color(0.06, 0.17, 0.20, 0.93), Color(region.color), 12)
		v.middle(b.message, area, 21, PALE, true)

func hud(g, b, region: Dictionary) -> void:
	v.box(Rect2(34, 23, 1532, 79), HUD, HUD_RIM, 17, 2)
	if b.level.get("endless", false):
		v.label("无尽试炼   ·   最佳 %d 波" % v.g.save.endless_best, 57, 54, 15, GOLD, true)
		v.label("第 %d 波" % (b.waves.index + 1), 56, 83, 24, PALE, true)
	elif b.level.get("daily", false):
		v.label("每日挑战   ·   今日最佳 %d 波" % v.g.daily_best_today(), 57, 54, 15, GOLD, true)
		v.label("第 %d 波" % (b.waves.index + 1), 56, 83, 24, PALE, true)
	else:
		v.label(region.name + "    %02d / %02d" % [b.level.world + 1, b.level.id % 5 + 1], 57, 54, 15, Color(region.color), true)
		v.label(b.level.name, 56, 83, 24, PALE, true)

	var displayed_wave: int = b.waves.index + 1
	var suffix: String = "  ·  准备 %d 秒" % ceili(b.waves.clock) if not b.waves.announced else ""
	v.label("第 %d / %d 波%s" % [displayed_wave, b.waves.waves.size(), suffix], 611, 55, 17, PALE, true)
	v.box(Rect2(610, 68, 426, 13), Color("#29474a"), EDGE, 6)
	if b.waves.spawned > 0:
		var fraction: float = float(b.waves.spawned) / b.waves.total
		v.box(Rect2(610, 68, 426 * fraction, 13), Color("#bfd692"), Color.TRANSPARENT, 6)
	var mark: int = b.waves.waves[-1].spawns.size()
	var flag_x: float = 610 + 426.0 * (1 - float(mark) / b.waves.total)
	v.draw_line(Vector2(flag_x, 66), Vector2(flag_x, 83), GOLD, 2, true)

	preview(b)

	v.button(Rect2(1250, 41, 107, 43), "%d× 速度" % g.pace, g.change_pace)
	v.button(Rect2(1371, 41, 164, 43), "暂停  Esc", g.pause)

	# Resources and shared greenhouse core.
	v.box(Rect2(34, 117, 183, 174), HUD, HUD_RIM, 15)
	v.texture("sun_dew", Rect2(47, 123, 45, 45))
	v.label("光露", 99, 148, 17, GOLD)
	v.label(str(b.resources.sun), 99, 172, 25, PALE, true)
	v.texture("pulse_bean", Rect2(47, 182, 45, 45))
	v.label("脉能  %d / 5" % b.resources.energy, 99, 204, 17, ENERGY, true)
	for i in range(5):
		v.box(Rect2(100 + i * 17, 213, 13, 5), ENERGY if i < b.resources.energy else HUD_RIM, Color.TRANSPARENT, 2)
	var ratio: float = b.core_ratio()
	var core_color := MINT if ratio >= 0.6 else (GOLD if ratio >= 0.3 else Color("#ff8f74"))
	v.small_rule(48, 232, 155, HUD_RIM)
	v.label("温室核心", 48, 251, 14, core_color, true)
	v.label("%d%%" % int(round(ratio * 100.0)), 163, 251, 14, PALE, true)
	bar(Vector2(48, 258), 151, 9, ratio, core_color)
	v.label("突破会削减核心", 48, 282, 13, MUTED)

	var hovered_id := ""
	for i in range(g.deck.size()):
		var id: String = g.deck[i]
		var rect := Rect2(231 + 131 * i, 117, 121, 120)
		if v.seed_card(id, rect, g.choose.bind(id), g.selection == id, true, true):
			hovered_id = id
		v.label(str(i + 1), rect.position.x + 8, rect.position.y + 20, 13, PALE, true)
		var t: float = b.plants.cooldowns.get(id, 0.0)
		if t > 0:
			bar(rect.position + Vector2(7, 7), rect.size.x - 14, 4, 1 - t / g.data.plants[id].cooldown, Color("#adcedd"))
			var timer_chip := Rect2(rect.end - Vector2(42, 110), Vector2(34, 22))
			v.box(timer_chip, Color("#142e32"), Color.TRANSPARENT, 7)
			v.middle("%.1f" % t, timer_chip, 15, PALE, true)
		elif b.resources.sun < g.data.plants[id].cost:
			var cost_chip := Rect2(rect.end - Vector2(48, 110), Vector2(40, 22))
			v.box(cost_chip, Color("#142e32"), Color.TRANSPARENT, 7)
			v.middle("缺光露", cost_chip, 12, WARNING, true)

	v.button(Rect2(1291, 117, 244, 52), "铲子  [F]", g.choose.bind("shovel"), g.selection == "shovel", true, "tool_shovel")
	v.button(Rect2(1291, 183, 244, 52), "激发脉能  [E]", g.choose.bind("boost"), g.selection == "boost", true, "tool_pulse")

	v.box(Rect2(34, 811, 1532, 60), HUD, HUD_RIM, 15)
	var hint: String = b.level.brief + "   ·   自由摆位，相邻植株连成根系。"
	if g.selection == "boost":
		hint = "点击场上的植物激发专属能力。击败敌人后拾取绿色脉能。"
	elif g.selection == "shovel":
		hint = "点击植物将其铲除。"
	if hovered_id != "":
		var d: Dictionary = g.data.plants[hovered_id]
		hint = d.name + "  ·  " + d.desc
	v.label(hint, 56, 849, 17, PALE)
	v.label("根系 +8%/株   ·   3 株成网产能", 1054, 849, 15, MINT)
	v.label("中键旋转   ·   滚轮缩放   ·   Home 重置视角", 1054, 864, 13, MUTED)

func preview(b) -> void:
	var ids: Array = b.waves.preview(4)
	if ids.is_empty():
		return
	v.label("下一波", 1042, 40, 14, MUTED)
	for i in range(ids.size()):
		var x: float = 1042.0 + i * 42.0
		v.box(Rect2(x, 49, 38, 38), Color(0.06, 0.14, 0.15, 0.92), EDGE, 9)
		v.texture(ids[i], Rect2(x + 3, 52, 32, 32))

func bar(p: Vector2, width: float, height: float, ratio: float, tint: Color) -> void:
	v.draw_rect(Rect2(p, Vector2(width, height)), Color(0.07, 0.15, 0.17, 0.9))
	v.draw_rect(Rect2(p, Vector2(width * clampf(ratio, 0, 1), height)), tint)

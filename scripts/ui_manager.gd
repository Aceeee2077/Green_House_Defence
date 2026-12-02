extends Node2D

const Grid = preload("res://scripts/grid_manager.gd")
const Fusion = preload("res://scripts/fusion_system.gd")
const Achievements = preload("res://scripts/achievement_system.gd")
const SceneArt = preload("res://scripts/battle_view.gd")
const INK := Color("#102a2c")
const PANEL := Color("#183b36")
const PANEL_HI := Color("#284c41")
const MINT := Color("#dbe9b2")
const GOLD := Color("#ffd280")
const MUTED := Color("#b6cab6")
const WHITE := Color("#f9f4df")
const EDGE := Color("#658578")
const BRASS := Color("#9a8152")
const FOCUS := Color("#ffe2a2")
const DISABLED_TEXT := Color("#9bb4aa")
const SCREEN := Rect2(0, 0, 1600, 900)

var g
var face := SystemFont.new()
var bold := SystemFont.new()
var art: Dictionary = {}
var zones: Array = []
var styles: Dictionary = {}
var pointer := Vector2.ZERO
var clickable := false
var field_view
var keyboard_mode := false
var focus_index := -1
var focus_scope := ""

func _init(controller) -> void:
	g = controller
	field_view = SceneArt.new(self)
	for font in [face, bold]:
		font.font_names = ["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC", "Arial"]
	bold.font_weight = 700

func _ready() -> void:
	art.title = load("res://assets/title.png")
	for item in ["shovel", "pulse", "cart", "cart_dock"]:
		art["tool_" + item] = load("res://assets/tools/" + item + ".svg")
	for item in ["sun_dew", "pulse_bean"]:
		art[item] = load("res://assets/pickups/" + item + ".svg")
	for icon in ["star", "seal", "hourglass", "calendar", "shield"]:
		art["ui_" + icon] = load("res://assets/ui/" + icon + ".svg")
	for kind in ["plants", "enemies"]:
		var group: Dictionary = g.data.get(kind)
		for id in group:
			art[id] = load("res://assets/%s/%s.svg" % [kind, id])
	for region in g.data.worlds:
		art[region.id + "_scene"] = load("res://assets/terrain/" + region.id + ".png")

func activate(point: Vector2) -> bool:
	keyboard_mode = false
	focus_index = -1
	for i in range(zones.size() - 1, -1, -1):
		var zone: Dictionary = zones[i]
		if zone.rect.has_point(point):
			call_zone(zone)
			return true
	return false

func call_zone(zone: Dictionary) -> void:
	if zone.enabled:
		g.audio.play("ui")
		zone.action.call()
	zones.clear()
	queue_redraw()

func step_focus(delta: int) -> void:
	keyboard_mode = true
	if zones.is_empty():
		return
	var current := focus_index
	if current < 0 and delta < 0:
		current = 0
	for _step in range(zones.size()):
		current = posmod(current + delta, zones.size())
		if zones[current].enabled:
			focus_index = current
			queue_redraw()
			return

func activate_focus() -> bool:
	if not keyboard_mode or focus_index < 0 or focus_index >= zones.size():
		return false
	var zone: Dictionary = zones[focus_index]
	if not zone.enabled:
		return false
	call_zone(zone)
	return true

func box(rect: Rect2, fill: Color, rim: Color = Color.TRANSPARENT, radius: int = 14, width: int = 1) -> void:
	var key := [fill, rim, radius, width]
	var style: StyleBoxFlat = styles.get(key)
	if style == null:
		style = StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = rim
		style.set_border_width_all(width)
		style.set_corner_radius_all(radius)
		if styles.size() > 100:
			styles.clear()
		styles[key] = style
	draw_style_box(style, rect)

func label(value: String, x: float, y: float, size: int = 22, tint: Color = WHITE, heavy: bool = false) -> void:
	if g.save.high_contrast and tint == MUTED:
		tint = Color("#e4edda")
	draw_string(bold if heavy else face, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)

func middle(value: String, rect: Rect2, size: int = 22, tint: Color = WHITE, heavy: bool = false) -> void:
	var font := bold if heavy else face
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	label(value, rect.get_center().x - width / 2, rect.get_center().y + (font.get_ascent(size) - font.get_descent(size)) / 2, size, tint, heavy)

func small_rule(x: float, y: float, width: float, color: Color = EDGE) -> void:
	draw_line(Vector2(x,y), Vector2(x + width,y), color, 1.0, true)

func texture(id: String, rect: Rect2, tint: Color = Color.WHITE) -> void:
	if art.has(id) and art[id] != null:
		draw_texture_rect(art[id], rect, false, tint)

func hit(rect: Rect2, action: Callable, enabled: bool = true) -> bool:
	zones.append({"rect":rect, "action":action, "enabled":enabled})
	var hover := rect.has_point(pointer) and enabled
	clickable = clickable or hover
	return hover

func button(rect: Rect2, title: String, action: Callable, primary: bool = false, enabled: bool = true, icon: String = "") -> void:
	var hover := hit(rect, action, enabled)
	var press := hover and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var fill := MINT if primary else PANEL_HI
	var text_color := INK if primary else WHITE
	if not enabled:
		fill = INK
		text_color = DISABLED_TEXT
	elif press:
		fill = fill.darkened(0.07)
	elif hover:
		fill = fill.lightened(0.19)
	box(Rect2(rect.position + Vector2(0,4),rect.size), Color(0.02,0.10,0.11,0.65))
	box(rect, fill, BRASS if primary and enabled else EDGE, 15)
	var text_rect := rect
	if not icon.is_empty():
		texture(icon, Rect2(rect.position + Vector2(13, 3), Vector2(46, 46)))
		text_rect.position.x += 55
		text_rect.size.x -= 68
	middle(title, text_rect, 21, text_color, true)

func _draw() -> void:
	zones.clear()
	pointer = get_local_mouse_position()
	clickable = false
	var scope: String = g.screen + "/" + g.modal
	if focus_scope != scope:
		focus_scope = scope
		focus_index = -1
	match g.screen:
		"title": title_page()
		"map": map_page()
		"loadout": loadout()
		"book": book()
		"fusion": fusion_page()
		"achievements": achievements_page()
		"battle": field_view.draw_field(g)
	if g.modal != "":
		zones.clear()
		clickable = false
		overlay()
	if keyboard_mode:
		if focus_index < 0 or focus_index >= zones.size() or not zones[focus_index].enabled:
			step_focus(1)
		if focus_index >= 0 and focus_index < zones.size():
			box(zones[focus_index].rect.grow(3),Color.TRANSPARENT,FOCUS,17,3)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if clickable else Input.CURSOR_ARROW)

func backdrop() -> void:
	texture("title", SCREEN, Color("#718c81"))
	draw_rect(SCREEN, Color(0.035,0.13,0.15,0.88))
	if g.save.reduced_motion:
		return
	for i in range(13):
		var p := Vector2(fposmod(i * 271.371,1600),fposmod(i * 127.19 - g.ui_time * 10,900))
		draw_circle(p, 1.5 + (i % 3), Color(0.80,0.94,0.56,0.25), true, -1, true)

func header(tag: String, title: String, desc: String, back: String = "返回首页") -> void:
	backdrop()
	label(tag, 86, 75, 18, GOLD, true)
	label(title, 82, 145, 58, WHITE, true)
	label(desc, 86, 191, 22, MUTED)
	button(Rect2(1319,76,195,48), back, g.back)
	small_rule(86, 216, 1428)

func title_page() -> void:
	texture("title", SCREEN)
	for i in range(24):
		var shade := 0.58 * (1.0 - smoothstep(350.0, 900.0, float(i * 40)))
		draw_rect(Rect2(i * 40,0,40,900),Color(INK,shade))
	if not g.save.reduced_motion:
		for i in range(33):
			var p := Vector2(fposmod(i * 168.25 + sin(g.ui_time + i) * 15,1600), fposmod(i * 99.19 - g.ui_time * (8 + i % 7),900))
			var alpha := 0.2 + sin(g.ui_time * 1.3 + i) * 0.18
			draw_circle(p, 2.50 if i % 5 == 0 else 1.55, Color(0.89,1.0,0.59,alpha), true,-1,true)
	small_rule(107, 204, 58, GOLD)
	label("GREENHOUSE DEFENSE", 182, 211, 22, GOLD, true)
	label("温室防线", 100, 350, 116, WHITE, true)
	label("在立体庭院中自由布防，守住温室核心。", 111, 414, 25, MINT)
	button(Rect2(110,478,393,65), "继续战役" if not g.save.medals.is_empty() else "开始战役", g.show_map, true)
	button(Rect2(110,558,190,51), "融合工坊", g.open_reference.bind("fusion"))
	button(Rect2(313,558,190,51), "战地档案", g.open_reference.bind("book"))
	button(Rect2(110,623,190,51), "设置", g.settings)
	button(Rect2(313,623,190,51), "退出", g.exit_game)
	button(Rect2(110,688,190,51), "无尽试炼", g.start_endless)
	button(Rect2(313,688,190,51), "每日挑战", g.start_daily)
	button(Rect2(516,688,190,51), "成就", g.open_reference.bind("achievements"))
	if g.save.endless_best > 0:
		label("无尽最佳   %d 波" % g.save.endless_best, 528, 719, 17, GOLD)
	if g.daily_best_today() > 0:
		label("今日挑战最佳   %d 波" % g.daily_best_today(), 528, 752, 17, MINT)

func map_page() -> void:
	var world: Dictionary = g.data.worlds[g.world]
	header("战役地图", "温室远征", "穿越四片区域，修复被铜铁军团夺走的温室。")
	for i in range(g.data.worlds.size()):
		var region: Dictionary = g.data.worlds[i]
		var rect := Rect2(86 + i * 356,236,340,192)
		var tint := Color(region.color)
		var hover := hit(rect, g.switch_world.bind(i))
		box(rect, PANEL_HI if hover or i == g.world else PANEL, tint if i == g.world else EDGE, 16, 2)
		var view_rect := Rect2(rect.position + Vector2(11,11),Vector2(318,96))
		var scene: Texture2D = art[region.id + "_scene"]
		var source := Rect2(0, 12, scene.get_width(), scene.get_width() * view_rect.size.y / view_rect.size.x)
		draw_texture_rect_region(scene,view_rect,source,Color("#a8bcb1"))
		draw_rect(view_rect,Color(0.10,0.19,0.16,0.20))
		label("区域 %02d" % (i + 1), rect.position.x+20, rect.position.y+40, 17, GOLD, true)
		label(region.name, rect.position.x+18, rect.position.y+148, 28, WHITE, true)
		label("已开放" if g.save.frontier >= i*5 else "待解锁",rect.end.x-82,rect.end.y-24,15,tint)
	label(world.notes, 88, 462, 21, Color(world.color))
	for i in range(5):
		var index: int = g.world * 5 + i
		var stage: Dictionary = g.data.levels[index]
		var rect := Rect2(86 + i * 288,500,273,190)
		var enabled: bool = index <= g.save.frontier
		var hover := hit(rect, g.prepare.bind(index), enabled)
		box(rect, PANEL_HI.lightened(0.12) if hover else PANEL if enabled else INK, Color(world.color) if hover else EDGE, 13)
		label("%02d / %02d" % [g.world + 1,i + 1],rect.position.x+19,rect.position.y+39,18,GOLD if enabled else MUTED)
		label(stage.name,rect.position.x+18,rect.position.y+91,29,WHITE if enabled else MUTED,true)
		var medals: int = g.save.medals.get(index,0)
		if medals > 0:
			for star in range(3):
				texture("ui_star",Rect2(rect.position.x+20+star*25,rect.end.y-64,21,21),Color.WHITE if star < medals else Color("#42635a"))
		label(("印记  %d / 3" % medals) if medals else "进入备战" if enabled else "上一关通关后开放",rect.position.x+20,rect.end.y-30,17,MINT if enabled else MUTED)
	button(Rect2(86,730,170,50),"融合工坊",g.open_reference.bind("fusion"))
	button(Rect2(271,730,170,50),"战地档案",g.open_reference.bind("book"))
	button(Rect2(456,730,170,50),"无尽试炼",g.start_endless)
	button(Rect2(641,730,170,50),"成就",g.open_reference.bind("achievements"))
	button(Rect2(826,730,170,50),"每日挑战",g.start_daily)
	label("已完成 %d / %d 关" % [g.save.medals.size(),g.data.levels.size()],1294,762,20,MUTED)

func seed_card(id: String, rect: Rect2, action: Callable, chosen: bool = false, enabled: bool = true, compact: bool = false) -> bool:
	var d: Dictionary = g.data.plants[id]
	var tint := Color(d.color)
	var hover := hit(rect, action, enabled)
	var fill := PANEL_HI.lightened(0.15) if hover else PANEL_HI if chosen else PANEL
	box(rect, fill, tint if chosen or hover else EDGE, 11, 2 if chosen else 1)
	var size := 75 if compact else 88
	texture(id, Rect2(rect.get_center().x-size/2.0,rect.position.y+5,size,size),Color.WHITE if enabled else Color("#8da298"))
	middle(d.name, Rect2(rect.position + Vector2(0,size-4),Vector2(rect.size.x,29)), 18 if compact else 21, WHITE, true)
	middle("%d 光露" % d.cost if compact else "%s   ·   %d 光露" % [d.role,d.cost], Rect2(rect.position + Vector2(0,size+21),Vector2(rect.size.x,24)), 16 if compact else 17, GOLD)
	if chosen and not compact:
		var chip := Rect2(rect.end.x - 56,rect.position.y+9,46,23)
		box(chip,MINT,Color.TRANSPARENT,7)
		middle("已选",chip,14,INK,true)
	return hover

func loadout() -> void:
	var stage: Dictionary = g.data.levels[g.level]
	var region: Dictionary = g.data.worlds[stage.world]
	header(region.name + "   /   第 %02d 关" % (g.level % 5 + 1), stage.name, stage.brief, "返回地图")
	var available := Fusion.available(g.data,g.save,g.level)
	var chosen_id := ""
	for i in range(available.size()):
		var id: String = available[i]
		var rect := Rect2(86 + (i % 7)*204, 245 + int(i / 7.0)*152, 190, 140)
		if seed_card(id,rect,g.change_deck.bind(id),g.deck.has(id),g.deck.has(id) or g.deck.size() < 8):
			chosen_id = id
	label("已选 %d / 8" % g.deck.size(), 88, 748, 22, MINT, true)
	if not chosen_id.is_empty():
		var d: Dictionary = g.data.plants[chosen_id]
		label(d.name + "   " + d.desc + "  /  脉能：" + d.boost, 227,748,18,WHITE)
	var sun_bonus: int = [75,0,-40][g.save.difficulty]
	texture("ui_shield",Rect2(87,791,27,27))
	label("难度 %s   ·   初始光露 %d   ·   %d 波攻势" % [g.difficulty_name(),maxi(50,int(stage.sun)+sun_bonus),stage.waves.size()], 122, 817, 22, GOLD)
	button(Rect2(1209,776,304,63),"守卫温室",g.start_level,true,g.deck.size()>0)

func book() -> void:
	var blurb := "自由摆位、根系、核心、融合与挑战模式的规则速查。" if g.encyclopedia_mode=="guide" else "查看植物的种植条件、脉能技和敌军行为。"
	header("温室笔记","战地档案",blurb,"返回地图" if g.reference_return=="map" else "返回首页")
	button(Rect2(86,240,147,48),"守卫植物",g.set_book.bind("plants"),g.encyclopedia_mode=="plants")
	button(Rect2(249,240,147,48),"铜铁军团",g.set_book.bind("enemies"),g.encyclopedia_mode=="enemies")
	button(Rect2(412,240,147,48),"玩法手册",g.set_book.bind("guide"),g.encyclopedia_mode=="guide")
	if g.encyclopedia_mode == "guide":
		guide_page()
		return
	var group: Dictionary = g.data.get(g.encyclopedia_mode)
	var index := 0
	for id in group:
		var d: Dictionary = group[id]
		var rect := Rect2(86 + (index % 7)*119, 313 + int(index / 7.0)*140,109,131)
		var hover := hit(rect,g.inspect.bind(id))
		box(rect,PANEL_HI if hover or id==g.encyclopedia_id else PANEL,Color(d.color) if id == g.encyclopedia_id else EDGE)
		texture(id,Rect2(rect.position+Vector2(9,4),Vector2(91,91)))
		middle(d.name,Rect2(rect.position+Vector2(0,92),Vector2(109,29)),14,WHITE,true)
		index += 1
	var unit: Dictionary = group[g.encyclopedia_id]
	box(Rect2(936,245,578,524),PANEL,EDGE,20)
	texture(unit.id,Rect2(1112,263,215,215))
	label(unit.name,970,525,40,Color(unit.color),true)
	label(unit.desc,972,575,20,WHITE)
	if g.encyclopedia_mode == "plants":
		var gate: String = "" if unit.role == "融合" else "   ·   解锁 第 %02d 关" % (int(unit.unlock)+1)
		label("光露 %d   ·   耐久 %d   ·   冷却 %.1f 秒%s" % [unit.cost,unit.hp,unit.cooldown,gate],972,622,20,MUTED)
		label("脉能技   " + unit.boost,972,668,19,GOLD)
		label("动作   " + plant_actions(unit),972,706,17,WHITE)
		label(plant_fusion_note(unit.id),972,740,17,MINT)
	else:
		label("耐久 %d   ·   攻击 %d   ·   移速 %d" % [unit.hp,unit.damage,unit.speed],972,625,22,MUTED)
		label("行为   " + enemy_behavior(unit.mode),972,672,19,GOLD)

func guide_page() -> void:
	var entries: Array = [
		{"icon":"ui_star","title":"根系网络","tint":"#bcf5a0",
		 "line1":"正交相邻的植物会自动连结，每株相邻提供 +8% 攻击。",
		 "line2":"两株起缓慢自愈；三株成网每 12 秒产出 1 点脉能。"},
		{"icon":"sun_dew","title":"光露与脉能","tint":"#ffd280",
		 "line1":"光露用于种植，随时间与产能植物产生，也可点击拾取。",
		 "line2":"脉能上限 5 点，用于激发植物专属技能；击杀与根网都会补充。"},
		{"icon":"ui_shield","title":"自由摆位与核心","tint":"#ffc49c",
		 "line1":"在任意可种植地块布塔，攻击按范围自动索敌，不再分车道。",
		 "line2":"敌人沿五条蜿蜒路线逼近温室核心；核心耐久决定印记，归零即失守。"},
		{"icon":"ui_seal","title":"融合工坊","tint":"#b5ffcf",
		 "line1":"两株已解锁母株可以登记为新种子，融合植物组合双方能力。",
		 "line2":"登记后可在满足解锁条件的关卡备战栏中装备。"},
		{"icon":"ui_hourglass","title":"挑战模式","tint":"#bfe0ff",
		 "line1":"无尽试炼 40 波，每日挑战固定 20 波，成绩分别记录。",
		 "line2":"难度会影响初始光露与敌军速度、伤害；设置中可开关自动收集。"},
		{"icon":"tool_shovel","title":"镜头与操作","tint":"#d6edb1",
		 "line1":"中键拖动旋转视角，滚轮缩放，Home 重置镜头。",
		 "line2":"左键种植与拾取；E 脉能、F 铲子；空格切换 1× / 2× / 3×。"}
	]
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var rect := Rect2(86 + (i % 2)*728, 308 + int(i / 2.0)*156, 700, 132)
		box(rect, PANEL, EDGE, 15)
		texture(entry.icon, Rect2(rect.position + Vector2(20,26), Vector2(70,70)))
		label(entry.title, rect.position.x+108, rect.position.y+48, 27, Color(entry.tint), true)
		label(entry.line1, rect.position.x+110, rect.position.y+86, 17, WHITE)
		label(entry.line2, rect.position.x+110, rect.position.y+114, 17, MUTED)

func plant_actions(d: Dictionary) -> String:
	var parts: Array = []
	for action in d.actions:
		var text: String = {"shot": "远程", "produce": "产出光露", "charge": "凝结脉能",
			"bomb": "爆破", "melee": "近战", "aura": "光环", "heal": "治疗", "rally": "根甲增幅"}.get(action.type, "特殊")
		if int(action.get("burst", 1)) > 1:
			text = "连射×%d" % action.burst
		if int(action.get("pierce", 0)) > 1:
			text += "·穿透"
		if float(action.get("splash", 0)) > 0.0:
			text += "·溅射"
		text += {"slow": "·减速", "freeze": "·冻结", "root": "·束缚", "burn": "·灼烧",
			"poison": "·毒雾", "push": "·击退"}.get(action.get("status", ""), "")
		parts.append(text)
	return "阻挡" if parts.is_empty() else " / ".join(PackedStringArray(parts))

func plant_fusion_note(id: String) -> String:
	var sources: Array = []
	var products: Array = []
	for recipe in g.data.recipes:
		if recipe.id == id:
			sources.append(g.data.plants[recipe.a].name + " + " + g.data.plants[recipe.b].name)
		elif recipe.a == id or recipe.b == id:
			products.append(g.data.plants[recipe.id].name)
	if not sources.is_empty():
		return "配方：" + " / ".join(PackedStringArray(sources))
	if not products.is_empty():
		return "融合产物：" + "、".join(PackedStringArray(products))
	return "尚未登记融合配方"

func enemy_behavior(mode: String) -> String:
	return {"walk": "直行推进", "armor": "护板减少直接伤害", "rush": "高速突进",
		"shield": "护盾先于本体受伤", "jump": "首次接敌跃过一格", "ranged": "停在远处投掷",
		"summon": "周期召唤游骑", "smash": "蓄力砸击并波及邻株", "stealth": "靠近或受范围伤害时现身",
		"boss": "召唤援军、轰击三路、低血狂暴", "corrode": "酸蚀使植物额外受伤",
		"heal": "周期修复附近友军", "split": "死亡时分裂壳屑", "blink": "周期瞬移越过防线",
		"fortify": "过半生命前减伤 40%"}.get(mode, "未知行为")

func fusion_page() -> void:
	header("温室设施","融合工坊","将两种已解锁的母株登记为新种子，之后可在备战时装备。","返回地图" if g.reference_return=="map" else "返回首页")
	var count: int = g.data.recipes.size()
	var rows: int = ceili(count / 3.0)
	var height: float = 190.0 if rows > 2 else 260.0
	var gap: float = 22.0
	for i in range(count):
		var recipe: Dictionary = g.data.recipes[i]
		var d: Dictionary = g.data.plants[recipe.id]
		var p := Vector2(86 + (i % 3)*481, 232 + int(i / 3.0)*(height+gap))
		var compact: bool = height < 220.0
		box(Rect2(p,Vector2(465,height)),PANEL,EDGE,15)
		for j in range(3):
			var id: String = [recipe.a,recipe.b,recipe.id][j]
			var icon := 86.0 if compact else 96.0
			texture(id, Rect2(p+Vector2(25 + j*145,4 if compact else 10),Vector2(icon,icon)))
			middle(g.data.plants[id].name,Rect2(p+Vector2(12+j*145,88 if compact else 92),Vector2(122,24)),16,WHITE,true)
		label("+",p.x+132,p.y+(52 if compact else 66),26,GOLD,true)
		label("→",p.x+273,p.y+(52 if compact else 66),26,GOLD,true)
		label(d.desc,p.x+20,p.y+(122 if compact else 159),18,Color(d.color))
		var crafted: bool = g.save.recipes.has(recipe.id)
		var enabled: bool = Fusion.eligible(recipe,g.data,g.save) and not crafted
		button(Rect2(p+Vector2(20,height-56),Vector2(424,46)),"已登记" if crafted else "登记种子" if enabled else "尚未解锁母株",g.craft.bind(recipe.id),true,enabled)

func achievements_page() -> void:
	header("温室档案","成就","记录防守、融合与无尽试炼中的里程碑。","返回地图" if g.reference_return=="map" else "返回首页")
	var items: Array = Achievements.LIST
	label("累计 · 击退 %d · 种植 %d · 光露 %d" % [g.save.stats.kills,g.save.stats.plants,g.save.stats.sun],545,196,16,MUTED)
	label("已解锁 %d / %d" % [g.save.achievements.size(),items.size()],1237,196,17,GOLD,true)
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var done: bool = g.save.achievements.has(item.id)
		var rect := Rect2(86 + (i % 3)*481, 245 + int(i / 3.0)*160, 464, 144)
		var tint := Color(item.tint)
		box(rect, PANEL_HI if done else PANEL, tint if done else EDGE, 14, 2 if done else 1)
		texture("ui_star" if done else "ui_shield", Rect2(rect.position + Vector2(16,26), Vector2(70,70)), Color.WHITE if done else Color("#82988f"))
		label(item.name, rect.position.x+100, rect.position.y+48, 25, WHITE if done else MUTED, true)
		label(item.desc, rect.position.x+101, rect.position.y+79, 17, MUTED)
		var current: int = Achievements.progress(item, g.save)
		var target: int = Achievements.goal(item, g.data)
		var ratio := clampf(float(current) / maxf(1.0, float(target)), 0.0, 1.0)
		box(Rect2(rect.position.x+101, rect.position.y+96, 330, 6), INK, Color.TRANSPARENT, 3)
		box(Rect2(rect.position.x+101, rect.position.y+96, 330*ratio, 6), tint, Color.TRANSPARENT, 3)
		label("已达成" if done else "%d / %d" % [mini(current,target),target], rect.position.x+101, rect.position.y+126, 15, tint, done)

func overlay() -> void:
	draw_rect(SCREEN,Color(0.018,0.068,0.085,0.82))
	var panel := Rect2(487,178,626,572)
	box(panel,PANEL,EDGE,23,2)
	small_rule(535, 270, 530)
	match g.modal:
		"pause":
			label("战斗已暂停",535,248,42,WHITE,true)
			button(Rect2(535,302,530,60),"继续防守",g.resume,true)
			button(Rect2(535,380,530,60),"重新布置" if g.mode == "campaign" else "重新试炼",g.retry)
			button(Rect2(535,458,530,60),"游戏设置",g.settings)
			button(Rect2(535,536,530,60),"返回地图" if g.mode == "campaign" else "返回首页",g.leave_battle)
		"settings":
			label("游戏设置",535,248,42,WHITE,true)
			for i in range(2):
				var key: String = ["music","sfx"][i]
				var value: float = g.save.get(key)
				var y := 302 + i * 76
				label("背景音乐" if i == 0 else "战斗音效",537,y+28,23,WHITE)
				box(Rect2(537,y+40,162,6),INK,Color.TRANSPARENT,3)
				if value > 0.0:
					box(Rect2(537,y+40,162*value,6),MINT,Color.TRANSPARENT,3)
				button(Rect2(742,y,59,49),"−",g.set_vol.bind(key,-0.1))
				middle("%d%%" % roundi(value*100),Rect2(813,y,109,49),25,GOLD,true)
				button(Rect2(931,y,59,49),"+",g.set_vol.bind(key,0.1))
			button(Rect2(535,448,530,40),"战斗难度   ·   " + g.difficulty_name(),g.cycle_difficulty)
			button(Rect2(535,494,530,40),"显示模式   ·   " + ("全屏" if g.save.fullscreen else "窗口"),g.toggle_fullscreen)
			button(Rect2(535,540,530,40),"减少界面动效   ·   " + ("已开启" if g.save.reduced_motion else "已关闭"),g.toggle_reduced_motion)
			button(Rect2(535,586,530,40),"自动收集   ·   " + ("已开启" if g.save.auto_collect else "已关闭"),g.toggle_auto_collect)
			button(Rect2(535,632,530,40),"高对比度   ·   " + ("已开启" if g.save.high_contrast else "已关闭"),g.toggle_high_contrast)
			button(Rect2(535,682,530,44),"保存并返回",g.close_settings,true)
		"result":
			var won: bool = g.battle.result == "win"
			if g.mode == "endless":
				label("试炼完成" if won else "试炼结束",535,248,42,WHITE,true)
				label("坚持 %d 波   ·   最佳 %d 波" % [g.endless_wave,g.save.endless_best],535,331,27,GOLD,true)
				label("无尽试炼   ·   击退 %d 个敌人" % g.battle.kills,535,379,20,MUTED)
				label("本局统计   种植 %d   ·   光露 %d   ·   脉能 %d" % [g.battle.plants_planted,g.battle.sun_collected,g.battle.energy_collected],535,405,17,MUTED)
				var note := "最佳记录已保存" if g.save_ok else "进度写入失败，请检查存档目录"
				if not g.new_achievements.is_empty():
					note += "   ·   新成就 %d" % g.new_achievements.size()
				label(note,535,428,20,MINT)
				button(Rect2(535,472,530,60),"再来一次",g.start_endless,true)
				button(Rect2(535,552,530,55),"返回首页",g.go.bind("title"))
			elif g.mode == "daily":
				label("挑战完成" if won else "挑战结束",535,248,42,WHITE,true)
				label("今日坚持 %d 波   ·   最佳 %d 波" % [g.daily_wave,g.daily_best_today()],535,331,27,GOLD,true)
				label("每日挑战   ·   击退 %d 个敌人" % g.battle.kills,535,379,20,MUTED)
				label("本局统计   种植 %d   ·   光露 %d   ·   脉能 %d" % [g.battle.plants_planted,g.battle.sun_collected,g.battle.energy_collected],535,405,17,MUTED)
				var daily_note := "今日成绩已保存" if g.save_ok else "进度写入失败，请检查存档目录"
				if not g.new_achievements.is_empty():
					daily_note += "   ·   新成就 %d" % g.new_achievements.size()
				label(daily_note,535,428,20,MINT)
				button(Rect2(535,472,530,60),"再挑战一次",g.start_daily,true)
				button(Rect2(535,552,530,55),"返回首页",g.go.bind("title"))
			else:
				label("温室已守住" if won else "温室核心失守",535,248,42,WHITE,true)
				if won:
					label("温室印记",535,331,27,GOLD,true)
					for star in range(3):
						texture("ui_star",Rect2(700+star*56,302,47,47),Color.WHITE if star < g.stars else Color("#3d5a52"))
				else:
					label("调整阵容，再试一次",535,331,27,GOLD,true)
				label("%s   ·   击退 %d 个敌人" % [g.battle.level.name,g.battle.kills],535,379,20,MUTED)
				label("本局统计   种植 %d   ·   光露 %d   ·   脉能 %d" % [g.battle.plants_planted,g.battle.sun_collected,g.battle.energy_collected],535,405,17,MUTED)
				if won:
					var lesson := "战役完成"
					if g.level+1 < g.data.levels.size():
						lesson = "已开放下一关"
						for id in g.data.plants:
							var plant: Dictionary = g.data.plants[id]
							if plant.role != "融合" and plant.unlock == g.level + 1:
								lesson += "   ·   " + plant.name
					if not g.new_achievements.is_empty():
						lesson += "   ·   新成就 %d" % g.new_achievements.size()
					label(lesson if g.save_ok else "进度写入失败，请检查存档目录",535,428,20,MINT)
					button(Rect2(535,472,530,60),"下一关" if g.level+1<g.data.levels.size() else "返回战役地图",g.next_level,true)
				else:
					if not g.new_achievements.is_empty():
						label("新成就 %d 个   ·   已记录" % g.new_achievements.size(),535,428,20,MINT)
					button(Rect2(535,472,530,60),"立即重试",g.start_level,true)
				button(Rect2(535,552,257,55),"返回地图",g.go.bind("map"))
				button(Rect2(809,552,256,55),"选择阵容",g.prepare.bind(g.level))

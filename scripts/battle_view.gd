extends RefCounted

const Grid = preload("res://scripts/grid_manager.gd")
const Res = preload("res://scripts/resource_manager.gd")
const Combat = preload("res://scripts/combat_system.gd")
const INK := Color("#142e32")
const GOLD := Color("#ffd280")
const MINT := Color("#d6edb1")
const EDGE := Color("#4b766a")
const PALE := Color("#f5f2d9")
const HUD := Color("#163631")
const HUD_RIM := Color("#6a8975")
const ENERGY := Color("#b5ffcf")
const WARNING := Color("#ffc49c")
const SOIL := [Color("#4d4d40"), Color("#504658"), Color("#554c46"), Color("#3d4a56")]
const TILTH := [Color("#a19c69"), Color("#a28aa1"), Color("#a28a70"), Color("#a7c3cf")]
const PALETTE := {"mint":Color("#bcf5a0"),"gold":Color("#ffd06e"),"ice":Color("#a4eeff"),
	"fire":Color("#ff9c57"),"violet":Color("#d2a4ff"),"scrap":Color("#f3cbb0"),"heal":Color("#a6ffcd")}

var v

func _init(canvas) -> void:
	v = canvas

func draw_field(g) -> void:
	var b = g.battle
	var region: Dictionary = g.data.worlds[b.level.world]
	if not g.save.reduced_motion:
		ambient(g.ui_time, b.level.world)
	ground(b)
	roots(b)
	for row in range(Grid.ROWS):
		for col in range(Grid.COLS):
			var tile := Vector2i(col,row)
			if b.grid.plots.has(tile):
				plant(b.grid.plots[tile], b.level.world)
		for e in b.enemies.actors:
			if e.row == row:
				enemy(b,e)
	if b.level.fog:
		fog(0.0 if g.save.reduced_motion else b.trail_time)
	for shot in b.projectiles.shots:
		if shot.delay <= 0:
			var p := Vector2(shot.x,shot.y)
			var tint: Color = PALETTE[shot.color]
			v.draw_line(p-Vector2(26 if shot.pierce > 1 else 16,0),p,tint.darkened(0.14),4.5,true)
			v.draw_circle(p,9,Color(tint,0.18),true,-1,true)
			lozenge(p,8,5,tint)
			v.draw_circle(p+Vector2(3,-1),2.1,Color.WHITE,true,-1,true)
	for sweep in b.sweeps:
		var p := Vector2(sweep.x,Grid.center(Vector2i(0,sweep.row)).y)
		draw_moving_cart(p, b.trail_time)
	for fx in b.particles:
		spark(fx)
	var pickup_hint := ""
	for drop in b.resources.drops:
		if token(Res.position(drop),drop.kind,drop.t,drop.value):
			pickup_hint = "光露 · 拾取后获得 %d 点种植资源。" % drop.value if drop.kind == "sun" else "脉能豆 · 拾取后获得 1 点脉能。"
	if g.modal.is_empty() and Grid.inside(Grid.at(v.pointer)):
		if g.selection in ["shovel", "boost"]:
			var icon := "tool_shovel" if g.selection == "shovel" else "tool_pulse"
			v.texture(icon, Rect2(v.pointer + Vector2(12, -43), Vector2(45, 45)))
	hud(g,b,region,pickup_hint)

func ambient(t: float, region: int) -> void:
	for i in range(30):
		var point := Vector2(fposmod(137.11*i + sin(t*0.8+i)*41,1600), fposmod(i*59.3-t*(5+i%5),900))
		var tint: Color = [Color("#e9f59c"),Color("#b9a8ff"),Color("#ffb677"),Color("#bfe8ff")][region]
		v.draw_circle(point,1.7+i%3,Color(tint,0.16+sin(t*1.7+i)*0.12),true,-1,true)

func ground(b) -> void:
	if b.level.rail and b.trap_time < 1.1:
		var trap := Grid.center(b.grid.trap)
		v.draw_arc(trap+Vector2(0,13),29,0,TAU,26,Color(1,0.74,0.36,0.5),2.5,true)
	for i in range(Grid.ROWS):
		var p := Vector2(188,Grid.center(Vector2i(0,i)).y)
		draw_parked_cart(p, b.grid.defenses[i])
		v.middle("%d" % (i+1),Rect2(42,p.y-17,41,34),18,PALE,true)
	if not b.waves.finished and b.waves.clock < 4:
		var next: Array = b.waves.waves[b.waves.index].spawns[b.waves.cursor]
		var point := Vector2(1396,Grid.center(Vector2i(0,next[1])).y)
		var color := Color(GOLD,0.87 if v.g.save.reduced_motion else 0.68+sin(b.trail_time*7.0)*0.25)
		v.draw_line(point+Vector2(13,-10),point,color,4,true)
		v.draw_line(point,point+Vector2(13,10),color,4,true)
	if v.g.modal != "":
		return
	var hovered := Grid.at(v.pointer)
	if not Grid.inside(hovered) or v.g.selection == "":
		return
	var id: String = v.g.selection
	var ok: bool = b.grid.plots.has(hovered) if id in ["boost","shovel"] else b.plants.plantable(b,id,hovered)
	if id == "boost":
		ok = ok and b.resources.energy > 0
	var tint := MINT if ok else Color("#ff8774")
	var p := Grid.center(hovered)
	for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
		var edge: Vector2 = p + corner * Vector2(52,41)
		v.draw_line(edge,edge - Vector2(corner.x*18,0),tint,2.3,true)
		v.draw_line(edge,edge - Vector2(0,corner.y*15),tint,2.3,true)
	if ok and not id in ["boost","shovel"]:
		shade(p+Vector2(0,29),33,0.28)
		v.texture(id,Rect2(p-Vector2(44,52),Vector2(88,88)),Color(1,1,1,0.59))
		var links: int = b.plants.linked(b, hovered)
		if links > 0:
			for offset in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var other: Vector2i = hovered + offset
				if b.grid.plots.has(other):
					v.draw_line(p+Vector2(0,25),Grid.center(other)+Vector2(0,25),Color(0.74,1.0,0.70,0.55),5,true)
			v.middle("根系连结 %d 株   ·   攻击 +%d%%" % [links,links*8],Rect2(p.x-190,p.y-82,380,26),16,Color("#d6edb1"),true)

func draw_parked_cart(p: Vector2, stocked: bool) -> void:
	var frames := Rect2(p - Vector2(53,38),Vector2(106,73))
	shade(p + Vector2(0,25),44,0.48)
	v.texture("tool_cart_dock", frames)
	if stocked:
		v.texture("tool_cart", frames)

func draw_moving_cart(p: Vector2, clock: float) -> void:
	shade(p + Vector2(0,26),43)
	for i in range(3):
		var start := p + Vector2(-94 - i * 8, 7 + i * 8)
		v.draw_line(start, start + Vector2(63 - i * 7,0),Color(1,0.70,0.32,0.32 - i * 0.07),4 - i,true)
	var offset := Vector2(0,sin(clock * 41.0) * 2.5)
	v.draw_circle(p + Vector2(44, -2) + offset,15,Color(1,0.83,0.40,0.21),true,-1,true)
	v.texture("tool_cart", Rect2(p - Vector2(58,41) + offset,Vector2(116,80)))

func shade(p: Vector2, size: float, alpha: float = 0.46) -> void:
	v.draw_set_transform(p,0,Vector2(1,0.32))
	v.draw_circle(Vector2.ZERO,size,Color(0.05,0.13,0.15,alpha),true,-1,true)
	v.draw_set_transform(Vector2.ZERO)

func roots(b) -> void:
	for tile in b.grid.plots:
		var point: Vector2 = Grid.center(tile) + Vector2(0,25)
		for offset in [Vector2i(1,0), Vector2i(0,1)]:
			var other: Vector2i = tile + offset
			if not b.grid.plots.has(other):
				continue
			var target: Vector2 = Grid.center(other) + Vector2(0,25)
			var size: int = b.plants.network_size(b, tile)
			var glow := (0.62 if size >= 3 else 0.30) if v.g.save.high_contrast else (0.46 if size >= 3 else 0.24)
			var pulse := 0.0 if v.g.save.reduced_motion else sin(b.trail_time * 2.2 + tile.x)*0.06
			var tint := Color(0.66,0.95,0.62,glow + pulse)
			v.draw_line(point,target,tint,7 if size >= 3 else 5,true)
			v.draw_circle(point,3.0,Color(0.82,1.0,0.74,0.52),true,-1,true)
			if size >= 3:
				v.draw_circle(target,2.2,Color(0.88,1.0,0.78,0.35),true,-1,true)

func plant(p: Dictionary, world: int) -> void:
	var point := Grid.center(p.tile)
	var swell: float = 1.0 + p.pulse * 0.28
	var wobble: float = sin(p.age * 2.3 + p.tile.y * 0.7) * 0.035 - p.pulse * 0.16
	var size := 100.0
	if p.d.role == "融合":
		size = 107.0
	planting_soil(point+Vector2(0,27), world, p.tile)
	shade(point+Vector2(0,28),30,0.43)
	if p.armor > 0:
		v.draw_arc(point,43,0,TAU,24,Color(0.88,1,0.75,0.64),3,true)
	v.draw_set_transform(point + Vector2(p.pulse*13,-8+sin(p.age*2.3)*2.7),wobble,Vector2(swell,1.0/swell))
	var tint := Color.WHITE
	if p.hit > 0:
		tint = Color("#ffc7ad")
	elif p.get("acid", 0.0) > 0.0:
		tint = Color("#d6ff9a")
	v.texture(p.d.id,Rect2(-size/2,-size/2,size,size),tint)
	v.draw_set_transform(Vector2.ZERO)
	if p.hp < p.d.hp:
		bar(point+Vector2(-27,39),54,4,p.hp/p.d.hp,MINT)

func planting_soil(point: Vector2, world: int, tile: Vector2i) -> void:
	v.draw_set_transform(point,-0.03,Vector2(1,0.36))
	v.draw_circle(Vector2.ZERO,44,Color(SOIL[world],0.82),true,-1,true)
	v.draw_arc(Vector2.ZERO,42,0.2,2.75,17,Color(TILTH[world],0.74),3.8,true)
	for i in range(10):
		var angle: float = float(i) * TAU / 10.0 + tile.x * 0.37 + tile.y * 0.21
		var speck := Vector2.from_angle(angle) * (37.0 + sin(angle*11) * 7)
		v.draw_circle(speck,2.1+float(i%3)*0.45,Color(TILTH[world],0.84),true,-1,true)
	v.draw_set_transform(Vector2.ZERO)

func enemy(b, e: Dictionary) -> void:
	var point := Combat.enemy_pos(b,e)
	var silhouette := 0.45 if not e.revealed else 1.0
	var big := 1.47 if e.d.mode == "boss" else (1.14 if e.d.mode in ["smash","summon","armor"] else 0.96)
	var alpha: float = minf(1.0,e.dead/0.38) if e.hp <= 0 else silhouette
	var phase: float = e.age * (12 if e.d.mode == "rush" else 7) + e.uid
	var height: float = sin(PI * clampf(e.jump / 0.61,0,1))*63 if e.jump>0 else 0.0
	var bounce := absf(sin(phase))*4 if e.moving else 0.0
	var anchor := point + Vector2(-e.attack*23,-bounce-height)
	shade(point+Vector2(0,31),36 * big,0.31*alpha)
	if e.hp > 0:
		for leg in range(4):
			var foot := Vector2((leg-1.6)*16,30)
			if e.moving:
				foot += Vector2(sin(phase+leg*PI)*8, -absf(cos(phase+leg*PI))*5)
			var joint := Vector2(foot.x+4,15)
			var tint := Color(e.d.color,alpha)
			v.draw_line(anchor + joint*big,anchor + foot*big,Color(0.08,0.17,0.22,alpha),7*big,true)
			v.draw_line(anchor + joint*big,anchor + foot*big,tint.darkened(0.36),4*big,true)
			v.draw_line(anchor + foot*big,anchor+(foot-Vector2(8,0))*big,Color(0.08,0.17,0.22,alpha),5*big,true)
	var spin: float = -0.08 + sin(phase)*0.036 - e.attack*0.55
	if e.hp <= 0:
		spin += (0.55-e.dead)*2.1
	var tint := Color(1,1,1,alpha)
	if e.hit > 0:
		tint = Color(1.0,0.78,0.62,alpha)
	if e.effects.has("freeze"):
		tint = Color(0.58,0.84,1.0,alpha)
	v.draw_set_transform(anchor+Vector2(0,-11*big),spin,Vector2(big,big))
	v.texture(e.d.id,Rect2(-56,-56,112,112),tint)
	v.draw_set_transform(Vector2.ZERO)
	if e.hp <= 0:
		return
	if e.shield > 0:
		v.draw_arc(anchor,38*big,2.08,4.22,16,Color("#9fe8f9"),3,true)
	if e.effects.has("root") or e.effects.has("slow") or e.effects.has("freeze"):
		v.draw_arc(anchor+Vector2(0,20),23*big,0,TAU,24,Color("#a1f4ff"),2.2,true)
	if e.effects.has("burn") or e.effects.has("poison"):
		var c: Color = PALETTE.fire if e.effects.has("burn") else PALETTE.violet
		for n in range(3):
			var q := anchor + Vector2(sin(phase+n*2)*18, -fposmod(phase*2+n*16,55))
			v.draw_circle(q,2.9,c,true,-1,true)
	status_glyphs(e,anchor,big)
	if e.hp < e.d.hp or e.d.mode == "boss":
		bar(anchor+Vector2(-24*big,-56*big),48*big,5,e.hp/e.d.hp,Color("#ffab74"))

func status_glyphs(e: Dictionary, anchor: Vector2, big: float) -> void:
	var x: float = anchor.x - 38.0 * big
	var y: float = anchor.y - 68.0 * big
	var any := false
	for key in ["freeze", "burn", "poison", "slow", "root"]:
		if not e.effects.has(key):
			continue
		any = true
		match key:
			"freeze":
				var ice := Color("#d6f8ff")
				v.draw_line(Vector2(x-5,y),Vector2(x+5,y),ice,2.0,true)
				v.draw_line(Vector2(x-2.5,y-4),Vector2(x+2.5,y+4),ice,2.0,true)
				v.draw_line(Vector2(x-2.5,y+4),Vector2(x+2.5,y-4),ice,2.0,true)
			"burn":
				var flame := Color("#ffb066")
				v.draw_colored_polygon(PackedVector2Array([Vector2(x,y-6),Vector2(x+5,y+2),Vector2(x,y+6),Vector2(x-5,y+2)]),flame)
			"poison":
				var toxin := Color("#d9b0ff")
				v.draw_circle(Vector2(x,y),4,Color(toxin,0.45),true,-1,true)
				v.draw_circle(Vector2(x+1,y-1),1.7,toxin,true,-1,true)
			"slow":
				var slow := Color("#a9e8ff")
				v.draw_line(Vector2(x-5,y-3),Vector2(x+1,y-3),slow,2.0,true)
				v.draw_line(Vector2(x-5,y+3),Vector2(x+1,y+3),slow,2.0,true)
			"root":
				v.draw_arc(Vector2(x,y),4.5,0,TAU,12,Color("#a7e8a0"),2.0,true)
		x += 16.0 * big
	if any:
		var ring_alpha := 0.30 if v.g.save.high_contrast else 0.14
		v.draw_arc(anchor+Vector2(0,-68.0*big),46.0*big,0,TAU,20,Color(1,1,1,ring_alpha),1.0,true)

func fog(t: float) -> void:
	for i in range(12):
		var x := 1080 + i*48 + sin(t*0.48+i*0.72)*38
		var y := 305 + fposmod(i*124.3,450)
		v.draw_set_transform(Vector2(x,y),0,Vector2(1.0,0.29))
		v.draw_circle(Vector2.ZERO,119,Color(0.69,0.75,0.94,0.047),true,-1,true)
		v.draw_set_transform(Vector2.ZERO)

func spark(fx: Dictionary) -> void:
	var t: float = fx.t / 0.65
	var radius: float = fx.size * (0.25 + 0.76*t)
	var tint: Color = PALETTE[fx.kind]
	v.draw_arc(fx.p,radius,0,TAU,34,Color(tint,(1-t)*0.81),1.5+(1-t)*2.9,true)
	if fx.kind in ["fire","violet","gold","ice"]:
		v.draw_circle(fx.p,radius,Color(tint,(1-t)*0.12),true,-1,true)
	for i in range(7):
		var angle: float = i*TAU/7 + fx.seed+t*0.27
		var p: Vector2 = fx.p + Vector2.from_angle(angle)*radius
		if fx.kind == "ice":
			lozenge(p,3+3*(1-t),8*(1-t),Color(tint,1-t))
		else:
			v.draw_circle(p,1.2+4.5*(1-t),Color(tint,1-t),true,-1,true)

func lozenge(p: Vector2, w: float, h: float, tint: Color) -> void:
	v.draw_colored_polygon(PackedVector2Array([p-Vector2(0,h),p+Vector2(w,0),p+Vector2(0,h),p-Vector2(w,0)]),tint)

func token(p: Vector2, kind: String, clock: float, value: int) -> bool:
	var is_sun := kind == "sun"
	var tint := GOLD if is_sun else ENERGY
	var hovered: bool = v.g.modal.is_empty() and p.distance_to(v.pointer) <= Res.PICKUP_RADIUS
	v.clickable = v.clickable or hovered
	var alpha := lerpf(1.0, 0.40, smoothstep(15.0, 17.0, clock))
	var glint := 0.5 if v.g.save.reduced_motion else 0.5 + sin(clock * 4.8) * 0.5
	var size := (54.0 if is_sun else 58.0) + (4.0 if hovered else 0.0) + glint * 2.5
	var center := p + Vector2(0, -5 if is_sun else 0)
	v.draw_circle(center,26,Color(tint,(0.09 + glint * 0.06) * alpha),true,-1,true)
	v.texture("sun_dew" if is_sun else "pulse_bean",Rect2(center - Vector2.ONE * size * 0.5,Vector2.ONE * size),Color(1,1,1,alpha))
	if not v.g.save.reduced_motion:
		for index in range(3):
			var spin := clock * 0.97 + TAU * index / 3.0
			var mote := center + Vector2(cos(spin) * 28.5, sin(spin) * 20)
			v.draw_circle(mote,1.4 + index * 0.38,Color(tint,(0.30 + glint * 0.49)*alpha),true,-1,true)
	if hovered:
		v.draw_arc(p,29.5,0,TAU,36,Color(tint,0.72),1.8,true)
	if is_sun:
		var badge := Rect2(p+Vector2(-16,12), Vector2(32,17))
		v.box(badge,Color(Color("#342a26"),alpha),Color(tint,alpha),6)
		v.middle(str(value),badge,15,Color(PALE,alpha),true)
	return hovered

func bar(p: Vector2, width: float, height: float, ratio: float, tint: Color) -> void:
	v.draw_rect(Rect2(p,Vector2(width,height)),Color(0.07,0.15,0.17,0.9))
	v.draw_rect(Rect2(p,Vector2(width*clampf(ratio,0,1),height)),tint)

func hud(g, b, region: Dictionary, pickup_hint: String) -> void:
	v.box(Rect2(34,23,1532,79),HUD,HUD_RIM,17,2)
	if b.level.get("endless", false):
		v.label("无尽试炼   ·   最佳 %d 波" % v.g.save.endless_best,57,54,15,GOLD,true)
		v.label("第 %d 波" % (b.waves.index + 1),56,83,24,PALE,true)
	elif b.level.get("daily", false):
		v.label("每日挑战   ·   今日最佳 %d 波" % v.g.daily_best_today(),57,54,15,GOLD,true)
		v.label("第 %d 波" % (b.waves.index + 1),56,83,24,PALE,true)
	else:
		v.label(region.name + "    %02d / %02d" % [b.level.world+1,b.level.id%5+1],57,54,15,Color(region.color),true)
		v.label(b.level.name,56,83,24,PALE,true)
	var displayed_wave: int = b.waves.index + 1
	var suffix: String = "  ·  准备 %d 秒" % ceili(b.waves.clock) if not b.waves.announced else ""
	v.label("第 %d / %d 波%s" % [displayed_wave,b.waves.waves.size(),suffix],611,55,17,PALE,true)
	v.box(Rect2(610,68,426,13),Color("#29474a"),EDGE,6)
	if b.waves.spawned > 0:
		var fraction: float = float(b.waves.spawned) / b.waves.total
		v.box(Rect2(610,68,426*fraction,13),Color("#bfd692"),Color.TRANSPARENT,6)
	var mark: int = b.waves.waves[-1].spawns.size()
	var flag_x: float = 610 + 426.0 * (1 - float(mark) / b.waves.total)
	v.draw_line(Vector2(flag_x,66),Vector2(flag_x,83),GOLD,2,true)
	v.button(Rect2(1250,41,107,43),"%d× 速度" % g.pace,g.change_pace)
	v.button(Rect2(1371,41,164,43),"暂停  Esc",g.pause)
	v.box(Rect2(34,117,183,120),HUD,HUD_RIM,15)
	v.small_rule(48,176,155,HUD_RIM)
	v.texture("sun_dew",Rect2(47,123,45,45))
	v.label("光露",99,148,17,GOLD)
	v.label(str(b.resources.sun),99,172,25,PALE,true)
	v.texture("pulse_bean",Rect2(47,182,45,45))
	v.label("脉能  %d / 5" % b.resources.energy,99,204,17,ENERGY,true)
	for i in range(5):
		v.box(Rect2(100 + i * 17,213,13,5),ENERGY if i < b.resources.energy else HUD_RIM,Color.TRANSPARENT,2)
	var hovered_id := ""
	for i in range(g.deck.size()):
		var id: String = g.deck[i]
		var rect := Rect2(231+131*i,117,121,120)
		if v.seed_card(id,rect,g.choose.bind(id),g.selection == id,true,true):
			hovered_id = id
		v.label(str(i+1),rect.position.x+8,rect.position.y+20,13,PALE,true)
		var t: float = b.plants.cooldowns.get(id,0.0)
		if t > 0:
			bar(rect.position+Vector2(7,7),rect.size.x-14,4,1-t/g.data.plants[id].cooldown,Color("#adcedd"))
			var timer_chip := Rect2(rect.end-Vector2(42,110),Vector2(34,22))
			v.box(timer_chip,INK,Color.TRANSPARENT,7)
			v.middle("%.1f" % t,timer_chip,15,PALE,true)
		elif b.resources.sun < g.data.plants[id].cost:
			var cost_chip := Rect2(rect.end-Vector2(48,110),Vector2(40,22))
			v.box(cost_chip,INK,Color.TRANSPARENT,7)
			v.middle("缺光露",cost_chip,12,WARNING,true)
	v.button(Rect2(1291,117,244,52),"铲子  [F]",g.choose.bind("shovel"),g.selection=="shovel",true,"tool_shovel")
	v.button(Rect2(1291,183,244,52),"激发脉能  [E]",g.choose.bind("boost"),g.selection=="boost",true,"tool_pulse")
	v.box(Rect2(34,811,1532,60),HUD,HUD_RIM,15)
	var hint: String = b.level.brief + "   ·   相邻植株连成根系：每株攻击 +8%，三株成网周期产出脉能。"
	if g.selection == "boost":
		hint = "点击场上的植物激发专属能力。击败敌人后拾取绿色脉能。"
	elif g.selection == "shovel":
		hint = "点击植物将其铲除。"
	if v.pointer.x > 135 and v.pointer.x < 242:
		var row := Grid.at(v.pointer).y
		if row >= 0 and row < Grid.ROWS:
			hint = "应急推车 · 本行遭到突破时自动启动，只可使用一次。" if b.grid.defenses[row] else "应急推车 · 本行推车已用完。"
	if hovered_id != "":
		var d: Dictionary = g.data.plants[hovered_id]
		hint = d.name + "  ·  " + d.desc
	if not pickup_hint.is_empty():
		hint = pickup_hint
	v.label(hint,56,849,18,PALE)
	var root_tip := "根系 +8%/株   ·   3 株成网产能"
	if b.auto_collect:
		root_tip += "   ·   自动收集"
	v.label(root_tip,1180,849,15,MINT)
	if b.message_time > 0 and not b.message.is_empty():
		var area := Rect2(569,244,462,52)
		v.box(area,Color(0.06,0.17,0.20,0.93),Color(region.color),12)
		v.middle(b.message,area,21,PALE,true)

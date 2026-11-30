extends RefCounted

const LIST := [
	{"id": "first_win", "name": "初露锋芒", "desc": "首次守住一座温室。", "goal": 1, "metric": "wins", "tint": "#dbe9b2"},
	{"id": "campaign_8", "name": "远征半程", "desc": "通关 8 个战役关卡。", "goal": 8, "metric": "wins", "tint": "#a9db82"},
	{"id": "campaign_all", "name": "绿意重归", "desc": "通关全部战役关卡。", "goal": 15, "metric": "wins", "tint": "#79daa3"},
	{"id": "perfect_5", "name": "完美防线", "desc": "在 5 个关卡获得 3 枚印记。", "goal": 5, "metric": "perfect", "tint": "#ffd280"},
	{"id": "perfect_all", "name": "无瑕温室", "desc": "在全部关卡获得 3 枚印记。", "goal": 15, "metric": "perfect", "tint": "#ffe798"},
	{"id": "fusion_1", "name": "初次融合", "desc": "在融合工坊登记 1 种新种子。", "goal": 1, "metric": "recipes", "tint": "#b5ffcf"},
	{"id": "fusion_all", "name": "配方大师", "desc": "登记全部融合种子。", "goal": 8, "metric": "recipes", "tint": "#97ddff"},
	{"id": "endless_10", "name": "十波坚守", "desc": "在无尽试炼坚持 10 波。", "goal": 10, "metric": "endless", "tint": "#bfe0ff"},
	{"id": "endless_25", "name": "铜铁噩梦", "desc": "在无尽试炼坚持 25 波。", "goal": 25, "metric": "endless", "tint": "#b2a1fa"},
	{"id": "kills_300", "name": "清道夫", "desc": "累计击退 300 个敌人。", "goal": 300, "metric": "kills", "tint": "#ffc49c"},
	{"id": "plants_200", "name": "园艺家", "desc": "累计种植 200 株植物。", "goal": 200, "metric": "plants", "tint": "#c9e8a3"},
	{"id": "sun_8000", "name": "光露储户", "desc": "累计拾取 8000 光露。", "goal": 8000, "metric": "sun", "tint": "#ffd47b"},
]

static func goal(item: Dictionary, data) -> int:
	match item.id:
		"campaign_all", "perfect_all":
			return data.levels.size()
		"fusion_all":
			return data.recipes.size()
		_:
			return int(item.goal)

static func progress(item: Dictionary, save) -> int:
	match item.metric:
		"wins":
			return save.medals.size()
		"perfect":
			var count := 0
			for value in save.medals.values():
				if int(value) >= 3:
					count += 1
			return count
		"recipes":
			return save.recipes.size()
		"endless":
			return save.endless_best
		_:
			return int(save.stats.get(item.metric, 0))

static func unlocked(item: Dictionary, save) -> bool:
	return save.achievements.has(item.id)

static func evaluate(data, save) -> Array:
	var fresh: Array = []
	for item in LIST:
		if unlocked(item, save):
			continue
		if progress(item, save) >= goal(item, data):
			fresh.append(item.id)
	return fresh

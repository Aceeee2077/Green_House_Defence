extends RefCounted

static func eligible(recipe: Dictionary, data, save) -> bool:
	return save.frontier >= maxi(data.plants[recipe.a].unlock, data.plants[recipe.b].unlock)

static func assemble(recipe: Dictionary, data, save) -> bool:
	if not eligible(recipe, data, save) or save.recipes.has(recipe.id):
		return false
	save.recipes.append(recipe.id)
	if save.persist() != OK:
		save.recipes.erase(recipe.id)
		return false
	return true

static func available(data, save, level: int) -> Array:
	var result: Array = []
	for id in data.plants:
		var plant: Dictionary = data.plants[id]
		if plant.unlock <= level and plant.unlock <= save.frontier:
			if plant.role != "融合" or save.recipes.has(id):
				result.append(id)
	return result

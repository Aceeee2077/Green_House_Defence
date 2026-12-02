extends RefCounted

## Small procedural mesh/material kit used by the 3D arena. Everything is
## generated at runtime, so the game keeps shipping with zero external 3D assets.

static func solid(color: Color, roughness: float = 0.82, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

static func glow(color: Color, energy: float = 2.2) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material

static func decal(texture: Texture2D, color: Color, additive: bool = true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.albedo_texture = texture
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return material

static func ribbon(points: PackedVector2Array, width: float, height: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var distance := 0.0
	for index in range(points.size()):
		var previous: Vector2 = points[maxi(index - 1, 0)]
		var next: Vector2 = points[mini(index + 1, points.size() - 1)]
		var direction := (next - previous).normalized()
		if direction.length() < 0.001:
			direction = Vector2.LEFT
		var side := Vector2(-direction.y, direction.x) * width * 0.5
		if index > 0:
			distance += points[index - 1].distance_to(points[index])
		var left := points[index] + side
		var right := points[index] - side
		vertices.append(Vector3(left.x, height, left.y))
		vertices.append(Vector3(right.x, height, right.y))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		uvs.append(Vector2(distance / 2.4, 0.0))
		uvs.append(Vector2(distance / 2.4, 1.0))
		if index > 0:
			var base := (index - 1) * 2
			indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))
	return _mesh(vertices, normals, uvs, indices)

static func links(segments: Array, width: float, height: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for segment in segments:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var direction := (b - a).normalized()
		if direction.length() < 0.001:
			continue
		var side := Vector2(-direction.y, direction.x) * width * 0.5
		var base := vertices.size()
		vertices.append(Vector3(a.x + side.x, height, a.y + side.y))
		vertices.append(Vector3(a.x - side.x, height, a.y - side.y))
		vertices.append(Vector3(b.x + side.x, height, b.y + side.y))
		vertices.append(Vector3(b.x - side.x, height, b.y - side.y))
		for _normal in range(4):
			normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))
	return _mesh(vertices, normals, PackedVector2Array(), indices)

static func _mesh(vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func dot_texture(size: int = 64) -> ImageTexture:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var point := (Vector2(x + 0.5, y + 0.5) / float(size)) - Vector2(0.5, 0.5)
			var distance := point.length() * 2.0
			var alpha := pow(clampf(1.0 - distance * 1.6, 0.0, 1.0), 2.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)

static func ring_texture(size: int = 128) -> ImageTexture:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var point := (Vector2(x + 0.5, y + 0.5) / float(size)) - Vector2(0.5, 0.5)
			var distance := point.length() * 2.0
			var ring := smoothstep(0.13, 0.0, absf(distance - 0.82))
			var fill := smoothstep(0.95, 0.0, distance) * 0.08
			var alpha := clampf(ring + fill, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)

static func make_prop(kind: String, accent: Color, trunk: Color, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	match kind:
		"crystal":
			var shard_material := glow(Color(accent, 0.92), 1.5)
			for index in range(3):
				var shard := MeshInstance3D.new()
				var mesh := CylinderMesh.new()
				mesh.top_radius = 0.0
				mesh.bottom_radius = 0.26 + rng.randf() * 0.16
				mesh.height = 1.3 + rng.randf() * 1.0
				mesh.radial_segments = 5
				shard.mesh = mesh
				shard.material_override = shard_material
				shard.position = Vector3((index - 1) * 0.32, mesh.height * 0.5, rng.randf_range(-0.3, 0.3))
				shard.rotation.z = (index - 1) * 0.26
				root.add_child(shard)
		"gear":
			var metal := solid(Color("#8a6a4f"), 0.55, 0.55)
			var gear := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.55
			torus.outer_radius = 0.95
			torus.rings = 8
			torus.ring_segments = 12
			gear.mesh = torus
			gear.material_override = metal
			gear.position.y = 1.0
			gear.rotation.x = PI * 0.5
			gear.rotation.z = rng.randf_range(-0.3, 0.3)
			root.add_child(gear)
			var post := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.2
			cylinder.bottom_radius = 0.3
			cylinder.height = 1.2
			post.mesh = cylinder
			post.material_override = metal
			post.position.y = 0.6
			root.add_child(post)
		_:
			var trunk_material := solid(trunk, 0.92)
			var trunk_mesh := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.16
			cylinder.bottom_radius = 0.26
			cylinder.height = 1.7
			trunk_mesh.mesh = cylinder
			trunk_mesh.material_override = trunk_material
			trunk_mesh.position.y = 0.85
			root.add_child(trunk_mesh)
			var leaf_material := solid(accent, 0.88)
			for index in range(3):
				var leaf := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.72 - index * 0.12
				sphere.height = sphere.radius * 1.8
				sphere.radial_segments = 8
				sphere.rings = 4
				leaf.mesh = sphere
				leaf.material_override = leaf_material
				leaf.position = Vector3((index - 1) * 0.42, 1.85 + index * 0.34, rng.randf_range(-0.3, 0.3))
				root.add_child(leaf)
	return root

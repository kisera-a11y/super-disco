extends Node2D
## Draws a ground map with the environmental asset library (env_library.gd):
## the base grass, the ground variations and paths blended over it on the
## half-tile "dual grid", tilled soil, and scattered decorations. Purely
## visual: nothing here has collision, so it never affects walking,
## pathfinding or tilling.
##
## Which variation or decoration goes on a tile comes from a hash of the
## tile's position, so it's the same every frame, every run and after a save
## is loaded, with nothing to store.
##
## Call build(map) with rows of map characters (see EnvLibrary.LEGEND).
## With `old_art` set it draws the same map with the farm's previous ground
## art instead, for side-by-side comparisons.

const Lib := preload("res://scripts/env_library.gd")
const TILE := 32

var map: Array = []
var size := Vector2i.ZERO
var old_art := false
## A batch of supplied art to draw with ("spring"), or "" for the art cut
## from the reference sheets (see EnvLibrary.art()).
var batch := ""
var tile_set: TileSet
## material -> TileMapLayer
var layers := {}
## The decoration sprites (layer 4).
var decor: Node2D
## Textures kept alive while the layers draw them.
var textures := {}


func build(rows: Array) -> void:
	for c in get_children():
		c.free()
	layers.clear()
	map = rows
	size = Vector2i(rows[0].length(), rows.size())
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile_set = TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	if old_art:
		_build_old()
		return
	# 1. Base ground: maintained grass everywhere, a variation per tile.
	var base := _layer("maintained", _source(Lib.ground("maintained", batch), Vector2i(Lib.VARIANTS, 1)), Vector2.ZERO)
	for y in size.y:
		for x in size.x:
			base.set_cell(Vector2i(x, y), 0, Vector2i(Lib.cell_hash(x, y, 1) % Lib.VARIANTS, 0))
	# 2-3. Ground variations, then paths, each blended in on the dual grid.
	for material in Lib.BLENDS:
		var sid := _source(Lib.blend(material, batch), Vector2i(16, Lib.VARIANTS))
		var layer := _layer(material, sid, Vector2(-TILE, -TILE) / 2.0)
		# A supplied full-ground sheet (ground_dirt_<batch>) fills the tiles
		# that are all path; it matches the blend sheet's shape 15.
		var fill := -1
		var fill_path := Lib.ground(material, batch)
		if batch != "" and fill_path.contains("/%s/" % batch):
			fill = _source(fill_path, Vector2i(Lib.VARIANTS, 1))
		_paint_dual(layer, sid, material, func(i, j): return Lib.cell_hash(i, j, 7 + sid) % Lib.VARIANTS, fill)
	# Tilled soil, on the plain grid: a variation per tile when the art has several.
	for kind in Lib.SOIL:
		var path := Lib.soil(kind, batch)
		var count: int = maxi(1, int(load(path).get_width() / TILE))
		var sid := _source(path, Vector2i(count, 1))
		var soil := _layer(kind, sid, Vector2.ZERO)
		for y in size.y:
			for x in size.x:
				if material_at(Vector2i(x, y)) == kind:
					soil.set_cell(Vector2i(x, y), sid, Vector2i(Lib.cell_hash(x, y, 71) % count, 0))
	# 4. Decorations.
	decor = Node2D.new()
	decor.name = "Decorations"
	add_child(decor)
	_scatter()


func material_at(c: Vector2i) -> String:
	var cc := Vector2i(clampi(c.x, 0, size.x - 1), clampi(c.y, 0, size.y - 1))
	return Lib.LEGEND.get(map[cc.y][cc.x], "maintained")


func _source(path: String, grid: Vector2i) -> int:
	var src := TileSetAtlasSource.new()
	textures[path] = load(path)
	src.texture = textures[path]
	src.texture_region_size = Vector2i(TILE, TILE)
	for y in grid.y:
		for x in grid.x:
			src.create_tile(Vector2i(x, y))
	return tile_set.add_source(src)


func _layer(name_: String, _source_id: int, offset: Vector2) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = name_
	layer.tile_set = tile_set
	layer.position = offset
	add_child(layer)
	layers[name_] = layer
	return layer


## Lays `material` on the dual grid: each tile sits where four map tiles
## meet and takes one of 16 shapes from which of them have the material.
func _paint_dual(layer: TileMapLayer, source_id: int, material: String, variant: Callable, fill_source := -1) -> void:
	for j in size.y + 1:
		for i in size.x + 1:
			var shape := int(material_at(Vector2i(i - 1, j - 1)) == material) \
				| int(material_at(Vector2i(i, j - 1)) == material) << 1 \
				| int(material_at(Vector2i(i - 1, j)) == material) << 2 \
				| int(material_at(Vector2i(i, j)) == material) << 3
			if shape == 15 and fill_source >= 0:
				layer.set_cell(Vector2i(i, j), fill_source, Vector2i(variant.call(i, j), 0))
			elif shape != 0:
				layer.set_cell(Vector2i(i, j), source_id, Vector2i(shape, variant.call(i, j)))


func _next_to_path(c: Vector2i) -> bool:
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = c + d
		if n.x >= 0 and n.y >= 0 and n.x < size.x and n.y < size.y and material_at(n) in Lib.PATHS:
			return true
	return false


## Scatters decorations: on each tile, a chance (from the tile's hash) of one,
## picked and placed by the hash too.
func _scatter() -> void:
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			var material := material_at(c)
			if not Lib.DECOR.has(material):
				continue
			var rule: Array = Lib.DECOR[material]
			if _next_to_path(c):
				rule = Lib.PATH_EDGE_DECOR
			var roll := float(Lib.cell_hash(x, y, 31) % 1000) / 1000.0
			if roll >= rule[0]:
				continue
			var names: Array = rule[1]
			var pick: String = names[Lib.cell_hash(x, y, 47) % names.size()]
			var path := Lib.overlay(pick)
			if not textures.has(path):
				textures[path] = load(path)
			var tex: Texture2D = textures[path]
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.centered = false
			spr.flip_h = Lib.cell_hash(x, y, 53) % 2 == 1
			var room := maxi(TILE - tex.get_width(), 0)
			var ox := Lib.cell_hash(x, y, 59) % (room + 1)
			var oy := TILE - tex.get_height() - Lib.cell_hash(x, y, 61) % 6
			spr.position = Vector2(x * TILE + ox, y * TILE + oy)
			spr.set_meta("cell", c)
			decor.add_child(spr)


## The same map in the farm's previous ground art (plain grass, the generated
## path edges, the old soil), for comparison.
func _build_old() -> void:
	var grass := _source("res://assets/sprites/grass.png", Vector2i(2, 2))
	var base := _layer("maintained", grass, Vector2.ZERO)
	for y in size.y:
		for x in size.x:
			base.set_cell(Vector2i(x, y), grass, Vector2i(x % 2, y % 2))
	for material in Lib.PATHS:
		var sid := _source("res://assets/sprites/terrain_%s.png" % material, Vector2i(16, 4))
		var layer := _layer(material, sid, Vector2(-TILE, -TILE) / 2.0)
		_paint_dual(layer, sid, material, func(i, j): return (i % 2) + 2 * (j % 2))
	for kind in Lib.SOIL:
		var sid := _source("res://assets/sprites/%s.png" % kind, Vector2i.ONE)
		var soil := _layer(kind, sid, Vector2.ZERO)
		for y in size.y:
			for x in size.x:
				if material_at(Vector2i(x, y)) == kind:
					soil.set_cell(Vector2i(x, y), sid, Vector2i.ZERO)
	decor = Node2D.new()
	add_child(decor)

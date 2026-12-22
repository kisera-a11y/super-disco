extends Node2D
## The farm's ground, built from FarmLayout: TileMapLayers for water, dirt
## paths and cobblestone (their edges laid on a grid shifted half a tile, so
## each edge tile blends the four map tiles around it), then cliffs, stairs and
## bridges, and animated waterfalls. Also the collision for everything you
## can't walk through, and a pathfinding grid for anything that has to find
## its way around the cliffs and water.
##
## The tile art comes from tools/make_farm_terrain.py, in each season's look.

const Layout := preload("res://scripts/farm_layout.gd")
const TILE := 32

## Edge-blended terrains, bottom to top, and the map characters each covers.
## Stairs count as path, and bridges as water, so the ground under them joins up.
const BLENDS := [
	["water", "wrFb"],
	["dirt", "ds"],
	["cobble", "cs"],
]
## Tiles in terrain_cliff.png.
const CLIFF_TOP := Vector2i(0, 0)
const CLIFF_FACE := Vector2i(1, 0)
const STAIRS := Vector2i(2, 0)
const BRIDGE_ACROSS := Vector2i(3, 0)
const BRIDGE_ALONG := Vector2i(4, 0)
const FALLS_FPS := 8.0

var tile_set: TileSet
## terrain name -> TileSetAtlasSource
var sources := {}
## terrain name -> TileMapLayer ("cliff" holds cliffs, stairs and bridges)
var layers := {}
var falls: Array[Sprite2D] = []
var falls_clock := 0.0
## Grid pathfinding over the walkable ground.
var astar: AStarGrid2D
## Kept so the textures stay loaded while the layers draw them.
var textures := {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile_set = TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	var id := 0
	for blend in BLENDS:
		var src := _source(blend[0], Vector2i(16, 4))
		tile_set.add_source(src, id)
		id += 1
		var layer := TileMapLayer.new()
		layer.tile_set = tile_set
		# The edge grid sits half a tile up and left of the map grid.
		layer.position = Vector2(-TILE / 2.0, -TILE / 2.0)
		add_child(layer)
		layers[blend[0]] = layer
		_paint_blend(layer, id - 1, blend[1])
	tile_set.add_source(_source("cliff", Vector2i(5, 1)), id)
	var cliffs := TileMapLayer.new()
	cliffs.tile_set = tile_set
	add_child(cliffs)
	layers["cliff"] = cliffs
	_paint_cliffs(cliffs, id)
	_place_falls()
	_build_collision()
	_build_astar()


func _source(terrain: String, grid: Vector2i) -> TileSetAtlasSource:
	var src := TileSetAtlasSource.new()
	textures[terrain] = Game.season_texture("terrain_" + terrain)
	src.texture = textures[terrain]
	src.texture_region_size = Vector2i(TILE, TILE)
	for y in grid.y:
		for x in grid.x:
			src.create_tile(Vector2i(x, y))
	sources[terrain] = src
	return src


func _has(c: Vector2i, chars: String) -> bool:
	# Off the map counts as the nearest map tile, so terrain runs off the edge.
	var cc := Vector2i(clampi(c.x, 0, Layout.SIZE.x - 1), clampi(c.y, 0, Layout.SIZE.y - 1))
	return Layout.cell(cc) in chars


func _paint_blend(layer: TileMapLayer, source_id: int, chars: String) -> void:
	for j in Layout.SIZE.y + 1:
		for i in Layout.SIZE.x + 1:
			var shape := int(_has(Vector2i(i - 1, j - 1), chars)) | int(_has(Vector2i(i, j - 1), chars)) << 1 \
				| int(_has(Vector2i(i - 1, j), chars)) << 2 | int(_has(Vector2i(i, j), chars)) << 3
			if shape != 0:
				layer.set_cell(Vector2i(i, j), source_id, Vector2i(shape, (i % 2) + 2 * (j % 2)))


func _paint_cliffs(layer: TileMapLayer, source_id: int) -> void:
	for y in Layout.SIZE.y:
		for x in Layout.SIZE.x:
			var c := Vector2i(x, y)
			match Layout.cell(c):
				"#":
					var tile := CLIFF_FACE if Layout.cell(c + Vector2i.UP) == "#" else CLIFF_TOP
					layer.set_cell(c, source_id, tile)
				"s":
					layer.set_cell(c, source_id, STAIRS)
				"b":
					# A bridge with water to its left and right runs up and down
					# (the dock); one with water above and below runs across.
					var along := Layout.cell(c + Vector2i.LEFT) in Layout.WATER and Layout.cell(c + Vector2i.RIGHT) in Layout.WATER + "b"
					layer.set_cell(c, source_id, BRIDGE_ALONG if along else BRIDGE_ACROSS)


## A waterfall sprite over each two-tile-wide fall (its top row only).
func _place_falls() -> void:
	for y in Layout.SIZE.y:
		for x in Layout.SIZE.x:
			var c := Vector2i(x, y)
			if Layout.cell(c) == "F" and Layout.cell(c + Vector2i.LEFT) != "F" and Layout.cell(c + Vector2i.UP) != "F":
				var spr := Sprite2D.new()
				spr.texture = Game.season_texture("terrain_falls")
				spr.hframes = 4
				spr.centered = false
				spr.position = Vector2(c) * TILE
				add_child(spr)
				falls.append(spr)


func _process(delta: float) -> void:
	falls_clock += delta
	for f in falls:
		f.frame = int(falls_clock * FALLS_FPS) % 4


## Solid walls over every blocked tile, merged into runs along each row.
func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "TerrainCollision"
	add_child(body)
	for y in Layout.SIZE.y:
		var x := 0
		while x < Layout.SIZE.x:
			if not Layout.blocked(Vector2i(x, y)):
				x += 1
				continue
			var start := x
			while x < Layout.SIZE.x and Layout.blocked(Vector2i(x, y)):
				x += 1
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2((x - start) * TILE, TILE)
			shape.shape = box
			shape.position = Vector2(start * TILE, y * TILE) + box.size / 2.0
			body.add_child(shape)


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(Vector2i.ZERO, Layout.SIZE)
	astar.cell_size = Vector2(TILE, TILE)
	astar.offset = Vector2(TILE, TILE) / 2.0
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in Layout.SIZE.y:
		for x in Layout.SIZE.x:
			if Layout.blocked(Vector2i(x, y)):
				astar.set_point_solid(Vector2i(x, y))


## Marks tiles with trees, rocks and buildings on them as blocked for
## pathfinding (on top of the terrain's own cliffs, water and forest).
## Fences aren't: thieves walk up to them and break through.
func set_obstacles(cells: Array) -> void:
	for y in Layout.SIZE.y:
		for x in Layout.SIZE.x:
			astar.set_point_solid(Vector2i(x, y), Layout.blocked(Vector2i(x, y)))
	for c in cells:
		if astar.is_in_boundsv(c):
			astar.set_point_solid(c)


## A walking route from `from` to `to` (pixels), as tile middles, avoiding
## cliffs, water, forest and whatever set_obstacles() marked. Empty if there's no way.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _open_cell(from)
	var b := _open_cell(to)
	if a == Vector2i(-1, -1) or b == Vector2i(-1, -1):
		return PackedVector2Array()
	return astar.get_point_path(a, b)


## The tile at `p`, or the nearest walkable one around it.
func _open_cell(p: Vector2) -> Vector2i:
	var c := Vector2i(floori(p.x / TILE), floori(p.y / TILE))
	for r in 3:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(n) and not astar.is_point_solid(n):
					return n
	return Vector2i(-1, -1)


## Swaps in this season's tile art.
func apply_season() -> void:
	for terrain in sources:
		textures[terrain] = Game.season_texture("terrain_" + terrain)
		sources[terrain].texture = textures[terrain]
	for f in falls:
		f.texture = Game.season_texture("terrain_falls")


## Where forest trees stand: forest tiles near open ground, spaced out (and a
## little jittered so the edge doesn't look planted in rows).
func forest_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in Layout.SIZE.y:
		for x in Layout.SIZE.x:
			var c := Vector2i(x, y)
			if Layout.cell(c) != "~" or (x + y) % 2 != 0:
				continue
			var near_open := false
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var n := c + Vector2i(dx, dy)
					if n.x >= 0 and n.y >= 0 and n.x < Layout.SIZE.x and n.y < Layout.SIZE.y and Layout.cell(n) != "~":
						near_open = true
			if near_open:
				out.append(Vector2(x * TILE + 16 + rng.randf_range(-6, 6), y * TILE + 30 + rng.randf_range(-4, 4)))
	return out

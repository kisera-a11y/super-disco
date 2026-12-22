extends RefCounted
## The starting farm's layout: what's on each 32 px tile of the 60 x 40 map,
## following the approved concept (art/source/farm_concept.png). The terrain,
## collision, pathfinding, tilling and fishing all read it.
##
## Edit MAP by hand (one character per tile), or redraw it from shapes with
## tools/paint_farm_layout.py.
##
##   ~  forest (blocked; trees are drawn on it)
##   .  grass (can be tilled)
##   ,  wild grass on the ridge, the orchard terrace, the west bank and the
##      ruins ledge (walkable, not tillable)
##   d  dirt path      c  cobblestone      s  stairs up or down a cliff
##   #  cliff face (blocked)               b  bridge or dock (over water)
##   w  pond water     r  stream water     F  waterfall
##   t  a tree to chop (grass under it)    o  a rock to break (grass under it)

const TILE := 32
const SIZE := Vector2i(60, 40)

const MAP := [
	"~~~~~rr~~~~~~~~~~~~~~~~~~~~~~~cccc~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~rr~~~~~~~~~~~~~~~~~~~~~~~cccc~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~rr,,,,,,,,,,,,,,,,,,,,,,,cccc,,,,,,,,,,,,,,,,,,,,,,,~~~",
	"~~~~~rr,,,,,,,,,,,,,,,,,,,,,,,cccc,,,,,,,,,,,,,,,,,,,,,,,~~~",
	"~####FF#######################ssss########,,,,,,,,,,,,,,,~~~",
	"~####FF#######################ssss########,,,,,,,,,,,,,,,~~~",
	"~,,,,rr..t.................t...cc...t....#,,o,,,,,,,,,,,,~~~",
	"~,,,,rr.....t..................cc........#,,,,,,,,,,,o,,,~~~",
	"~,t,,rr....................t...cc.....t..#,,,,,,,,,,,,,,,~~~",
	"~,,,,rr.t......................cc........#######ss########~~",
	"~,,,,rr........................cc........#######ss########~~",
	"~,,,,rr........................cc...............dd......t~~~",
	"~,,,,bbddddddddccccccccccccccccccdddddddddddddddddd......~~~",
	"~,,,,rr......ddccccccccccccccccccdddddddddddddddddd......~~~",
	"~,,,,rr......dd................cc........................~~~",
	"~,,t,rr...o..dd................cc.........................~~",
	"~,,,,rr......dd...........o....cc.........................~~",
	"~,,,,rr......dd................cc....t..............t.....~~",
	"~,o,,rr......dd................cc.........................~~",
	"~,,,,rr......dd................cc..o......................~~",
	"~,,,,rr......dd................cc.........................~~",
	"~,t,,rr......dd................cc.........................~~",
	"~,,,,rr......dd................cc......t..................~~",
	"~,,,,rr..t...dd.............t..cc.........................~~",
	"~,,,,rr......dd................cc..............t.......o.t~~",
	"~,,,,rr......dd................cc.........................~~",
	"~~~##FF######ss###############ssss########################~~",
	"~~~##FF######ss###############ssss########################~~",
	"~~~..rrwwwwwwbbww..............dd.......t...tt.t.#,,,,,,,,~~",
	"~~~..rrwwwwwwbbwwwwww...t......dd..ttt....t......#,ccccc,,~~",
	"~~~..rwwwwwwwbbwwwwwwwww.....o.dd....o..o..tt..t.#,ccccc,,~~",
	"~~~...wwwwwwwwwwwwwwwwwwwo.....dd.t.t.ot.t..o....#,ccccc,,~~",
	"~~~.....wwwwwwwwwwwwwwwww......dd.....o...ot..ot.#,ccccc,,~~",
	"~~~~~...wwwwwwwwwwwwwwwww......dd..t.ot.t.o..tt..#,,,,,,,,~~",
	"~~~~~...wwwwwwwwwwwwwwww..t....dd....o..t....t..t###ss####~~",
	"~~~~~...wwwwwwwwwwwwww.........dd.t.t..t.t.to.t..###ss####~~",
	"~~~~~....wwwwwwww..............dd.t...t.o.t............~~~~~",
	"~~~~~~~~............t.~~~~~~~..dd...~~~~~~~~~.~~~~~....~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~dddd~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~dddd~~~~~~~~~~~~~~~~~~~~~~~~~~",
]

## Ground you can't walk on (trees and rocks have their own collision).
const BLOCKED := "~#wrF"
## Ground the hoe can break (trees and rocks first have to be cleared).
const TILLABLE := ".to"
const WATER := "wrF"

## Where things go, in pixels. The farmhouse's base (bottom middle): its
## extension wings grow east of it.
const HOUSE_BASE := Vector2(608, 382)
## The shipping bin, west of the house's front door.
const BIN_BASE := Vector2(520, 378)
const BIN := Rect2(504, 352, 32, 26)
const WELL_BASE := Vector2(944, 330)
const WELL := Rect2(924, 308, 40, 24)
## The road north to town, under the arch (x range), and the trail south to
## the wilds (x range).
const TOWN_EXIT := Vector2(960, 1088)
const SOUTH_EXIT := Vector2(960, 1088)
## Where you arrive from town and from the wilds.
const FROM_TOWN := Vector2(1024, 72)
const FROM_WILDS := Vector2(1024, 1220)
## Where raiding thieves come onto the farm: the town road, the south trail,
## the west bank and the east meadow.
const RAID_ENTRIES := [Vector2(1024, 90), Vector2(1024, 1200), Vector2(80, 640), Vector2(1800, 560)]


static func cell(c: Vector2i) -> String:
	if c.x < 0 or c.y < 0 or c.x >= SIZE.x or c.y >= SIZE.y:
		return "~"
	return MAP[c.y][c.x]


static func cell_at(p: Vector2) -> String:
	return cell(Vector2i(floori(p.x / TILE), floori(p.y / TILE)))


static func blocked(c: Vector2i) -> bool:
	return cell(c) in BLOCKED


static func tillable(c: Vector2i) -> bool:
	return cell(c) in TILLABLE


## "pond" or "river" if `p` is over water you can fish in, else "".
static func water_at(p: Vector2) -> String:
	var ch := cell_at(p)
	if ch == "w":
		return "pond"
	if ch == "r" or ch == "F":
		return "river"
	return ""


## Bottom-middle of every tile marked `ch` (trees and rocks stand there).
static func spots(ch: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for y in SIZE.y:
		for x in SIZE.x:
			if MAP[y][x] == ch:
				out.append(Vector2(x * TILE + TILE / 2.0, y * TILE + TILE - 6))
	return out

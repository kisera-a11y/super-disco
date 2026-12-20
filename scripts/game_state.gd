extends Node
## Global game state (autoloaded as `Game`): calendar, money, inventory, health.

signal message(text: String)

const CROPS := {
	"turnip": {"name": "Turnip", "seed_cost": 20, "sell": 60, "days": 3, "color": Color(0.96, 0.92, 0.98)},
	"potato": {"name": "Potato", "seed_cost": 35, "sell": 110, "days": 5, "color": Color(0.76, 0.6, 0.38)},
	"corn": {"name": "Corn", "seed_cost": 60, "sell": 220, "days": 8, "color": Color(0.98, 0.85, 0.2)},
}
const CROP_ORDER := ["turnip", "potato", "corn"]

const DAY_START := 6 * 60
const DAY_END := 24 * 60

var day := 1
var minutes := DAY_START
var gold := 200
var max_health := 10
var health := 10
var selected_crop := "turnip"
var seeds := {"turnip": 6, "potato": 0, "corn": 0}
var produce := {"turnip": 0, "potato": 0, "corn": 0}
## Value of goods put in the shipping bin today; paid out the next morning.
var shipped_value := 0


func notify(text: String) -> void:
	message.emit(text)


func clock_text() -> String:
	var h := int(minutes / 60.0)
	return "%02d:%02d" % [h % 24, minutes % 60]


func crop_name(crop: String) -> String:
	return CROPS[crop]["name"]


func cycle_crop() -> void:
	var i := CROP_ORDER.find(selected_crop)
	selected_crop = CROP_ORDER[(i + 1) % CROP_ORDER.size()]


func produce_count() -> int:
	var total := 0
	for c in produce:
		total += produce[c]
	return total

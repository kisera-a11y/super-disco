extends RefCounted
## The main story, as a list of beats. Each beat plays once, the first time
## all of its conditions are met, as a short scene in the dialogue box.
##
## A beat:
##   "id":      unique name.
##   "when":    conditions, all optional (see below). All must be true.
##   "lines":   [[speaker, text], ...] shown one page at a time.
##              speaker: a townsperson id ("lila", "ardan", "tessa", "ronan"),
##              "you", or any key of SPEAKERS below ("shade", "narrator").
##   "choice":  optional [[label, reply, effects], ...] asked after the last line.
##              The reply is said by "reply_by" (default: the last speaker who
##              isn't you); its effects are applied on top of the beat's own.
##   "reply_by": optional speaker for the choice replies.
##   "effects": optional, applied when the scene ends (see below).
##
## Conditions ("when"):
##   "after":       [beat ids] that must have played first.
##   "where":       location: "outside" (the farm), "town", or a building key
##                  ("house", "church", "inn", "shop", "smithy", "barn", ...).
##   "from"/"to":   time window, in minutes since midnight (to is exclusive).
##   "day_min":     on or after this day of the game (day 1 = first day).
##   "days_after":  [beat id, n]: at least n days after that beat played.
##   "season":      "spring" / "summer" / "fall" / "winter".
##   "hearts":      {person: n}: at least n hearts with each.
##   "shipped_min": at least this much gold earned from shipping, in total.
##   "raid_over":   a town raid event id that has happened and been beaten
##                  (or whose night has passed).
##   "flags" / "not_flags": story flags that must / mustn't be set.
##   "present":     a townsperson who must be here (and close by, in town).
##   "during_raid": true lets the beat play while bandits are in town
##                  (beats wait for raids to end otherwise).
##
## Effects:
##   "objective":  the goal shown under the top bar ("" clears it).
##   "flags":      story flags to set (for later beats' conditions).
##   "town_raid":  a TOWN_RAIDS event id: bandits come tonight.
##   "friendship": {person: points} (100 points = 1 heart).
##   "gold", "heal", "seeds", "weapon", "shield": rewards, as in heart events.
##
## Everything below is placeholder story, to show how the pieces fit.

const SPEAKERS := {
	"shade": {"name": "Shade", "portrait": "res://assets/sprites/portrait_shade.png"},
	"narrator": {"name": "", "portrait": ""},
}

const BEATS := [
	{
		"id": "welcome",
		"when": {"where": "town"},
		"lines": [
			["ardan", "So you're the one who took over the old farm. I am Ardan. I keep the chapel here."],
			["ardan", "This town has had hard years. Bandits on the road, fields gone to weeds. A working farm would mean a great deal."],
			["you", "I'll do what I can."],
			["ardan", "Then start with the soil. Grow something, ship it from the bin by your house, and let the town see the farm is alive again."],
		],
		"effects": {"objective": "Grow crops and ship them from the bin by your house."},
	},
	{
		"id": "first_shipment",
		"when": {"after": ["welcome"], "shipped_min": 1, "where": "house"},
		"lines": [
			["narrator", "A note has been slipped under your door. Payment for your first shipment, and a few words in a careful hand:"],
			["narrator", "\"Fine work. Come and see me at the chapel when you can. There is something you should know. - Ardan\""],
		],
		"effects": {"objective": "Visit Ardan at the chapel (6:00-16:00)."},
	},
	{
		"id": "ardan_warning",
		"when": {"after": ["first_shipment"], "where": "church", "from": 6 * 60, "to": 16 * 60, "present": "ardan"},
		"lines": [
			["ardan", "You came. Good."],
			["ardan", "Travellers say bandits are camped in the hills. They've been watching the town. Testing which doors are weakest."],
			["ardan", "I think they will try us tonight. Only scouts, at first. But how we answer will decide whether they come back with more."],
		],
		"choice": [
			["\"I'll be ready.\"", "Good. Come to town before dark, and keep your sword close.", {"friendship": {"ardan": 30}}],
			["\"Why ask me?\"", "Because you are the only one here young enough to swing a sword. Be in town before dark.", {}],
		],
		"effects": {"town_raid": "bandit_scouts", "objective": "Defend the town from the bandit scouts tonight (from 19:00)."},
	},
	{
		"id": "scouts_after",
		"when": {"after": ["ardan_warning"], "raid_over": "bandit_scouts", "where": "town", "from": 6 * 60},
		"lines": [
			["tessa", "You actually chased them off! I watched the whole thing from behind the counter. Well. Under the counter."],
			["lila", "One of them dropped this on the road. It's a letter."],
			["narrator", "The letter is sealed with black wax. Inside, a single line:"],
			["shade", "\"The farmer fights well. Enjoy the quiet. It will not last.\""],
			["lila", "It's signed... Shade."],
		],
		"effects": {"objective": "Get stronger: Ronan's forge sells better weapons.", "flags": ["shade_known"]},
	},
	{
		"id": "gang_coming",
		"when": {"after": ["scouts_after"], "days_after": ["scouts_after", 5], "where": "church",
			"from": 6 * 60, "to": 16 * 60, "present": "ardan"},
		"lines": [
			["ardan", "I have had word from the hills. The scouts went home and told their leader what they saw."],
			["ardan", "Tonight a whole gang is coming. They want the inn and the windmill: the town's bed and the town's bread."],
		],
		"choice": [
			["\"Let them come.\"", "Brave words. Make them true.", {}],
			["\"Who is Shade?\"", "...Not now. Survive tonight, and I will tell you what I know.", {"flags": ["asked_about_shade"]}],
		],
		"effects": {"town_raid": "bandit_gang", "objective": "Protect the inn and the windmill tonight (from 19:00)."},
	},
	{
		"id": "gang_after",
		"when": {"after": ["gang_coming"], "raid_over": "bandit_gang", "where": "town", "from": 6 * 60, "present": "ardan"},
		"lines": [
			["ardan", "You did it. The gang is scattered, and the inn still stands."],
			["ardan", "Shade... I knew that name once, long ago, in the war. I had hoped never to hear it again."],
			["ardan", "Here. The town took up a collection. You've earned it."],
		],
		"effects": {"gold": 300, "objective": "To be continued..."},
	},
]

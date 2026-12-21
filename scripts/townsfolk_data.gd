extends RefCounted
## The townsfolk: where they go during the day, what they like, and what they
## say. Everything here is plain data, meant to be edited as the story grows.
## The dialogue is placeholder writing until the real story is in.

## Where townsfolk can be. "in": an interior (its room-picture pixels, like
## the interior configs in main.gd); otherwise "at" is a town position
## relative to the town's top-left corner.
const PLACES := {
	"shop_counter": {"in": "shop", "at": Vector2(98, 76)},
	"forge": {"in": "smithy", "at": Vector2(75, 112)},
	"lila_home": {"in": "cottage_west", "at": Vector2(66, 70)},
	"chapel": {"in": "church", "at": Vector2(61, 102)},
	"inn_lila": {"in": "inn", "at": Vector2(24, 132)},
	"inn_ardan": {"in": "inn", "at": Vector2(50, 88)},
	"inn_tessa": {"in": "inn", "at": Vector2(106, 150)},
	"inn_ronan": {"in": "inn", "at": Vector2(86, 88)},
	"square_lila": {"at": Vector2(596, 548)},
	"square_ardan": {"at": Vector2(690, 546)},
	"lila_garden": {"at": Vector2(350, 738)},
	"shop_front": {"at": Vector2(392, 444)},
	"chapel_steps": {"at": Vector2(836, 444)},
	"windmill_yard": {"at": Vector2(1050, 452)},
	"windmill_yard_ardan": {"at": Vector2(930, 452)},
}

## id -> who they are.
##   home: the place they sleep (and hide in during raids).
##   work: the shop menu they run when at their counter ("seeds", "weapons").
##   schedule: [start minute, place] pairs through the day (00:00 to 24:00).
##   loves / likes / dislikes: basket items (crops, egg, egg_large, milk, milk_rich).
const PEOPLE := {
	"lila": {
		"name": "Lila", "home": "lila_home", "work": "",
		"schedule": [[0, "lila_home"], [8 * 60, "lila_garden"], [10 * 60, "square_lila"],
			[13 * 60, "shop_front"], [15 * 60, "windmill_yard"], [18 * 60, "inn_lila"], [21 * 60, "lila_home"]],
		"loves": ["strawberry"], "likes": ["tomato", "cabbage", "egg", "egg_large"], "dislikes": ["potato"],
	},
	"ardan": {
		"name": "Ardan", "home": "chapel", "work": "",
		"schedule": [[0, "chapel"], [9 * 60, "chapel_steps"], [11 * 60, "square_ardan"], [13 * 60, "chapel"],
			[17 * 60, "windmill_yard_ardan"], [19 * 60, "inn_ardan"], [21 * 60, "chapel"]],
		"loves": ["milk_rich"], "likes": ["milk", "cabbage", "potato"], "dislikes": ["corn"],
	},
	"tessa": {
		"name": "Tessa", "home": "shop_counter", "work": "seeds",
		"schedule": [[0, "shop_counter"], [18 * 60, "inn_tessa"], [21 * 60, "shop_counter"]],
		"loves": ["corn"], "likes": ["carrot", "turnip", "strawberry"], "dislikes": ["milk", "milk_rich"],
	},
	"ronan": {
		"name": "Ronan", "home": "forge", "work": "weapons",
		"schedule": [[0, "forge"], [18 * 60, "inn_ronan"], [21 * 60, "forge"]],
		"loves": ["potato"], "likes": ["egg", "egg_large", "corn", "milk"], "dislikes": ["strawberry"],
	},
}

## What they say. Pools: first (the first time you talk), home_ruined (their
## home is wrecked), raid (the town was raided last night or is now), the
## seasons, close (4+ hearts), and general. A line is picked per day.
const LINES := {
	"lila": {
		"first": ["Oh! You're the one who took over the old farm, aren't you? I'm Lila. I live in the west cottage. Welcome to town!"],
		"home_ruined": ["My cottage... they smashed the door right in. I'm staying at the inn until it's fixed. Could you help?"],
		"raid": ["I heard them last night, hacking at the doors. I hid under the bed until it went quiet.",
			"Is everyone all right? I keep thinking they'll come back."],
		"spring": ["Spring at last! I've been waiting all winter to start my herb pots again."],
		"summer": ["It's so warm. I sit by the well in the afternoons, it's the coolest spot in town."],
		"fall": ["The leaves by the windmill go the most wonderful colour this time of year."],
		"winter": ["Brr! Ardan says the cold keeps the bandits away. I hope he's right."],
		"close": ["I'm glad you came to town. Things feel a little less lonely.",
			"If you ever want company on the farm, just ask. I'm good with a watering can!"],
		"general": ["Tessa says your turnips are the best she's seen in years.",
			"Have you tried the stew at the inn? Don't tell the cook, but I add my own herbs to it.",
			"Ardan tells the best stories, if you can get him to sit still long enough.",
			"I like walking the lanes in the morning, before the town wakes up."],
		"love": "A strawberry! How did you know? This made my whole day!",
		"like": "For me? Thank you, that's really sweet of you.",
		"neutral": "Oh, thank you. I'll find a use for it.",
		"dislike": "Um... thanks. I'm not really a fan of these, to be honest.",
	},
	"ardan": {
		"first": ["Hm. A new face. I am Ardan. I keep the chapel, and I keep an eye on this town. You have the look of someone who can handle a blade."],
		"home_ruined": ["They've wrecked the chapel. Stone can be rebuilt, child. People cannot. See to it, if you can."],
		"raid": ["Bandits grow bolder each season. Keep your sword sharp and your eyes open.",
			"You fought well last night. But they were testing us. They will be back."],
		"spring": ["Spring. The land forgives, if you let it. Plant well."],
		"summer": ["Long days. Use them. The nights will come soon enough."],
		"fall": ["Harvest time. The town eats well in fall, and so do those who would take from it."],
		"winter": ["Winter is for rest, and for thinking. Sit with me a while, if you like."],
		"close": ["You remind me of someone I trained, long ago. Stubborn. Good-hearted.",
			"There are things about this valley I have not told you. In time."],
		"general": ["Patience is the first weapon. The second is a good shield.",
			"Ronan makes fine steel. Listen to him, even when he grumbles.",
			"The windmill has stood for a hundred years. I intend to see it stand a hundred more.",
			"Walk the town at dusk. You learn a great deal by watching."],
		"love": "Rich milk... my old knees thank you. You are kinder than you need to be.",
		"like": "A thoughtful gift. Thank you.",
		"neutral": "Hm. My thanks.",
		"dislike": "Corn sticks in my teeth these days. But the thought is noted.",
	},
	"tessa": {
		"first": ["Hi hi! I'm Tessa, I run the seed shop! If it grows, I've got it. Well, if it grows this season."],
		"home_ruined": ["Thank goodness they left the shop alone! I'd have nowhere to sleep."],
		"raid": ["Those bandits better not touch my seed stock! I've got a wrench and I'm not afraid to use it.",
			"I barred the shop door last night. Didn't sleep a wink."],
		"spring": ["Spring seeds are in! Turnips, potatoes, strawberries, cabbage. Get 'em while they're fresh!"],
		"summer": ["Tomatoes and corn love the heat. Water them every day and they'll shoot right up!"],
		"fall": ["Fall's my favourite! Carrots, corn, turnips, cabbage. So many good things."],
		"winter": ["Nothing grows in winter, so I tinker. Want to see my new seed sorter? It only jams sometimes."],
		"close": ["You know, you're my best customer. Don't tell anyone, but I set aside the best packets for you.",
			"I'm building a little clockwork scarecrow. When it's done, you get the first one!"],
		"general": ["Pro tip: water every single day. Dry soil means nothing grows overnight.",
			"Ronan says my goggles are silly. Ronan says a lot of things.",
			"Lila buys herb seeds from me every week. I think she's growing a jungle in that cottage.",
			"The shop's open from six in the morning till six at night. After that, find me at the inn!"],
		"love": "CORN! Oh, this is perfect, I'm going to roast it tonight. Thank you!",
		"like": "Ooh, nice one! Thanks!",
		"neutral": "Thanks! I'll put it on the shelf.",
		"dislike": "Milk? Blegh. Sorry, I just can't stand the stuff.",
	},
	"ronan": {
		"first": ["Name's Ronan. I make weapons, and I make them right. Don't waste my time and I won't waste yours."],
		"home_ruined": ["The forge stands. That's what matters."],
		"raid": ["Bandits. Should've seen how fast they ran once you showed up.",
			"If they come back, I'll be ready. Anvil's heavier than it looks."],
		"spring": ["Spring. Folk start thinking about their tools again. Busy season."],
		"summer": ["Forge plus summer heat. Don't ask me how I'm doing."],
		"fall": ["Good time to buy a new blade. Bandits get hungry before winter."],
		"winter": ["Winter's the only time this forge feels cosy."],
		"close": ["You've got a good arm. Keep it up and I'll make you something special one day.",
			"Ardan and I go back a long way. Don't let the beard fool you, he could still out-fight both of us."],
		"general": ["A sword's only as good as the one swinging it.",
			"Shields aren't for cowards. They're for people who want to keep living.",
			"Tessa keeps borrowing my tongs. I never get them back.",
			"Forge opens at six. I close up at six. Find me at the inn after."],
		"love": "Potatoes. Now that's a meal. Thanks.",
		"like": "Not bad. Thanks.",
		"neutral": "Hm. Thanks, I suppose.",
		"dislike": "Strawberries? What am I, a bird?",
	},
}

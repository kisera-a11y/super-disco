extends RefCounted
## The townsfolk: where they go during the day, what they like, and what they
## say. Everything here is plain data, meant to be edited as the story grows.
## The dialogue is placeholder writing until the real story is in.

## Where townsfolk can be. "in": an interior (its room-picture pixels, like
## the interior configs in main.gd); otherwise "at" is a town position
## relative to the town's top-left corner (in game pixels: see town_layout.gd).
const PLACES := {
	"shop_counter": {"in": "shop", "at": Vector2(98, 76)},
	"forge": {"in": "smithy", "at": Vector2(75, 112)},
	"lila_home": {"in": "cottage_west", "at": Vector2(66, 70)},
	"chapel": {"in": "church", "at": Vector2(61, 102)},
	"inn_lila": {"in": "inn", "at": Vector2(24, 132)},
	"inn_ardan": {"in": "inn", "at": Vector2(50, 88)},
	"inn_tessa": {"in": "inn", "at": Vector2(106, 150)},
	"inn_ronan": {"in": "inn", "at": Vector2(86, 88)},
	"square_lila": {"at": Vector2(1050, 862)},
	"square_ardan": {"at": Vector2(1395, 840)},
	"lila_garden": {"at": Vector2(195, 772)},
	"shop_front": {"at": Vector2(900, 600)},
	"chapel_steps": {"at": Vector2(1242, 600)},
	"docks": {"at": Vector2(1522, 1140)},
	"shrine_ardan": {"at": Vector2(360, 192)},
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
			[13 * 60, "shop_front"], [15 * 60, "docks"], [18 * 60, "inn_lila"], [21 * 60, "lila_home"]],
		"loves": ["strawberry"], "likes": ["tomato", "cabbage", "egg", "egg_large"], "dislikes": ["potato"],
	},
	"ardan": {
		"name": "Ardan", "home": "chapel", "work": "",
		"schedule": [[0, "chapel"], [9 * 60, "chapel_steps"], [11 * 60, "square_ardan"], [13 * 60, "chapel"],
			[17 * 60, "shrine_ardan"], [19 * 60, "inn_ardan"], [21 * 60, "chapel"]],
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

## Heart events: short scenes that play once, when you reach `hearts` with
## someone and meet them in the right place and time. Only one a day.
##   where: "town", or an interior key ("inn", "shop", "church", ...). They
##          must be there too (in town, close by).
##   from / to: the time window (minutes).
##   lines: [speaker, text]. Speaker is a person's id, or "you".
##   choice: the question at the end: [label, their reply, friendship points].
##   reward (optional): gold, heal, seeds {crop: n}, weapon id, shield id.
const HEART_EVENTS := [
	{"id": "lila_2", "person": "lila", "hearts": 2, "where": "town", "from": 8 * 60, "to": 13 * 60,
		"lines": [
			["lila", "Oh, it's you! Come look. This is moonleaf. My grandmother grew it, and I've been trying for two seasons."],
			["lila", "It sprouts, then it just... sulks. Look at it. It's sulking."],
			["you", "It does look a bit sorry for itself."],
			["lila", "You're a farmer. What would you do?"]],
		"choice": [
			["Give it more water", "More water? I'll try it. Though I think I've nearly drowned it twice already.", 30],
			["Move it into the sun", "Into the sun... it does sit in the cottage's shadow all morning. That might be it!", 50],
			["Give it time", "Patience. That's what Ardan says about everything. Maybe he's right, for once.", 40]]},
	{"id": "lila_5", "person": "lila", "hearts": 5, "where": "inn", "from": 18 * 60, "to": 21 * 60,
		"lines": [
			["lila", "Sit with me? The stew's good tonight."],
			["lila", "I wasn't born here, you know. I came over the mountain road three winters ago, with one bag and a pot of moonleaf."],
			["you", "Why this town?"],
			["lila", "Ardan found me at the crossroads, half frozen. He never asked why I was running. I've never told anyone."],
			["lila", "...Not yet, anyway."]],
		"choice": [
			["You don't have to tell me", "Thank you. That means more than you know.", 60],
			["I'm here if you want to talk", "I know. I think that's why I'm telling you this much.", 60],
			["Running from what?", "Some other night. Please.", 10]]},
	{"id": "lila_8", "person": "lila", "hearts": 8, "where": "town", "from": 15 * 60, "to": 18 * 60,
		"lines": [
			["lila", "Look at the light on the windmill. I come here every day just for this."],
			["lila", "My moonleaf finally flowered. I wanted you to have the first cuttings... and these. Strawberry runners, from my own pots."],
			["you", "Lila, these are wonderful."],
			["lila", "This town feels like home now. You're a big part of why."]],
		"choice": [
			["It feels like home to me too", "Then let's keep it that way. Together.", 80],
			["I'll plant them right away", "Ha! Of course you will. Farmer to the bone.", 50]],
		"reward": {"seeds": {"strawberry": 6}}},

	{"id": "ardan_2", "person": "ardan", "hearts": 2, "where": "church", "from": 13 * 60, "to": 17 * 60,
		"lines": [
			["ardan", "Sit. The chapel is a good place to think, and you look like someone with a lot on your mind."],
			["ardan", "Tell me. When the bandits come, why do you fight? Most farmers would bar the door."],
			["you", "..."]],
		"choice": [
			["To protect what's mine", "Honest. Hold on to that, but remember the town is yours too, now.", 30],
			["To protect the town", "Good. A blade that serves others stays sharp longer.", 50],
			["Because someone has to", "Hm. That's what I said, once. Be careful it doesn't become all you are.", 40]]},
	{"id": "ardan_5", "person": "ardan", "hearts": 5, "where": "town", "from": 17 * 60, "to": 19 * 60,
		"lines": [
			["ardan", "This windmill. Forty years ago, a war came through this valley. We held the line right here, at its door."],
			["ardan", "Ronan was barely more than a boy. He carried water to the wounded all night."],
			["you", "You fought here?"],
			["ardan", "I did many things, long ago. Come. You look worn out. Let an old man share a little of what he learned."]],
		"choice": [
			["Teach me", "Breathe slow. Stand steady. Let the anger pass through you, not stay in you. There. Better?", 50],
			["Tell me about the war", "Another time. Some stories need the right night.", 30]],
		"reward": {"heal": true}},
	{"id": "ardan_8", "person": "ardan", "hearts": 8, "where": "church", "from": 9 * 60, "to": 21 * 60,
		"lines": [
			["ardan", "I have kept this behind the altar for forty years. I swore I would never carry it again."],
			["ardan", "It is a knight's shield. It was mine, before I chose a quieter life."],
			["ardan", "The bandits grow bolder, and you are the one who stands between them and this town. Take it."],
			["you", "Ardan... I don't know what to say."]],
		"choice": [
			["I'll carry it with honour", "I know you will. That is why I chose you.", 80],
			["Who were you, Ardan?", "Someone who made mistakes. In time, I will tell you all of it. I promise.", 60]],
		"reward": {"shield": "knight"}},

	{"id": "tessa_2", "person": "tessa", "hearts": 2, "where": "shop", "from": 6 * 60, "to": 18 * 60,
		"lines": [
			["tessa", "Oh good, hands! Hold this. No, the other end. NO, the other OTHER end!"],
			["tessa", "It's my seed sorter. It sorts seeds. When it isn't eating them."],
			["you", "It's making a grinding noise."],
			["tessa", "It does that. What do you reckon, farmer? You've got good instincts."]],
		"choice": [
			["Check the gears", "The gears! There's a turnip seed jammed in the - got it! You're a genius!", 50],
			["Give it a good thump", "*THUNK* ...It's working?! Huh. Dad always said that worked too.", 40],
			["Maybe sort them by hand?", "By HAND? Like an animal? Ha! Fine, fine, maybe just this once.", 20]]},
	{"id": "tessa_5", "person": "tessa", "hearts": 5, "where": "inn", "from": 18 * 60, "to": 21 * 60,
		"lines": [
			["tessa", "See these goggles? My dad made them. He was the town's tinker before me."],
			["tessa", "He could fix anything. Clocks, pumps, the windmill gears. Everyone said I'd never fill his boots."],
			["you", "From what I've seen, you're doing fine."],
			["tessa", "...Yeah? Huh. Here, take these. Corn seeds, the good ones I save for myself."]],
		"choice": [
			["He'd be proud of you", "You think so? ...Thanks. Really.", 70],
			["Tell me about him", "He hummed while he worked. Always the same song. I still hum it, I can't help it.", 50]],
		"reward": {"seeds": {"corn": 5}}},
	{"id": "tessa_8", "person": "tessa", "hearts": 8, "where": "shop", "from": 6 * 60, "to": 18 * 60,
		"lines": [
			["tessa", "Close your eyes! ...Okay, open them! TA-DA!"],
			["tessa", "A seed kit! Every seed I stock, in one box, sorted by my (fixed!) seed sorter."],
			["you", "This must've taken you ages."],
			["tessa", "Every night for a week. You're the best friend a tinker could ask for, you know that?"]],
		"choice": [
			["You're my best friend too", "Stop it, I'll get oil on my face from crying. Ha!", 80],
			["I'll grow something amazing", "You'd better! I want first pick at harvest!", 50]],
		"reward": {"seeds": {"turnip": 3, "carrot": 3, "potato": 3, "strawberry": 3, "tomato": 3, "corn": 3, "cabbage": 3}}},

	{"id": "ronan_2", "person": "ronan", "hearts": 2, "where": "smithy", "from": 6 * 60, "to": 18 * 60,
		"lines": [
			["ronan", "Hold up. Show me how you grip that sword."],
			["ronan", "Hmph. Too tight. You'll tire out in a long fight. Loose fingers, firm wrist."],
			["you", "Like this?"],
			["ronan", "Better. Who taught you to fight, anyway?"]],
		"choice": [
			["Nobody. I taught myself", "Shows. But you've got the nerve for it. That can't be taught.", 40],
			["I'm learning as I go", "Then learn this: the fight's won before it starts. Footwork.", 50],
			["Are you offering?", "Ha! Maybe. Don't push your luck.", 30]]},
	{"id": "ronan_5", "person": "ronan", "hearts": 5, "where": "inn", "from": 18 * 60, "to": 21 * 60,
		"lines": [
			["ronan", "You keep looking at the scar. Go on, ask."],
			["you", "How'd you get it?"],
			["ronan", "The war. I was a kid hauling water at the windmill. A raider came over the wall. Ardan stepped in front of me."],
			["ronan", "He took the worst of it. I got this. Owe that old man my life."],
			["ronan", "Don't tell him I said so."]],
		"choice": [
			["Your secret's safe", "Good. Now drink up before it goes warm.", 60],
			["He'd want to know", "He knows. We just don't say it. That's how it works with us.", 50]]},
	{"id": "ronan_8", "person": "ronan", "hearts": 8, "where": "smithy", "from": 6 * 60, "to": 18 * 60,
		"lines": [
			["ronan", "Here. Don't make a fuss."],
			["ronan", "Folded steel, balanced to your grip. I measured it while you weren't looking."],
			["you", "Ronan, this is incredible."],
			["ronan", "You've earned it. Every time those bandits come, you're out there. That counts for something."]],
		"choice": [
			["Thank you, my friend", "...Friend. Yeah. I suppose that's what we are.", 80],
			["I'll keep it sharp", "You'd better. I'll check.", 50]],
		"reward": {"weapon": "steel_sword"}},
]

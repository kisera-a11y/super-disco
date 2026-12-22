extends CanvasLayer
## The turn-based battle screen (JRPG style). Touching a foe in the wilds, or
## a bandit during a town raid, opens it; the world is paused until it's over.
##
## Each round you pick a command for everyone in your party (Attack, Skill,
## Item, Defend, Run), then everyone, foes included, acts in order of speed.
## Win: experience and gold. Run: back to the world. Lose: game over.
##
## Controls: W/S (or the d-pad) choose, E / Enter (or A) picks, Esc (or B) goes
## back; A/D (or left/right) choose which foe to hit. The mouse works too.

signal finished(result: String)

const BattleData := preload("res://scripts/battle_data.gd")
const GameOverScript := preload("res://scripts/game_over.gd")
const VIEW := Vector2(960, 640)
const COMMANDS := ["Attack", "Skill", "Item", "Defend", "Run"]
const FOE_BASE_Y := 330.0
const WAIT := 0.9

## Tests and tools: skip the pauses between messages.
var fast := false
var rng := RandomNumberGenerator.new()
var active := false
var result := ""
var can_run := true

var foes: Array[Dictionary] = []
var members: Array[String] = []
## The command picked for each party member this round, in party order.
var actions: Array[Dictionary] = []
var guarding := {}
## Who is picking a command, and what menu is up:
## "command", "skill", "item", "ally", "target", "result" or "" (busy).
var current := 0
var phase := ""
var cmd_index := 0
var list_index := 0
var list_entries: Array[Dictionary] = []
var target_index := 0
var pending := {}
var opened_frame := -1
var tweens: Array[Tween] = []

var root: Control
var backdrop: TextureRect
var foe_layer: Control
var message: Label
var cmd_panel: Panel
var cmd_labels: Array[Label] = []
var list_panel: Panel
var list_title: Label
var list_labels: Array[Label] = []
var list_desc: Label
var party_rows: Array[Dictionary] = []
var cursor: Label
var hint: Label
var game_over: Control

signal _commands_ready
signal _confirmed


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	rng.randomize()
	root = Control.new()
	root.size = VIEW
	add_child(root)

	backdrop = TextureRect.new()
	backdrop.size = VIEW
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(backdrop)
	var shade := ColorRect.new()
	shade.size = VIEW
	shade.color = Color(0.05, 0.04, 0.1, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	# The floor the foes stand on.
	var floor_band := ColorRect.new()
	floor_band.position = Vector2(0, FOE_BASE_Y - 30)
	floor_band.size = Vector2(VIEW.x, 70)
	floor_band.color = Color(0, 0, 0, 0.25)
	floor_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(floor_band)

	foe_layer = Control.new()
	foe_layer.size = VIEW
	foe_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(foe_layer)

	var msg_panel := _panel(Rect2(40, 18, 880, 64))
	message = _label(msg_panel, Vector2(20, 10), 20, Color.WHITE)
	message.size = Vector2(840, 48)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	cmd_panel = _panel(Rect2(40, 420, 210, 200))
	for i in COMMANDS.size():
		var l := _label(cmd_panel, Vector2(18, 12 + i * 30), 19, Color.WHITE)
		_clickable(l, _hover_command.bind(i), _click_command.bind(i))
		cmd_labels.append(l)
	hint = _label(cmd_panel, Vector2(16, 172), 11, Color(0.62, 0.62, 0.68))

	list_panel = _panel(Rect2(260, 420, 380, 200))
	list_title = _label(list_panel, Vector2(16, 8), 15, Color(1.0, 0.85, 0.5))
	for i in 5:
		var l := _label(list_panel, Vector2(16, 34 + i * 24), 16, Color.WHITE)
		_clickable(l, _hover_list.bind(i), _click_list.bind(i))
		list_labels.append(l)
	list_desc = _label(list_panel, Vector2(16, 158), 13, Color(0.8, 0.8, 0.86))
	list_desc.size = Vector2(350, 36)
	list_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list_panel.visible = false

	var party_panel := _panel(Rect2(650, 420, 270, 200))
	for i in 3:
		var y := 10 + i * 62
		var face := TextureRect.new()
		face.position = Vector2(12, y)
		face.size = Vector2(48, 54)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		party_panel.add_child(face)
		var name_l := _label(party_panel, Vector2(68, y - 2), 16, Color(1.0, 0.9, 0.6))
		_clickable(name_l, _hover_ally.bind(i), _click_ally.bind(i))
		var hp_l := _label(party_panel, Vector2(68, y + 18), 14, Color.WHITE)
		var bar_bg := ColorRect.new()
		bar_bg.position = Vector2(68, y + 38)
		bar_bg.size = Vector2(180, 6)
		bar_bg.color = Color(0.15, 0.1, 0.12)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		party_panel.add_child(bar_bg)
		var bar := ColorRect.new()
		bar.position = bar_bg.position
		bar.size = bar_bg.size
		bar.color = Color(0.4, 0.85, 0.4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		party_panel.add_child(bar)
		party_rows.append({"face": face, "name": name_l, "hp": hp_l, "bar": bar, "bar_bg": bar_bg})

	cursor = _label(root, Vector2.ZERO, 22, Color(1.0, 0.9, 0.3), "▼")
	cursor.visible = false

	game_over = GameOverScript.new()
	add_child(game_over)
	Game.input_device_changed.connect(_update_hint)


func _panel(r: Rect2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.13, 0.94)
	style.border_color = Color(0.85, 0.68, 0.35)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", style)
	root.add_child(p)
	return p


func _label(parent: Node, pos: Vector2, font_size: int, color: Color, text := "") -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _clickable(c: Control, on_hover: Callable, on_click: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_entered.connect(on_hover)
	c.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			c.accept_event()
			if event.button_index == MOUSE_BUTTON_LEFT:
				on_click.call()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_cancel())


# ---------------------------------------------------------------- starting

## Starts a battle against `foe_ids` (keys of BattleData.FOES).
## opts: backdrop (Texture2D), first_strike, ambush, can_run, intro (text).
func start(foe_ids: Array, opts := {}) -> void:
	active = true
	visible = true
	result = ""
	opened_frame = Engine.get_process_frames()
	get_tree().paused = true
	can_run = opts.get("can_run", true)
	backdrop.texture = opts.get("backdrop", null)
	members.assign(Game.party)
	actions.clear()
	guarding.clear()
	_make_foes(foe_ids)
	_refresh_party()
	_show_commands(false)
	list_panel.visible = false
	cursor.visible = false
	_update_hint()
	_run(opts)


func _make_foes(foe_ids: Array) -> void:
	for f in foes:
		f["node"].queue_free()
	foes.clear()
	var counts := {}
	for id in foe_ids:
		counts[id] = counts.get(id, 0) + 1
	var seen := {}
	for id in foe_ids:
		var d: Dictionary = BattleData.FOES[id]
		var foe_name: String = d["name"]
		if counts[id] > 1:
			foe_name += " " + "ABCDEFGH"[seen.get(id, 0)]
			seen[id] = seen.get(id, 0) + 1
		var tex: Texture2D = load("res://assets/sprites/%s.png" % d["sprite"])
		var node := Control.new()
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		var spr := TextureRect.new()
		spr.texture = tex
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.size = tex.get_size() * float(d.get("scale", 3.0))
		spr.modulate = d.get("tint", Color.WHITE)
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.add_child(spr)
		node.size = spr.size
		var bar_bg := ColorRect.new()
		bar_bg.size = Vector2(minf(spr.size.x, 90), 5)
		bar_bg.position = Vector2((spr.size.x - bar_bg.size.x) / 2.0, spr.size.y + 8)
		bar_bg.color = Color(0.15, 0.05, 0.05, 0.9)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.add_child(bar_bg)
		var bar := ColorRect.new()
		bar.position = bar_bg.position
		bar.size = bar_bg.size
		bar.color = Color(0.9, 0.25, 0.2)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.add_child(bar)
		foe_layer.add_child(node)
		var f := {"id": id, "name": foe_name, "hp": int(d["hp"]), "max_hp": int(d["hp"]), "atk": int(d["atk"]),
			"def": int(d["def"]), "spd": int(d["spd"]), "xp": int(d["xp"]), "gold": int(d["gold"]),
			"skill": d.get("skill", {}), "node": node, "sprite": spr, "bar": bar, "bar_width": bar_bg.size.x}
		var index := foes.size()
		node.mouse_entered.connect(func():
			if phase == "target" and _foe_alive(index):
				target_index = index
				_show_target())
		node.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and phase == "target":
				node.accept_event()
				if event.button_index == MOUSE_BUTTON_LEFT and _foe_alive(index):
					target_index = index
					_confirm()
				elif event.button_index == MOUSE_BUTTON_RIGHT:
					_cancel())
		foes.append(f)
	# Line them up across the middle of the screen.
	var total := 0.0
	for f in foes:
		total += f["node"].size.x
	total += 36.0 * (foes.size() - 1)
	var x := (VIEW.x - total) / 2.0
	for f in foes:
		var node: Control = f["node"]
		node.position = Vector2(x, FOE_BASE_Y - node.size.y)
		f["home"] = node.position
		x += node.size.x + 36.0


# ---------------------------------------------------------------- the fight

func _run(opts: Dictionary) -> void:
	var names: Array[String] = []
	for f in foes:
		names.append(f["name"])
	await _say(opts.get("intro", _intro_text()))
	if opts.get("first_strike", false):
		await _say("You strike first!")
		await _choose_commands()
		await _do_round(true, false)
	elif opts.get("ambush", false):
		await _say("They catch you off guard!")
		await _do_round(false, true)
	while result == "":
		await _choose_commands()
		if result != "":
			break
		await _do_round(false, false)
	await _finish()


func _intro_text() -> String:
	if foes.size() == 1:
		return "A %s appears!" % foes[0]["name"]
	var kinds := {}
	for f in foes:
		kinds[BattleData.FOES[f["id"]]["name"]] = kinds.get(BattleData.FOES[f["id"]]["name"], 0) + 1
	var parts: Array[String] = []
	for k in kinds:
		parts.append(("%d %ss" % [kinds[k], k]) if kinds[k] > 1 else ("a " + k))
	var text := ", ".join(parts.slice(0, parts.size() - 1))
	text = (text + " and " + parts[-1]) if parts.size() > 1 else parts[0]
	return text.left(1).to_upper() + text.substr(1) + " appear!"


## Waits for a command from every party member who can act.
func _choose_commands() -> void:
	actions.clear()
	for m in members:
		actions.append({})
	current = _next_able(-1)
	if current < 0:
		return
	_open_commands()
	await _commands_ready


func _next_able(after: int) -> int:
	for i in range(after + 1, members.size()):
		if int(Game.party_hp[members[i]]) > 0:
			return i
	return -1


func _prev_able(before: int) -> int:
	for i in range(before - 1, -1, -1):
		if int(Game.party_hp[members[i]]) > 0:
			return i
	return -1


## Plays out one round. party_only: a free round for you; foes_only: for them.
func _do_round(party_only: bool, foes_only: bool) -> void:
	phase = ""
	_show_commands(false)
	list_panel.visible = false
	cursor.visible = false
	guarding.clear()
	var turns: Array[Dictionary] = []
	if not foes_only:
		for i in members.size():
			if actions.size() > i and not actions[i].is_empty():
				var a: Dictionary = actions[i].duplicate()
				a["member"] = members[i]
				# Defending and running happen before anything else.
				var quick: bool = a["type"] in ["defend", "run"]
				a["order"] = (1000.0 if quick else 0.0) + Game.stat(members[i], "spd") + rng.randf_range(0, 3)
				turns.append(a)
	if not party_only:
		for i in foes.size():
			turns.append({"type": "foe", "foe": i, "order": float(foes[i]["spd"]) + rng.randf_range(0, 3)})
	turns.sort_custom(func(a, b): return a["order"] > b["order"])
	for t in turns:
		if result != "":
			return
		if t["type"] == "foe":
			if _foe_alive(t["foe"]):
				await _foe_turn(t["foe"])
		elif int(Game.party_hp[t["member"]]) > 0:
			await _member_turn(t)
		if _all_foes_down():
			result = "win"
		elif _party_down():
			result = "lose"


func _member_turn(a: Dictionary) -> void:
	var who := Game.member_name(a["member"])
	match a["type"]:
		"attack":
			var t := _retarget(int(a["target"]))
			if t < 0:
				return
			await _say("%s attack%s!" % [who, "" if who == "You" else "s"], 0.5)
			await _strike(a["member"], t, 1.0, false)
		"skill":
			var s: Dictionary = BattleData.SKILLS[a["skill"]]
			if int(Game.party_sp[a["member"]]) < int(s["sp"]):
				await _say("%s doesn't have enough SP for %s." % [who, s["name"]])
				return
			Game.party_sp[a["member"]] = int(Game.party_sp[a["member"]]) - int(s["sp"])
			_refresh_party()
			await _say("%s use%s %s!" % [who, "" if who == "You" else "s", s["name"]], 0.6)
			if s.has("heal"):
				var ally: String = a.get("ally", a["member"])
				if int(Game.party_hp[ally]) <= 0:
					ally = a["member"]
				var amount := maxi(1, roundi(Game.stat(ally, "hp") * float(s["heal"])))
				await _heal(ally, amount, 0)
			elif s["target"] == "all":
				for i in foes.size():
					if _foe_alive(i):
						await _strike(a["member"], i, float(s["power"]), s.get("pierce", false))
			else:
				for n in int(s.get("hits", 1)):
					var t := _retarget(int(a["target"]))
					if t < 0:
						break
					await _strike(a["member"], t, float(s["power"]), s.get("pierce", false))
		"item":
			var food: String = a["item"]
			if int(Game.produce.get(food, 0)) <= 0:
				await _say("There's no %s left!" % food_name(food))
				return
			Game.produce[food] = int(Game.produce[food]) - 1
			var ally: String = a.get("ally", a["member"])
			if ally == a["member"]:
				await _say("%s eat%s %s." % [who, "" if who == "You" else "s", _with_article(food_name(food))], 0.5)
			else:
				await _say("%s share%s %s with %s." % [who, "" if who == "You" else "s",
					_with_article(food_name(food)), Game.member_name(ally)], 0.5)
			var f: Dictionary = BattleData.FOOD[food]
			await _heal(ally, int(f.get("hp", 0)), int(f.get("sp", 0)))
		"defend":
			guarding[a["member"]] = true
			await _say("%s brace%s for the next blow." % [who, "" if who == "You" else "s"], 0.6)
		"run":
			if not can_run:
				await _say("There's no running from this fight!")
				return
			await _say("You try to get away...", 0.5)
			if rng.randf() < run_chance():
				await _say("You got away!", 0.7)
				result = "run"
			else:
				await _say("But they block your escape!", 0.7)


## The chance that Run works, from the party's speed against the foes'.
func run_chance() -> float:
	var ours := 0.0
	for m in members:
		ours += Game.stat(m, "spd")
	ours /= members.size()
	var theirs := 0.0
	var n := 0
	for f in foes:
		if f["hp"] > 0:
			theirs += f["spd"]
			n += 1
	theirs /= maxi(n, 1)
	return clampf(0.6 + 0.05 * (ours - theirs), 0.25, 0.95)


func _strike(member: String, t: int, power: float, pierce: bool) -> void:
	var f: Dictionary = foes[t]
	if rng.randf() < 0.05:
		await _say("%s dodges!" % f["name"], 0.6)
		return
	var dmg := _damage(Game.stat(member, "atk"), f["def"], power, pierce)
	var crit := rng.randf() < 1.0 / 12.0
	if crit:
		dmg = roundi(dmg * 1.5)
	f["hp"] = maxi(int(f["hp"]) - dmg, 0)
	_flash(f["sprite"])
	_popup(f["node"].position + Vector2(f["node"].size.x / 2.0, 0), str(dmg), Color(1, 1, 1))
	_update_foe_bar(f)
	await _say(("A critical hit! " if crit else "") + "%s takes %d damage." % [f["name"], dmg], 0.6)
	if f["hp"] <= 0:
		_defeat_foe(f)
		await _say("%s is defeated!" % f["name"], 0.5)


func _foe_turn(i: int) -> void:
	var f: Dictionary = foes[i]
	var skill: Dictionary = f["skill"]
	var use_skill := not skill.is_empty() and rng.randf() < float(skill.get("chance", 0.0))
	var power := float(skill.get("power", 1.0)) if use_skill else 1.0
	var hits := int(skill.get("hits", 1)) if use_skill else 1
	_lunge(f["node"])
	if use_skill:
		await _say("%s uses %s!" % [f["name"], skill["name"]], 0.6)
	else:
		await _say("%s attacks!" % f["name"], 0.5)
	var targets: Array[String] = []
	if use_skill and skill.get("all", false):
		for m in members:
			if int(Game.party_hp[m]) > 0:
				targets.append(m)
	else:
		var alive: Array[String] = []
		for m in members:
			if int(Game.party_hp[m]) > 0:
				alive.append(m)
		if alive.is_empty():
			return
		targets.append(alive[rng.randi_range(0, alive.size() - 1)])
	for m in targets:
		for n in hits:
			if int(Game.party_hp[m]) <= 0:
				break
			await _hit_member(f, m, power)


func _hit_member(f: Dictionary, m: String, power: float) -> void:
	var who := Game.member_name(m)
	var block := Game.block_chance(m) + (0.3 if guarding.get(m, false) and Game.block_chance(m) > 0.0 else 0.0)
	if rng.randf() < block:
		await _say("%s block%s it with the shield!" % [who, "" if who == "You" else "s"], 0.6)
		return
	var dmg := _damage(f["atk"], Game.stat(m, "def"), power, false)
	if guarding.get(m, false):
		dmg = maxi(1, dmg / 2)
	Game.party_hp[m] = maxi(int(Game.party_hp[m]) - dmg, 0)
	_shake()
	_refresh_party()
	await _say("%s take%s %d damage." % [who, "" if who == "You" else "s", dmg], 0.6)
	if int(Game.party_hp[m]) <= 0:
		await _say("%s fall%s!" % [who, "" if who == "You" else "s"], 0.7)


func _heal(m: String, hp: int, sp: int) -> void:
	var got_hp := mini(hp, Game.stat(m, "hp") - int(Game.party_hp[m]))
	var got_sp := mini(sp, Game.stat(m, "sp") - int(Game.party_sp[m]))
	Game.party_hp[m] = int(Game.party_hp[m]) + maxi(got_hp, 0)
	Game.party_sp[m] = int(Game.party_sp[m]) + maxi(got_sp, 0)
	_refresh_party()
	var parts: Array[String] = []
	if hp > 0:
		parts.append("%d HP" % maxi(got_hp, 0))
	if sp > 0:
		parts.append("%d SP" % maxi(got_sp, 0))
	await _say("%s recover%s %s." % [Game.member_name(m), "" if m == "farmer" else "s", " and ".join(parts)], 0.6)


func _damage(atk: int, def: int, power: float, pierce: bool) -> int:
	var base := atk * power * rng.randf_range(0.85, 1.15) - (0.0 if pierce else def * 0.5)
	return maxi(1, roundi(base))


func _finish() -> void:
	phase = ""
	_show_commands(false)
	list_panel.visible = false
	cursor.visible = false
	if result == "win":
		var total_xp := 0
		var total_gold := 0
		for f in foes:
			total_xp += f["xp"]
			total_gold += f["gold"]
		Game.gold += total_gold
		var lines: Array[String] = []
		for m in members:
			if int(Game.party_hp[m]) > 0:
				lines.append_array(Game.gain_xp(m, total_xp))
		_refresh_party()
		var text := "Victory! You gain %d XP and %dG." % [total_xp, total_gold]
		if not lines.is_empty():
			text += "\n" + " ".join(lines)
		await _wait_for_confirm(text)
	elif result == "lose":
		await _say("You have fallen...", 1.4)
		active = false
		finished.emit("lose")
		game_over.open()
		return
	_close()
	finished.emit(result)


func _wait_for_confirm(text: String) -> void:
	message.text = text + "  (" + Game.btn("pick") + ")" if Game.using_pad else text + "  (E)"
	if fast:
		return
	phase = "result"
	await _confirmed


func _close() -> void:
	active = false
	visible = false
	phase = ""
	for tw in tweens:
		if tw.is_valid():
			tw.kill()
	tweens.clear()
	root.position = Vector2.ZERO
	for l in get_tree().get_nodes_in_group("battle_popups"):
		l.queue_free()
	for f in foes:
		f["node"].queue_free()
	foes.clear()
	get_tree().paused = false


# ---------------------------------------------------------------- helpers

func _foe_alive(i: int) -> bool:
	return i >= 0 and i < foes.size() and int(foes[i]["hp"]) > 0


func _all_foes_down() -> bool:
	for i in foes.size():
		if _foe_alive(i):
			return false
	return true


func _party_down() -> bool:
	for m in members:
		if int(Game.party_hp[m]) > 0:
			return false
	return true


## The chosen foe, or the next one standing if it has already fallen.
func _retarget(t: int) -> int:
	if _foe_alive(t):
		return t
	for i in foes.size():
		if _foe_alive(i):
			return i
	return -1


static func food_name(food: String) -> String:
	if BattleData.FOOD_NAMES.has(food):
		return BattleData.FOOD_NAMES[food]
	return Game.crop_name(food)


func _with_article(n: String) -> String:
	return ("an " if n.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + n


func _say(text: String, t := WAIT) -> void:
	message.text = text
	if fast:
		return
	await get_tree().create_timer(t, true, false, true).timeout


func _tween() -> Tween:
	var tw := create_tween()
	tweens.append(tw)
	return tw


func _defeat_foe(f: Dictionary) -> void:
	var tw := _tween()
	tw.tween_property(f["node"], "modulate:a", 0.0, 0.35)


func _update_foe_bar(f: Dictionary) -> void:
	f["bar"].size.x = f["bar_width"] * float(f["hp"]) / float(f["max_hp"])


func _flash(spr: Control) -> void:
	var base: Color = spr.modulate
	var tw := _tween()
	tw.tween_property(spr, "modulate", Color(3, 3, 3), 0.06)
	tw.tween_property(spr, "modulate", base, 0.12)


func _lunge(node: Control) -> void:
	var tw := _tween()
	tw.tween_property(node, "position:y", node.position.y + 14, 0.08)
	tw.tween_property(node, "position:y", node.position.y, 0.12)


func _shake() -> void:
	var tw := _tween()
	for dx in [10, -8, 6, -3, 0]:
		tw.tween_property(root, "position:x", float(dx), 0.04)


func _popup(pos: Vector2, text: String, color: Color) -> void:
	var l := _label(root, pos + Vector2(-12, -10), 26, color, text)
	l.add_to_group("battle_popups")
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	var tw := _tween()
	tw.tween_property(l, "position:y", pos.y - 50, 0.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func _refresh_party() -> void:
	for i in party_rows.size():
		var row: Dictionary = party_rows[i]
		var show := i < members.size()
		for k in row:
			row[k].visible = show
		if not show:
			continue
		var m := members[i]
		var c: Dictionary = BattleData.COMRADES[m]
		row["face"].texture = load("res://assets/sprites/%s.png" % c["portrait"])
		var hp := int(Game.party_hp[m])
		var max_hp := Game.stat(m, "hp")
		row["name"].text = "%s%s  Lv %d" % ["▶ " if phase in ["command", "skill", "item", "target"] and i == current else "",
			c["name"], Game.levels[m]]
		row["hp"].text = "HP %d/%d   SP %d/%d" % [hp, max_hp, Game.party_sp[m], Game.stat(m, "sp")]
		row["bar"].size.x = row["bar_bg"].size.x * float(hp) / float(max_hp)
		row["bar"].color = Color(0.9, 0.3, 0.25) if hp * 4 <= max_hp else Color(0.4, 0.85, 0.4)
		row["face"].modulate = Color(0.4, 0.4, 0.4) if hp <= 0 else Color.WHITE
		row["name"].add_theme_color_override("font_color",
			Color(1, 0.75, 0.3) if (phase == "ally" and i == list_index) else Color(1.0, 0.9, 0.6))


func _update_hint() -> void:
	if not hint:
		return
	if Game.using_pad:
		hint.text = "%s pick   %s back" % [Game.btn("pick"), Game.btn("back")]
	else:
		hint.text = "E pick   Esc back   or click"


# ---------------------------------------------------------------- menus

func _open_commands() -> void:
	phase = "command"
	cmd_index = 0
	list_panel.visible = false
	cursor.visible = false
	_show_commands(true)
	message.text = "What will %s do?" % ("you" if members[current] == "farmer" else Game.member_name(members[current]))
	_refresh_party()


func _show_commands(show: bool) -> void:
	cmd_panel.modulate.a = 1.0 if show else 0.55
	for i in cmd_labels.size():
		var off: bool = COMMANDS[i] == "Run" and not can_run
		cmd_labels[i].text = ("▶ " if show and i == cmd_index else "   ") + COMMANDS[i]
		var col := Color(1, 0.9, 0.5) if show and i == cmd_index else Color(0.92, 0.92, 0.92)
		cmd_labels[i].add_theme_color_override("font_color", Color(0.45, 0.45, 0.5) if off else col)


func _open_list(kind: String) -> void:
	list_entries.clear()
	var m := members[current]
	if kind == "skill":
		list_title.text = "Skills   (SP %d)" % Game.party_sp[m]
		for s in Game.skills_of(m):
			var d: Dictionary = BattleData.SKILLS[s]
			list_entries.append({"id": s, "label": "%s   %d SP" % [d["name"], d["sp"]],
				"disabled": int(Game.party_sp[m]) < int(d["sp"]), "desc": d["desc"]})
	else:
		list_title.text = "Food from your basket"
		for food in BattleData.FOOD:
			var n := int(Game.produce.get(food, 0))
			if n > 0:
				var d: Dictionary = BattleData.FOOD[food]
				var eff := "Restores %d HP" % d.get("hp", 0)
				if d.has("sp"):
					eff += " and %d SP" % d["sp"]
				list_entries.append({"id": food, "label": "%s  x%d" % [food_name(food), n], "desc": eff + "."})
		if list_entries.is_empty():
			message.text = "Your basket is empty. Harvest crops, or collect eggs and milk, to bring food."
			return
	phase = kind
	message.text = "Use which skill?" if kind == "skill" else "Eat what?"
	list_index = 0
	while list_index < list_entries.size() - 1 and list_entries[list_index].get("disabled", false):
		list_index += 1
	list_panel.visible = true
	_refresh_list()


func _refresh_list() -> void:
	# Five rows at a time, scrolled to keep the choice in view.
	var first := clampi(list_index - 2, 0, maxi(list_entries.size() - 5, 0))
	for i in list_labels.size():
		var j := first + i
		var l := list_labels[i]
		l.set_meta("entry", j)
		if j < list_entries.size():
			var e := list_entries[j]
			l.text = ("▶ " if j == list_index else "   ") + e["label"]
			var col := Color(1, 0.9, 0.5) if j == list_index else Color(0.92, 0.92, 0.92)
			l.add_theme_color_override("font_color", Color(0.45, 0.45, 0.5) if e.get("disabled", false) else col)
		else:
			l.text = ""
	list_desc.text = list_entries[list_index]["desc"] if list_index < list_entries.size() else ""


func _open_targets() -> void:
	phase = "target"
	target_index = _retarget(target_index)
	_show_target()


func _show_target() -> void:
	if not _foe_alive(target_index):
		return
	var node: Control = foes[target_index]["node"]
	cursor.visible = true
	cursor.position = node.position + Vector2(node.size.x / 2.0 - 10, -34)
	message.text = "Which one?  %s" % foes[target_index]["name"]


func _open_allies() -> void:
	if members.size() == 1:
		pending["ally"] = members[0]
		_commit()
		return
	phase = "ally"
	list_index = current
	message.text = "On who?  %s" % Game.member_name(members[list_index])
	_refresh_party()


## The current member's command is ready: on to the next member, or the round.
func _commit() -> void:
	actions[current] = pending.duplicate()
	pending = {}
	cursor.visible = false
	list_panel.visible = false
	if actions[current]["type"] == "run":
		# Running is for everyone: nobody else picks a command.
		phase = ""
		_commands_ready.emit()
		return
	var nxt := _next_able(current)
	if nxt < 0:
		phase = ""
		_commands_ready.emit()
	else:
		current = nxt
		_open_commands()


## For tests and tools: give the current member a command straight away.
## {type: attack|skill|item|defend|run, target: foe number, skill, item, ally}
func act(command: Dictionary) -> void:
	if phase not in ["command", "skill", "item", "target", "ally"]:
		return
	pending = command.duplicate()
	if pending.has("target"):
		target_index = int(pending["target"])
	_commit()


func _pick_command(i: int) -> void:
	match COMMANDS[i]:
		"Attack":
			pending = {"type": "attack"}
			_open_targets()
		"Skill":
			_open_list("skill")
		"Item":
			_open_list("item")
		"Defend":
			pending = {"type": "defend"}
			_commit()
		"Run":
			if can_run:
				pending = {"type": "run"}
				_commit()
			else:
				message.text = "There's no running from this fight!"


func _pick_entry() -> void:
	var e: Dictionary = list_entries[list_index]
	if e.get("disabled", false):
		message.text = "Not enough SP."
		return
	if phase == "skill":
		var d: Dictionary = BattleData.SKILLS[e["id"]]
		pending = {"type": "skill", "skill": e["id"]}
		list_panel.visible = false
		match d["target"]:
			"one":
				_open_targets()
			"ally":
				_open_allies()
			_:
				_commit()
	else:
		pending = {"type": "item", "item": e["id"]}
		list_panel.visible = false
		_open_allies()


func _confirm() -> void:
	match phase:
		"command":
			_pick_command(cmd_index)
		"skill", "item":
			_pick_entry()
		"target":
			pending["target"] = target_index
			_commit()
		"ally":
			pending["ally"] = members[list_index]
			_commit()
		"result":
			phase = ""
			_confirmed.emit()


func _cancel() -> void:
	match phase:
		"skill", "item":
			phase = "command"
			list_panel.visible = false
			_open_commands_keep()
		"target", "ally":
			cursor.visible = false
			var kind: String = pending.get("type", "attack")
			pending = {}
			if kind in ["skill", "item"]:
				_open_list(kind)
			else:
				_open_commands_keep()
		"command":
			# Back to the previous member's command.
			var prev := _prev_able(current)
			if prev >= 0:
				current = prev
				actions[current] = {}
				_open_commands()


func _open_commands_keep() -> void:
	var keep := cmd_index
	_open_commands()
	cmd_index = keep
	_show_commands(true)


func _move(step: int) -> void:
	match phase:
		"command":
			cmd_index = posmod(cmd_index + step, COMMANDS.size())
			_show_commands(true)
		"skill", "item":
			list_index = posmod(list_index + step, list_entries.size())
			_refresh_list()
		"target":
			for n in foes.size():
				target_index = posmod(target_index + step, foes.size())
				if _foe_alive(target_index):
					break
			_show_target()
		"ally":
			list_index = posmod(list_index + step, members.size())
			message.text = "On who?  %s" % Game.member_name(members[list_index])
			_refresh_party()


func _hover_command(i: int) -> void:
	if phase == "command":
		cmd_index = i
		_show_commands(true)


func _click_command(i: int) -> void:
	if phase == "command":
		cmd_index = i
		_confirm()
	elif phase in ["skill", "item", "target", "ally"]:
		# Clicking another command changes your mind.
		cursor.visible = false
		list_panel.visible = false
		pending = {}
		phase = "command"
		cmd_index = i
		_confirm()


func _hover_list(i: int) -> void:
	if phase in ["skill", "item"] and list_labels[i].has_meta("entry"):
		var j: int = list_labels[i].get_meta("entry")
		if j < list_entries.size():
			list_index = j
			_refresh_list()


func _click_list(i: int) -> void:
	_hover_list(i)
	if phase in ["skill", "item"]:
		_confirm()


func _hover_ally(i: int) -> void:
	if phase == "ally" and i < members.size():
		list_index = i
		message.text = "On who?  %s" % Game.member_name(members[list_index])
		_refresh_party()


func _click_ally(i: int) -> void:
	if phase == "ally" and i < members.size():
		list_index = i
		_confirm()


func _process(_delta: float) -> void:
	if not active or phase == "" or Engine.get_process_frames() == opened_frame:
		return
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
		_move(-1)
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
		_move(1)
	elif phase == "target" and (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left")):
		_move(-1)
	elif phase == "target" and (Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right")):
		_move(1)
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		_confirm()
	elif Input.is_action_just_pressed("ui_cancel"):
		_cancel()

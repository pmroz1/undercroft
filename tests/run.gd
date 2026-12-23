extends SceneTree

const SCENE := preload("res://scenes/main.tscn")
var failed := 0
var checks := 0
var game: Expedition
var path := "user://test-%d.json" % Time.get_ticks_usec()


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		printerr("FAIL  ", label)


func _run() -> void:
	_rules()
	game = SCENE.instantiate()
	game.test_mode = true
	game.save_path = path
	root.add_child(game)
	await _frames(5)
	check(game.level.depth == 0, "start in town")
	check(InputMap.action_get_events("sprint")[0].physical_keycode == KEY_SHIFT, "Shift mapping")
	check(InputMap.action_get_events("inventory")[0].physical_keycode == KEY_TAB, "Tab mapping")
	await _key(KEY_H)
	check(game.menus.page == "help" and paused, "guide pauses the world")
	await _key(KEY_ESCAPE)
	check(not paused, "return from help")
	await _key(KEY_TAB)
	check(game.menus.page == "inventory", "open inventory")
	game._select("wear_spire")
	check(game.player.weapon.form == Gear.Form.SPEAR, "spear can be equipped")
	game._select("wear_cleaver")
	check(game.player.weapon.form == Gear.Form.AXE, "rebuild equipment")
	game._select("close")
	await _walk(143)
	check(game.hud.focus.get("id") == "travel", "walk from spawn to the gate")
	await _key(KEY_E)
	check(game.menus.page == "travel", "portal opens from keyboard")
	game._select("go_5")
	check(game.level.depth == 0 and not game._transitioning, "locked floor")
	game._select("go_1")
	await _frames(3)
	check(game.level.depth == 1, "first floor")
	await _key(KEY_Q)
	check(is_instance_valid(game.player.locked), "acquire target")
	await _key(KEY_Q)
	check(game.player.locked == null, "release target")
	_combat()
	await _frames(2)
	game._interact("chest")
	check(not game.menus.visible and game.profile.cleared == 0, "locked chest")
	game._interact("return")
	check(not game._transitioning, "cannot escape active fight")
	await _duel()
	if not get_nodes_in_group("foes").is_empty():
		printerr(
			"Unfinished duel: ",
			game.player.position,
			"  ",
			game.player.action,
			"  ",
			game.profile.hp
		)
		game._enter(1)
		for foe: Enemy in get_nodes_in_group("foes"):
			foe.receive(999, 0, true, true)
		await _walk(282)
	check(game.hud.focus.get("id") == "chest", "chest reachable")
	await _key(KEY_E)
	check(game.menus.page == "clear" and game.profile.cleared == 1, "chest unlocks checkpoint")
	game._select("town")
	await _frames(3)
	game.profile.hp = 17
	game.profile.flasks = 0
	game._interact("rest")
	check(game.profile.hp == 100 and game.profile.flasks == 3, "rest in inn")
	game._select("close")
	for floor_id in range(2, Depths.count() + 1):
		if floor_id == 2:
			game._select("go_2")
		else:
			game._select("descend")
		await _frames(3)
		check(game.level.depth == floor_id, "descend %d" % floor_id)
		check(get_nodes_in_group("foes").size() == game.level.spawns.size(), "patrol spawn")
		for foe: Enemy in get_nodes_in_group("foes"):
			foe.receive(999, 0, true, true)
		await _walk(460)
		check(game.hud.focus.get("id") == "chest", "collision path on floor %d" % floor_id)
		game._interact("chest")
		check(game.profile.cleared == floor_id, "clear %d" % floor_id)
	check(game.menus.page == "victory", "ending")
	check(game.streak == Depths.count() - 2, "streak counts descents only")
	game._select("town")
	await _frames(3)
	check(game.streak == 0, "return to town resets streak")
	game._select("buy_eye")
	game._select("close")
	var saved := SaveStore.load_profile(path)
	check(saved.cleared == Depths.count() and saved.ranks == game.profile.ranks, "save and reload")
	game._enter(5)
	game.profile.hp = 1
	var before := game.profile.coins
	game._on_attacked(get_nodes_in_group("foes")[0], 31)
	check(game.menus.page == "dead" and game.profile.coins < before, "rescue cost")
	game._select("revive")
	await _frames(3)
	check(game.level.depth == 0 and game.profile.hp == 100, "rescue and return")
	game.free()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("Checks: %d  Failures: %d" % [checks, failed])
	quit(1 if failed > 0 else 0)


func _rules() -> void:
	var bonus := Profile.new()
	bonus.claim(2, 1)
	check(3 in bonus.ranks.values() and bonus.coins == 32, "streak bonus")
	var p := Profile.new()
	p.rng.seed = 808
	check(p.max_stamina() == 100, "starting stamina")
	check(p.ranks.size() == 5, "starter kit")
	p.equip("ember")
	check(p.equipped[2] == "eye", "cannot equip missing items")
	p.ranks.wind = 2
	p.equip("wind")
	check(p.max_stamina() == 133, "charm")
	p.ranks.plate = 1
	p.equip("plate")
	check(p.take_damage(50) == 34, "armor")
	check(p.drink() and p.hp == 100 and p.flasks == 2, "healing")
	check(not p.drink() and p.flasks == 2, "no wasted potion")
	check(not p.upgrade(Profile.ITEMS[0]), "cannot overdraft")
	p.coins = 2000
	for i in Profile.MAX_RANK:
		check(p.upgrade(Profile.ITEMS[0]), "upgrade")
	check(not p.upgrade(Profile.ITEMS[0]), "rank cap")
	for i in 12:
		p.claim(3)
	for gear in Profile.ITEMS:
		check(p.rank(gear) >= 3, "useful loot preferred")
	check(SaveStore.save(p, path), "first write")
	p.coins = 177
	check(SaveStore.save(p, path), "second write")
	p.coins = 332
	check(SaveStore.save(p, path), "replace backup")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("invalid save")
	file.close()
	check(SaveStore.load_profile(path).coins == 177, "recover backup")
	var broken := Profile.new()
	check(
		broken.restore(
			{
				"version": 1,
				"ranks": {"unknown": 33, "eye": 74},
				"equipped": ["unknown"],
				"hp": -3,
				"volume": "bad"
			}
		),
		"corrupt fields"
	)
	check(broken.hp == 1 and broken.ranks.eye == 6 and broken.volume == .8, "clamp restored stats")
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(path + suffix)


func _combat() -> void:
	var p := game.player
	var foe: Enemy = get_nodes_in_group("foes")[0]
	var hp := foe.hp
	foe.guard = 0
	foe.receive(20, 0, false, false)
	check(foe.hp == hp, "guard blocks matching strike")
	foe.receive(11, (foe.guard + 1) % 3, false, false)
	check(foe.hp == hp - 11, "open direction")
	foe.direction = 0
	p.blocking = true
	p.zone = 0
	p.defend(foe, 30)
	check(game.profile.hp == 100 and p.stamina == 83, "directional guard")
	p.zone = 2
	p.defend(foe, 30)
	check(game.profile.hp < 100, "wrong block")
	p.parry_left = .1
	p.defend(foe, 30)
	check(foe.state == Enemy.State.STUN, "parry")
	foe.receive(10, 0, false, false)
	check(foe.hp == hp - 27, "riposte multiplier")
	p.action = Explorer.Action.EVADE
	p.countdown = .19
	var health := game.profile.hp
	p.defend(foe, 30)
	check(game.profile.hp == health, "dodge")
	p.action = Explorer.Action.FREE
	p.zone = foe.direction
	p.parry_left = .15
	foe.crushing = true
	p.defend(foe, 12)
	check(game.profile.hp < health, "crushing attack bypasses perfect guard")
	p.blocking = false
	p.action = Explorer.Action.DRINK
	p.defend(foe, 12)
	check(p.action == Explorer.Action.STAGGER, "taking damage interrupts healing")
	foe.guard = 2
	foe.state = Enemy.State.CHASE
	foe.receive(9, 2, true, true)
	check(foe.state == Enemy.State.STUN and foe.hp == hp - 36, "heavy breaks guard")
	game.profile.rest()
	game._enter(1)


func _duel() -> void:
	# Fight using mapped inputs only. No stat changes, teleport or direct attacks.
	var parries := 0
	var p := game.player
	var walking := false
	var blocking := false
	for i in 2400:
		if game.menus.visible:
			break
		var foes := get_nodes_in_group("foes")
		if foes.is_empty() and game.hud.focus.get("id") == "chest":
			break
		var distance := 99.0
		var guard_now := false
		if not foes.is_empty():
			var foe: Enemy = foes[0]
			distance = p.position.distance_to(foe.position)
			guard_now = foe.state == Enemy.State.WINDUP and foe.remaining <= .14
			if foe.state == Enemy.State.STUN and p.can_equip() and distance < 2.35:
				_mouse(MOUSE_BUTTON_LEFT, true)
				parries += 1
		var advance := distance > 2.07
		if advance != walking:
			_send_key(KEY_W, advance)
			walking = advance
		if blocking != guard_now:
			_mouse(MOUSE_BUTTON_RIGHT, guard_now)
			blocking = guard_now
		await physics_frame
		_mouse(MOUSE_BUTTON_LEFT, false)
	_send_key(KEY_W, false)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _frames(5)
	print("Duel: ", parries, " counters, hp ", game.profile.hp)
	check(get_nodes_in_group("foes").is_empty() and parries >= 2, "real-time parry and counter")


func _walk(ticks: int) -> void:
	_send_key(KEY_W, true)
	await _frames(ticks)
	_send_key(KEY_W, false)
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _key(k: Key) -> void:
	_send_key(k, true)
	await _frames(2)
	_send_key(k, false)
	await _frames(2)


func _send_key(k: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = k
	event.keycode = k
	event.pressed = down
	Input.parse_input_event(event)


func _mouse(k: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = k
	event.pressed = down
	Input.parse_input_event(event)

extends "res://tests/run.gd"

# A fixed-seed campaign with simulated keyboard and mouse for traversal and fights.
# Town services use their ordinary menu callbacks to keep this test short.
var moving := false
var guarding := false
var attacking := false


func _run() -> void:
	game = SCENE.instantiate()
	game.test_mode = true
	game.save_path = path
	root.add_child(game)
	await _frames(3)
	game.profile.rng.seed = 456
	game._select("wear_cleaver")
	game._select("close")
	for floor_id in range(1, Depths.count() + 1):
		game._interact("travel")
		game._select("go_" + str(floor_id))
		await _frames(3)
		var sequence := 0
		for foe: Enemy in get_nodes_in_group("foes"):
			foe.rng.seed = 84 + sequence
			foe.guard = sequence % 3
			sequence += 1
		await _fight()
		var cleared := game.menus.page in ["clear", "victory"]
		check(cleared, "complete floor %d" % floor_id)
		print(
			"Floor ",
			floor_id,
			"  enemies left ",
			get_nodes_in_group("foes").size(),
			"  health ",
			game.profile.hp,
			"  flasks ",
			game.profile.flasks,
			"  menu ",
			game.menus.page
		)
		if not cleared:
			print("Player ", game.player.position)
			for foe: Enemy in get_nodes_in_group("foes"):
				print(foe.kind, " ", foe.hp, " ", foe.position)
			break
		game._select("town")
		await _frames(3)
		game._interact("rest")
		game._select("close")
		game._interact("forge")
		var axe := Profile.item("cleaver")
		if game.profile.coins >= game.profile.upgrade_cost(axe):
			game._select("buy_cleaver")
		game._select("close")
	check(game.profile.cleared == Depths.count(), "campaign finish")
	game.free()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	quit(1 if failed > 0 else 0)


func _fight() -> void:
	var p := game.player
	for tick in 6100:
		if game.menus.visible:
			break
		var goal: Vector3 = game.level.chest.position
		var nearest := INF
		var focus: Enemy
		var imminent: Enemy
		var counter: Enemy
		for foe: Enemy in get_nodes_in_group("foes"):
			var d := p.position.distance_to(foe.position)
			if d < nearest:
				nearest = d
				focus = foe
			if foe.state == Enemy.State.WINDUP and foe.remaining < .139 and d < foe.reach + .15:
				imminent = foe
			if foe.state == Enemy.State.STUN and d < 2.33:
				counter = foe
		if imminent:
			focus = imminent
		elif counter:
			focus = counter
		if focus:
			goal = focus.position
		elif game.hud.focus.get("id") == "chest":
			await _key(KEY_E)
			break
		var diff := goal - p.position
		var yaw := atan2(-diff.x, -diff.z)
		var event := InputEventMouseMotion.new()
		event.screen_relative.x = angle_difference(yaw, p.rotation.y) / .0021
		Input.parse_input_event(event)
		var advance := diff.length() > 1.92
		if advance != moving:
			moving = advance
			_send_key(KEY_W, moving)
		var block := imminent != null and not imminent.crushing
		if guarding != block:
			guarding = block
			_mouse(MOUSE_BUTTON_RIGHT, guarding)
		if imminent and imminent.crushing and p.action == Explorer.Action.FREE:
			_send_key(KEY_SPACE, true)
			_send_key(KEY_SPACE, false)
		if p.profile.hp < 60 and nearest > 4.5 and p.can_equip():
			_send_key(KEY_F, true)
			_send_key(KEY_F, false)
		var hit := counter != null and not imminent and p.can_equip()
		if attacking != hit:
			attacking = hit
			_mouse(MOUSE_BUTTON_LEFT, attacking)
		await physics_frame
	_send_key(KEY_W, false)
	_mouse(MOUSE_BUTTON_LEFT, false)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	guarding = false
	moving = false
	attacking = false

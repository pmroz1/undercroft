class_name Expedition
extends Node

var profile: Profile
var level: Level
var save_path := SaveStore.PATH
var test_mode := false
var streak := 0
var _transitioning := false

@onready var player: Explorer = $World/Explorer
@onready var hud: ExpeditionHUD = $Interface/HUD
@onready var menus: ExpeditionMenus = $Interface/Menus
@onready var sound: Soundscape = $Sound


func _ready() -> void:
	profile = SaveStore.load_profile(save_path)
	sound.profile = profile
	player.cue.connect(sound.cue)
	player.feedback.connect(hud.combat_text)
	menus.selected.connect(_select)
	menus.data = profile
	menus.serif = hud.serif
	menus.sans = hud.sans
	hud.profile = profile
	hud.player = player
	get_tree().auto_accept_quit = false
	_enter(0)
	if profile.cleared == 0:
		hud.toast("Podejdź do Bramy Głębin i naciśnij E", 8.5)


func _enter(depth: int) -> void:
	if is_instance_valid(level):
		level.free()
	if depth == 0:
		streak = 0
	level = Level.new()
	$World.add_child(level)
	level.build(depth)
	player.spawn(profile, level.start, depth != 0)
	for spawn in level.spawns:
		var foe := Enemy.new()
		level.add_child(foe)
		foe.position = spawn.at
		foe.setup(player, spawn.type, depth)
		foe.cue.connect(sound.cue)
		foe.hit_player.connect(_on_attacked)
		foe.fallen.connect(_on_kill)
	hud.level = level
	hud.enemy = null
	hud.focus = {}
	hud.float_for = 0
	hud.notice_for = 0
	sound.ambience(depth == 0)
	_transitioning = false
	_resume()
	if depth:
		sound.cue("bell")
		hud.toast("Omijaj złotą gardę   ·   PPM tuż przed ciosem paruje", 5)
	elif profile.hp < Profile.MAX_HP or profile.flasks < Profile.MAX_FLASKS:
		hud.toast("Odpocznij w gospodzie po lewej stronie placu", 6)


func _open(page: String, message := "") -> void:
	get_tree().paused = true
	hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menus.open(page, message)


func _resume() -> void:
	menus.hide()
	menus.page = ""
	hud.show()
	get_tree().paused = false
	if not test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _save() -> void:
	if not SaveStore.save(profile, save_path):
		push_error("Nie udało się zapisać wyprawy.")
		hud.toast("Nie udało się zapisać gry", 6)


func _occupied() -> bool:
	for foe: Enemy in get_tree().get_nodes_in_group("foes"):
		if (
			foe.state != Enemy.State.IDLE
			and foe.global_position.distance_to(player.global_position) < 11
		):
			return true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		_fullscreen()
		return
	if _transitioning:
		return
	if event.is_action_pressed("ui_cancel"):
		if not menus.visible:
			_open("pause")
		elif menus.page not in ["clear", "victory", "dead"]:
			_save()
			_resume()
		get_viewport().set_input_as_handled()
		return
	if menus.visible:
		if (
			(event.is_action_pressed("inventory") and menus.page == "inventory")
			or (event.is_action_pressed("guide") and menus.page == "help")
		):
			_resume()
		return
	if event.is_action_pressed("inventory"):
		if player.can_equip():
			_open("inventory")
		else:
			hud.toast("Dokończ ruch przed zmianą sprzętu")
	elif event.is_action_pressed("guide"):
		_open("help")
	elif event.is_action_pressed("interact") and not hud.focus.is_empty():
		_interact(hud.focus.id)
	elif event.is_action_pressed("recall") and level.depth > 0:
		_interact("return")


func _interact(id: String) -> void:
	match id:
		"return":
			if _occupied():
				hud.toast("Ucieczka niemożliwa w trakcie walki")
			else:
				_select("town")
		"rest":
			profile.rest()
			player.stamina = profile.max_stamina()
			_save()
			sound.cue("loot")
			_open("rest")
		"chest":
			if not get_tree().get_nodes_in_group("foes").is_empty():
				hud.toast("Pokonaj wszystkich strażników")
				return
			var loot := profile.claim(level.depth, streak)
			_save()
			sound.cue("loot")
			_open("victory" if level.depth == Depths.count() else "clear", loot)
		_:
			_open(id)


func _select(id: String) -> void:
	if _transitioning:
		return
	if id.begins_with("go_"):
		var depth := id.trim_prefix("go_").to_int()
		if depth > 0 and depth <= mini(Depths.count(), profile.cleared + 1):
			_travel(depth)
	elif id.begins_with("wear_"):
		profile.equip(id.trim_prefix("wear_"))
		player.rebuild_gear()
		sound.cue("block")
		_save()
		_open("inventory")
	elif id.begins_with("buy_"):
		var gear := Profile.item(id.trim_prefix("buy_"))
		if gear and profile.upgrade(gear):
			_save()
			sound.cue("parry")
			_open("forge", "%s +%d" % [gear.title, profile.rank(gear)])
	else:
		match id:
			"close":
				_save()
				_resume()
			"inventory":
				if player.can_equip():
					_open("inventory")
				else:
					_resume()
					hud.toast("Dokończ ruch przed zmianą sprzętu")
			"help":
				_open("help")
			"fullscreen":
				_fullscreen()
			"descend":
				streak += 1
				_travel(level.depth + 1)
			"town", "revive":
				_travel(0)
			"quit":
				_quit_game()


func _travel(depth: int) -> void:
	_transitioning = true
	_save()
	_enter.call_deferred(depth)


func _on_attacked(foe: Enemy, amount: int) -> void:
	if _transitioning or menus.visible:
		return
	player.defend(foe, amount)
	if profile.hp <= 0:
		var lost := profile.rescue()
		_save()
		sound.cue("bell")
		_open("dead", "Ratownicy zabrali %d szt. złota." % lost)


func _on_kill(_foe: Enemy) -> void:
	var coins := profile.bounty(level.depth)
	if get_tree().get_nodes_in_group("foes").is_empty():
		hud.toast("+%d złota    ·    Otwórz relikwiarz na końcu sali" % coins, 5)
	else:
		hud.toast("+%d złota" % coins, 1.8)


func _fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _quit_game() -> void:
	if _transitioning:
		return
	_transitioning = true
	_save()
	get_tree().paused = true
	sound.stop_all()
	await get_tree().create_timer(.08, true).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and not menus.visible and not test_mode:
		_open("pause")

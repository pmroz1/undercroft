class_name Explorer
extends CharacterBody3D

signal cue(sound: String)
signal feedback(text: String, color: Color)

enum Action { FREE, PREPARE, SWING, RECOVERY, EVADE, STAGGER, DRINK }
const HEAVY_TIME := .47
const GUARD_COST := 17.0
const STAGGER_TIME := .59
const ICE := Color("79e5df")
const AMBER := Color("ffd580")
const RED := Color("ff775d")

var sword: Node3D
var shield: Node3D
var profile: Profile
var weapon: Gear
var armor: Gear
var locked: Enemy
var stamina := 100.0
var action := Action.FREE
var zone := 2
var parry_left := 0.0
var blocking := false
var parry_cooldown := 0.0
var heavy := false
var elapsed := 0.0
var countdown := 0.0
var regen_delay := 0.0
var charge := 0.0
var dash := Vector3.ZERO
var shake := 0.0
var hurt := 0.0
var bob := 0.0
var moving := 0.0
var footstep := 0.0

@onready var camera: Camera3D = $Camera
@onready var hands: Node3D = $Camera/Hands


func spawn(data: Profile, at: Vector3, underground: bool) -> void:
	profile = data
	global_position = at
	rotation.y = 0
	camera.rotation = Vector3(.024 if not underground else -.044, 0, 0)
	locked = null
	velocity = Vector3.ZERO
	stamina = profile.max_stamina()
	shake = 0.0
	hurt = 0.0
	reset_action()
	rebuild_gear()


func reset_action() -> void:
	blocking = false
	parry_left = 0
	parry_cooldown = 0
	countdown = 0
	charge = 0
	regen_delay = 0
	action = Action.FREE


func rebuild_gear() -> void:
	weapon = profile.worn(Gear.Slot.WEAPON)
	armor = profile.worn(Gear.Slot.ARMOR)
	stamina = minf(stamina, profile.max_stamina())
	for child in hands.get_children():
		child.free()
	sword = Node3D.new()
	shield = Node3D.new()
	hands.add_child(sword)
	hands.add_child(shield)
	Armory.weapon(sword, weapon.form, profile.worn(Gear.Slot.CHARM).color, true)
	Armory.shield(shield, armor.color, true)
	_pose(.5)


func can_equip() -> bool:
	return action == Action.FREE and not blocking


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseMotion and not is_instance_valid(locked):
		var gain := .0021 * profile.sensitivity
		rotation.y -= event.screen_relative.x * gain
		camera.rotation.x = clampf(camera.rotation.x - event.screen_relative.y * gain, -1.31, 1.29)
	if event.is_action_pressed("focus_target"):
		locked = null if is_instance_valid(locked) else closest_enemy(11.0, .22)
	if action in [Action.SWING, Action.STAGGER, Action.EVADE, Action.DRINK]:
		return
	if event.is_action_pressed("previous_guard"):
		zone = (zone + 2) % 3
	if event.is_action_pressed("next_guard"):
		zone = (zone + 1) % 3
	for i in 3:
		if event.is_action_pressed(["guard_left", "guard_top", "guard_right"][i]):
			zone = i
	if event.is_action_pressed("guard") and action in [Action.FREE, Action.PREPARE]:
		if action == Action.PREPARE:
			action = Action.FREE
			charge = 0.0
			_spend(5)
		if not blocking and stamina >= GUARD_COST and parry_cooldown <= 0:
			parry_left = profile.parry_window()
			parry_cooldown = .51
		blocking = true
	if event.is_action_pressed("attack") and can_equip():
		if stamina >= weapon.cost:
			action = Action.PREPARE
			charge = 0
		else:
			feedback.emit("Brak sił", AMBER)
	if event.is_action_pressed("evade") and action in [Action.FREE, Action.PREPARE]:
		if stamina >= armor.dodge_cost:
			blocking = false
			_spend(armor.dodge_cost)
			dash = _input_vector()
			if dash.length_squared() < .01:
				dash = basis.z
			action = Action.EVADE
			countdown = .31
			cue.emit("swing")
	if event.is_action_pressed("potion") and can_equip():
		if profile.flasks > 0 and profile.hp < Profile.MAX_HP:
			action = Action.DRINK
			countdown = .69
			_spend(0)


func _spend(amount: float) -> void:
	stamina = maxf(0, stamina - amount)
	regen_delay = .57


func _input_vector() -> Vector3:
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return basis * Vector3(stick.x, 0, stick.y)


func _physics_process(delta: float) -> void:
	if not profile:
		return
	elapsed += delta
	hurt = maxf(0, hurt - delta * 1.85)
	shake = maxf(0, shake - delta * .32)
	parry_left = maxf(0, parry_left - delta)
	parry_cooldown = maxf(0, parry_cooldown - delta)
	regen_delay = maxf(0, regen_delay - delta)
	countdown = maxf(0, countdown - delta)
	if is_instance_valid(locked):
		if (
			locked.state == Enemy.State.DEAD
			or global_position.distance_to(locked.global_position) > 13.0
		):
			locked = null
		else:
			var diff := (
				locked.global_position
				+ Vector3.UP * 1.38 * locked.avatar.scale.y
				- camera.global_position
			)
			rotation.y = lerp_angle(rotation.y, atan2(-diff.x, -diff.z), minf(delta * 14, 1))
			camera.rotation.x = lerpf(
				camera.rotation.x, asin(diff.normalized().y), minf(delta * 9, 1)
			)
	_tick_action(delta)
	var direction := _input_vector()
	var speed := 4.65 * armor.speed
	if action != Action.FREE or blocking:
		speed *= .32 if action == Action.STAGGER else .57
	elif Input.is_action_pressed("sprint") and stamina > 1 and direction.length_squared() > .01:
		speed *= 1.53
		_spend(13 * delta)
	if regen_delay <= 0 and action == Action.FREE:
		stamina = minf(profile.max_stamina(), stamina + (9.0 if blocking else 25.0) * delta)
	var next := direction * speed
	if action == Action.EVADE:
		next = dash * (4.4 + countdown * 23.0)
	velocity.x = move_toward(velocity.x, next.x, delta * 72)
	velocity.z = move_toward(velocity.z, next.z, delta * 72)
	velocity.y = -1.5 if is_on_floor() else velocity.y - delta * 23
	move_and_slide()
	moving = minf(Vector2(velocity.x, velocity.z).length() * .24, 1.45)
	bob += moving * delta * 9
	footstep -= delta * moving
	if moving > .31 and footstep <= 0:
		footstep = .39
		cue.emit("step")
	_pose(delta)


func _tick_action(delta: float) -> void:
	blocking = action == Action.FREE and Input.is_action_pressed("guard")
	match action:
		Action.PREPARE:
			charge = minf(charge + delta, .96)
			if not Input.is_action_pressed("attack") or charge >= .95:
				heavy = charge >= HEAVY_TIME and stamina >= weapon.cost * 1.6
				_spend(weapon.cost * (1.6 if heavy else 1.0))
				action = Action.SWING
				countdown = weapon.windup
				cue.emit("swing")
		Action.SWING:
			if countdown <= 0:
				_strike()
				action = Action.RECOVERY
				countdown = weapon.recovery * (1.3 if heavy else 1.0)
		Action.DRINK, Action.RECOVERY, Action.EVADE, Action.STAGGER:
			if countdown <= 0:
				if action == Action.DRINK and profile.drink():
					cue.emit("loot")
					feedback.emit("Uzdrowienie", ICE)
				action = Action.FREE


func closest_enemy(radius: float, arc: float) -> Enemy:
	var best: Enemy
	var score := -1000.0
	for body: Enemy in get_tree().get_nodes_in_group("foes"):
		var diff := (
			body.global_position + Vector3.UP * 1.35 * body.avatar.scale.y - camera.global_position
		)
		var distance := diff.length()
		var aim := -camera.global_basis.z.dot(diff.normalized())
		if distance > radius or aim < arc or score >= aim * 3 - distance:
			continue
		var ray := PhysicsRayQueryParameters3D.create(
			camera.global_position, camera.global_position + diff, 1
		)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		best = body
		score = aim * 3 - distance
	return best


func _strike() -> void:
	var enemy := closest_enemy(weapon.reach, .6 if weapon.form == Gear.Form.SPEAR else .45)
	if enemy:
		var damage := roundi(profile.damage(weapon) * (1.78 if heavy else 1.0))
		var result := enemy.receive(damage, zone, heavy, weapon.form == Gear.Form.AXE)
		feedback.emit(result, AMBER if heavy else Color.WHITE)
		shake = .031 if heavy else .017


func defend(foe: Enemy, amount: int) -> void:
	if action == Action.EVADE and countdown > .067:
		feedback.emit("Unik", ICE)
		return
	var front := (
		not foe.crushing and -basis.z.dot(global_position.direction_to(foe.global_position)) > .16
	)
	if front and blocking and parry_left > 0 and stamina >= GUARD_COST:
		foe.stun(1.34)
		_spend(6)
		parry_left = 0
		shake = .028
		feedback.emit("Parada  ·  kontruj!", ICE)
		cue.emit("parry")
		return
	if front and blocking and zone == foe.direction and stamina >= GUARD_COST:
		_spend(GUARD_COST)
		shake = .022
		feedback.emit("Blok", ICE)
		cue.emit("block")
		return
	if blocking:
		_spend(GUARD_COST)
		if stamina <= 0:
			action = Action.STAGGER
			countdown = STAGGER_TIME
	elif action == Action.DRINK:
		action = Action.STAGGER
		countdown = STAGGER_TIME
	var taken := profile.take_damage(amount)
	hurt = 1.0
	shake = .068
	cue.emit("hurt")
	feedback.emit("−%d" % taken, RED)


func _pose(delta: float) -> void:
	var breathing := sin(elapsed * 1.86) * .009
	camera.position.y = 1.65 + sin(bob * 2) * .028 * moving + breathing + sin(elapsed * 92) * shake
	camera.rotation.z = cos(elapsed * 67) * shake * .54 + sin(bob) * .008 * moving
	var h := Vector3(.494, -.415, -.763)
	var rot := Vector3(-.69, .05, .058)
	var side := zone - 1
	var prepare := Vector3(.464 * side, -.226, -.657)
	var ready := Vector3(-.28, 0, -.52 * side)
	var follow := Vector3(-.34 * side, -.46, -.91)
	var finish := Vector3(-1.77, 0, 1.32 * side)
	if weapon.form == Gear.Form.SPEAR:
		rot.x = -1.03
		prepare.y = -.36
		follow = Vector3(.14, -.24, -1.33)
		finish = Vector3(-1.43, 0, .06)
	if action == Action.PREPARE:
		h = prepare
		rot = ready
	elif action == Action.SWING:
		var t := smoothstep(.12, 1.0, 1.0 - countdown / weapon.windup)
		h = prepare.lerp(follow, t)
		rot = ready.lerp(finish, t)
	elif action == Action.RECOVERY:
		h = follow.lerp(h, 1.0 - minf(1.0, countdown / weapon.recovery))
		rot = finish.lerp(rot, 1.0 - minf(1.0, countdown / weapon.recovery))
	elif action in [Action.STAGGER, Action.DRINK, Action.EVADE]:
		h.y -= .32
		rot.x -= .46
	elif blocking:
		h = Vector3(.327, -.216, -.62)
		rot = Vector3(-.55, 0, .97)
	var buckler := Vector3(-.518, -.526, -.638)
	if blocking:
		buckler = Vector3(-.238 + side * .086, -.275, -.693)
	var sway := Vector3(cos(bob) * .034 * moving, breathing + sin(bob * 2) * .022 * moving, 0)
	var blend := minf(1.0, delta * 22)
	sword.position = sword.position.lerp(h + sway, blend)
	sword.rotation = sword.rotation.lerp(rot, blend)
	shield.position = shield.position.lerp(buckler - sway, blend)
	shield.rotation = Vector3(-.23, -.32, .11)

class_name Enemy
extends CharacterBody3D

signal fallen(foe: Enemy)
signal hit_player(foe: Enemy, amount: int)
signal cue(sound: String)

enum State { IDLE, CHASE, WINDUP, RECOVER, STUN, DEAD }
var state := State.IDLE
var target: CharacterBody3D
var avatar := Sentinel.new()
var kind := ""
var title := ""
var hp := 0
var max_hp := 0
var power := 0
var guard := 0
var direction := 0
var pace := 0.0
var reach := 0.0
var windup := 0.0
var duration := 0.0
var remaining := 0.0
var cooldown := 0.0
var enraged := false
var crushing := false
var attack_count := 0
var follow_up := false
var feint := false
var aimed := Vector3.ZERO
var rng := RandomNumberGenerator.new()


func setup(player: CharacterBody3D, archetype: String, depth: int) -> void:
	target = player
	kind = archetype
	var spec: Dictionary = Depths.FOES[kind]
	title = spec.name
	max_hp = roundi(spec.hp * (1.0 + 0.086 * (depth - 1)))
	hp = max_hp
	power = spec.power + depth - 1
	pace = spec.pace
	windup = spec.tell
	reach = 2.32 * spec.size
	guard = rng.randi_range(0, 2)
	collision_layer = 4
	collision_mask = 7
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 2.1 * spec.size
	capsule.radius = .41 * spec.size
	shape.shape = capsule
	add_child(shape)
	shape.position.y = capsule.height * .5
	add_child(avatar)
	avatar.scale *= spec.size
	avatar.build(Color(spec.color), kind)
	add_to_group("foes")


func progress() -> float:
	return 1.0 - remaining / maxf(.001, duration)


func vulnerable() -> bool:
	return state == State.STUN or state == State.RECOVER


func _change(next: State, length := 0.0) -> void:
	state = next
	duration = length
	remaining = length


func stun(seconds: float) -> void:
	if state != State.DEAD:
		_change(State.STUN, seconds)
		cooldown = seconds + .21


func receive(damage: int, zone: int, heavy: bool, axe: bool) -> String:
	if state == State.DEAD:
		return ""
	if not vulnerable() and guard == zone and not heavy:
		guard = (guard + 1 + rng.randi_range(0, 1)) % 3
		cue.emit("block")
		return "Garda wroga"
	var counter := state == State.STUN
	var amount := roundi(damage * (1.58 if counter else 1.0))
	hp = maxi(0, hp - amount)
	avatar.flash = .12
	cue.emit("hit")
	if hp == 0:
		_change(State.DEAD, .86)
		collision_layer = 0
		collision_mask = 0
		remove_from_group("foes")
		fallen.emit(self)
	elif heavy and not counter and kind != "bell":
		stun(.87 if axe else .55)
	elif not vulnerable() and state != State.WINDUP:
		guard = zone
	return ("Riposta  " if counter else "") + str(amount)


func _begin_attack() -> void:
	attack_count += 1
	direction = rng.randi_range(0, 2)
	crushing = (kind == "warden" or kind == "bell") and attack_count % (2 if enraged else 3) == 0
	feint = kind == "knight" and attack_count % 3 == 2
	follow_up = kind == "hound" and attack_count % 3 == 1
	var length := windup * rng.randf_range(.91, 1.08)
	if crushing:
		direction = 1
		length += .48
	_change(State.WINDUP, length)
	cue.emit("bell" if crushing else "tell")


func _clear_path() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP, target.global_position + Vector3.UP, 1
	)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _pursue(facing: Vector3) -> Vector3:
	# Return through a doorway when a retreating player is behind its wall.
	if _clear_path():
		return facing
	var here := roundi(-position.z / Depths.ROOM_LENGTH)
	var there := roundi(-target.position.z / Depths.ROOM_LENGTH)
	var toward := Vector3(-position.x, 0, 0)
	if here != there:
		toward.z = -(here + signi(there - here) * .5) * Depths.ROOM_LENGTH - position.z
	elif absf(toward.x) < .45:
		return facing
	return toward.normalized()


func _physics_process(delta: float) -> void:
	remaining = maxf(0, remaining - delta)
	cooldown = maxf(0, cooldown - delta)
	if state == State.DEAD:
		avatar.position.y = -2.6 * pow(progress(), 2)
		avatar.rotation.x = -progress() * 1.3
		if remaining <= 0:
			queue_free()
		return
	var diff := target.global_position - global_position
	diff.y = 0
	var distance := diff.length()
	var facing := diff.normalized()
	if state != State.WINDUP or remaining > .27:
		rotation.y = atan2(facing.x, facing.z)
		aimed = facing
	if kind == "bell" and not enraged and hp <= max_hp * .5:
		enraged = true
		pace *= 1.4
		windup *= .74
		title = "Dzwonnik  ·  Furia"
		cue.emit("bell")
	var motion := Vector3.ZERO
	match state:
		State.IDLE:
			if distance < 9.35:
				_change(State.CHASE)
		State.CHASE:
			if distance > reach - .42 or not _clear_path():
				motion = _pursue(facing) * pace
			elif cooldown <= 0:
				_begin_attack()
		State.WINDUP:
			if feint and progress() > .38:
				feint = false
				direction = (direction + 1) % 3
				cue.emit("swing")
			if remaining <= 0:
				_change(State.RECOVER, .22 if follow_up else (.76 if not enraged else .51))
				if distance < reach + .17 and facing.dot(aimed) > .71 and _clear_path():
					hit_player.emit(self, roundi(power * 1.35) if crushing else power)
				else:
					cue.emit("swing")
		State.RECOVER, State.STUN:
			if remaining <= 0:
				guard = rng.randi_range(0, 2)
				cooldown = 0 if follow_up and state == State.RECOVER else rng.randf_range(.18, .48)
				_change(State.CHASE)
	velocity = motion - Vector3.UP * 2.0
	move_and_slide()
	var threat := smoothstep(.0, .56, progress()) if state == State.WINDUP else 0.0
	var swing := 1.0 - smoothstep(.04, .44, progress()) if state == State.RECOVER else 0.0
	avatar.animate(
		delta,
		motion.length(),
		direction if state == State.WINDUP else guard,
		threat,
		swing,
		state == State.STUN
	)

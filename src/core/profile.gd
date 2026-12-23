class_name Profile
extends RefCounted

const ITEMS: Array[Gear] = [
	preload("res://data/gear/dawn.tres"),
	preload("res://data/gear/cleaver.tres"),
	preload("res://data/gear/spire.tres"),
	preload("res://data/gear/leather.tres"),
	preload("res://data/gear/mail.tres"),
	preload("res://data/gear/plate.tres"),
	preload("res://data/gear/eye.tres"),
	preload("res://data/gear/ember.tres"),
	preload("res://data/gear/wind.tres"),
]
const MAX_HP := 100
const MAX_FLASKS := 3
const MAX_RANK := 6
const SLOT_NAMES := ["Broń", "Pancerz", "Talizman"]
const STARTING_GEAR := ["dawn", "cleaver", "spire", "leather", "eye"]

var equipped: Array[String] = ["dawn", "leather", "eye"]
var ranks: Dictionary = {}
var coins := 0
var hp := MAX_HP
var flasks := MAX_FLASKS
var cleared := 0
var sensitivity := 1.0
var volume := 0.8
var rng := RandomNumberGenerator.new()


func _init() -> void:
	for id in STARTING_GEAR:
		ranks[id] = 0


static func item(id: String) -> Gear:
	for gear in ITEMS:
		if gear.id == id:
			return gear
	return null


func worn(slot: int) -> Gear:
	return item(equipped[slot])


func equip(id: String) -> void:
	if ranks.has(id):
		equipped[item(id).slot] = id


func rank(gear: Gear) -> int:
	return ranks.get(String(gear.id), 0)


func damage(weapon: Gear) -> int:
	return roundi(weapon.damage * (1.0 + 0.14 * rank(weapon)))


func protection(armor: Gear) -> int:
	return armor.protection + 3 * rank(armor)


func charm_scale(charm: Gear) -> float:
	return 1.0 + 0.25 * rank(charm)


func max_stamina() -> float:
	var charm := worn(Gear.Slot.CHARM)
	return 100.0 + charm.stamina_bonus * charm_scale(charm)


func parry_window() -> float:
	var charm := worn(Gear.Slot.CHARM)
	return 0.165 + charm.parry_bonus * charm_scale(charm)


func take_damage(amount: int) -> int:
	var taken := maxi(1, roundi(amount * (1.0 - protection(worn(Gear.Slot.ARMOR)) / 100.0)))
	hp = maxi(0, hp - taken)
	return taken


func drink() -> bool:
	if hp == MAX_HP or flasks <= 0 or hp == 0:
		return false
	flasks -= 1
	hp = mini(MAX_HP, hp + 43)
	return true


func rest() -> void:
	hp = MAX_HP
	flasks = MAX_FLASKS


func rescue() -> int:
	var lost := ceili(coins * 0.3)
	coins -= lost
	rest()
	return lost


func bounty(depth: int) -> int:
	var charm := worn(Gear.Slot.CHARM)
	hp = mini(MAX_HP, hp + roundi(charm.life_drain * charm_scale(charm)))
	var gold := rng.randi_range(4, 8) + depth * 2
	coins += gold
	return gold


func claim(depth: int, streak := 0) -> String:
	# Prefer a meaningful find. Duplicates at an equal or lower rank turn into gold.
	cleared = maxi(cleared, depth)
	var tier := mini(MAX_RANK, depth + int(streak > 0 or rng.randf() < .23))
	var pool: Array[Gear] = []
	for gear in ITEMS:
		if ranks.get(String(gear.id), -1) < tier:
			pool.append(gear)
	var gold := 12 + depth * 5 + streak * 10
	if pool.is_empty():
		coins += gold * 2
		return "%d szt. złota" % (gold * 2)
	var drop := pool[rng.randi_range(0, pool.size() - 1)]
	ranks[String(drop.id)] = tier
	coins += gold
	return "%s +%d   ·   %d szt. złota" % [drop.title, tier, gold]


func upgrade_cost(gear: Gear) -> int:
	return 26 + 18 * rank(gear)


func upgrade(gear: Gear) -> bool:
	if not ranks.has(String(gear.id)) or rank(gear) >= MAX_RANK or coins < upgrade_cost(gear):
		return false
	coins -= upgrade_cost(gear)
	ranks[String(gear.id)] += 1
	return true


func describe(gear: Gear) -> String:
	match gear.slot:
		Gear.Slot.WEAPON:
			return "%d obrażeń   ·   %.1f m   ·   %d wytrz." % [damage(gear), gear.reach, gear.cost]
		Gear.Slot.ARMOR:
			return (
				"%d%% ochrony   ·   unik %d   ·   ruch %d%%"
				% [protection(gear), gear.dodge_cost, gear.speed * 100]
			)
		_:
			var scale := charm_scale(gear)
			if gear.life_drain:
				return "+%d zdrowia za pokonanie wroga" % roundi(gear.life_drain * scale)
			if gear.parry_bonus:
				return "+%d ms na parowanie" % roundi(gear.parry_bonus * scale * 1000)
			return "+%d do wytrzymałości" % roundi(gear.stamina_bonus * scale)


func serialize() -> Dictionary:
	return {
		"version": 1,
		"equipped": equipped,
		"ranks": ranks,
		"coins": coins,
		"hp": hp,
		"flasks": flasks,
		"cleared": cleared,
		"sensitivity": sensitivity,
		"volume": volume
	}


func restore(data: Dictionary) -> bool:
	if (
		data.get("version") != 1
		or not data.get("ranks") is Dictionary
		or not data.get("equipped") is Array
	):
		return false
	for id in data.ranks:
		if item(id) and _number(data.ranks[id]):
			ranks[id] = clampi(int(data.ranks[id]), 0, MAX_RANK)
	for id in data.equipped:
		if id is String:
			equip(id)
	coins = clampi(_read(data, "coins", 0), 0, 9999999)
	hp = clampi(_read(data, "hp", MAX_HP), 1, MAX_HP)
	flasks = clampi(_read(data, "flasks", MAX_FLASKS), 0, MAX_FLASKS)
	cleared = clampi(_read(data, "cleared", 0), 0, Depths.count())
	sensitivity = clampf(_read(data, "sensitivity", 1.0), 0.3, 2.5)
	volume = clampf(_read(data, "volume", 0.8), 0.0, 1.0)
	return true


static func _number(value: Variant) -> bool:
	return value is float or value is int


static func _read(data: Dictionary, key: String, fallback: float) -> float:
	return float(data[key]) if _number(data.get(key)) else fallback

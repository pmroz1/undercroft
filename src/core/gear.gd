class_name Gear
extends Resource

enum Slot { WEAPON, ARMOR, CHARM }
enum Form { SWORD, AXE, SPEAR }

@export var id: StringName
@export var title: String
@export var slot: Slot
@export var perk: String
@export var color := Color("bd955c")
@export_group("Weapon")
@export var form: Form
@export var damage := 0
@export var reach := 0.0
@export var cost := 0.0
@export var windup := 0.0
@export var recovery := 0.0
@export_group("Equipment modifiers")
@export var protection := 0
@export var speed := 1.0
@export var dodge_cost := 25.0
@export var parry_bonus := 0.0
@export var life_drain := 0
@export var stamina_bonus := 0.0

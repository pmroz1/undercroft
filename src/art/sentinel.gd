class_name Sentinel
extends Node3D

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const PLATE := Color("40465d")
const TRIM := Color("cd9d62")
const DARK := Color("171421")
var torso := Node3D.new()
var blade := Node3D.new()
var buckler := Node3D.new()
var feet: Array[Node3D] = []
var arms: Array[Node3D] = []
var phase := 0.0
var flash := 0.0
var pieces: Array[MeshInstance3D] = []


func build(cloth: Color, kind: String) -> void:
	add_child(torso)
	torso.add_child(blade)
	torso.add_child(buckler)
	var g := Geometry.new()
	var eyes := Geometry.new()
	var tint := Color("ff632b") if kind != "hound" else Color("47fef7")
	g.cone(Y * 1.22, .294, .388, .63, PLATE, 8)
	g.cone(Y * 1.098, .305, .366, .36, cloth, 8)
	g.cone(Y * .937, .415, .291, .42, cloth, 9)
	g.cone(Y * 1.069, .329, .335, .106, DARK)
	g.box(Vector3(0, 1.07, .327), Vector3(.152, .136, .047), TRIM)
	g.cone(Y * 1.54, .402, .26, .16, TRIM)
	g.cone(Y * 1.616, .274, .197, .167, DARK)
	g.cone(Y * 1.84, .221, .247, .328, PLATE, 10)
	g.cone(Y * 2.071, .25, .077, .155, PLATE, 10)
	g.cone(Y * 2.008, .262, .256, .052, TRIM, 10)
	g.box(Vector3(0, 1.879, .199), Vector3(.403, .087, .096), DARK)
	g.box(Vector3(0, 1.861, .261), Vector3(.05, .333, .057), TRIM)
	for s in [-1, 1]:
		eyes.box(Vector3(s * .105, 1.875, .251), Vector3(.127, .03, .021), tint, Basis(Z, .16 * s))
		g.bar(Vector3(.018 * s, 1.64, .261), Vector3(.231 * s, 1.82, .151), .055, PLATE)
		g.bar(Vector3(0, 1.24, .375), Vector3(.238 * s, 1.52, .31), .042, TRIM)
		for i in 2:
			var link := Geometry.new()
			link.cone(Vector3.ZERO, .109, .123, 1.0, PLATE if i else DARK, 7)
			link.cone(Y * .29, .134, .134, .12, TRIM, 7)
			arms.append(link.bake(torso, "Vambrace", 0, .18))
		g.cone(Vector3(.427 * s, 1.484, 0), .259, .178, .272, PLATE, 7)
		g.cone(Vector3(.427 * s, 1.376, 0), .278, .273, .058, TRIM, 7)
		var glove := Geometry.new()
		glove.box(Vector3.ZERO, Vector3(.197, .188, .181), DARK)
		glove.box(Z * .088, Vector3(.193, .124, .031), PLATE)
		glove.bake(blade if s == -1 else buckler, "Gauntlet")
		g.tri(
			Vector3(0, 1.57, -.27),
			Vector3(.35 * s, 1.53, -.147),
			Vector3(.63 * s, .31, -.456),
			cloth,
			-Z
		)
		g.tri(
			Vector3(0, 1.57, -.27), Vector3(.63 * s, .31, -.456), Vector3(0, .52, -.65), cloth, -Z
		)
		if kind in ["bell", "warden", "knight"]:
			g.cone(Vector3(.22 * s, 2.117, 0), .094, 0, .45, TRIM, 6, X * s * .132)
		var leg := Node3D.new()
		add_child(leg)
		leg.position = Vector3(s * .183, .924, s * .083)
		feet.append(leg)
		var boot := Geometry.new()
		boot.cone(-Y * .411, .124, .139, .784, PLATE)
		boot.box(Vector3(0, -.8, .061), Vector3(.262, .226, .416), DARK)
		boot.cone(-Y * .465, .151, .146, .069, TRIM)
		boot.box(Vector3(0, -.375, .107), Vector3(.208, .19, .127), PLATE)
		pieces.append(boot.bake(leg, "Sabatons", 0, .24))
	if kind == "bell":
		for i in 7:
			g.cone(Vector3(.292 * cos(i * .9), 2.16, .292 * sin(i * .9)), .074, 0, .48, TRIM, 5)
		eyes.arc(Vector3(0, 1.951, -.397), .64, .029, .03, 0, TAU, tint)
	pieces.append(g.bake(torso, "Guardian", 0, .33))
	eyes.bake(torso, "Soul", 3.1)
	Armory.weapon(
		blade, Gear.Form.AXE if kind in ["bell", "warden"] else Gear.Form.SWORD, tint, false
	)
	Armory.shield(buckler, cloth, false)


func animate(
	delta: float, pace: float, direction: int, threat: float, strike: float, stun: bool
) -> void:
	phase += delta * (3.3 + pace * 3)
	flash = maxf(0, flash - delta)
	for mesh in pieces:
		mesh.material_override.emission_enabled = flash > 0
		mesh.material_override.emission = Color("ac4733")
	for i in feet.size():
		feet[i].rotation.x = sin(phase + i * PI) * pace * .142
	var sway := sin(phase) * .021
	torso.position.y = sway
	torso.rotation.x = lerpf(torso.rotation.x, -.34 if stun else strike * .22, delta * 14.0)
	var side := direction - 1
	var guard := Vector3(-.53, 1.28, .512)
	var raised := Vector3(.44 * side - .29, 2.03 - absf(side) * .46, .53)
	blade.position = guard.lerp(raised, threat).lerp(Vector3(-side * .28, 1.27, 1.015), strike)
	blade.rotation = Vector3(.26 + threat * 0.19 + strike * 1.32, 0, .34 - side * threat * 1.19)
	buckler.position = Vector3(.62, 1.05 + sway, .54).lerp(
		Vector3(.24 * side + .12, 1.21, .651), .59 * (1.0 - threat)
	)
	buckler.rotation.y = .27
	_reach(0, -1, blade.position)
	_reach(2, 1, buckler.position)


func _reach(index: int, side: int, hand: Vector3) -> void:
	var shoulder := Vector3(.411 * side, 1.435, .025)
	var elbow := (shoulder + hand) * .5 + Vector3(.148 * side, -.179, -.05)
	for i in 2:
		var a := shoulder if i == 0 else elbow
		var b := elbow if i == 0 else hand
		var link := arms[index + i]
		link.position = (a + b) * .5
		link.basis = Basis(Quaternion(Y, a.direction_to(b))).scaled_local(
			Vector3(1, a.distance_to(b) + .083, 1)
		)

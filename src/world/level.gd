class_name Level
extends Node3D

const SNOW := Color("bdcfde")
const ROCK := Color("566074")
const DARK := Color("222434")
const OAK := Color("54332a")
const WOOD := Color("83503a")
const GOLD := Color("d3a05b")
const LIT := Color("ffac49")
const CYAN := Color("59f4f3")
const SPACING := Depths.ROOM_LENGTH
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

var depth := 0
var tint := CYAN
var points: Array[Dictionary] = []
var spawns: Array[Dictionary] = []
var start := Vector3.ZERO
var chest: Node3D
var solids := StaticBody3D.new()
var stone := Geometry.new()
var light := Geometry.new()
var rng := RandomNumberGenerator.new()
var fires: Array[OmniLight3D] = []
var elapsed := 0.0


func build(index: int) -> void:
	depth = index
	rng.seed = 477 + depth
	if depth:
		tint = Color(Depths.FLOORS[depth - 1].tint)
	Ambience.set_lighting(self, depth == 0, tint)
	add_child(solids)
	if depth == 0:
		_mountain_pass()
	else:
		_halls()
	stone.bake(self, "Architecture")
	light.bake(self, "Lanterns", 2.4)
	stone = null
	light = null


func _process(delta: float) -> void:
	elapsed += delta
	for i in fires.size():
		fires[i].light_energy = (
			3.65 + sin(elapsed * 8.2 + i) * 0.25 + cos(elapsed * 17.0 + i * 4) * 0.17
		)


func _solid(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	solids.add_child(shape)
	shape.position = at
	shape.rotation.y = yaw


func _point(id: String, title: String, at: Vector3, radius := 3.2) -> void:
	points.append({"id": id, "title": title, "at": at, "radius": radius})


func _shade(color: Color, strength := 0.12) -> Color:
	return color * rng.randf_range(1.0 - strength, 1.0 + strength)


func _mountain_pass() -> void:
	start = Vector3(0, 0.06, 8)
	stone.box(Vector3(0, -0.23, 0), Vector3(120, 0.4, 120), SNOW)
	_solid(Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	for side in [-1, 1]:
		_solid(Vector3(side * 10, 1, 0), Vector3(1, 4, 30))
		_solid(Vector3(0, 1, side * 12), Vector3(24, 5, 1))
		for i in 28:
			var a := rng.randf_range(-PI, PI)
			var r := rng.randf_range(33, 67)
			var p := Vector3(cos(a), 0, sin(a)) * r
			var h := rng.randf_range(8, 24)
			var w := rng.randf_range(7, 17)
			var lean := X * rng.randf_range(-4, 4)
			stone.cone(p + UP * (h * 0.49), w, 0, h, _shade(ROCK), 7, lean)
			stone.cone(
				p + UP * (h * 0.82) + lean * 0.65,
				w * 0.37,
				0,
				h * 0.36,
				_shade(SNOW),
				7,
				lean * 0.35
			)
		for j in 34:
			var p := Vector3(side * rng.randf_range(5, 25), 0, rng.randf_range(-24, 22))
			if absf(p.x) < 11 and absf(p.z) < 12:
				continue
			_pine(p, rng.randf_range(4, 12))
		for z in [-6.6, 8.8]:
			_pine(Vector3(side * 5.25, 0, z), 7.5 if z < 0 else 5.2)
		for z in [-10, 10]:
			_pine(Vector3(side * 8.1, 0, z), 8)
	for row in 34:
		for col in range(-5, 6):
			var p := Vector3((col + 0.5 * (row % 2)) * 0.85, -0.068, 10.5 - row * 0.59)
			if absf(p.x) > 2.3 and absf(p.z) > 2.2 and rng.randf() < 0.84:
				continue
			p.y += rng.randf_range(-0.02, 0.01)
			stone.box(
				p,
				Vector3(0.82, 0.15, 0.56),
				_shade(Color("808091"), 0.22),
				Basis(UP, rng.randf_range(-.033, .033))
			)
	for i in 215:
		var p := Vector3(rng.randf_range(-9.8, 9.8), 0, rng.randf_range(-11, 11))
		if absf(p.x) > 2.4 and absf(p.z) > 2.6:
			stone.cone(
				p, rng.randf_range(.24, .91), .08, rng.randf_range(.08, .38), _shade(SNOW, .05), 7
			)
	_house(Vector3(-5.4, 0, 0), 1.22, true)
	_house(Vector3(5.4, 0, 0), -1.22, false)
	_house(Vector3(-3.9, 0, 13), PI, false)
	_house(Vector3(4.1, 0, 13), PI, true)
	_point("rest", "Gospoda", Vector3(-4.75, 1.94, 0.25), 3.7)
	_point("forge", "Kuźnia", Vector3(4.75, 1.94, 0.25), 3.7)
	_arch(Vector3(0, 0, -6.8), true)
	_point("travel", "Brama Głębin", Vector3(0, 2.38, -6.2), 4.4)
	for side in [-1, 1]:
		_brazier(Vector3(side * 2.85, 0, 3.8))
		_brazier(Vector3(side * 2.8, 0, -4.55))
		_banner(Vector3(side * 3.77, 4.52, -5.85), Color("853538"))
		for i in 7:
			stone.box(
				Vector3(side * (4.15 + i * 1.13), 1.7, -8), Vector3(1.11, 3.4, 1.25), _shade(ROCK)
			)
			stone.box(Vector3(side * (4.15 + i * 1.13), 3.48, -8), Vector3(1.15, .18, 1.37), SNOW)
		_solid(Vector3(side * 6.7, 1.5, -8), Vector3(6, 3, 1.3))


func _pine(at: Vector3, h: float) -> void:
	stone.cone(at + UP * h * .28, h * .036, h * .022, h * .56, OAK)
	for layer in 5:
		var f := float(layer)
		var p := at + UP * (0.34 + f * .132) * h
		var r := h * (.219 - .029 * f)
		stone.cone(p, r, 0, .37 * h, _shade(Color("1d4147")), 9)
		stone.cone(p + UP * h * .04, r * .94, 0, .32 * h, _shade(SNOW), 9)
	if absf(at.x) < 10 and absf(at.z) < 12:
		_solid(at + UP, Vector3(1, 3, 1))


func _house(at: Vector3, yaw: float, inn: bool) -> void:
	stone.place(at, yaw)
	light.place(at, yaw)
	_solid(stone.transform * Vector3(0, 2, -3), Vector3(7, 5, 6.6), yaw)
	stone.box(Vector3(0, 2.55, -3), Vector3(7, 5.1, 6), Color("ad8765"))
	for row in 5:
		for col in 7:
			stone.box(
				Vector3(col - 3, 0.26 + row * .53, -3), Vector3(.986, .515, 6.23), _shade(ROCK)
			)
	for y in [0.18, 2.62, 2.98, 5.06]:
		stone.box(Vector3(0, y, -3), Vector3(7.36, .2, 6.55), OAK)
	for x in [-3.38, -1.17, 0, 1.17, 3.38]:
		stone.box(Vector3(x, 3.81, .15), Vector3(.19, 2.4, .21), OAK)
		if x != 0:
			stone.box(Vector3(x, 1.41, .2), Vector3(.2, 2.75, .28), OAK)
	for side in [-1, 1]:
		for z in [-5.9, -4.1, -2.1, -.2]:
			stone.box(Vector3(side * 3.53, 2.5, z), Vector3(.19, 5, .2), OAK)
			if z < -.3:
				light.box(Vector3(side * 3.535, 3.85, z + .72), Vector3(.06, 1.2, .72), LIT)
		stone.bar(Vector3(side * 1.24, 4.98, .17), Vector3(side * 3.34, 3.02, .17), .16, OAK)
		stone.bar(Vector3(side * .1, 5.07, .15), Vector3(side * 2.05, 6.46, .15), .14, OAK)
		var slope := Basis(Z, -side * .708)
		stone.box(Vector3(side * 1.99, 6.53, -3), Vector3(5.28, .29, 7.53), OAK, slope)
		stone.box(Vector3(side * 1.99, 6.76, -3), Vector3(5.28, .22, 7.52), SNOW, slope)
		for j in 11:
			stone.box(
				Vector3(side * 3.92, 4.95, -6.55 + j * .69), Vector3(.25, .36, .19), WOOD, slope
			)
		for y in [1.52, 3.94]:
			var x: float = side * 2.24
			stone.box(Vector3(x, y, .23), Vector3(1.32, 1.45, .16), OAK)
			light.box(Vector3(x, y, .319), Vector3(1.1, 1.24, .028), LIT)
			for offset in [-.19, .19]:
				stone.box(Vector3(x + offset, y, .35), Vector3(.057, 1.29, .07), OAK)
			stone.box(Vector3(x, y, .35), Vector3(1.12, .069, .07), OAK)
			stone.box(Vector3(x, y - .67, .38), Vector3(1.46, .1, .36), SNOW)
	stone.tri(Vector3(-3.5, 5, 0), Vector3(3.5, 5, 0), Vector3(0, 8.2, 0), Color("ac815b"), Z)
	stone.box(Vector3(0, 6.6, .09), Vector3(.21, 3.1, .2), OAK)
	stone.box(Vector3(2.4, 6.48, -3.6), Vector3(.78, 2.9, .86), ROCK)
	stone.box(Vector3(2.4, 7.96, -3.6), Vector3(.97, .22, 1.01), SNOW)
	stone.box(Vector3(0, 1.33, .16), Vector3(1.99, 2.66, .25), DARK)
	for j in 7:
		stone.box(Vector3((j - 3) * .233, 1.2, .32), Vector3(.228, 2.38, .13), _shade(WOOD))
	for y in [.31, 1.83, 2.19]:
		stone.box(Vector3(0, y, .41), Vector3(1.64, .11, .08), DARK)
	stone.box(Vector3(0, 2.83, .64), Vector3(3.13, .21, 1.63), OAK, Basis(X, .18))
	stone.box(Vector3(0, 2.98, .64), Vector3(3.15, .1, 1.64), SNOW, Basis(X, .18))
	stone.box(Vector3(.56, 1.07, .47), Vector3(.15, .16, .11), GOLD)
	for i in 3:
		stone.box(Vector3(0, .15 - i * .062, .66 + i * .28), Vector3(2.25, .18, .37), ROCK)
	Ambience.lamp(self, stone.transform * Vector3(0, 2.2, 1.67), LIT, 4.7, 5.4)
	if not inn:
		var p := Vector3(-2, .33, 1.08)
		stone.box(p, Vector3(1, .66, .68), OAK)
		stone.box(p + UP * .5, Vector3(.54, .42, .49), DARK)
		stone.box(p + UP * .77, Vector3(1.37, .19, .57), ROCK)
	else:
		for z in [1.17, 2.0]:
			var p := Vector3(2.7, .48, z)
			stone.cone(p, .44, .44, .96, WOOD, 12)
			for h in [-.34, .31]:
				stone.cone(p + UP * h, .45, .45, .1, DARK, 12)
	stone.place(Vector3.ZERO)
	light.place(Vector3.ZERO)


func _banner(p: Vector3, cloth: Color) -> void:
	stone.box(p, Vector3(1.62, .08, .09), GOLD)
	stone.box(p - UP * 1.14, Vector3(1.2, 2.25, .06), cloth)
	stone.tri(p + Vector3(-.6, -2.24, .03), p + Vector3(.6, -2.24, .03), p - UP * 2.83, cloth, Z)
	for side in [-1, 1]:
		stone.box(p + Vector3(.51 * side, -1.14, .04), Vector3(.044, 2.24, .022), GOLD)
		stone.bar(p + Vector3(0, -.48, .06), p + Vector3(side * .33, -1.16, .06), .056, GOLD)
		stone.bar(p + Vector3(0, -1.84, .06), p + Vector3(side * .33, -1.16, .06), .056, GOLD)
	stone.box(p + Vector3(0, -1.15, .055), Vector3(.054, 1.91, .039), GOLD)


func _arch(p: Vector3, open: bool) -> void:
	_solid(p + UP * 2.6, Vector3(8.7, 5.5, 1.4))
	for s in [-1, 1]:
		for j in 9:
			var col := p + Vector3(s * 2.55, .325 + j * .65, 0)
			stone.box(col, Vector3(1.25, .632, 1.63), _shade(ROCK))
			stone.box(col + X * s * 1.12 - UP * .48, Vector3(1.04, .635, 1.18), _shade(ROCK))
		for y in [.33, 3.32, 5.74]:
			var col := p + Vector3(s * 2.55, y, 0)
			stone.box(col, Vector3(1.52, .38, 1.92), DARK)
			stone.box(col + UP * .19, Vector3(1.55, .071, 1.95), GOLD)
		stone.cone(p + Vector3(s * 2.55, 6.73, 0), .96, 0, 1.88, DARK, 4)
		for y in [1.0, 1.75, 2.5, 4.04, 4.8]:
			var gem := p + Vector3(s * 2.55, y, .828)
			for side in [-1, 1]:
				light.bar(gem + UP * .24, gem + X * side * .133, .029, tint)
				light.bar(gem - UP * .24, gem + X * side * .133, .029, tint)
	var center := p + UP * 3.16
	for j in 15:
		var angle := PI * (j + .5) / 15
		var rot := Basis(Z, angle)
		stone.box(center + rot.x * 2.46, Vector3(1.14, .553, 1.54), _shade(ROCK), rot)
	stone.arc(center + Z * .8, 1.94, .17, .22, 0, PI, DARK)
	stone.arc(center + Z * .93, 1.94, .034, .04, 0, PI, tint)
	stone.arc(center + Z * .8, 2.91, .11, .22, 0, PI, GOLD)
	stone.box(center + Vector3(0, 2.49, .9), Vector3(.79, 1.26, .56), DARK, Basis(Z, PI / 4))
	light.box(center + Vector3(0, 2.51, 1.2), Vector3(.39, .39, .09), tint, Basis(Z, PI / 4))
	stone.box(p + UP * 2.69 - Z * .37, Vector3(4.51, 5.5, .36), DARK)
	for j in 3:
		stone.box(
			p + Vector3(0, j * .06, 1.63 - .48 * j), Vector3(4.43 - j * .22, .12, .55), _shade(ROCK)
		)
	if open:
		Ambience.rift(self, p + Z * .04, tint, 4.05, 5.22)
		for s in [-1, 1]:
			stone.box(p + Vector3(1.94 * s, 1.6, .8), Vector3(.16, 3.22, .21), DARK)
			light.box(p + Vector3(1.94 * s, 1.6, .92), Vector3(.032, 3.22, .04), tint)
	else:
		for i in range(-5, 6):
			stone.box(p + Vector3(i * .36, 2.3, .15), Vector3(.102, 5.2, .12), ROCK)
		for y in [.33, 2.21, 4.13]:
			stone.box(p + Vector3(0, y, .28), Vector3(4, .16, .17), DARK)


func _brazier(p: Vector3) -> void:
	_solid(p + UP * .65, Vector3(.66, 1.32, .66))
	stone.cone(p + UP * .45, .37, .22, .9, DARK)
	stone.cone(p + UP * .92, .28, .49, .36, ROCK)
	for y in [.14, .81, 1.1]:
		var radius := .39 if y < 1 else .53
		stone.cone(p + UP * y, radius, radius, .089, GOLD)
	light.cone(p + UP * 1.22, .4, .24, .34, LIT)
	for j in 9:
		var h := rng.randf_range(.18, .68)
		var off := Vector3(rng.randf_range(-.23, .23), 1.26 + h * .5, rng.randf_range(-.22, .22))
		light.cone(p + off, .142, 0, h, Color("ff7225") if j % 2 else Color("ffde70"), 5, X * .09)
	fires.append(Ambience.lamp(self, p + UP * 1.66, Color("ff943f"), 3.65, 5.15))
	Ambience.motes(self, p + UP * 1.34, Vector3(.21, .12, .19), LIT, 26, 1.13, 1.2, .034)


func _halls() -> void:
	start = Vector3(0, .06, 5.8)
	var rooms: Array = Depths.FLOORS[depth - 1].rooms
	var end := -(rooms.size() - 1) * SPACING
	var extent := Vector3(14, 1, rooms.size() * SPACING + 4)
	_solid(Vector3(0, -.5, end * .5), extent)
	stone.box(Vector3(0, -.49, end * .5), extent, DARK)
	stone.box(Vector3(0, 7.55, end * .5), extent, DARK)
	_solid(Vector3(0, 3, 9), Vector3(16, 7, 1))
	stone.box(Vector3(0, 3, 9), Vector3(16, 8, 1), ROCK)
	for s in [-1, 1]:
		_solid(Vector3(s * 6.5, 3, end * .5), Vector3(1, 8, extent.z))
		_solid(Vector3(s * 5, 3, end - 7), Vector3(4, 8, 1))
		stone.box(Vector3(s * 5, 3, end - 7), Vector3(4, 8, 1), ROCK)
	for i in rooms.size():
		var origin := Vector3(0, 0, -SPACING * i)
		_room(origin, i)
		Landmarks.dress(self, stone, light, origin, depth, i, tint, rng)
		var patrol: Array = rooms[i]
		for k in patrol.size():
			var offset := 0.0 if patrol.size() == 1 else (-1.6 if k == 0 else 1.6)
			spawns.append({"at": origin + Vector3(offset, 0, -1 - k * 1.6), "type": patrol[k]})
	_arch(Vector3(0, 0, end - 7), false)
	_point("return", "Powrót do miasta", Vector3(0, 1.81, 7.87), 2.95)
	Ambience.rift(self, Vector3(0, 0, 8.2), tint, 3.4, 4.28)
	var p := Vector3(0, 0, end - 4.5)
	_point("chest", "Relikwiarz", p + UP * 1.48, 3.15)
	_treasure(p)


func _room(o: Vector3, index: int) -> void:
	var tile := Color("525467").lerp(tint, .08)
	for row in 14:
		for x in range(-6, 6):
			stone.box(
				o + Vector3(x + .5, .012, row - 6.5), Vector3(.98, .04, .98), _shade(tile, .17)
			)
	for s in [-1, 1]:
		for row in 10:
			for z in range(-5, 5):
				var p := o + Vector3(6.38 * s, row * .74 + .36, z * 1.42 + .34 * (row % 2))
				stone.box(p, Vector3(.79, .715, 1.394), _shade(tile, .21))
		for z in [-4.6, 0.0, 4.6]:
			var p := o + Vector3(5.29 * s, 0, z)
			_solid(p + UP * 3, Vector3(1.32, 7, 1.32))
			stone.cone(p + UP * 3.5, .56, .45, 7, ROCK, 8)
			for y in [.3, .91, 4.5, 6.6]:
				stone.cone(p + UP * y, .71, .71, .32, DARK)
				stone.cone(p + UP * (y + .17), .68, .68, .054, GOLD)
			light.cone(p + UP * 4.32, .52, .52, .064, tint)
		for k in 38:
			var p := o + Vector3(s * rng.randf_range(3.5, 5.9), .09, rng.randf_range(-6.9, 6.9))
			stone.box(
				p,
				Vector3(rng.randf_range(.1, .48), rng.randf_range(.13, .41), .36),
				_shade(ROCK),
				Basis(UP, rng.randf() * PI)
			)
		_brazier(o + Vector3(3.96 * s, 0, -3.26))
		for j in 3:
			var p := o + Vector3(s * (5.2 - rng.randf()), 0, 2.4 + j * .44)
			var h := rng.randf_range(.87, 2.9)
			light.cone(p + UP * h * .5, .24, 0, h, tint, 5, -X * s * .32)
		Ambience.lamp(self, o + Vector3(s * 4.53, 2.4, 2.6), tint, 2.2, 5.9)
		if index > 0:
			var gate := o + Vector3(s * 4.34, 3.5, 7)
			_solid(gate, Vector3(3.52, 7, 1.08))
			stone.box(gate, Vector3(3.52, 7, 1.08), _shade(ROCK))
			_banner(
				gate + Vector3(-s * .36, 1.64, .62),
				Color("782f39") if depth % 2 else Color("363263")
			)
			for y in [.39, 3.5, 5.87]:
				stone.box(o + Vector3(s * 2.88, y, 7), Vector3(1, .38, 1.43), DARK)
	if index > 0:
		stone.arc(o + Vector3(0, 3.5, 7), 2.88, .75, 1.2, 0, PI, ROCK, 17)
		stone.arc(o + Vector3(0, 3.5, 7.62), 2.76, .065, .09, 0, PI, GOLD)
		stone.box(o + Vector3(0, 6.58, 7), Vector3(6, .99, 1), DARK)
	light.transform = Transform3D(Basis(X, -PI / 2), o + UP * .041)
	stone.transform = light.transform
	light.arc(Vector3.ZERO, 2.66, .031, .011, 0, TAU, tint, 40)
	stone.arc(Vector3.ZERO, 2.85, .062, .015, 0, TAU, GOLD, 40)
	light.place(Vector3.ZERO)
	stone.place(Vector3.ZERO)
	Ambience.lamp(self, o + UP * 4.7, Color("acc6f0"), 3.7, 9)
	Ambience.motes(self, o + UP, Vector3(4, .7, 5), tint, 52, .36, 5, .027)


func _treasure(p: Vector3) -> void:
	_solid(p + UP * .5, Vector3(1.95, 1.08, 1.12))
	chest = Node3D.new()
	add_child(chest)
	chest.position = p
	var case := Geometry.new()
	case.box(UP * .51, Vector3(1.84, .96, 1.02), OAK)
	for y in [.12, .72, .96]:
		case.box(UP * y, Vector3(1.92, .1, 1.09), GOLD)
	for s in [-1, 1]:
		case.box(Vector3(.66 * s, .56, 0), Vector3(.12, 1.06, 1.13), GOLD)
	case.box(Vector3(0, .65, .58), Vector3(.29, .29, .12), GOLD, Basis(Z, PI / 4))
	case.bake(chest, "Reliquary")
	Ambience.lamp(self, p + UP * 1.65, LIT, 2.8, 4.2)
	Ambience.motes(chest, UP * .99, Vector3(.69, .06, .36), LIT, 28, .69, 2, .041)

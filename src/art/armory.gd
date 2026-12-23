class_name Armory
extends RefCounted

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BRONZE := Color("bd8643")
const GOLD := Color("f5cd76")
const IRON := Color("384155")
const STEEL := Color("afc7d7")
const SILVER := Color("ecfaff")
const HIDE := Color("482a25")


static func weapon(parent: Node3D, form: Gear.Form, tint: Color, gloves: bool) -> void:
	var g := Geometry.new()
	var gems := Geometry.new()
	g.cone(Vector3.ZERO, .033, .031, .41, HIDE, 10)
	for i in 12:
		g.cone(
			Y * (i * .025 - .151), .035, .035, .01, BRONZE if i % 4 == 0 else Color("754739"), 10
		)
	g.cone(Y * (-.194), .028, .058, .068, BRONZE)
	g.cone(Y * (-.143), .056, .032, .042, GOLD)
	if gloves:
		g.box(Vector3(.047, -.019, -.017), Vector3(.138, .176, .141), HIDE, Basis(X, -.12))
		for j in 4:
			var p := Vector3(.009, .058 - j * .042, .036)
			g.box(p, Vector3(.112, .04, .081), IRON, Basis(Y, .21))
			g.box(p + Z * .038, Vector3(.091, .027, .02), STEEL.darkened(.24), Basis(Y, .21))
		g.bar(Vector3(-.052, .059, .067), Vector3(.091, -.04, .105), .059, IRON)
		g.bar(Vector3(.08, -.071, .0), Vector3(.32, -.37, .37), .173, IRON)
		g.cone(
			Vector3(.106, -.124, .085), .132, .115, .049, BRONZE, 10, Vector3.ZERO, Basis(X, -.97)
		)
	match form:
		Gear.Form.SWORD:
			for side in [-1, 1]:
				var p := Vector3(.176 * side, .209, 0)
				var q := Vector3(.257 * side, .15, 0)
				g.bar(Y * .172, p, .062, BRONZE, .065)
				g.bar(p, q, .064, BRONZE, .071)
				g.bar(Y * .195, p + Y * .018, .015, GOLD, .078)
				g.box(q, Vector3(.053, .072, .077), GOLD, Basis(Z, -side * .71))
			_blade(g, gems, .215, 1.255, .072, tint)
			g.box(Y * .193, Vector3(.141, .141, .098), BRONZE, Basis(Z, PI / 4))
			g.box(Y * .193 + Z * .049, Vector3(.096, .096, .018), IRON, Basis(Z, PI / 4))
			gems.box(Y * .193 + Z * .062, Vector3(.049, .049, .015), tint, Basis(Z, PI / 4))
		Gear.Form.SPEAR:
			g.cone(Y * .33, .028, .027, 1.481, HIDE, 10)
			for y in [.3, .77, .84, .97]:
				g.cone(Y * y, .037, .037, .052, GOLD, 10)
			g.cone(Y * .976, .047, .085, .133, BRONZE)
			_blade(g, gems, 1.02, 1.54, .088, tint)
		Gear.Form.AXE:
			g.cone(Y * .452, .035, .04, .7, HIDE)
			for y in [.21, .51, .55, .81]:
				g.cone(Y * y, .048, .048, .026, GOLD)
			g.box(Y * .72, Vector3(.212, .165, .128), IRON)
			for side in [-1, 1]:
				var a := Vector3(.06 * side, .785, 0)
				var b := Vector3(.279 * side, .913, 0)
				var c := Vector3(.293 * side, .576, 0)
				var d := Vector3(.056 * side, .651, 0)
				for s in [-1, 1]:
					var dz := Vector3(0, 0, .053 * s)
					g.quad(a + dz, b + dz * .46, c + dz * .46, d + dz, STEEL.darkened(.26), Z * s)
					g.quad(
						b + dz * .46,
						b + X * side * .051,
						c + X * side * .051,
						c + dz * .46,
						SILVER,
						Z * s
					)
					g.quad(a, b, b + dz * .46, a + dz, STEEL, Y)
					g.quad(d, c, c + dz * .46, d + dz, STEEL, -Y)
					gems.bar(a + dz * 1.1, (b + c) * .5 + dz * .68, .014, tint)
			g.box(Y * .73, Vector3(.112, .112, .152), BRONZE, Basis(Z, PI / 4))
	g.bake(parent, "ForgedSteel", 0.0, .38)
	gems.bake(parent, "Inlay", 1.3)


static func _blade(
	g: Geometry, gems: Geometry, start: float, end: float, w: float, tint: Color
) -> void:
	var p := Y * start
	var q := Y * lerpf(start, end, .79)
	var tip := Y * end
	for i in [-1, 1]:
		var edge := Vector3(i * w, 0, 0)
		for j in [-1, 1]:
			var face := Vector3(0, 0, j * .023)
			var a := p + edge * .72 + face * .52
			var b := q + edge * .48 + face * .36
			var color := STEEL if i == 1 else Color("7393af")
			g.quad(p + face, a, b, q + face * .77, color, face)
			g.quad(a, p + edge, q + edge * .68, b, SILVER, face)
			g.tri(q + face * .77, b, tip, color, face)
			g.tri(b, q + edge * .68, tip, SILVER, face)
	gems.bar(p + Z * .024 + Y * .03, q + Z * .018, .006, tint)
	for k in 3:
		var center := Y * lerpf(start, end, .106 + k * .097) + Z * .025
		for i in [-1, 1]:
			gems.bar(center - Y * .036, center + X * i * .019, .006, tint)
			gems.bar(center + Y * .036, center + X * i * .019, .006, tint)


static func shield(parent: Node3D, tint: Color, small: bool) -> void:
	var g := Geometry.new()
	var rot := Basis(X, PI / 2)
	var r := .33 if small else .42
	g.cone(Vector3.ZERO, r, r, .09, IRON, 12, Vector3.ZERO, rot)
	g.arc(Z * .054, r - .023, .041, .045, 0, TAU, BRONZE, 12)
	g.arc(Z * .05, r - .063, .009, .02, 0, TAU, GOLD, 24)
	g.cone(Z * .073, r * .39, r * .27, .074, BRONZE, 8, Vector3.ZERO, rot)
	g.cone(Z * .13, r * .26, 0, .092, tint, 8, Vector3.ZERO, rot)
	for i in 12:
		var a := TAU * i / 12
		var axis := Vector3(cos(a), sin(a), 0)
		g.box(axis * (r - .024) + Z * .083, Vector3(.023, .023, .02), GOLD, Basis(Z, a))
		if i % 3 == 0:
			g.bar(axis * .076 + Z * .067, axis * (r - .072) + Z * .067, .026, BRONZE)
	g.bake(parent, "Buckler", 0, .27)

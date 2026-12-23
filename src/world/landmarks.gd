class_name Landmarks
extends RefCounted

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BRASS := Color("bd874b")
const BASE := Color("242738")
const BLOCK := Color("464454")
const PALE := Color("d2c8a9")


# Decorative pieces stay along the walls or above the play space.
static func dress(
	parent: Node3D,
	stone: Geometry,
	glow: Geometry,
	o: Vector3,
	depth: int,
	index: int,
	tint: Color,
	rng: RandomNumberGenerator
) -> void:
	for z in [-4.6, 0.0, 4.6]:
		var apex := o + Vector3(0, 4.86, z)
		for s in [-1, 1]:
			var foot: Vector3 = apex + X * 5.31 * s
			stone.bar(foot, apex + Vector3(3.43 * s, 1.56, 0), .48, BLOCK)
			stone.bar(apex + Vector3(3.43 * s, 1.56, 0), apex + Y * 2.08, .46, BLOCK)
			stone.box(foot, Vector3(1.34, .33, 1.36), BASE)
			stone.box(foot + Y * .23, Vector3(1.47, .15, 1.42), BRASS)
		stone.box(apex + Y * 1.83, Vector3(.66, .62, .65), BASE, Basis(Z, PI / 4))
		glow.box(apex + Y * 1.81, Vector3(.35, .38, .72), tint, Basis(Z, PI / 4))
	for s in [-1, 1]:
		for z in [-2.3, 2.3]:
			var niche := o + Vector3(s * 5.87, 2.98, z)
			var yaw := Basis(Y, -s * PI / 2)
			stone.box(niche, Vector3(.44, 5.63, 3.01), BASE)
			stone.box(niche, Vector3(.47, 3.68, 1.75), BLOCK)
			for k in range(-2, 3):
				var r := Vector3(-s * .27, .2, .3 * k)
				glow.box(niche + r, Vector3(.04, 3.27 - absf(k) * .29, .21), tint.darkened(.45))
			for j in 3:
				stone.box(
					niche + Vector3(-s * .32, .7 * j - .58, 0), Vector3(.12, .06, 2.74), BRASS
				)
			for k in [-1, 1]:
				stone.box(niche + Z * k * 1.36, Vector3(.63, 5.86, .22), BLOCK)
			stone.box(
				niche + Vector3(-.34 * s, .14, 0),
				Vector3(.092, 1.22, 1.22),
				BRASS,
				yaw * Basis(Z, .785)
			)
			stone.box(
				niche + Vector3(-.41 * s, .14, 0),
				Vector3(.092, 1.09, 1.09),
				BASE,
				yaw * Basis(Z, .785)
			)
			glow.box(
				niche + Vector3(-.48 * s, .14, 0),
				Vector3(.092, .42, .42),
				tint,
				yaw * Basis(Z, .785)
			)
			match depth:
				1:
					_tomb(stone, glow, niche - Y * 2.98 - X * s * .43)
				2:
					for k in 9:
						var p := (
							niche + Vector3(rng.randf_range(-1, 1), 3.7, rng.randf_range(-1.5, 1.5))
						)
						var h := rng.randf_range(1.5, 5)
						stone.cone(p - Y * h * .5, 0, .37, h, Color("98c5df"), 5)
				3:
					glow.box(niche - Y * 2.91, Vector3(1.8, .051, 3.8), Color("ff7327"))
					Ambience.motes(
						parent, niche - Y * 2.86, Vector3(.87, .054, 1.84), tint, 42, 1.12, 3, .037
					)
				4:
					_tree(stone, glow, niche - Y * 2.98 - X * s * .71, rng, tint)
				5:
					for i in 3:
						_chain(
							stone,
							niche + Vector3(-.64 * s, .81, (i - 1) * .84),
							rng.randi_range(10, 17)
						)
	var anchor := o + Vector3(0, 6.52, -2.62)
	if depth == 5:
		_bell(stone, glow, anchor, tint)
	else:
		_chain(stone, anchor + Y * .46, 6)
		_chandelier(stone, glow, anchor - Y * 1.06, 5 + index)
	# Inlaid dials with a different number of spokes on each floor.
	var center := o + Y * .046
	for j in (depth + 3) * 2:
		var b := Basis(Y, TAU * j / ((depth + 3) * 2))
		var p := center + b.x * 2.85
		stone.box(p, Vector3(.31, .014, .31), BRASS, b * Basis(Y, PI / 4))
		glow.box(p + Y * .009, Vector3(.18, .013, .18), tint, b * Basis(Y, PI / 4))
		stone.box(p - b.x * .48, Vector3(.47, .021, .047), BRASS, b)


static func _tomb(stone: Geometry, glow: Geometry, p: Vector3) -> void:
	stone.box(p + Y * .42, Vector3(1.34, .78, 2.63), BASE)
	stone.box(p + Y * .87, Vector3(1.46, .16, 2.87), BLOCK)
	for j in 5:
		var h := .17 + float(j % 3) * .07
		var place := p + Vector3(.15 * cos(j * 2.1), .98 + h * .5, .34 * (j - 2))
		stone.cone(place, .064, .064, h, PALE)
		glow.cone(place + Y * (h * .5 + .09), .053, 0, .18, Color("ffb448"), 5)


static func _tree(
	stone: Geometry, glow: Geometry, p: Vector3, rng: RandomNumberGenerator, tint: Color
) -> void:
	stone.cone(p + Y * 1.64, .34, .11, 3.27, BASE, 7, Z * .42)
	for j in 8:
		var start := p + Vector3(0, 1.26 + j * .26, .16)
		var end := (
			start
			+ Vector3(
				rng.randf_range(-1.48, 1.48),
				rng.randf_range(.62, 2.41),
				rng.randf_range(-1.41, 1.41)
			)
		)
		var branch := start.lerp(end, .53) - Y * .33
		stone.bar(start, branch, .146, BASE)
		stone.bar(branch, end, .084, BASE)
		glow.cone(end, .14, 0, .34, tint, 5)
		glow.cone(end - Y * .34, 0, .14, .34, tint, 5)


static func _chain(stone: Geometry, top: Vector3, links: int) -> void:
	for j in links:
		var p := top - Y * j * .24
		var rot := Basis(Y, (j % 2) * PI * .5)
		for s in [-1, 1]:
			stone.box(p + rot.x * .094 * s, Vector3(.042, .32, .045), BASE, rot)
			stone.box(p + Y * .14 * s, Vector3(.211, .046, .048), BRASS, rot)


static func _chandelier(stone: Geometry, glow: Geometry, at: Vector3, candles: int) -> void:
	for j in candles:
		var b := Basis(Y, TAU * j / candles)
		var end := at + b.x * 1.24
		stone.bar(at, end, .087, BRASS)
		stone.bar(at + Y * .53, end, .038, BASE)
		stone.cone(end, .11, .21, .23, BRASS)
		glow.cone(end + Y * .25, .145, 0, .39, Color("ffad47"))


static func _bell(stone: Geometry, glow: Geometry, at: Vector3, tint: Color) -> void:
	stone.cone(at, .39, .39, 1.3, BASE)
	stone.cone(at - Y * .61, .96, .58, 1.23, BRASS, 16)
	stone.cone(at - Y * 1.48, 1.37, .93, .52, BRASS, 16)
	glow.cone(at - Y * 1.61, 1.32, 1.28, .076, tint, 16)
	stone.cone(at - Y * 1.89, .16, .17, .89, BASE)
	stone.cone(at - Y * 2.28, .23, .26, .31, BRASS)

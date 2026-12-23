class_name ExpeditionHUD
extends Control

const GOLD := Color("efd39a")
const PAPER := Color("fff3dc")
const INK := Color("07101b")
const MINT := Color("6cf6d6")
const RED := Color("ff715b")
const MUTED := Color("c2cbd8")
const ZONES := ["Lewa", "Góra", "Prawa"]
var serif := SystemFont.new()
var sans := SystemFont.new()
var player: Explorer
var level: Level
var profile: Profile
var focus: Dictionary = {}
var enemy: Enemy
var notice := ""
var notice_for := 0.0
var floating := ""
var float_color := PAPER
var float_for := 0.0
var vignette := GradientTexture2D.new()
var _threats: Array[Enemy] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	serif.font_names = PackedStringArray(["Constantia", "Georgia", "DejaVu Serif"])
	sans.font_names = PackedStringArray(["Segoe UI", "Inter", "DejaVu Sans"])
	sans.font_weight = 600
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color.WHITE])
	gradient.offsets = PackedFloat32Array([0, .56, 1.05])
	vignette.gradient = gradient
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(.5, .5)
	vignette.fill_to = Vector2(1, 1)
	vignette.width = 512
	vignette.height = 512


func toast(message: String, seconds := 3.3) -> void:
	notice = message
	notice_for = seconds


func combat_text(message: String, color: Color) -> void:
	floating = message
	float_color = color
	float_for = .8


func _process(delta: float) -> void:
	if not is_instance_valid(level) or not player or not visible:
		return
	_threats.clear()
	notice_for = maxf(0, notice_for - delta)
	float_for = maxf(0, float_for - delta)
	enemy = player.locked if is_instance_valid(player.locked) else player.closest_enemy(9.4, .48)
	for other: Enemy in get_tree().get_nodes_in_group("foes"):
		if other != enemy and other.state == Enemy.State.WINDUP:
			_threats.append(other)
	focus = {}
	var distance := INF
	for point in level.points:
		var diff: Vector3 = point.at - player.camera.global_position
		var d := diff.length()
		if (
			d < point.radius
			and d < distance
			and -player.camera.global_basis.z.dot(diff.normalized()) > .27
		):
			focus = point
			distance = d
	queue_redraw()


func _text(
	at: Vector2, value: String, pixels: int, color := PAPER, fancy := false, centered := true
) -> void:
	var font: Font = serif if fancy else sans
	var p := at
	if centered:
		p.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x * .5
	p = p.round()
	draw_string_outline(
		font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 5, Color(INK, .66 * color.a)
	)
	draw_string(font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _diamond(p: Vector2, r: float, color: Color, fill := false) -> void:
	var d := PackedVector2Array(
		[
			p + Vector2.UP * r,
			p + Vector2.RIGHT * r,
			p + Vector2.DOWN * r,
			p + Vector2.LEFT * r,
			p + Vector2.UP * r
		]
	)
	if fill:
		draw_colored_polygon(d, color)
	else:
		draw_polyline(d, color, 1.7, true)


func _flourish(p: Vector2, w: float) -> void:
	_diamond(p, 5, GOLD, true)
	for s in [-1, 1]:
		draw_line(p + Vector2(12 * s, 0), p + Vector2(w * s, 0), Color(GOLD, .79), 1.2, true)
		_diamond(p + Vector2(w * s, 0), 2.6, GOLD, true)


func _draw() -> void:
	if not is_instance_valid(level) or not profile:
		return
	var mid := size * .5
	var rect := Rect2(Vector2.ZERO, size)
	draw_texture_rect(vignette, rect, false, Color(INK, .75))
	if player.hurt > 0:
		draw_texture_rect(vignette, rect, false, Color(.9, .05, .028, player.hurt))
	var town := level.depth == 0
	if not is_instance_valid(enemy):
		var eyebrow := (
			"P R Z Y S T A Ń"
			if town
			else "P I Ę T R O    %02d    /    %02d" % [level.depth, Depths.count()]
		)
		_text(Vector2(mid.x, 41), eyebrow, 15, GOLD)
		_text(Vector2(mid.x, 82), Depths.title(level.depth), 38, PAPER, true)
		_flourish(Vector2(mid.x, 101), 118)
		if not town:
			var left := get_tree().get_nodes_in_group("foes").size()
			_text(
				Vector2(mid.x, 136),
				"Pozostało wrogów  ·  %d" % left if left else "Otwórz relikwiarz",
				21
			)
	else:
		_foe(mid)
	for point in level.points:
		if player.camera.is_position_behind(point.at):
			continue
		var p := player.camera.unproject_position(point.at)
		if not rect.grow(-52).has_point(p) or focus == point:
			continue
		if is_instance_valid(enemy):
			continue
		var color := MINT if point.id == "travel" else GOLD
		_diamond(p, 10, INK, true)
		_diamond(p, 11, color)
		_diamond(p, 4, color, true)
		_text(p - Vector2(0, 23), point.title, 23, PAPER, true)
	_stats()
	_satchel()
	draw_circle(mid, 4, Color(INK, .84))
	draw_circle(mid, 2.4, PAPER)
	if is_instance_valid(enemy):
		_reticle(mid)
	for foe in _threats:
		if not is_instance_valid(foe):
			continue
		var local := player.to_local(foe.global_position)
		var pin := mid + Vector2(local.x, local.z).normalized() * 146.0
		_diamond(pin, 17, INK, true)
		_diamond(pin, 17, RED)
		_text(pin + Vector2(0, 7), "!" if foe.crushing else str(foe.direction + 1), 19, RED)
		draw_arc(pin, 24, -PI * .5, -PI * .5 + TAU * foe.progress(), 24, RED, 3, true)
	if player.action == Explorer.Action.PREPARE:
		draw_arc(
			mid,
			26,
			-PI / 2,
			-PI / 2 + TAU * minf(1, player.charge / Explorer.HEAVY_TIME),
			34,
			_charge_color(),
			3,
			true
		)
	elif player.action == Explorer.Action.DRINK:
		draw_arc(
			mid, 26, -PI / 2, -PI / 2 + TAU * (1.0 - player.countdown / .69), 34, MINT, 3, true
		)
	if float_for > 0:
		_text(
			mid + Vector2(0, -99 - 27 * (1 - float_for)),
			floating,
			29,
			Color(float_color, minf(1, float_for * 4)),
			true
		)
	if not focus.is_empty():
		var p := Vector2(mid.x, size.y - 169)
		var prompt: String = {
			"return": "Wróć do miasta",
			"chest": "Otwórz relikwiarz",
			"travel": "Wybierz piętro",
			"forge": "Ulepsz sprzęt",
			"rest": "Odpocznij"
		}[focus.id]
		var w := sans.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 118
		draw_rect(Rect2(p - Vector2(w * .5, 34), Vector2(w, 60)), Color(INK, .85))
		_key(p + Vector2(-w * .5 + 39, -5), "E")
		_text(p + Vector2(19, 4), prompt, 24)
	if notice_for > 0:
		_text(Vector2(mid.x, size.y - 121), notice, 24, Color(GOLD, minf(1, notice_for * 3)))
	var hint := "WASD   Ruch      ·      E   Użyj      ·      H   Pomoc"
	if not town:
		hint = "Q   Namierz      ·      1 / 2 / 3   Kierunek      ·      H   Walka"
	_text(Vector2(mid.x, size.y - 38), hint, 18, MUTED)


func _charge_color() -> Color:
	return GOLD if player.charge < Explorer.HEAVY_TIME else Color("ff9258")


func _key(p: Vector2, label: String, w := 35.0) -> void:
	var r := Rect2(p - Vector2(w / 2, 16), Vector2(w, 32))
	draw_rect(r, Color(INK, .85))
	draw_rect(r, Color(GOLD, .8), false, 1.4)
	_text(p + Vector2(0, 7), label, 18, GOLD)


func _bar(p: Vector2, w: float, h: float, fraction: float, color: Color) -> void:
	var points := PackedVector2Array(
		[p, p + Vector2(w, 0), p + Vector2(w - h * .55, h), p + Vector2(0, h), p]
	)
	draw_colored_polygon(points, Color(INK, .93))
	var x := (w - 6) * clampf(fraction, 0, 1)
	draw_rect(Rect2(p + Vector2(3, 3), Vector2(maxf(0, x - h * .37), h - 6)), color)
	draw_line(p + Vector2(4, 4), p + Vector2(maxf(4, x - h * .37), 4), Color(PAPER, .47), 1.3)
	draw_polyline(points, Color(GOLD, .85), 1.45, true)


func _stats() -> void:
	var p := Vector2(92, size.y - 84)
	_bar(p + Vector2(27, -19), 308, 21, float(profile.hp) / Profile.MAX_HP, Color("c14a42"))
	_bar(p + Vector2(28, 10), 258, 16, player.stamina / profile.max_stamina(), Color("47ae96"))
	_text(p + Vector2(55, -31), player.weapon.title, 24, PAPER, true, false)
	_text(p + Vector2(310, -30), str(profile.hp), 19, PAPER)
	_diamond(p, 51, INK, true)
	_diamond(p, 51, GOLD)
	_diamond(p, 43, Color(GOLD, .44))
	# Three strokes form the bell emblem.
	draw_arc(p + Vector2(0, -4), 11, PI, TAU, 24, GOLD, 2.8, true)
	for s in [-1, 1]:
		draw_line(p + Vector2(11 * s, -4), p + Vector2(15 * s, 11), GOLD, 2.6, true)
	draw_line(p + Vector2(-17, 11), p + Vector2(17, 11), GOLD, 2.8, true)
	_diamond(p + Vector2(0, -20), 3, GOLD, true)
	draw_circle(p + Vector2(0, 16), 3, GOLD)


func _satchel() -> void:
	var p := size - Vector2(204, 88)
	_key(p + Vector2(-56, 24), "F")
	_diamond(p, 35, INK, true)
	_diamond(p, 35, GOLD)
	draw_circle(p + Vector2.DOWN * 4, 11, Color("c74e46") if profile.flasks else Color("594a44"))
	draw_arc(p + Vector2.DOWN * 4, 11, 0, TAU, 24, GOLD, 1.5, true)
	draw_rect(Rect2(p - Vector2(4, 14), Vector2(8, 9)), GOLD)
	draw_line(p - Vector2(7, 14), p + Vector2(7, -14), GOLD, 3)
	_text(p + Vector2(32, 34), str(profile.flasks), 23)
	_key(p + Vector2(100, 24), "Tab", 51)
	_text(p + Vector2(100, -12), "Sprzęt", 20)
	var count := str(profile.coins)
	_text(Vector2(size.x - 83, 59), count, 23, PAPER)
	_diamond(Vector2(size.x - 49, 51), 10, GOLD)
	_diamond(Vector2(size.x - 49, 51), 5, GOLD, true)


func _foe(mid: Vector2) -> void:
	_text(Vector2(mid.x, 54), enemy.title, 33, PAPER, true)
	var p := Vector2(mid.x, 79)
	_bar(p - Vector2(218, 8), 436, 16, float(enemy.hp) / enemy.max_hp, Color("bd4a3e"))
	_diamond(p + Vector2(-221, 0), 7, GOLD, true)
	_diamond(p + Vector2(221, 0), 7, GOLD, true)
	var hint: String = "Garda   ·   " + ZONES[enemy.guard]
	var color := GOLD
	if enemy.state == Enemy.State.WINDUP:
		hint = (
			"NIE DO ZABLOKOWANIA   ·   Spacja"
			if enemy.crushing
			else "Cios   ·   " + ZONES[enemy.direction]
		)
		color = RED
	elif enemy.vulnerable():
		hint = "Riposta!" if enemy.state == Enemy.State.STUN else "Odsłonięty"
		color = MINT
	_text(p + Vector2(0, 42), hint, 22, color)
	if is_instance_valid(player.locked):
		_diamond(p - Vector2(0, 64), 6, MINT, true)


func _reticle(mid: Vector2) -> void:
	for i in 3:
		var a := PI + i * PI * .5
		var axis := Vector2.from_angle(a)
		var p := mid + axis * 56
		var selected := player.zone == i
		var warning := enemy.state == Enemy.State.WINDUP and enemy.direction == i
		var guarded := not enemy.vulnerable() and enemy.guard == i
		_diamond(p, 13, Color(INK, .86), true)
		_diamond(p, 13, RED if warning else (GOLD if guarded else MUTED))
		_text(
			p + Vector2(0, 6),
			"!" if warning and enemy.crushing else str(i + 1),
			16,
			RED if warning else PAPER
		)
		if selected:
			draw_arc(mid, 36, a - .36, a + .36, 12, INK, 7, true)
			draw_arc(mid, 36, a - .36, a + .36, 12, MINT, 4, true)
		if guarded:
			draw_arc(mid, 77, a - .24, a + .24, 12, GOLD, 3, true)
		if warning:
			draw_arc(mid, 87, a - .49, a + .49, 18, INK, 8, true)
			draw_arc(mid, 87, a - .49, a - .49 + .98 * enemy.progress(), 18, RED, 6, true)
			_diamond(mid + axis * 100, 6, RED, true)

class_name ExpeditionMenus
extends Control

signal selected(id: String)
const INK := Color("0d1722")
const PAPER := Color("faedd4")
const MUTED := Color("b8c6ce")
const GOLD := Color("e6c287")
const TEAL := Color("81e5d1")
var page := ""
var data: Profile
var serif: Font
var sans: Font
var stack: VBoxContainer


func _ready() -> void:
	hide()


func open(id: String, message := "") -> void:
	page = id
	for node in get_children():
		remove_child(node)
		node.queue_free()
	show()
	var dim := ColorRect.new()
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(.009, .025, .048, .73)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	center.add_child(frame)
	var style := _panel(INK, Color(GOLD, .77), 34, 24)
	style.shadow_size = 24
	style.shadow_color = Color(0, 0, 0, .49)
	frame.add_theme_stylebox_override("panel", style)
	stack = VBoxContainer.new()
	stack.custom_minimum_size.x = 796 if id in ["inventory", "forge", "help"] else 596
	stack.add_theme_constant_override("separation", 10)
	frame.add_child(stack)
	match id:
		"travel":
			_title("B R A M A    G Ł Ę B I N", "Wybierz piętro")
			for i in Depths.count():
				var unlocked := i <= data.cleared
				var status := (
					"Zdobyte" if i < data.cleared else ("Odkryj" if unlocked else "Zamknięte")
				)
				_button(
					stack,
					"%02d     %s      ·      %s" % [i + 1, Depths.title(i + 1), status],
					"go_" + str(i + 1),
					not unlocked,
					i == data.cleared
				)
			_button(stack, "Wróć", "close")
		"inventory", "forge":
			_equipment(id == "forge", message)
		"help":
			_help()
		"pause":
			_title("D Z W O N    G Ł Ę B I N", "Pauza")
			_button(stack, "Wznów wyprawę", "close", false, true)
			_button(stack, "Sterowanie i walka", "help")
			_button(stack, "Ekwipunek", "inventory")
			_slider(
				"Czułość myszy", .3, 2.5, data.sensitivity, func(v: float): data.sensitivity = v
			)
			_slider("Głośność", 0.0, 1.0, data.volume, func(v: float): data.volume = v)
			_button(stack, "Pełny ekran   ·   F11", "fullscreen")
			_button(stack, "Zapisz i wyjdź do pulpitu", "quit")
			_label(stack, "Po uruchomieniu wrócisz do miasta.", 18, MUTED)
		"clear", "victory":
			var victory := id == "victory"
			_title(
				"S E R C E    D Z W O N N I C Y" if victory else "R E L I K W I A R Z",
				"Dzwon znów rozbrzmiewa" if victory else "Piętro zdobyte"
			)
			_label(stack, message, 24, TEAL)
			if victory:
				_label(
					stack, "Mgła ustępuje. W dolinie słychać odpowiedź pięciu dzwonów.", 19, PAPER
				)
				_label(stack, "Możesz wracać do lochów po kolejne skarby.", 19, MUTED)
			else:
				_label(
					stack,
					"Zdrowie   %d / 100       ·       Mikstury   %d / 3" % [data.hp, data.flasks],
					20,
					PAPER
				)
				_label(
					stack, "Bez powrotu do miasta następna skrzynia da łup o rangę wyższy", 18, GOLD
				)
				_label(
					stack, "i dodatkowe złoto. Zdrowie i zapas mikstur nie odnowią się.", 18, MUTED
				)
				_button(stack, "Zejdź piętro niżej", "descend", false, true)
			_button(stack, "Wróć do Kamiennej Przełęczy", "town", false, victory)
		"dead":
			_title("K O N I E C    W Y P R A W Y", "Mgła cię pochłonęła")
			_label(stack, message, 21, PAPER)
			_label(stack, "Zachowujesz sprzęt i odblokowane przejścia.", 19, MUTED)
			_button(stack, "Obudź się w gospodzie", "revive", false, true)
		"rest":
			_title("G O S P O D A    P O D    D Z W O N E M", "Świt na przełęczy")
			_label(stack, "Ogień przygasa. Karczmarka napełnia ostatnią fiolkę.", 21, PAPER)
			_label(stack, "100 / 100 zdrowia      ·      3 / 3 mikstury", 22, TEAL)
			_button(stack, "Wstań i ruszaj dalej", "close", false, true)


func _panel(bg: Color, edge: Color, x: int, y: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_border_width_all(1)
	style.border_color = edge
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	return style


func _label(
	parent: Control, value: String, px: int, color: Color, fancy := false, left := false
) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", serif if fancy else sans)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _title(overline: String, title: String) -> void:
	_label(stack, overline, 15, GOLD)
	_label(stack, title, 40, PAPER, true)
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Color(GOLD, .46)
	stack.add_child(line)


func _button(
	parent: Control, title: String, id: String, disabled := false, gold := false
) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size.y = 43
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = disabled
	b.add_theme_font_override("font", sans)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", GOLD if gold else PAPER)
	b.add_theme_color_override("font_disabled_color", Color("81909b"))
	b.add_theme_stylebox_override(
		"normal",
		_panel(
			Color("273339") if gold else Color("152533"), GOLD if gold else Color("354957"), 14, 6
		)
	)
	b.add_theme_stylebox_override("hover", _panel(Color("344856"), GOLD, 14, 6))
	b.add_theme_stylebox_override("pressed", _panel(Color("436267"), TEAL, 14, 6))
	b.add_theme_stylebox_override("disabled", _panel(Color("111c27"), Color("273543"), 14, 6))
	b.pressed.connect(func(): selected.emit(id))
	parent.add_child(b)
	return b


func _slider(title: String, min_val: float, max_val: float, value: float, change: Callable) -> void:
	var row := HBoxContainer.new()
	stack.add_child(row)
	_label(row, title, 20, PAPER, false, true).custom_minimum_size.x = 224
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = .05
	slider.value = value
	slider.value_changed.connect(change)
	row.add_child(slider)


func _equipment(forge: bool, message: String) -> void:
	_title(
		"K U Ź N I A" if forge else "W Y P O S A Ż E N I E",
		"Przekuj sprzęt" if forge else "Ekwipunek"
	)
	var status := (
		"Złoto   %d      ·      Zdobyte piętra   %d / %d"
		% [data.coins, data.cleared, Depths.count()]
	)
	_label(
		stack,
		status if message.is_empty() else message + "    ·    Złoto   " + str(data.coins),
		20,
		GOLD
	)
	for gear in Profile.ITEMS:
		var id := String(gear.id)
		if not data.ranks.has(id):
			continue
		var active := id in data.equipped
		var row := HBoxContainer.new()
		stack.add_child(row)
		var title := gear.title + ("  +%d" % data.rank(gear) if data.rank(gear) > 0 else "")
		var label := _label(row, title, 22, gear.color, true, true)
		label.custom_minimum_size.x = 252
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		_label(info, data.describe(gear), 17, PAPER, false, true)
		_label(info, gear.perk, 16, MUTED, false, true)
		var button: Button
		if forge:
			var done := data.rank(gear) >= Profile.MAX_RANK
			button = _button(
				row,
				"Maks." if done else "%d złota" % data.upgrade_cost(gear),
				"buy_" + id,
				done or data.coins < data.upgrade_cost(gear)
			)
		else:
			button = _button(row, "Założono" if active else "Załóż", "wear_" + id, active)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.custom_minimum_size.x = 129
	_label(
		stack, "Po jednej rzeczy każdego rodzaju. Lepszy egzemplarz zastępuje starszy.", 17, MUTED
	)
	_button(stack, "Wróć", "close")


func _help() -> void:
	_title("P R Z E W O D N I K", "Walka i wyprawy")
	var tips := [
		["WASD  /  Shift", "Ruch i sprint. Mysz obraca kamerę. Q namierza lub zwalnia cel."],
		["E  /  Tab", "Użyj obiektu z bliska. W plecaku zmienisz styl walki."],
		["1   2   3  /  kółko", "Wybierz lewą stronę, górę lub prawą. Turkus oznacza twój wybór."],
		["LPM", "Uderz poza złotą gardą wroga. Przytrzymaj, by ją przełamać."],
		["PPM", "Trzymaj zgodnie z czerwonym kierunkiem ciosu, by blokować."],
		["Parada", "Wciśnij PPM tuż przed trafieniem i kontruj. Przy znaku ! zrób unik."],
		["Zwód", "Podczas przygotowania ciosu naciśnij PPM, by go anulować."],
		["Spacja  /  F", "Unik w kierunku ruchu lub w tył. F leczy, ale cios przerywa picie."],
		["R  /  Esc", "Wróć do miasta poza walką. Esc otwiera pauzę i ustawienia."],
	]
	for tip in tips:
		var row := HBoxContainer.new()
		stack.add_child(row)
		_label(row, tip[0], 20, GOLD, false, true).custom_minimum_size.x = 186
		_label(row, tip[1], 19, PAPER, false, true)
	_label(
		stack,
		"Pokonaj strażników i otwórz relikwiarz na końcu piętra, by odblokować skrót.",
		19,
		TEAL
	)
	_label(stack, "Gospoda odnawia zdrowie i mikstury. Kuźnia ulepsza sprzęt za złoto.", 18, MUTED)
	_button(stack, "Wróć", "close", false, true)

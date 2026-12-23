extends SceneTree


func _initialize() -> void:
	var out := FileAccess.open("res://build/Godot-LICENSES.txt", FileAccess.WRITE)
	if not out:
		quit(1)
		return
	out.store_line("Godot Engine - https://godotengine.org")
	out.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		out.store_line("\n" + component.name)
		for part in component.parts:
			for copyright in part.copyright:
				out.store_line(copyright)
			out.store_line(part.license)
	var licenses := Engine.get_license_info()
	for key in licenses:
		out.store_line("\n" + key)
		out.store_line(licenses[key])
	out.close()
	quit()

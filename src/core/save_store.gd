class_name SaveStore
extends RefCounted

const PATH := "user://expedition.json"


static func load_profile(path := PATH) -> Profile:
	for filename in [path, path + ".bak"]:
		if not FileAccess.file_exists(filename):
			continue
		var reader := JSON.new()
		if reader.parse(FileAccess.get_file_as_string(filename)) != OK:
			continue
		var data: Variant = reader.data
		var profile := Profile.new()
		if data is Dictionary and profile.restore(data):
			return profile
	return Profile.new()


static func save(profile: Profile, path := PATH) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(profile.serialize(), "  "))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK

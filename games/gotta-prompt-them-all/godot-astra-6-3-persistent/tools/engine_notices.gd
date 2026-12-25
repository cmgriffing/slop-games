extends SceneTree
## Rebuild the notices shipped with the game from the installed engine.
func _init():
	var engine = Engine.get_version_info()
	var lines = PackedStringArray(["Godot Engine "+engine.string, "https://godotengine.org", "", Engine.get_license_text()])
	lines.append("\nCOMPONENTS\n")
	for component in Engine.get_copyright_info():
		lines.append(component.name)
		for part in component.parts:
			lines.append("  "+part.license)
			for notice in part.copyright:
				lines.append("  "+notice)
			for file in part.files:
				lines.append("  "+file)
		lines.append("")
	lines.append("\nTHIRD-PARTY LICENSES\n")
	var licenses = Engine.get_license_info()
	var names = licenses.keys()
	names.sort()
	for id in names:
		lines.append(id+"\n")
		lines.append(licenses[id]+"\n")
	var file=FileAccess.open("res://assets/licenses/Godot.txt",FileAccess.WRITE)
	if not file:
		printerr("Could not write the engine notices.")
		quit(1)
		return
	file.store_string("\n".join(lines))
	file.close()
	print("Godot notices: %d licenses, %d components." % [names.size(), Engine.get_copyright_info().size()])
	quit()

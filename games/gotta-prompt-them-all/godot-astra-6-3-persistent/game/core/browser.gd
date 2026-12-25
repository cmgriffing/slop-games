extends RefCounted
## Keep the web page in step with the canvas. No gameplay lives in JavaScript.
var shell = JavaScriptBridge.get_interface("Marigold")
var persistent := OS.is_userfs_persistent()
var _last_screen := ""
var _last_selection := ""
var _last_text := ""

func enter_city(district: String):
	if shell:shell.enter(district)

func describe(screen: String, lines: PackedStringArray, focus: PackedStringArray):
	if not shell:return
	var text = "\n".join(lines)
	var selected = " · ".join(focus)
	if screen==_last_screen and selected==_last_selection and text==_last_text:return
	_last_screen = screen
	_last_selection = selected
	_last_text = text
	shell.show(screen,text,selected)

func fullscreen_supported() -> bool:
	return not shell or shell.fullscreen

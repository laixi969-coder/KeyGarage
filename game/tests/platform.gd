extends SceneTree
func _initialize():
	check.call_deferred()
func check():
	for v in DisplayServer.tts_get_voices():
		if v.language.begins_with("zh"):print(v)
	var f=FileAccess.open("res://assets/Godot-COPYRIGHT.txt",FileAccess.WRITE)
	f.store_string(Engine.get_license_text()+"\n")
	for group in Engine.get_copyright_info():
		f.store_string("\n"+group.name+"\n")
		for part in group.parts:
			f.store_string(", ".join(part.files)+"\n"+"\n".join(part.copyright)+"\n"+part.license+"\n")
	for name in Engine.get_license_info():
		f.store_string("\n"+name+"\n"+Engine.get_license_info()[name]+"\n")
	f.close()
	quit()

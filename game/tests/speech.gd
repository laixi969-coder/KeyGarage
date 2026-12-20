extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var voice=preload("res://core/voice.gd").new()
	root.add_child(voice)
	var ok=true
	for n in 2:
		if n==0:voice.say("按一下空格，打开车库")
		else:voice.repeat()
		var spoke=false
		for i in 100:
			await create_timer(.05).timeout
			if DisplayServer.tts_is_speaking():spoke=true
			elif spoke:break
		print("TTS active ",n+1,": ",spoke)
		ok=ok and spoke
	voice.stop()
	quit(int(not ok))

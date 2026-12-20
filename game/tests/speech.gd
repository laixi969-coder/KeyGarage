extends SceneTree
var failed=false
var g

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func _initialize():run.call_deferred()

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	var voice=g.voice
	var local_voices=voice.voices
	voice.voices=[]
	voice.enabled=true
	var valid=true
	for line in voice.clips:
		var clip=voice.recording(line)
		if clip==null or clip.get_length()<.25 or clip.get_length()>5.:
			valid=false
			print("FAIL voice clip ",line)
	check(valid and voice.clips.size()>=42,"bundled prompts decode and fit the playback window")
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		valid=valid and voice.can_listen(c)
	check(valid,"A to Z are playable without a system voice")
	var effect=AudioEffectCapture.new()
	AudioServer.add_bus_effect(0,effect)
	voice.say("按一下空格，打开车库")
	var peak=0.
	for i in 20:
		await create_timer(.05).timeout
		var n=effect.get_frames_available()
		if n>0:
			for frame in effect.get_buffer(n):peak=maxf(peak,absf(frame.x))
		if peak>.02:break
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	check(peak>.02 and voice.speaking(),"welcome reaches the audio mixer")
	voice.repeat()
	check(voice.speaking(),"repeat starts playback")
	voice.enabled=false
	check(not voice.speaking(),"mute stops a live recording")
	voice.enabled=true
	g.school.start("sound","B")
	g.school.key("B")
	check(g.mode=="course" and g.p.trials.is_empty() and not g.school.heard(),"early input cannot score")
	await create_timer(.12).timeout
	g.repeat_instruction()
	check(not g.school.heard() and voice.speaking(),"replay waits for its own completion")
	g.pause_game()
	check(g.paused and not voice.speaking() and not g.school.heard(),"pause cancels the question")
	g.resume()
	for i in 95:
		await create_timer(.05).timeout
		if g.school.heard() or g.mode!="course":break
	check(g.mode=="course" and g.school.heard(),"resume plays a complete question")
	if g.school.heard():
		g.school.key("B")
		check(g.p.trials.size()==1 and g.p.trials[0].skill=="sound.B","completed recording scores once")
	g.school.start("sound","T")
	voice.stop()
	await process_frame
	await process_frame
	check(g.mode=="sound_fallback" and g.p.trials.size()==1,"interrupted audio cannot score")
	voice.clips.erase("找一找 D")
	g.school.start("sound","D")
	check(g.mode=="sound_fallback" and g.target=="D","missing recording and no system voice offer visual practice")
	voice.voices=local_voices
	if voice.speaker():
		g.school.start("sound","D")
		var system_played=false
		for i in 105:
			await create_timer(.05).timeout
			if DisplayServer.tts_is_speaking():system_played=true
			if g.school.heard() or g.mode!="course":break
		check(system_played and g.school.heard(),"missing recording uses system speech on Mac")
		voice.selected=voice.speaker()
		voice.say("按一下空格，打开车库")
		await create_timer(.32).timeout
		check(DisplayServer.tts_is_speaking(),"parent can select a system speaker")
		voice.selected=""
		check(voice.recording("按一下空格，打开车库")!=null,"parent can switch back to the driver")
	voice.stop()
	# The dummy mixer retires interrupted streams on its next audio cycles.
	await create_timer(.25).timeout
	if not failed:print("PASS speech complete")
	quit(int(failed))

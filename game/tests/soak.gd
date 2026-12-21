extends SceneTree
var game
var start=0
var last=0
var frames=[]
var start_scene=0.
var worst_index=0
var worst=0.
var section=""
var seconds=1800
var slice=0
var report
var next_sample=0

func _initialize():
	if OS.get_cmdline_user_args():seconds=clampi(int(OS.get_cmdline_user_args()[0]),30,3600)
	var version=ProjectSettings.get_setting("application/config/version").replace(".","")
	report=FileAccess.open("user://soak-v%s-%d.csv"%[version,seconds],FileAccess.WRITE)
	report.store_line("elapsed,scene,frame_count,fps,p95_ms,rss_kib,max_ms,worst_frame,load_ms")
	open.call_deferred()

func open():
	game=preload("res://main.tscn").instantiate()
	game.qa=true
	root.add_child(game)
	game.p.settings.minutes=90
	game.activate()
	game.p.actions=[KEY_A,KEY_S,KEY_D]
	await create_timer(.75).timeout
	RenderingServer.force_draw(false)
	print("SCREEN ",root.size," readback ",root.get_texture().get_image().get_size()," scale ",DisplayServer.screen_get_scale())
	start=Time.get_ticks_usec()
	last=start
	next_sample=10
	switch()

func switch():
	var began=Time.get_ticks_usec()
	section=["track","blocks","city","stunt","base","track"][slice%6]
	game.world.low=slice%6==5
	if game.world.low:section="low"
	game.garage.select("track" if section=="low" else section)
	if section=="blocks":
		game.world.auto_run=true
		game.mode="drive"
	elif section=="base":game.garage.robot("auto")
	else:game.garage.drive.level=2
	slice+=1
	start_scene=(Time.get_ticks_usec()-began)/1000.

func _process(_dt):
	if not start:return false
	var now=Time.get_ticks_usec()
	var elapsed=(now-start)/1e6
	frames.append((now-last)/1000.)
	if frames.back()>worst:
		worst=frames.back()
		worst_index=frames.size()
	last=now
	if section=="blocks" and game.world.elapsed>2.6:
		game.world.enter("blocks",game.p)
		game.world.auto_run=true
	if section=="base" and game.world.car.fraction==game.world.car.destination:game.garage.robot("auto")
	if elapsed>=next_sample or elapsed>=seconds:
		frames.sort()
		var mem=[]
		OS.execute("/bin/ps",["-o","rss=","-p",str(OS.get_process_id())],mem)
		var line="%.2f,%s,%d,%.2f,%.3f,%s"%[elapsed,section,frames.size(),frames.size()*1000/frames.reduce(func(a,b):return a+b,0.),frames[floori(frames.size()*.95)],mem[0].strip_edges()]
		line+=",%.2f,%d,%.2f"%[worst,worst_index,start_scene]
		worst=0.
		report.store_line(line)
		report.flush()
		print(line)
		if elapsed>=seconds:
			report.close()
			return true
		next_sample+=10
		frames.clear()
		switch()
	return false

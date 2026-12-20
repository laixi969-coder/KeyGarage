extends SceneTree

# Partition the first post-swap frame without a blocking GPU readback inside the timed window.
var game
var previous=0
var count=0
var label=""
var build_us=0
var started=0
var pre=0
var post=0
var worst=0

func _initialize():start.call_deferred()
func on_pre():pre=Time.get_ticks_usec()
func on_post():post=Time.get_ticks_usec()

func start():
	game=preload("res://main.tscn").instantiate()
	game.qa=true
	root.add_child(game)
	RenderingServer.frame_pre_draw.connect(on_pre)
	RenderingServer.frame_post_draw.connect(on_post)
	await create_timer(.75).timeout
	var point=Time.get_ticks_usec()
	RenderingServer.force_draw(false)
	var size=root.get_texture().get_image().get_size()
	print("Viewport ",size," start to garage readback ms ",Time.get_ticks_msec()," readback ms ",(Time.get_ticks_usec()-point)/1000.)
	change(0)

func change(i):
	label=["track","city","track","stunt","blocks","garage"][i]
	count=0
	worst=0
	started=Time.get_ticks_usec()
	previous=started
	pre=0
	post=0
	game.garage.select(label)
	if game.mode=="free":game.garage.drive.level=2
	build_us=Time.get_ticks_usec()-started

var step=0
func _process(_dt):
	if not previous:return false
	var now=Time.get_ticks_usec()
	var delta=now-previous
	count+=1
	if count==1 or delta>50000:
		print(label," sample=",count," interval_ms=",delta/1000.," build_ms=",build_us/1000. if count==1 else 0.," prior_to_pre_ms=",(pre-previous)/1000. if pre>=previous else -1," pre_to_post_ms=",(post-pre)/1000. if post>pre and pre else -1," post_to_now_ms=",(now-post)/1000. if post>=previous else -1)
	if count>1:worst=maxi(worst,delta)
	previous=now
	if count>=60:
		print(label," samples 2-60 max_ms=",worst/1000.)
		step+=1
		if step==6:return true
		change(step)
	return false

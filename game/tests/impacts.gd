extends SceneTree
var g
var frames=[]
var active=false
var last=0
var hit_count=0
var hits=[]
var samples=[]
var sample=0
var reset_ms=[]
var physics=0.
var cycle=0

func _initialize():start.call_deferred()
func start():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	g.world.hit.connect(func():
		hit_count+=1
		hits.append(Time.get_ticks_usec()))
	await create_timer(.6).timeout
	last=Time.get_ticks_usec()
	active=true

func _process(_delta):
	if not active:return false
	var at=Time.get_ticks_usec()
	if cycle>0:
		var ms=(at-last)/1000.
		frames.append(ms)
		var gap=(at-hits.back())/1000. if hits else -1
		var row=[ms,cycle,sample,gap,physics,Performance.get_monitor(Performance.TIME_PROCESS)*1000]
		samples.append(row)
		if ms>100:print("Long frame ",row)
	last=at
	physics=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.
	if cycle==0 or g.world.elapsed>2.8:
		if cycle==20:
			frames.sort()
			reset_ms.sort()
			samples.sort_custom(func(a,b):return a[0]>b[0])
			print("20 cycles hits=",hit_count," frames=",frames.size()," p95_ms=",frames[floori(frames.size()*.95)]," max_ms=",frames.back()," reset_max_ms=",reset_ms.back())
			print("Largest gaps [ms, cycle, frame in cycle, ms since hit, previous physics ms, timing monitor process ms] ",samples.slice(0,4))
			return true
		cycle+=1
		sample=0
		var began=Time.get_ticks_usec()
		g.garage.select("blocks")
		g.world.auto_run=true
		g.mode="drive"
		if cycle>1:reset_ms.append((Time.get_ticks_usec()-began)/1000.)
		else:print("First cold scene ms ",(Time.get_ticks_usec()-began)/1000.)
	sample+=1
	return false

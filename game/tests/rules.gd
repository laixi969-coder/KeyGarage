extends SceneTree
var failed=false
func check(ok,what):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",what)
func _initialize():
	# Fixtures live next to the test sources, outside the shipped game.
	var tests=ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var f=JSON.parse_string(FileAccess.get_file_as_string(tests.path_join("../../data/fixtures.json").simplify_path()))
	var l=preload("res://core/lesson.gd").new()
	var r=l.summary(f.trials)
	check(r.valid==4 and r.independent==3 and r.skip==1,"3/4 + skip")
	var c=preload("res://core/clock.gd").new()
	var p=preload("res://core/store.gd").new().fresh()
	c.start(p)
	c.advance(90,true)
	check(c.left==900 and c.advance(900)==[300,180,60,0] and c.advance(1)==[],"notices once and pause")
	p.settings.minutes=3
	p.usage={}
	c.start(p)
	check(c.advance(180)==[180,60,0],"short session")
	for i in 6:
		l.record(p,{"at":100+i,"target":"A","first_key":"A","result":"independent","hint":0,"skill":"symbol.A","zone":"blocks"})
	check(p.skills["symbol.A"].level==3,"one session cannot master")
	l.session="second"
	l.record(p,{"at":100+7*86400,"target":"A","first_key":"A","result":"independent","hint":0,"skill":"symbol.A","zone":"garage"})
	check(p.skills["symbol.A"].level==5,"week plus independent in another zone")
	quit(int(failed))

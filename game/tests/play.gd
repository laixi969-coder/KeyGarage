extends SceneTree

var game
var failed=false
func check(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value:failed=true

func _initialize():
	do_test.call_deferred()

func key(k,pressed=true,echo=false,command=false):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=pressed
	e.echo=echo
	e.meta_pressed=command
	game._input(e)

func tap(k):
	key(k)
	key(k,false)

func do_test():
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	tap(KEY_SPACE)
	key(KEY_A)
	for i in 180:key(KEY_A,true,true)
	key(KEY_A,false)
	check(game.world.car.headlights.emission_enabled,"edge only")
	tap(KEY_A)
	check(not game.world.car.headlights.emission_enabled,"next press")
	for i in 20:tap(KEY_B)
	check(game.p.trials.size()==0,"free keys")
	tap(KEY_SPACE)
	key(KEY_A,true,false,true)
	check(game.mode=="ask" and game.first==null,"command ignored")
	tap(KEY_S)
	tap(KEY_S)
	check(game.hint==3 and game.p.coins==0,"demo and no loss")
	game.attempt(game.target)
	var hits=0
	var restored=true
	for i in 20:
		for frame in 145:
			await physics_frame
			if game.world.impact:
				hits+=1
				break
		if i!=19:
			game.play()
			restored=restored and game.world.props.size()==38 and game.world.driver.position==Vector3.ZERO
			for obj in game.world.props:
				restored=restored and obj.visible and obj.freeze and obj.linear_velocity.length()<.001 and obj.angular_velocity.length()<.001
			game.attempt(game.target)
	check(restored,"all 38 props back at rest, driver at start")
	check(hits==20 and game.p.awards.has("first_wall") and game.p.coins==15 and game.p.awards.has("stage.1") and game.p.awards.has("stage.2"),"20 impacts grant one wall reward and two stage rewards")
	key(KEY_SPACE)
	game.pause_game()
	game.resume()
	check(game.keys.held.is_empty(),"hold cleared")
	var loaded=game.db.load_profile(game.p.id)
	check(loaded.coins==game.p.coins and loaded.trials.size()==20,"reloaded assisted runs")
	quit(int(failed))

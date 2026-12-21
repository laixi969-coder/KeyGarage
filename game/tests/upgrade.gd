extends SceneTree
# Run unchanged under 0.6.8, 0.6.9 and the current export, in an isolated home.
func _initialize():run.call_deferred()

func run():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	var args=OS.get_cmdline_user_args()
	if tmp.is_empty() or not OS.get_user_data_dir().begins_with(tmp+"/") or args.size()!=1 or args[0] not in ["seed","upgrade","verify"]:
		quit(1)
		return
	var stage=args[0]
	var g=preload("res://main.tscn").instantiate()
	root.add_child(g)
	if g.qa or g.mode!="home" or g.db.ids().size()!=2 or not g.guardian.guard.exists():
		quit(1)
		return
	g.welcome.enter(g,"castle")
	if g.mode!="castle" or not g.palace.sleeping() or g.p.palace.built!=4 or g.p.coins!=0 or g.p.has("notebook"):
		quit(1)
		return
	# The original three dress slots must survive. The upgraded game can
	# also write the last new slot and load it in a second real process.
	var closet=g.p.palace
	if stage=="seed":
		closet.dress=2
		closet.hair=1
		closet.crown=2
	elif closet.dress!=(2 if stage=="upgrade" else 10) or closet.hair!=1 or closet.crown!=2:
		printerr("FAIL wardrobe after ",stage)
		quit(1)
		return
	if stage=="upgrade":closet.dress=10
	if stage=="verify":print("PASS old wardrobe updated and reloaded on the same child")
	g.home()
	g.welcome.enter(g,"comet")
	if g.mode!="garage" or g.p.coins!=7 or g.p.has("palace"):
		quit(1)
		return
	g.voice.enabled=false
	if stage=="seed":
		g.p.paint=4
		g.p.wardrobe={"fin":2,"rim":1,"hat":3}
		g.p.bike={"selected":false,"paint":3,"rim":2,"wings":true,"screen":2}
		g.garage.select_vehicle(true)
		g.p.settings.minutes=35
		g.typing.open(g)
		g.typing.key(g,KEY_X)
		g.typing.key(g,KEY_BACKSPACE)
		g.typing.key(g,KEY_A)
		g.typing.key(g,KEY_S)
		g.typing.key(g,KEY_ENTER)
	if g.p.paint!=4 or g.p.wardrobe.get("fin")!=2 or g.p.wardrobe.get("rim")!=1 or g.p.wardrobe.get("hat")!=3 or g.p.bike.get("paint")!=3 or not g.p.bike.get("wings",false) or g.p.bike.get("screen")!=2 or g.p.bike.get("rim")!=2:
		quit(1)
		return
	if not g.world.car.biking or g.p.settings.minutes!=35 or g.p.get("edits")!=1 or g.p.get("typed")!=(2 if stage=="verify" else 1):
		quit(1)
		return
	# The same corrected classic line began scheduling next-day review in 0.6.9.
	if stage!="verify":
		var prior=OS.get_environment("KEYGARAGE_FROM_VERSION")
		var card=g.p.get("notebook",{}).get("cards",{}).get("memory.AS",{})
		if (prior=="0.6.8" and g.p.has("notebook")) or (prior in ["0.6.9","0.6.10","0.6.11"] and not card.has("due")):
			quit(1)
			return
	if stage=="upgrade":
		g.typing.open(g)
		g.typing.select(g,"memory")
		for k in [KEY_SPACE,KEY_A,KEY_S,KEY_ENTER]:g.typing.key(g,k)
	if stage!="seed" and (g.p.get("typed")!=2 or not g.p.get("notebook",{}).get("cards",{}).has("memory.AS")):
		quit(1)
		return
	if not g.save():
		quit(1)
		return
	print("PASS ",ProjectSettings.get_setting("application/config/version")," ",stage," preserves both finishes, fittings, driver, motorcycle, typing corrections, minutes and separate sleeping castle")
	g.quit()

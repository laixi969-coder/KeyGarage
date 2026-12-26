extends SceneTree

func _initialize():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	var args=OS.get_cmdline_user_args()
	if not tmp or not OS.get_user_data_dir().begins_with(tmp+"/") or args.size()!=1:
		quit(1)
		return
	var db=preload("res://core/store.gd").new()
	for route in [2,4]:
		db.root="user://qa/itinerary/%d/"%route
		if not sample(db,route,args[0]):
			printerr("FAIL radio route ",args[0]," ",route)
			quit(1)
			return
	print("PASS custom start and pending letter ",args[0])
	quit()

func sample(db,route,step):
	if step=="seed":
		var child=db.fresh()
		child.coins=17
		child.dispatch={"card":"memory.AS","zone":"track","island":true,"route":route,"station":5,"backward":true,"review":false,"helped":true,"corrected":false}
		return db.commit_snapshot(child)
	var ids=db.ids()
	if ids.size()!=1:return false
	var p=db.load_profile(ids[0])
	if not p or p.dispatch.card!="memory.AS" or not p.dispatch.helped:return false
	if step=="legacy":
		if p.coins!=17 or p.dispatch.get("route",1)!=(2 if route==2 else 1):return false
		p.coins+=1
		return db.commit_snapshot(p)
	return step=="verify" and p.coins==18 and p.dispatch.route==route and p.dispatch.station==5 and p.dispatch.backward

extends SceneTree

# This script also runs under the old 0.6.11 export, which only knows slots 0–2.
func _initialize():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	var args=OS.get_cmdline_user_args()
	if not tmp or not OS.get_user_data_dir().begins_with(tmp+"/") or args.size()!=1:
		quit(1)
		return
	var db=preload("res://core/store.gd").new()
	for slot in 11:
		db.root="user://qa/wardrobe/%d/"%slot
		if not round_trip(db,slot,args[0]):
			printerr("FAIL outfit compatibility ",args[0]," ",slot)
			quit(1)
			return
	print("PASS 11 outfit slots ",args[0])
	quit()

func round_trip(db,slot,step):
	if step=="seed":
		var child=db.fresh()
		child.theme="castle"
		child.coins=53
		child.palace={"dress":slot,"built":7,"meal":3,"room":"dress"}
		return db.commit_snapshot(child)
	var ids=db.ids()
	if ids.size()!=1:return false
	var p=db.load_profile(ids[0])
	if not p or p.theme!="castle" or p.palace.built!=7 or p.palace.meal!=3:return false
	if step=="legacy":
		if p.palace.dress<0 or p.palace.dress>2 or p.coins!=53:return false
		p.coins+=1
		return db.commit_snapshot(p)
	return step=="verify" and p.palace.dress==slot and p.coins==54

extends Node

const Rewards=preload("res://core/rewards.gd")
const World=preload("res://world.gd")
const UI=preload("res://ui.gd")
var welcome=preload("res://welcome.gd").new()
var palace=preload("res://palace.gd").new()
var typing=preload("res://typing.gd").new()
var rally=preload("res://rally.gd").new()
var school=preload("res://school.gd").new()
var garage=preload("res://garage.gd").new()
var world=World.new()
var ui=UI.new()
var db=preload("res://core/store.gd").new()
var keys=preload("res://core/input.gd").new()
var voice=preload("res://core/voice.gd").new()
var p:Dictionary
var bad_key=""
var mode="home"
var paused=false
var prompt=""
var target="A"
var first=null
var wrong=0
var hint=0
var drag=0.0
var qa=false
var qa_restart=false
var note=""
const Lesson=preload("res://core/lesson.gd")
var lesson_owner=""
var lesson
var clock=preload("res://core/clock.gd").new()
var guardian=preload("res://parent.gd").new()
var timer=0.
var speech_end=0
var first_at=0
var reaction=0.
var shown_at=0
var reminder=""
var remind_time=0.
var auto_save=0.
var writer=db.get_script().new()
var saving:Thread
var save_again=false
var wheel_drag=null
var pointer=null
var ritual=0.
var step=-1
var info=""
var closing=false

func _ready():
	get_tree().auto_accept_quit=false
	qa_restart="--recovery-test" in OS.get_cmdline_user_args()
	qa=qa or qa_restart or "--qa" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless"
	if qa:
		db.root="user://qa/restart/" if qa_restart else "user://qa/"+db.id()+"/"
		voice.enabled=false
	add_child(world)
	add_child(voice)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.speak=func(t): 
		if mode in ["ask","course","parent","wash","review","castle","typing"]:return true
		if voice.speaking():return false
		voice.say(t)
		return true
	if not qa:
		var status=guardian.guard.claim("user://garage.lock")
		if status!="locked":
			mode="error"
			ui.text("小小车库已在运行" if status=="busy" else "暂时无法锁定本地存档",170,256,940,96,39)
			ui.text("请回到原来的窗口" if status=="busy" else "请检查存档目录和应用是否完整",170,366,940,60,25)
			ui.button("关闭此窗口",481,491,318,quit,UI.SUN)
			return
	world.hit.connect(on_hit)
	world.enter("garage",{})
	db.retry_removals()
	db.expire_details()
	var available=db.ids()
	if not qa and db.local_path("user://active") and FileAccess.file_exists("user://active"):
		var last=FileAccess.get_file_as_string("user://active")
		if last in available:available.insert(0,last)
	p=db.fresh() if available.is_empty() else db.load_profile(available[0])
	if p.is_empty():
		bad_key=available[0]
		guardian.setup(self)
		garage.setup(self)
		school.setup(self)
		recovery()
		return
	save()
	guardian.setup(self)
	garage.setup(self)
	school.setup(self)
	activate()
	show_mode("home","今天去哪儿玩")
	if "--qa" in OS.get_cmdline_user_args():tour()
	if qa_restart:
		if "--resume" in OS.get_cmdline_user_args():
			var ok=p.paint==3 and p.coins==5 and p.checkpoint.has("target") and p.trials.size()==1 and world.speed==0 and world.zone=="garage"
			print("Resume preserved ",ok)
			get_tree().quit(0 if ok else 1)
		else:
			var old_id=p.id
			p=db.fresh()
			p.id=old_id
			activate()
			p.paint=3
			open_garage()
			play()
			attempt(target)
			await get_tree().create_timer(2.).timeout
			play()
			print("Recovery checkpoint ",p.coins," ",p.trials.size()," ",p.checkpoint.has("target"))

func _exit_tree():
	if saving:saving.wait_to_finish()
	guardian.guard.release()

# Only one writer can own save.tmp. A synchronous boundary always writes
# the newest state, superseding any queued or failed older snapshot.
func schedule_save():
	if saving:
		save_again=true
		return
	writer.root=db.root
	var snapshot=p.duplicate(true)
	saving=Thread.new()
	if saving.start(writer.commit_snapshot.bind(snapshot),Thread.PRIORITY_LOW)!=OK:
		saving=null
		save()

func finish_save():
	if not saving:return
	var ok=saving.wait_to_finish()
	saving=null
	if not ok:
		save_again=false
		save_error(writer.error)
	elif save_again:
		save_again=false
		schedule_save()

func save():
	if not p:return false
	if saving:
		saving.wait_to_finish()
		saving=null
		save_again=false
	if db.commit_snapshot(p):
		info=""
		return true
	save_error(db.error)
	return false

func save_error(reason):
	info=reason if reason else "请检查磁盘空间和存档目录的写入权限"
	voice.stop()
	keys.clear()
	guardian.unlocked=false
	guardian.family.pending={}
	# The caller may finish rebuilding its own controls before this frame ends.
	show_failure.call_deferred()

func show_failure(confirm=false):
	if not info:return
	ui.clear(true)
	ui.panel(120,160,1040,480,UI.NAVY,32)
	ui.text("放弃这次未保存的进度？" if confirm else "进度还没保存",144,206,990,74,36,UI.SUN)
	ui.text(info,150,303,980,60,24)
	ui.text("退出后只能回到上次保存的位置" if confirm else "进度暂时留在本次游戏里，请家长帮忙",145,372,990,52,22,UI.SKY)
	if confirm:
		ui.button("返回",255,488,290,show_failure,UI.WHITE)
		ui.button("放弃进度并退出",625,488,398,get_tree().quit,"8a3944")
		return
	ui.button("重试保存",199,488,271,retry_save,UI.SUN)
	if closing:
		ui.button("暂不退出",489,488,261,func():closing=false;show_failure(),UI.WHITE)
		ui.button("不保存退出",772,488,292,show_failure.bind(true),UI.WHITE)
	else:
		ui.button("退出选项",746,488,300,func():closing=true;show_failure(),UI.WHITE)

func retry_save():
	if not save():return
	if closing:
		get_tree().quit()
		return
	if mode=="parent":
		guardian.exit_page()
	elif mode=="garage" or (mode=="style" and garage.draft==garage.outfit()):
		open_garage()
	elif mode=="review":
		review()
	elif mode=="wash":
		step=-1
		draw_ui()
	else:draw_ui()

func show_mode(value,line=""):
	if value not in ["ask","drive"]:
		rally.current=-1
		rally.cleared=false
	mode=value
	prompt=line
	keys.fence()
	draw_ui()
	if line and not info and not (mode=="course" and school.kind=="sound"):voice.say(line)

func activate():
	if clock.date and clock.date!=Time.get_date_string_from_system():
		if saving and not save():return
		db.expire_details()
	# Repetition limits belong to one child on one day, never a previous session.
	if lesson_owner!=p.id or clock.date!=Time.get_date_string_from_system():
		garage.prior={}
		lesson=Lesson.new()
		lesson_owner=p.id
	db.trim(p)
	var markers=[db.root+"last-"+p.theme]
	if not qa:markers.append("user://active")
	for path in markers:
		if db.local_path(path):
			var marker=FileAccess.open(path,FileAccess.WRITE)
			if marker:marker.store_string(p.id)
	voice.soft=p.settings.get("low",false)
	voice.quiet=p.settings.get("quiet",false)
	clock.start(p)
	voice.selected=p.settings.get("speaker","")
	voice.enabled=p.settings.get("voice",true) and not qa
	world.low=p.settings.get("low",false)
	world.style(p)

func home():
	if not save():return
	voice.stop()
	keys.clear()
	reminder=""
	note=""
	welcome.message=""
	palace=palace.get_script().new()
	typing=typing.get_script().new()
	if world.zone!="garage":world.enter("garage",p)
	show_mode("home","今天去哪儿玩")

func open_garage():
	# A return is a save boundary. A pending question can still be queued behind
	# the last driving snapshot when a child exits immediately after it appears.
	if (mode=="free" or (mode=="typing" and typing.origin=="free")) and not save():return
	typing.origin=""
	typing.committed=false
	if mode=="home" and not qa and not guardian.guard.exists():
		guardian.enter()
		return
	if clock.date!=Time.get_date_string_from_system():activate()
	if clock.left<=0:
		review()
		return
	voice.stop()
	if mode=="home":voice.chime()
	if p.theme=="castle":
		palace.open(self)
		return
	if mode=="style" and world.zone=="garage":
		world.car.park()
		garage.preview=false
		world.orbit=world.front_view()
		world.style(p)
	else:world.enter("garage",p)
	garage.draft={}
	show_mode("garage","按空格出发" if rally.available(self) and lesson.total(p)>0 else "按一下键")

func play():
	if typing.pending(self):
		for z in [p.dispatch.zone,"track","city","stunt","blocks"]:
			if garage.allowed(z):
				garage.select(z,p.dispatch.get("route",int(p.dispatch.island)),p.dispatch.get("station",0),p.dispatch.get("backward",false))
				return
		garage.regions()
		return
	rally.current=-1
	rally.cleared=false
	note=""
	lesson.action(p,"launch")
	var question={}
	if school.available("symbol") and (clock.left>180 or p.checkpoint):
		question=lesson.choose(p,int(Time.get_unix_time_from_system()))
	if not garage.allowed("blocks"):
		if question and clock.left>180:
			# Keep the stop across exits from the alternate classroom.
			p.checkpoint=question
			school.start("symbol",question.target)
		else:garage.regions()
		return
	world.enter("blocks",p)
	if not question:
		world.auto_run=true
		show_mode("drive","自由试车")
		return
	p.checkpoint=question
	target=question.target
	save()
	begin_question()

func reset_prompt(saved):
	var attempt_data=saved.get("attempt",{})
	first=attempt_data.get("key")
	first_at=attempt_data.get("at",0)
	speech_end=0
	wrong=int(first!=null)
	timer=0.
	reaction=attempt_data.get("latency",0)/1000.
	shown_at=attempt_data.get("shown",int(Time.get_unix_time_from_system()))
	if first!=null or not p.settings.get("guide",0):
		hint=maxi(hint,saved.get("hint",0))

func begin_question():
	rally.begin(self)
	hint=int(p.settings.get("guide",0))
	reset_prompt(p.checkpoint)
	world.target.text=target
	world.target.visible=world.zone=="blocks"
	show_mode("ask","找一找 "+target)

func attempt(letter):
	if first==null:
		first=letter
		first_at=int(Time.get_unix_time_from_system())
		reaction=timer
	if letter==target:
		finish()
	else:
		wrong+=1
		hint=3 if wrong>=2 else mini(hint+1,3)
		remember_prompt()
		draw_ui()
		voice.say("看看这里")

func finish():
	if mode!="ask" or not p.checkpoint:return
	var result="independent" if hint==0 and first==target else "assisted"
	var new_key=rally.current>=0 and not lesson.lit(p,target)
	lesson.record(p,{"skill":p.checkpoint.get("skill","symbol."+target),"day":clock.date,"shown":shown_at,"first_at":first_at,"speech_end":speech_end,"latency":int(reaction*1000),"target":target,"first_key":first,"hint":hint,"result":result,"zone":world.zone,"id":db.id(),"at":int(Time.get_unix_time_from_system())})
	rally.cleared=new_key and lesson.complete(p,rally.current)
	if result=="independent":Rewards.earn(p,"solo",0)
	Lesson.finish_stop(p,target)
	save()
	world.target.hide()
	world.car.lamp(true)
	world.auto_run=true
	show_mode("drive","出发啦")

func on_hit():
	lesson.action(p,"wall")
	var fresh=Rewards.earn(p,"first_wall")
	if save() and fresh: note="新轮毂   +5"
	else: note="再来一次！"
	voice.fx(true)
	if rally.cleared:
		voice.say("二十六个字母，全部点亮啦" if lesson.total(p)==26 else "闯关成功啦")
	draw_ui()

func free_key(k):
	if k==KEY_M:
		garage.regions()
		return
	if k!=KEY_SPACE:
		lesson.action(p,str(k))
	if not p.has("actions"):p.actions=[]
	if k in [KEY_A,KEY_S,KEY_D] and not p.actions.has(k):
		p.actions.append(k)
		save()
	match k:
		KEY_SPACE: play()
		KEY_A:
			world.car.lamp(not world.car.lights_on)
			if Rewards.earn(p,"lamp",0) and save(): note="点灯贴纸"
			voice.fx()
			prompt="按空格出发"
			voice.say(prompt)
			draw_ui()
		KEY_S: world.car.spin=19
		KEY_D: world.car.lift=not world.car.lift
		_:
			world.car.spin=8.
			prompt="试试 A、S、D"
			draw_ui()

func titlebar():
	ui.panel(28,28,371,76,"0d1e38ed",29,"ffffff42",6)
	var wardrobe=garage.draft.wardrobe if mode=="style" else p.wardrobe
	ui.buddy(33,32,[UI.SKY,UI.SUN,"fb8db2","a7fc76"][int(wardrobe.get("hat",0))])
	ui.text(prompt,122,32,257,68,26)
	ui.button("重听",411,32,93,repeat_instruction,UI.NAVY,23,68,"再听一次")
	ui.button("Ⅱ",1178,32,74,pause_game,UI.NAVY,30,68,"暂停")
	if reminder and mode!="regions":
		ui.panel(434,119,412,59,UI.SUN)
		ui.text(reminder,434,119,412,59,23,UI.INK)
	elif note:
		ui.panel(945,32,217,66,"102544ea")
		ui.text(note,945,32,217,66,23,UI.SUN)

func draw_ui():
	# The home and catalogue canvases have their own complete 3D scene.
	# Avoid rendering the hidden garage and its reflection underneath.
	world.visible=paused or mode not in ["home","catalog"]
	if info:show_failure();return
	ui.clear()
	if paused:
		ui.panel(0,0,1280,800,"05162caa",0)
		ui.panel(407,147,466,533,UI.NAVY,36,"617d9b",12)
		ui.text("休息一下",442,179,396,60,38)
		ui.button("继续玩",466,264,348,resume,UI.SUN)
		ui.button("回城堡" if p.theme=="castle" else "回车库",466,355,348,func():resume(); open_garage(),UI.WHITE)
		ui.button("全屏",466,446,165,fullscreen,UI.WHITE)
		ui.button("家长",649,446,165,func():resume(); guardian.enter(),UI.WHITE)
		ui.button("保存退出",466,537,348,quit,UI.SKY)
		return
	if mode=="home":
		welcome.panel(self)
		return
	if mode=="review":
		welcome.rest(self)
		return
	if mode=="castle":
		palace.panel(self)
		return
	if mode=="typing":
		typing.panel(self)
		return
	if mode=="catalog":
		garage.catalog()
		return
	titlebar()
	garage.dashboard()
	if mode=="garage" and rally.available(self):
		var at=lesson.stage(p)
		if at<lesson.STAGES.size():rally.hud(self,at)
		else:
			ui.panel(531,28,357,76,UI.NAVY,26)
			ui.text("★  全部点亮   26 / 26",531,28,357,76,26,UI.SUN)
	elif mode in ["ask","drive"]:rally.hud(self,rally.current)
	match mode:
		"rally":rally.menu(self)
		"school":school.menu()
		"choose_week":school.choice_wall()
		"letters":school.letters()
		"library":school.book()
		"course":school.course()
		"sound_fallback":school.sound_fallback()
		"han":school.han()
		"computer":school.computer()
		"album":school.album()
		"garage":
			ui.button("回首页",1090,523,156,home,UI.WHITE,24,68)
			if typing.allowed(self):ui.button("连打练习",31,408,180,typing.open.bind(self),UI.WHITE,24,68)
			if rally.available(self):ui.button("字母闯关",31,150,180,rally.open.bind(self),UI.SUN,24,68)
			if clock.left>180 and not p.settings.get("no_class",false):ui.button("练习室",31,235,180,school.open,UI.SKY,24,68,"练习室")
			if school.available("plan") and school.Plan.current(p) and clock.left>180:ui.button("小任务",31,320,180,school.do_plan,UI.SUN,24,68,"小任务")
			ui.button("收藏",1090,352,156,func():school.page=0;show_mode("album","看看收藏"),UI.WHITE,26,68,"收藏")
			ui.panel(1130,143,76,34,UI.NAVY,11,"ffffff77")
			ui.text("按 M",1130,143,76,34,20,UI.WHITE)
			ui.button("开车地图",1090,182,156,garage.regions,UI.SUN,26,68,"选个地方玩")
			ui.button("改装",1090,267,156,garage.style,UI.WHITE,26,68,"改装" if world.car.biking else "改装跑车")
			ui.button("开汽车" if world.car.biking else "骑摩托",1090,437,156,garage.select_vehicle.bind(not world.car.biking),UI.SKY,26,68)
			ui.button("装轮胎",555,692,155,func():show_mode("mouse","把轮胎拖到圆圈里"),UI.SKY,23,68,"装轮胎")
			for i in 3:
				ui.button(["A   亮灯","S   转轮","D   风挡" if world.car.biking else "D   尾翼"][i],34+i*167,692,154,free_key.bind([KEY_A,KEY_S,KEY_D][i]),UI.WHITE,23,68,["亮灯","转轮","风挡" if world.car.biking else "尾翼"][i])
			if garage.allowed("track"):ui.button("环岛长途",727,692,202,garage.select.bind("track",true),UI.SKY,24,68)
			ui.button("出发   ▶",959,670,283,play,UI.SUN,34,90,"出发")
		"ask":
			if keys.waiting and prompt=="松开按键":return
			if hint>0:board()
			ui.button("回车库",32,421,170,open_garage,UI.WHITE,23,66)
			ui.button("看提示",1040,421,202,help,UI.SUN,25,66)
		"wash":
			ui.button("跳过",1040,682,183,review,UI.WHITE)
			if step==1 and not world.low:
				for i in 14:ui.panel(246+(i*271)%790,265+(i*71)%289,39+i*3,39+i*3,"80efff8b",45,"c2fbff")
			elif step==2:
				for i in 5:ui.panel(485+i*63,587,54,37,UI.SKY,7)
		"mouse":
			ui.button("回车库",34,685,163,open_garage,UI.WHITE)
			ui.panel(852,462,136,136,"0c213ca8",68,"fff8a1")
			ui.text("◎",852,462,136,136,69,UI.SUN)
			wheel_drag=ui.panel(206,444,128,128,UI.INK,64,"a1bdca",5)
			var rim=ui.text("✳",0,0,128,128,82,UI.WHITE)
			rim.reparent(wheel_drag,false)
			pointer=ui.panel(0,0,28,28,"ffdf8077",14,"ffffff")
		"drive":
			ui.button("回车库",36,685,180,open_garage,UI.WHITE,24,70,"回车库")
			if world.impact:
				if garage.allowed("track"):ui.button("环岛长途",518,685,244,garage.select.bind("track",true),UI.SKY,25,70)
				if rally.current>=0 and rally.available(self):rally.result(self)
				else:ui.button("↻   再撞一次",955,670,282,play,UI.SUN,30,90,"再撞一次")

func pause_game():
	if info:return
	if mode=="parent":
		if bad_key:recovery()
		else:guardian.exit_page()
		return
	if paused or mode in ["home","error","review"]:return
	if mode=="course" and school.releasing:
		school.releasing=false
		prompt="按住 "+target+" 键"
	paused=true
	keys.clear()
	voice.stop()
	world.process_mode=Node.PROCESS_MODE_DISABLED
	draw_ui()

func resume():
	paused=false
	world.process_mode=Node.PROCESS_MODE_INHERIT
	keys.clear()
	draw_ui()
	if mode=="castle" and palace.question:palace.pending_voice=true
	if mode=="typing":typing.repeat(self)
	if mode=="course" and school.kind=="sound":school.listen()
	if mode=="free" and garage.letters.phase==garage.Letters.Phase.FIND:garage.letters.repeat(self)

func fullscreen():
	var window=get_window()
	window.mode=Window.MODE_FULLSCREEN if window.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED

func quit():
	closing=true
	if not p.is_empty() and not bad_key and not save():return
	voice.stop()
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not qa:pause_game()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():quit()

func _input(e):
	if info:return
	if mode in ["error","review","wash"]:return
	if mode=="parent":
		if e is InputEventMouseButton or e is InputEventKey:guardian.idle=0.
		if guardian.unlocked and guardian.calibration and e is InputEventKey and e.pressed and not e.echo and not e.meta_pressed and not e.alt_pressed and not e.ctrl_pressed:
			if e.physical_keycode==guardian.calibration.unicode_at(0):
				guardian.calibration=guardian.calibration.substr(1)
				guardian.next_key()
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:guardian.exit_page()
		return
	if mode=="han" and not paused:
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed:open_garage()
		return
	if mode=="computer" and not paused and e is InputEventMouseButton and e.double_click and e.button_index==1 and Rect2(500,310,282,212).has_point(e.position):
		school.desk=1
		show_mode("computer","点一下保存")
		return
	if mode=="mouse" and not paused:
		if e is InputEventMouseMotion:
			pointer.position=e.position-Vector2(14,14)
			if drag<0:wheel_drag.position=e.position-Vector2(64,64)
		if e is InputEventMouseButton and e.button_index==1:
			if e.pressed and wheel_drag.get_rect().has_point(e.position):drag=-1
			if not e.pressed and drag<0:
				drag=0
				if e.position.distance_to(Vector2(920,530))<110:
					garage.prior=garage.outfit()
					if world.car.biking:p.bike.rim=1
					else:p.wardrobe.rim=1
					Rewards.earn(p,"wheel")
					save()
					note="金色轮毂"
					open_garage()
				else:wheel_drag.position=Vector2(206,444)
	if e is InputEventKey:
		if e.pressed and e.keycode==KEY_ESCAPE and not e.echo:
			if e.meta_pressed or e.ctrl_pressed or e.alt_pressed:return
			if paused:resume()
			elif mode=="regions" and garage.choosing:garage.regions()
			elif mode=="regions":open_garage()
			elif mode=="castle" and palace.gallery:palace.toggle_gallery(self)
			else:pause_game()
			return
		if paused:return
		var k=keys.press(e,mode in ["typing","castle","free"])
		if not e.pressed and mode=="course":
			school.release_key(e.physical_keycode if e.physical_keycode else e.keycode)
			return
		if not keys.waiting and mode=="ask" and prompt=="松开按键":
			prompt="找一找 "+target
			draw_ui()
			voice.say(prompt)
		if not k:return
		if mode=="castle" and palace.gallery:
			palace.browse(self,k)
			return
		if mode in ["free","castle"] and k in [KEY_ENTER,KEY_KP_ENTER]:
			typing.join(self)
			return
		match mode:
			"home":
				if k==KEY_LEFT:welcome.enter(self,"comet")
				elif k==KEY_RIGHT:welcome.enter(self,"castle")
				elif k==KEY_SPACE:open_garage()
			"castle":palace.key(self,k)
			"typing":typing.key(self,k)
			"regions":
				if garage.choosing and k>=KEY_1 and k<=KEY_8:
					garage.start_station(k-KEY_1)
					get_viewport().set_input_as_handled()
			"garage":
				free_key(k)
				# When Blocks is closed, Space can open the map itself.
				# Do not also dispatch that press to the newly focused route.
				if mode=="regions":get_viewport().set_input_as_handled()
			"rally":
				if k==KEY_SPACE:rally.start(self)
			"ask":
				if k>=KEY_A and k<=KEY_Z:attempt(String.chr(k))
			"course":
				if k>=KEY_A and k<=KEY_Z:school.key(String.chr(k))
			"free":
				if garage.letters.key(self,k):keys.consume(k)
				else:garage.drive.press(k)
			"robot":
				if k==KEY_SPACE:garage.robot("auto")
				elif k in [KEY_A,KEY_S,KEY_D,KEY_F,KEY_J]:garage.robot("step")
			"drive":
				if (world.impact) and k==KEY_SPACE:play()
		return
	if paused or mode not in ["garage","style","robot"]:return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		drag+=abs(e.relative.x)
		world.orbit-=e.relative.x*.009
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:drag=0
			if not e.pressed and drag>=6 and mode in ["garage","style"]:
				draw_ui()
				return
			if e.double_click:
				drag=7
				world.zoom=7.95
				world.orbit=world.front_view() if mode!="robot" else 2.85
			elif mode=="garage" and not e.pressed and drag<6 and Rect2(220,218,845,397).has_point(e.position):
				if world.car.biking:
					garage.style()
					return
				var part=world.pick(e.position) if p.get("opened",false) else "door"
				if part=="door":
					world.car.doors=not world.car.doors
					p.opened=true
				else:
					garage.style()
					var old=int(p.wardrobe.get(part,1 if part=="fin" else 0))
					garage.alter(part,(old+1)%(3 if part=="fin" else 4))
		if e.pressed and e.button_index in [4,5]:
			world.zoom=clampf(world.zoom+(.38 if e.button_index==5 else -.38),5,7.95)

func _physics_process(dt):
	if saving and not saving.is_alive():finish_save()
	if paused or info:return
	if mode=="parent":
		guardian.idle+=dt
		if guardian.idle>90:guardian.exit_page()
		return
	if mode=="wash":
		ritual+=dt
		var current=int(ritual/1.6)
		if current>=4:review();return
		world.driver.position.z=maxf(0.,4.-ritual*2.6)
		world.car.animate(dt,2.6 if current==0 else 0.)
		if step!=current:
			step=current
			show_mode("wash",["回到车库","洗洗车","充满电","保存好啦"][step])
		return
	if mode=="review":
		if Engine.get_physics_frames()%60==0 and clock.date!=Time.get_date_string_from_system():
			activate()
			home()
		return
	if mode in ["home","error"]:return
	tick(dt)
	if mode=="castle":palace.tick(self,dt)
	elif mode=="typing":typing.tick(self,dt)
	elif mode in ["robot","free"]:garage.tick(dt)
	elif mode=="drive":
		world.drive(dt)
		voice.rev(world.speed)
	elif mode in ["ask","course"]:
		if mode=="course" and school.kind=="assembly":
			world.car.morph(dt)
			world.camera_step()
		if mode=="course" and school.releasing:return
		if mode=="course" and school.kind=="sound" and school.waiting_for_sound(dt):return
		if not keys.waiting and not voice.speaking():
			if not speech_end:speech_end=int(Time.get_unix_time_from_system())
			timer+=dt
			if hint<3 and timer>=p.settings.get("wait",6)*(hint+1):help()
	elif mode in ["garage","home","style"]:
		if world.car.fraction==0.:world.car.animate(dt)
		world.camera_step()

func capture(label):
	await get_tree().create_timer(.36).timeout
	RenderingServer.force_draw(false)
	var img=get_viewport().get_texture().get_image()
	var path=OS.get_user_data_dir()+"/"+label+".png"
	img.save_png(path)
	print("SHOT ",path)

func tour():
	print("App start ",Engine.get_version_info().string," arch ",Engine.get_architecture_name()," language ",voice.voices.size())
	await capture("home")
	print("First screenshot ms ",Time.get_ticks_msec())
	var guard_ok=guardian.guard.create("qa-"+str(Time.get_ticks_msec()))
	print("Native lock ",guard_ok)
	open_garage()
	free_key(KEY_A)
	await capture("garage")
	play()
	await capture("ask")
	attempt("A")
	await get_tree().create_timer(1.05).timeout
	await capture("drive")
	print("M1 ",world.impact," coins ",p.coins," pos ",world.driver.position)
	p.actions=[KEY_A,KEY_S,KEY_D]
	for z in ["track","city","stunt","base"]:
		garage.select(z)
		if z=="base":
			world.car.destination=1.
			world.car.pose(1.)
		await capture(z)
	fullscreen()
	await get_tree().create_timer(1.2).timeout
	print("FULLSCREEN ",get_window().mode==Window.MODE_FULLSCREEN)
	fullscreen()
	await get_tree().create_timer(1.2).timeout
	print("WINDOWED ",get_window().mode==Window.MODE_WINDOWED)
	quit()


func remember_prompt():
	if mode=="course":
		Lesson.remember(p.course,hint,first,shown_at,first_at,reaction)
	if mode=="ask" or (mode=="course" and school.kind=="symbol" and p.checkpoint.get("target")==target):
		Lesson.remember(p.checkpoint,hint,first,shown_at,first_at,reaction)
	schedule_save()

func help():
	hint=mini(3,hint+1)
	remember_prompt()
	draw_ui()

func tick(dt):
	if clock.date!=Time.get_date_string_from_system():activate()
	var today=p.usage[clock.date]
	dt=minf(dt,clock.left)
	today.time+=dt
	if mode in ["ask","course","han","computer","typing"] or (mode=="free" and garage.letters.stopped()) or (mode=="castle" and palace.question and not palace.gallery):today.learn+=dt
	auto_save+=dt
	if auto_save>=2:
		auto_save=0
		schedule_save()
	remind_time-=dt
	if reminder and remind_time<0:
		reminder=""
		draw_ui()
	for n in clock.advance(dt):
		if n==0:end_day();return
		reminder={300:"还有五分钟",180:"还有三分钟",60:"还有一分钟，准备回车库"}[n]
		remind_time=4
		draw_ui()
		voice.say(reminder)
		schedule_save()
	if clock.left<=0:end_day()

func end_day():
	voice.stop()
	keys.clear()
	reminder=""
	save()
	if p.theme=="castle":
		review()
		return
	world.enter("garage",p)
	ritual=0.
	# Detach the previous controls before another input can arrive in this frame.
	step=0
	show_mode("wash","回到车库")

func review():
	if not save():return
	world.driver.position=Vector3.ZERO
	if p.theme=="comet":
		if world.zone!="garage":world.enter("garage",p)
		else:
			world.car.park()
			world.style(p)
	show_mode("review","休息一下吧")
	voice.chime()

func board():
	var kb=preload("res://keyboard.gd").new()
	kb.level=hint
	kb.target=target
	kb.low=world.low
	ui.add_child(kb)

func repeat_instruction():
	if mode=="free" and garage.letters.phase==garage.Letters.Phase.FIND:garage.letters.repeat(self)
	elif mode=="course" and school.kind=="sound":school.listen()
	elif mode=="course" and school.kind=="week":voice.say("找一找 "+target)
	elif mode=="course" and school.kind=="word":voice.say(school.sequence.to_lower(),true)
	else:voice.say(prompt)

func recovery():
	guardian.unlocked=false
	mode="error"
	ui.clear()
	ui.panel(170,176,940,464,UI.NAVY,32)
	ui.text("暂时无法读取这个车手的记录",185,211,910,77,33,UI.SUN)
	ui.text("已保留原件。高版本存档请用对应的新版打开。",186,315,906,65,24)
	ui.button("家长恢复",278,500,260,guardian.enter,UI.WHITE)
	ui.button("退出",741,500,260,quit,UI.SKY)

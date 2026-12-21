extends RefCounted

const Plan=preload("res://core/plan.gd")
var parent:
	get:return g.guardian
var g
var u
var preview={}
var pending={}
var row=0

func show(panel):
	g=panel.game
	u=parent.ui
	match panel.tab:
		2:permissions()
		3:plans()
		4:profiles()
		5:history()

func feedback(msg):
	parent.msg=msg
	parent.page(parent.tab)

func permissions():
	var s=g.p.settings
	if g.p.theme=="castle":
		u.text("星光城堡   ·   "+g.p.nickname,115,233,1022,63,28,u.SKY,0)
		u.text("课程设置里的「字母车牌」控制找键任务。关闭练习室后仍可自由玩。",115,309,1022,68,22,u.WHITE,0)
	else:
		driving_permissions(s)
	u.text("家长奖励",116,409,256,50,24,u.WHITE,0)
	var field=u.field("例如，一起拼一辆车",116,473,577)
	field.text=g.p.get("gift","")
	field.max_length=22
	u.button("设为奖励",715,473,184,func():
		if field.text:
			g.p.gift=field.text
			g.p.redeemed=false
			parent.write(),u.SUN,21,57)
	u.button("确认已兑现",918,473,218,func():
		if g.p.get("gift",""):
			g.p.redeemed=true
			parent.write(),u.WHITE,21,57)
	u.button("打印成长卡",116,578,217,certificate,u.SKY,21,61)
	u.button("课程设置",345,578,178,parent.courses,u.SKY,21,61)
	u.button("练习室  "+("休息" if s.get("no_class",false) else "开放"),536,578,264,parent.toggle.bind("no_class",false),u.WHITE,21,61)
	u.button("音效  "+("关" if s.get("quiet",false) else "开"),825,578,311,parent.toggle.bind("quiet",false),u.WHITE,21,61)

func driving_permissions(s):
	if not s.has("off"):s.off=[]
	for i in range(1,6):
		var z=g.garage.ZONES[i]
		var off=z in s.off
		u.button(g.garage.NAMES[i]+(" · 休息" if off else " · 开"),116+(i-1)%3*348,247+int((i-1)/3)*79,326,func():
			if off:s.off.erase(z)
			else:s.off.append(z)
			parent.write(),u.NAVY if off else u.SKY,21,59)
	u.button("驾驶  "+("自由选档" if not s.get("lock",0) else "固定 L%d"%s.lock),812,326,326,parent.cycle.bind("lock",[0,1,2,3,4,5]),u.WHITE,21,59)

func certificate():
	var p=g.p
	var r=g.lesson.summary(p.trials)
	var path=g.db.root+p.id+"/certificate.html"
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f:feedback("写入失败");return
	f.store_string("""<!doctype html><meta charset="utf-8"><title>小小车库成长卡</title>
<style>body{font:24px 'PingFang SC',sans-serif;text-align:center;color:#103257;padding:60px;border:12px double #e99821;margin:4vw}
h1{font-size:54px}b{color:#c8611b}p{line-height:2}small{letter-spacing:4px}</style>
<small>KEYGARAGE   /   K7</small><h1>成长纪念卡</h1><h2>%s</h2>
<p>近三十天，独立找对 <b>%d</b> 次，借助提示完成 <b>%d</b> 次。<br>累计获得 <b>%d</b> 枚旅程印记。</p>
<p>家长签名　_______________</p><small>%s</small>"""%[p.nickname.xml_escape(),r.independent,r.assisted,p.awards.size(),g.clock.date])
	f.close()
	if not g.qa:OS.shell_open(ProjectSettings.globalize_path(path))
	feedback("已生成 certificate.html，可在浏览器按 ⌘P 打印")

func plans():
	if g.p.theme=="castle":
		u.text("城堡练习随日常活动自动出现",136,271,1006,65,31,u.SKY)
		u.text("在游戏设置里填入想练的字母，搭城堡、换装、吃饭时都会遇到。",119,373,1042,56,24)
		u.button("去设置自选字母",442,511,396,parent.page.bind(0),u.SUN,23,62)
		return
	var f=u.field("明天在撞击场复习 B 和 D，不考试",117,253,749)
	f.max_length=55
	u.button("预览",885,253,249,func():
		preview=Plan.parse(f.text,g.p)
		feedback("请检查区域权限或参照示例填写" if not preview else "尚未应用"),u.SUN,23,56)
	u.text("今天或明天  ·  车库 / 赛道 / 撞击场 / 城市  ·  练习或复习 1–4 个字母",117,325,1029,52,21,u.SKY,0)
	if preview:
		u.text(describe(preview),117,405,739,57,23,u.WHITE,0)
		u.button("批准任务",885,405,249,func():
			if Plan.approve(g.p,preview):
				preview={}
				parent.write(),u.SKY,21,57)
	var current=g.p.plans.back() if g.p.plans else {}
	u.text("已批准    "+(describe(current) if current else "暂无任务"),117,496,741,55,21,u.WHITE,0)
	if current:
		u.button("撤销最近一项",885,496,249,func():
			g.p.plans.pop_back()
			parent.write(),u.WHITE,21,57)
	u.text("孩子可在车库点「小任务」，每次一个键，可随时跳过。",117,595,1022,47,21,u.WHITE,0)

func describe(item):
	var detail="已练 %d / %d"%[item.progress,item.targets.size()]
	if item.get("skips",0):detail+="  跳过 %d 次"%item.skips
	if item.get("skipped_on","")==Time.get_date_string_from_system():detail+="  明天继续"
	return item.when+"  "+item.label+"  "+"、".join(item.targets)+"  "+detail

func profiles():
	if g.db.retention_warning:parent.msg="部分副本无法安全清理，已保留原件。请检查档案目录"
	if g.db.cleanup_pending:parent.msg="车手已移除，部分文件待清理。重启时会重试"
	var ids=g.db.ids()
	for i in mini(ids.size(),6):
		var key=ids[i]
		var data=g.db.load_profile(key)
		var name=data.get("nickname","恢复原档" if key==g.bad_key else "待恢复")
		if data and data.theme=="castle":name="城堡 · "+name
		u.button(name,114+i%3*350,251+int(i/3)*76,329,func():
			if data:select(data)
			else:confirm("restore",key),u.SKY if g.p.get("id")==key else u.WHITE,21,60)
	if ids.size()<6:u.button("新建档案",114,423,245,func():
		var data=g.db.fresh()
		data.nickname="车手 "+str(ids.size()+1)
		if g.db.commit_snapshot(data):select(data)
		else:feedback("无法创建车手，请检查磁盘空间和权限"),u.SUN,21,60)
	if not g.bad_key:
		u.button("备份并导出",374,423,244,func():
			if g.db.export_profile(g.p):
				if not g.qa:OS.shell_open(ProjectSettings.globalize_path(g.db.root+g.p.id))
				feedback("已写入此档案的 export.json，请另存副本以便迁移")
			else:feedback("导出失败"),u.WHITE,21,60)
		u.button("恢复备份",634,423,244,confirm.bind("restore",g.p.id),u.WHITE,21,60)
		u.button("删除本档",894,423,242,confirm.bind("erase",g.p.id),"8a3944",21,60)
	u.button("修改口令 / 恢复码",114,514,478,parent.password,u.SKY,21,57)
	if ids.size()<6:u.button("导入其他档案副本",609,514,528,pick_import,u.WHITE,21,57)
	u.text("目录内导出保留 30 天练习明细，不含口令。另存副本由家长保管。",114,594,1040,59,21,u.SKY,0)

func pick_import():
	if not parent.unlocked:return
	var dialog=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.title="选择小小车库导出档"
	dialog.use_native_dialog=false
	dialog.filters=PackedStringArray(["*.json ; KeyGarage"])
	dialog.file_selected.connect(preview_file)
	dialog.canceled.connect(dialog.queue_free)
	u.add_child(dialog)
	dialog.popup_centered(Vector2i(860,550))

func preview_file(path):
	if not parent.unlocked or g.mode!="parent":return
	pending=g.db.preview(path)
	if not pending:
		feedback("无法识别此导出档，原有车手未改变")
		return
	parent.shell("预览导入")
	u.text("车手　"+pending.nickname,167,192,945,70,30,u.SUN)
	u.text("练习记录 %d 条　　金币 %d　　每日 %d 分钟"%[pending.trials.size(),pending.coins,pending.settings.get("minutes",15)],118,291,1044,59,25)
	u.text("创建新档案并保留原件。本机家长口令不变。",118,389,1044,59,22,u.SKY)
	u.button("取消",249,535,318,func():pending={};parent.page(4),u.WHITE)
	u.button("导入为新车手",612,535,420,accept_import,u.SUN)

func accept_import():
	if not pending or not parent.unlocked or g.mode!="parent":return
	var data=pending
	pending={}
	if g.db.ids().size()>=6:
		feedback("本机已满六个车手")
		return
	data.id=g.db.id()
	if not g.db.commit_snapshot(data):
		feedback("导入失败，已保留原件")
		return
	select(data)

func select(data):
	activate_profile(data)
	parent.page(4)

func activate_profile(data):
	g.bad_key=""
	preview={}
	row=0
	g.p=data
	g.note=""
	g.school.page=0
	g.garage.draft={}
	g.info=""
	g.garage.prior={}
	g.garage.invite_return=false
	g.lesson=g.lesson.get_script().new()
	g.keys.clear()
	g.reminder=""
	g.voice.stop()
	g.palace=g.palace.get_script().new()
	g.typing=g.typing.get_script().new()
	g.activate()
	g.save()

func confirm(action,key):
	parent.shell("确认操作")
	var erase=action=="erase"
	u.text("删除后无法撤销" if erase else "用 export.json 恢复档案",125,189,1010,61,29,u.SUN)
	u.text("将删除当前档案、记录、成就、本地备份和成长卡。" if erase else "恢复学习与奖励记录。保留能读取的本机设置和已用时间。",118,269,1044,60,23)
	var pin=u.field("再次输入家长口令",380,361,520,true)
	var label=u.text("",220,436,838,57,21,u.SUN)
	u.button("取消",356,525,255,parent.page.bind(4),u.WHITE)
	u.button("确认删除" if erase else "确认恢复",669,525,255,func():
		if not parent.guard.verify(pin.text):
			label.text="请检查口令，稍后重试"
			pin.clear()
			return
		if erase:
			if not g.db.erase_profile(key):label.text="无法安全移除，请检查目录内的额外文件和权限";return
			for id in g.db.ids():
				var data=g.db.load_profile(id)
				if data:select(data);return
			select(g.db.fresh())
		else:
			var data=g.db.restore(key)
			if data:select(data)
			else:label.text="没有可用的导出档，保留了原件",u.SUN)

func history():
	var p=g.p
	var n=p.trials.size()
	row=clampi(row,0,maxi(0,n-1))
	u.text("近 30 天   ·   目标 / 第一次输入 / 提示级别 / 结果 / 下次复习",115,239,1040,52,23,u.SKY,0)
	for i in mini(5,n-row):
		var t=p.trials[n-1-i-row]
		var due=Time.get_date_string_from_unix_time(int(p.skills.get(t.skill,{}).get("due",t.at)))
		var result={"skip":"跳过","demo":"代演","assisted":"辅助","independent":"独立","retry":"重试"}.get(t.result,"练习")
		u.text("%s     %s     %s     H%d     %s     %s"%[t.day,t.skill,t.first_key if t.first_key!=null else "—",t.hint,result,due],116,307+47*i,1040,45,21,u.WHITE,0)
	var visits=[]
	for z in p.visits:
		var idx=g.garage.ZONES.find(z)
		if idx>=0:visits.append(g.garage.NAMES[idx]+" "+str(int(p.visits[z])))
	u.text("主动进入及重玩    "+"    ".join(visits),115,542,1050,52,20,u.SKY,0)
	u.button("较新",116,613,214,func():row=maxi(0,row-5);parent.page(5),u.WHITE,20,52)
	u.button("较早",346,613,214,func():row+=5 if row+5<n else 0;parent.page(5),u.WHITE,20,52)

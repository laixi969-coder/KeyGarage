extends RefCounted
const UI=preload("res://ui.gd")
const Notes=preload("res://core/notes.gd")
const Board=preload("res://keyboard.gd")

static func draw(g,t):
	var u=g.ui
	var castle=g.p.theme=="castle"
	var accent="ffd0e2" if castle else UI.SKY
	var dark="38274cf7" if castle else "0e2341f7"
	var pale="f7e8ff" if castle else UI.WHITE
	var at_road=t.origin=="free"
	var standalone=t.origin==""
	var show_keys=(t.kind=="classic" or t.show_hint) and not t.success and not t.choices
	if standalone or show_keys:u.panel(0,0,1280,800,"1b173ab9" if castle else "071834ab",0)
	var back=("继续开车" if t.success else "回车库") if at_road else ("回城堡" if castle else "回车库")
	u.button(back,27,26,165,t.leave.bind(g),pale,24,66)
	u.button("Ⅱ",1149,26,99,g.pause_game,dark,30,66,"暂停")
	if t.success:
		var title="★   送出啦！" if t.clean else "★   自己改对啦！"
		if t.kind=="pinyin":title=t.content()[0]+"    ·    "+title
		if t.origin=="free" and g.world.coast:title+="    加速！"
		u.panel(285,28,710,78,dark,29,accent,6)
		u.text(title,292,29,696,76,30,accent)
		return
	var tabs=[]
	for k in t.LABELS:
		if t.committed and k!=t.requested:continue
		if k=="classic" and not standalone:continue
		if k=="review" and not t.queue:continue
		if k!="classic" and not Notes.permitted(g.p,k):continue
		tabs.append(k)
	var w=171
	for i in tabs.size():
		var k=tabs[i]
		var label=t.LABELS[k]+(" "+str(t.queue.size()) if k=="review" else "")
		u.button(label,656+(i-tabs.size()*.5)*w,26,w-10,t.select.bind(g,k),accent if k==t.requested else dark,22,66)
	var compact=at_road and not show_keys
	var y=106 if compact else (397 if castle and not standalone and not show_keys else 121)
	var tile=48 if compact else 64
	var target=76 if compact else 126
	var typed=target+tile+(7 if compact else 11)
	var foot=typed+tile+(5 if compact else 12)
	var panel_width=988
	var left=146
	var height=(241 if t.choices else 222) if compact else 343
	u.panel(left,y,panel_width,height,dark,31,accent,7)
	var heading=t.place if t.place else "连打练习   ·   已送出 %d 行"%g.p.get("typed",0)
	if t.review:heading="隔日复习   ·   "+heading
	u.text(heading,left+28,y+4,545,43,19 if compact else 22,accent,0)
	if t.kind=="pinyin" and not t.review and not t.committed:
		u.button("拼词语" if t.card.ends_with("+") else "拼短句",722,y+(7 if compact else 13),133,t.change_length.bind(g),accent,20,46)
	u.button("重听",868,y+(7 if compact else 13),99,t.repeat.bind(g),pale,19,46)
	if t.kind!="classic":u.button("看提示",981,y+(7 if compact else 13),127,t.help.bind(g),UI.SUN,20,46)
	var key=t.wanted()
	var msg="从左往右，照着打"
	if t.kind=="memory":msg="凭记忆打出来"
	if t.kind=="sentence":msg=t.content()[3]
	if t.kind=="pinyin":
		var phrase=t.content()[0]
		var idx=t.syllable
		msg="拼一拼    "+phrase+"     ·     第 %d 个字"%(idx+1)
		if not t.review or t.show_hint:msg+="     "+t.content()[1].split(" ")[idx]
		if t.wrong_choice:msg="再找一找「"+phrase[idx]+"」"
	if t.preview:msg="记住它，按空格藏起来"
	elif key=="delete":msg="按退格键，擦掉这一个"
	elif key=="return":msg="按回车键送出"
	if g.reminder:msg=g.reminder
	u.text(msg,left+30,y+(36 if compact else 61),panel_width-60,38 if compact else 52,24 if compact else 28,UI.SUN)
	var masked=(t.kind=="memory" or (t.review and t.kind in ["sentence","pinyin"])) and not (t.show_hint or t.preview)
	var length=t.line.length()
	var width=mini(82,928/length)
	var current=t.buffer.length()-int(key=="delete")
	var size=mini(36,int(width*.56))
	for i in length:
		var x=640+width*(i-length*.5)
		var is_space=t.line[i]==" "
		var focus=i==current and not t.preview
		var reveal=not masked and (t.show_hint or t.kind=="classic")
		var face=UI.SUN if focus and reveal else pale
		var glyph="空格" if is_space else t.line[i]
		u.panel(x+3,y+target,width-6,tile,"58607b" if masked else face,14)
		u.text("•" if masked else glyph,x+3,y+target-1,width-6,tile,21 if is_space else size,pale if masked else UI.INK)
		var wrong=key=="delete" and focus
		var color="ff98a9" if wrong else ("92efd7" if i<t.buffer.length() else "435072")
		u.panel(x+3,y+typed,width-6,tile,color,14)
		if i<t.buffer.length():
			var c=t.buffer[i]
			u.text("空格" if c==" " else c,x+3,y+typed-1,width-6,tile,20 if c==" " else size,UI.INK)
		elif focus:u.panel(x+width*.22,y+typed+tile-12,width*.56,5,accent,2)
	if t.choices:
		u.text("按数字或点选",left+23,y+foot,220,51,21,pale)
		for i in t.choices.length():
			var reveal=t.show_hint and t.choices[i]==t.content()[0][t.syllable]
			u.button("%d   %s"%[i+1,t.choices[i]],431+149*i,y+foot,133,t.pick.bind(g,i),UI.SUN if reveal else accent,25,48 if compact else 52)
	else:
		var footer="按回车送出   ·   打错用退格键"
		if t.kind=="pinyin":
			footer="拼好后选字    ·    不用切换输入法"
			if t.syllable:footer="已选「"+t.content()[0].left(t.syllable)+"」    ·    继续拼下一个字"
		elif t.preview:footer="字母藏好后再开始打"
		elif key=="space" and not masked:footer="按一下长长的空格键"
		elif t.kind=="sentence" and not masked:footer="单词之间按空格   ·   回车送出"
		u.text(footer,left+12,y+foot,panel_width-24,32 if compact else 49,19 if compact else 21,pale)
	if show_keys:
		var keyboard=Board.new()
		keyboard.target=key
		keyboard.level=2 if t.show_hint else 0
		keyboard.low=g.world.low
		u.add_child(keyboard)

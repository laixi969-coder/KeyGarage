extends RefCounted

const UI=preload("res://ui.gd")
const Lesson=preload("res://core/lesson.gd")
const Notes=preload("res://core/notes.gd")
const NotePanel=preload("res://note_panel.gd")
const WORDS=["CAR","CAT","SUN","DOG","BUS","BED","RED CAR","MY CAT","GO HOME","A STAR"]
const LABELS={"classic":"连打","memory":"无提示","sentence":"短句","pinyin":"拼音","review":"隔日复习"}
var origin=""
var kind="classic"
var card=""
var topic=""
var review=false
var group=""
var line=""
var buffer=""
var clean=true
var edits=0
var wait=0.
var success=0.
var show_hint=false
var assisted=false
var preview=0.
var syllable=0
var choices=""
var wrong_choice=false
var queue=[]
var requested=""
var round_number=0
var place=""
var helped={}
var corrected={}
var classic_pair=""
var committed=false

# Save only a known task ID and its assessment flags. Partial input stays in RAM.
func pending(g):
	var d=g.p.get("dispatch",{})
	return not d.is_empty() and Notes.available(g.p,d.card) and (not d.review or Notes.permitted(g.p,"review"))

func remember(g):
	if origin!="free" or not card:return
	var d={"card":card,"zone":g.world.zone,"island":g.world.coast!=null,"review":review,"helped":assisted,"corrected":not clean}
	if g.world.coast:
		var road=g.world.coast
		d.route=road.route_id
		if road.start_stop!=0 or road.backward or road.route_id>road.Route.NIGHT:
			d.station=road.start_stop
			d.backward=road.backward
	if g.p.get("dispatch",{})!=d:
		g.p.dispatch=d
		g.schedule_save()

func active(g):
	return allowed(g) or (origin=="free" and g.mode=="typing" and (success or pending(g)))

func allowed(g):
	return g.clock.left>180 and Notes.permitted(g.p,"memory")

func in_scene(g):
	if not allowed(g):return false
	if g.mode=="castle":return not g.palace.quiet and g.palace.can_play() and not g.palace.cooldown
	return g.mode=="free" and not g.garage.letters.stopped() and g.garage.letters.phase!=g.garage.Letters.Phase.QUIET

# One optional invitation. It never takes steering or abandons a pending key.
func invitation(g):
	if not in_scene(g):return
	var palace=g.mode=="castle"
	var u=g.ui
	var x=946 if palace else 30
	var y=556 if palace else 377
	var due=Notes.due(g.p,g.clock.date)
	var color="ffcade" if palace else UI.SKY
	var title="魔法纸条" if palace else "打字电台"
	var task=g.palace.activity() if palace else "停车回信"
	if due and Notes.offer_review(g.p,g.clock.date):task="有隔日复习"
	u.button("",x,y,303,join.bind(g),color,23,104,title)
	u.text(title,x+9,y+6,285,45,27,UI.INK)
	u.text(task+"  ·  按回车",x+4,y+51,295,44,20,UI.INK)

# Give new players a full three-by-three round before their first message.
# After that, space messages among single keys. Never interrupt a pending stop.
func automatic(g,answers,last_group=""):
	if answers<(4 if g.p.get("typed",0)>0 else 9) or g.p.checkpoint or g.reminder:return false
	if not in_scene(g) or g.keys.waiting:return false
	open(g,g.mode,true,last_group)
	return g.mode=="typing"

func join(g):
	if not in_scene(g):return
	if g.mode=="free" and (not g.garage.letters.ready_road(g)):
		g.prompt="向前开稳再回信"
		g.draw_ui()
		return
	open(g,g.mode)

func open(g,source="",automatic_message=false,last_group=""):
	var resume=source=="free" and pending(g)
	if not allowed(g) and not resume:return
	committed=false
	g.voice.stop()
	g.keys.clear()
	success=0.
	requested=""
	origin=source
	queue=Notes.due(g.p,g.clock.date)
	topic=Notes.location(g)
	place=""
	group=Lesson.focus_group(g.p)
	if source=="free":
		g.garage.halt()
		g.garage.letters.answers=0
		if g.garage.letters.group:group=g.garage.letters.group
		place="打字电台  ·  "+(g.world.coast.stop_name()+"  ·  停车回信" if g.world.coast else "临时停靠")
	elif source=="castle":
		g.palace.answers=0
		if last_group:group=last_group
		elif g.palace.group:group=g.palace.group
		place="魔法纸条  ·  "+g.palace.activity()
	round_number=0
	g.mode="typing"
	if resume:
		var d=g.p.dispatch
		committed=true
		requested="review" if d.review else d.card.get_slice(".",0)
		if d.helped:helped[d.card]=true
		if d.corrected:corrected[d.card]=true
		next(g,d.card)
		return
	var start="classic"
	if source:
		var book=g.p.get("notebook",{})
		var cycle=["memory","pinyin","sentence"].filter(func(k):return Notes.permitted(g.p,k))
		var count=int(book.get("memory",0)+book.get("sentence",0)+book.get("pinyin",0))
		start=cycle[count%cycle.size()]
		# Keep automatic tasks inside the practised keys until the alphabet is
		# familiar. Families can still open another activity directly.
		if automatic_message and Lesson.total(g.p)<26:start="memory"
	if queue and Notes.offer_review(g.p,g.clock.date):start="review"
	select(g,start)

func select(g,mode):
	if committed or success or not allowed(g) or (mode!="classic" and not Notes.permitted(g.p,mode)):return
	if mode=="review" and not queue:return
	if mode==requested:return
	requested=mode
	round_number=0
	next(g)

func next(g,saved=""):
	buffer=""
	clean=true
	edits=0
	show_hint=false
	assisted=false
	preview=0.
	success=0.
	wait=0.
	card=""
	choices=""
	wrong_choice=false
	syllable=0
	kind=requested
	review=kind=="review"
	var number=int(g.p.get("typed",0))
	var count=int(g.p.get("notebook",{}).get("memory",0))
	var practice=group+group+group
	if saved:
		card=saved
		kind=card.get_slice(".",0)
	elif review:
		card=queue[0]
		kind=card.get_slice(".",0)
	elif kind=="classic":
		var trio=practice.substr(number%group.length(),3)
		classic_pair=trio.left(2)
		line=[trio.left(2),trio,trio.left(2)+" "+trio.right(2),trio+" "+trio.reverse()][mini(3,number)]
		if number>=3 and not g.p.settings.get("letters","") and Lesson.total(g.p)==26 and g.school.available("word"):
			line=WORDS[(number-3)%WORDS.size()]
			classic_pair=""
	elif kind=="memory":
		card="memory."+practice.substr(count%group.length(),2 if count<3 else 3)
	else:
		var pool=["tower","palace","roof","gown","hair","flower","crown","red","pink","heart","cake","bread","pancake","meal","water","table","night","quilt","dream","moon","lamp"] if g.p.theme=="castle" else ["go","fuel","car","bike","home","road","race"]+Notes.ISLAND
		card=kind+"."+pool[(pool.find(topic)+round_number)%pool.size()]
	assisted=helped.has(card)
	if card:clean=not corrected.has(card)
	if kind=="memory" or (kind=="sentence" and review):
		preview=2.6 if kind=="memory" else 4.5
	if kind=="pinyin":set_syllable()
	elif card:line=Notes.text(card)
	remember(g)
	if kind=="classic":cue(g)
	else:
		g.draw_ui()
		repeat(g)

func content():
	return Notes.content(card)

func change_length(g):
	if committed or success or review or kind!="pinyin":return
	card=card.trim_suffix("+") if card.ends_with("+") else card+"+"
	clean=true
	edits=0
	assisted=helped.has(card)
	if card:clean=not corrected.has(card)
	show_hint=false
	syllable=0
	remember(g)
	set_syllable()
	g.draw_ui()
	repeat(g)

func set_syllable():
	line=Notes.spelling(content()[1].split(" ")[syllable])
	buffer=""
	choices=""
	wrong_choice=false

func wanted():
	if not line.begins_with(buffer):return "delete"
	if choices:return "pick"
	if buffer==line:return "return"
	var k=line[buffer.length()]
	return "space" if k==" " else k

func cue(g):
	wait=0.
	if kind=="classic":show_hint=g.p.get("typed",0)<2 or wanted().length()>1
	g.draw_ui()
	if kind=="classic" and not g.reminder:repeat(g)

func repeat(g):
	if success or g.reminder:return
	if kind=="classic" or show_hint:
		var k=wanted()
		g.voice.say({"delete":"按退格键改一改","return":"按回车键送出","space":"按一下空格","pick":"选出刚才拼的字"}.get(k,"找一找 "+k))
	elif choices:g.voice.say("选出刚才拼的字")
	elif kind=="pinyin":g.voice.say("拼一拼，"+content()[0])
	elif preview>0:g.voice.say("记住它，再自己打出来")
	elif kind=="memory" or review:g.voice.say("自己试试看")
	else:g.voice.say("把这句话打出来吧")

func help(g):
	if success or not active(g):return
	assisted=true
	helped[card]=true
	remember(g)
	preview=0.
	show_hint=true
	g.draw_ui()
	repeat(g)

func tick(g,dt):
	if not active(g):
		leave(g)
		return
	if origin=="castle":g.palace.stage.advance(dt)
	if success:
		success=maxf(0.,success-dt)
		if not success:
			if origin:leave(g,true)
			elif review and (not queue or not Notes.offer_review(g.p,g.clock.date)):leave(g)
			else:
				round_number+=1
				next(g)
		return
	if preview:
		preview=maxf(0.,preview-dt)
		if not preview:g.draw_ui()
		return
	wait+=dt
	if kind=="classic" and not show_hint and wait>=g.p.settings.get("wait",6):
		show_hint=true
		g.draw_ui()

func leave(g,completed=false):
	g.keys.fence()
	if not g.reminder:g.voice.stop()
	buffer=""
	if origin=="free":
		if not completed and not success:
			g.open_garage()
			return
		g.garage.release_stop()
		if g.world.coast:g.garage.drive.nitro=1.5
		g.mode="free"
		g.prompt=g.garage.guide()
		g.draw_ui()
		if g.garage.letters.phase==g.garage.Letters.Phase.FIND and not g.reminder:g.garage.letters.repeat(g)
	elif origin=="castle":
		g.mode="castle"
		g.palace.pending_voice=true
		g.draw_ui()
	else:g.open_garage()
	origin=""
	success=0.

func finish(g):
	if success or not active(g):return
	var p=g.p
	p.typed=p.get("typed",0)+1
	if clean:p.clean_typing=p.get("clean_typing",0)+1
	p.edits=p.get("edits",0)+edits
	if not p.has("notebook"):p.notebook={"cards":{}}
	if card:
		var recalled=(kind=="memory" or review) and clean and not assisted
		Notes.record(p,card,g.clock.date,review,recalled)
		helped.erase(card)
		corrected.erase(card)
	elif classic_pair:Notes.schedule(p.notebook,"memory."+classic_pair,g.clock.date)
	queue=Notes.due(p,g.clock.date)
	success=1.45
	if origin=="castle":
		g.palace.question={}
		g.palace.perform(g)
	else:
		if origin=="free":
			if g.world.coast:g.world.coast.deliver(g)
			p.erase("dispatch")
			g.garage.letters.rest(g)
		g.voice.fx()
		if not g.reminder:g.voice.say("电台收到，继续出发" if origin else "找对啦")
	g.schedule_save()
	g.draw_ui()

func pick(g,index):
	if success or not choices or not active(g) or index<0 or index>=choices.length():return
	if choices[index]!=content()[0][syllable]:
		clean=false
		if card:corrected[card]=true
		remember(g)
		wrong_choice=true
		g.draw_ui()
		return
	syllable+=1
	if syllable==content()[0].length():
		choices=""
		finish(g)
	else:
		set_syllable()
		g.voice.fx()
		if not g.reminder:g.voice.say("拼对啦，继续")
		g.draw_ui()

func key(g,k):
	if success or not active(g):return
	if preview:
		if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			preview=0.
			g.draw_ui()
		return
	if choices and k!=KEY_BACKSPACE:
		if k>=KEY_1 and k<=KEY_3:pick(g,k-KEY_1)
		elif k==KEY_SPACE:pick(g,0)
		return
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		if buffer==line:finish(g)
		elif kind=="classic":repeat(g)
		return
	if k==KEY_BACKSPACE:
		if not buffer:return
		buffer=buffer.left(-1)
		choices=""
		wrong_choice=false
		edits+=1
		clean=false
		if card:corrected[card]=true
	elif (k>=KEY_A and k<=KEY_Z) or k==KEY_SPACE:
		if wanted() in ["delete","return"]:return
		if origin=="free":committed=true
		buffer+=" " if k==KEY_SPACE else String.chr(k)
		if not line.begins_with(buffer):clean=false
		if card and not clean:corrected[card]=true
		if kind=="pinyin" and line==buffer:
			var han=content()[0][syllable]
			var others=Notes.CHOICES[han]
			choices=others.insert(posmod(int(g.p.get("typed",0))+syllable+han.unicode_at(0),others.length()+1),han)
			if not g.reminder:g.voice.say("选出刚才拼的字")
	else:return
	remember(g)
	cue(g)

func panel(g):
	NotePanel.draw(g,self)

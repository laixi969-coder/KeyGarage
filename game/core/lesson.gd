extends RefCounted
const DAYS=[1,3,7,14,30]
const HINTS={"demo":3,"outline":2,"delay":0,"choice":0}
const Rewards=preload("res://core/rewards.gd")
# Adjacent keys, starting on the home row. The seven guided lessons stay separate.
const STAGES=["ASD","FJK","LGH","QWE","RTY","UIOP","ZXCV","BNM"]
const NAMES=["点火出发","双手接力","齿轮工坊","蓝天加速","弯道挑战","日落追风","飞跃跳台","冠军冲刺"]
const COLORS=["ffb840","4bdef0","94e98c","70acff","f994ad","ffc478","be9cff","ffdb56"]
var week=[]
var session=Crypto.new().generate_random_bytes(12).hex_encode()
var repeated=""
var consecutive=0

func _init():
	week=JSON.parse_string(FileAccess.get_file_as_string("res://data/week1.json"))
	for item in week:
		assert(item.zone in ["garage","blocks"] and item.assist in HINTS and item.say!="")
		for key in item.keys:
			assert(key.length()==1 and key in "ABCDEFGHIJKLMNOPQRSTUVWXYZ")

# A find is a correct physical answer, including one reached with help.
# Older profiles have no counter. Keep every already lit key, even without trials.
const REPEATS=3
static func finds(p,key):
	var m=p.skills.get("symbol."+key,{})
	return int(m.get("finds",REPEATS if m.get("level",0)>=2 else 0))

static func lit(p,key):
	return finds(p,key)>=REPEATS

static func fewest(p,group):
	var least=finds(p,group[0])
	for key in group:least=mini(least,finds(p,key))
	return least

static func baseline(p,group):
	var least=fewest(p,group)
	return least-least%REPEATS

# Split four keys into two pairs. A family selection may contain duplicates.
static func groups(p):
	var pool=""
	for k in p.settings.get("letters",""):
		if k not in pool:pool+=k
	var result=[]
	for row in ([pool] if pool else STAGES):
		while row.length()>3:
			var n=2 if row.length()==4 else 3
			result.append(row.left(n))
			row=row.substr(n)
		result.append(row)
	return result

static func focus_group(p):
	var rows=groups(p)
	var saved=p.checkpoint.get("target","")
	var best=""
	var lowest=INF
	var priority=INF
	for row in rows:
		if saved and saved in row:return row
		var base=baseline(p,row)
		# Keep stage order for new letters. In review finish the current set
		# first, then prefer weaker / earlier due sets within the same round.
		var rank=0.
		if base>0:
			rank=INF
			for k in row:
				var m=p.skills["symbol."+k]
				if finds(p,k)>base:rank=-1.
				else:rank=minf(rank,m.level*1e11+m.due)
		if base<lowest or (base==lowest and rank<priority):
			best=row
			lowest=base
			priority=rank
	return best

static func stage_of(key):
	for i in STAGES.size():
		if key in STAGES[i]:return i
	return -1

static func complete(p,i):
	for key in STAGES[i]:
		if not lit(p,key):return false
	return true

static func stage(p):
	for i in STAGES.size():
		if not complete(p,i):return i
	return STAGES.size()

static func total(p):
	var count=0
	for row in STAGES:
		for key in row:
			if lit(p,key):count+=1
	return count

static func waiting(m,now):
	if not m.get("waiting",false) or m.actions.size()>=2 or now>=m.due:return false
	var today=Time.get_date_string_from_system()
	return m.get("wait_day",today)==today

func choose(p,now,postponed=[],group=""):
	if not group:group=focus_group(p)
	var saved=p.checkpoint.get("target","")
	if saved and saved in group and saved not in postponed:return p.checkpoint
	# Interleave the least practised keys, varying the order after each pass.
	var least=fewest(p,group)
	var base=least-least%REPEATS
	var start=(least%REPEATS)%group.length()
	var candidates=group.substr(start)+group.left(start)
	var best=""
	var lowest=INF
	for k in candidates:
		var m=p.skills.get("symbol."+k,{})
		if waiting(m,now):continue
		var rank=clampi(finds(p,k)-base,0,REPEATS)
		if m and not finds(p,k):rank+=1
		if k==repeated:rank+=REPEATS+1
		# An unanswered sign goes behind every available key, oldest miss first.
		if k in postponed:rank=2*(REPEATS+1)+postponed.find(k)
		if rank<lowest:
			best=k
			lowest=rank
	if not best or (consecutive>=2 and repeated==best):
		consecutive=0
		return {}
	var skill="symbol."+best
	var m=p.skills.get(skill,{})
	var hint=maxi(0,m.last_hint-1) if m else 3
	var progress=finds(p,best)-base
	if progress==0 and m and m.level<4:hint=maxi(2,hint)
	if progress>=2 and hint<=1:hint=0
	var question={"target":best,"hint":hint,"zone":"blocks","skill":skill}
	var course=p.get("course",{})
	if same_symbol(course,best):
		question.hint=maxi(question.hint,course.get("hint",0))
		if course.has("attempt"):question.attempt=course.attempt
	return question

# A single-letter classroom stop can also be answered on the road or at
# the wall. Spelling and multi-letter drills own independent progress.
static func same_symbol(course,key):
	return course.get("kind")=="symbol" and course.sequence==key

static func finish_stop(p,key):
	if p.checkpoint.get("target")!=key:return
	p.checkpoint={}
	if same_symbol(p.get("course",{}),key):p.erase("course")

func action(p,which):
	for m in p.skills.values():
		if m.waiting and m.actions.size()<2 and not m.actions.has(which):m.actions.append(which)

# Keep only the first mistaken key of the current prompt, never a typed line.
static func remember(question,hint,first,shown,first_at,reaction):
	question.hint=hint
	if first!=null and not question.has("attempt"):
		question.attempt={"key":first,"shown":shown,"at":first_at,"latency":int(reaction*1000)}

func record(p,t):
	var symbol=t.skill=="symbol."+t.target
	var prev=finds(p,t.target) if symbol else 0
	var found=symbol and t.first_key!=null and t.result in ["independent","assisted"]
	t.session=session
	p.trials.append(t)
	var m=p.skills.get(t.skill,{"level":0,"history":[],"since":0,"streak":0,"due":t.at+86400,"zones":[],"waiting":false,"actions":[],"last_hint":3})
	p.skills[t.skill]=m
	if symbol:m.finds=prev+int(found)
	m.last_hint=t.hint
	if t.hint==3 or t.result=="demo":m.level=maxi(1,m.level)
	if t.first_key!=null and t.result not in ["skip","demo"]:
		m.history.append([session,t.result=="independent"])
		if m.history.size()>5:m.history.pop_front()
	if t.result=="independent":
		m.level=maxi(m.level,3)
		if m.since==0:m.since=t.at
		if not m.zones.has(t.zone):m.zones.append(t.zone)
		m.waiting=false
		m.due=t.at+DAYS[mini(4,m.streak)]*86400
		m.streak+=1
		var correct=0
		var games={}
		for row in m.history:
			if row[1]:
				correct+=1
				games[row[0]]=true
		if correct>=4 and games.size()>=2:
			m.level=maxi(4,m.level)
			if t.at-m.since>=7*86400 and m.zones.size()>=2:m.level=5
	else:
		m.streak=0
		m.waiting=true
		m.wait_day=t.get("day",Time.get_date_string_from_system())
		m.actions=[]
		m.due=t.at+86400
		if t.result in ["assisted","retry"]:m.level=maxi(m.level,2)
	consecutive=consecutive+1 if repeated==t.target else 1
	repeated=t.target
	if found and prev==REPEATS-1:
		var i=stage_of(t.target)
		if i>=0 and complete(p,i):Rewards.earn(p,"stage."+str(i+1))
	if t.skill.begins_with("symbol.") and t.result!="skip":p.index=p.get("index",0)+1
	p.trials=p.trials.filter(func(r):return r.at>=t.at-86400*30)
	var streak=p.get("chain",0)
	var success=t.result=="independent"
	if success or t.result=="skip":
		streak=(maxi(0,streak)+1) if success else (mini(0,streak)-1)
		if abs(streak)>=2:
			p.ratio=clampi(p.get("ratio",10)+sign(streak)*10,10,50)
			streak=0
	else:streak=0
	p.chain=streak

static func summary(trials):
	var r={"valid":0,"independent":0,"assisted":0,"skip":0,"correct":0,"help":0,"median":0,"errors":0}
	var times=[]
	for t in trials:
		if t.result=="skip":
			r.skip+=1
			continue
		if t.result=="demo":continue
		if t.result=="assisted":r.assisted+=1
		if t.first_key==null:continue
		r.valid+=1
		if t.result=="independent":r.independent+=1
		if t.hint>0:r.help+=1
		if t.first_key==t.target:r.correct+=1
		else:r.errors+=1
		times.append(t.get("latency",0))
	if times:
		times.sort()
		r.median=(times[times.size()/2]+times[(times.size()-1)/2])/2
	return r

# One consistent queue for the child practice round and parent preview.
static func review_keys(p,now,limit=4):
	var items=[]
	var pool=p.settings.get("letters","")
	for skill in p.skills:
		if not skill.begins_with("symbol."):continue
		var k=skill.get_slice(".",1)
		if pool and k not in pool:continue
		var m=p.skills[skill]
		if waiting(m,now):continue
		if m.due<=now or m.waiting:
			items.append({"k":k,"priority":m.level*1e11+m.due})
	items.sort_custom(func(a,b):return a.priority<b.priority)
	return items.slice(0,limit).map(func(a):return a.k)

static func dates(today,days):
	var end=Time.get_unix_time_from_datetime_string(today+"T00:00:00")
	return range(days).map(func(i):return Time.get_date_string_from_unix_time(end-i*86400))

static func usage(p,today,days=7):
	var seconds=0.
	var practice=0.
	for date in dates(today,days):
		var day=p.usage.get(date,{})
		seconds+=day.get("time",0)
		practice+=day.get("learn",0)
	return {"total":seconds,"practice":practice,"percent":100.*practice/maxf(1.,seconds)}

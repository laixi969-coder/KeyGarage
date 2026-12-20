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

# Level 2 is the first real keypress with help. A demo or skip reaches at most 1.
# Existing saves automatically get credit, even after their detailed trials expire.
static func lit(p,key):
	return p.skills.get("symbol."+key,{}).get("level",0)>=2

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

func choose(p,now,postponed=[]):
	var pool=p.settings.get("letters","")
	if p.checkpoint.has("target") and p.checkpoint.target not in postponed and (not pool or p.checkpoint.target in pool):
		return p.checkpoint
	var current=stage(p)
	var advancing=not pool and current<STAGES.size()
	var candidates=[]
	if advancing:
		# Let the child discover the rest of this stage before retrying a skipped key.
		for seen in [false,true]:
			for key in STAGES[current]:
				if p.skills.has("symbol."+key)==seen and not lit(p,key):candidates.append(key)
		# If the last new letter needs a break, use a familiar key before the next gate.
		for key in STAGES[current]:
			if lit(p,key):candidates.append(key)
	else:
		if not pool:pool="".join(STAGES)
		candidates=review_keys(p,now)
		for offset in pool.length():
			var k=pool[(int(p.get("index",0))+offset)%pool.length()]
			if not candidates.has(k):candidates.append(k)
	# Prefer a different letter even when the previous one is already due.
	if candidates.has(repeated):
		candidates.erase(repeated)
		candidates.append(repeated)
	# On the road, rotate past unanswered letters before repeating a prompt.
	for key in postponed:
		if key in candidates:
			candidates.erase(key)
			candidates.append(key)
	for key in candidates:
		if consecutive>=2 and repeated==key:continue
		var skill="symbol."+key
		var m=p.skills.get(skill,{})
		if waiting(m,now):continue
		var hint=maxi(0,m.last_hint-1) if m else 3
		return {"target":key,"hint":hint,"zone":"blocks","skill":skill}
	consecutive=0
	return {}

func action(p,which):
	for m in p.skills.values():
		if m.waiting and m.actions.size()<2 and not m.actions.has(which):m.actions.append(which)

func record(p,t):
	var earns_key=t.skill=="symbol."+t.target and t.result in ["independent","assisted"] and not lit(p,t.target)
	t.session=session
	p.trials.append(t)
	var m=p.skills.get(t.skill,{"level":0,"history":[],"since":0,"streak":0,"due":t.at+86400,"zones":[],"waiting":false,"actions":[],"last_hint":3})
	p.skills[t.skill]=m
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
	if earns_key:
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

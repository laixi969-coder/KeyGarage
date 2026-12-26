extends RefCounted
var left=0.0
var seen=[]
var date=""
var active=0.0

func start(p):
	date=Time.get_date_string_from_system()
	var today=p.usage.get(date,{"time":0.0,"seen":[],"learn":0.0})
	p.usage[date]=today
	left=0.0 if today.get("ended",false) else maxf(0,today.get("cap",p.settings.get("minutes",15)*60)+today.get("extra",0)-today.time)
	# Reopening a spent session must not buy one frame from float drift.
	if is_zero_approx(left):left=0.
	seen=today.seen
	for n in [300,180,60]:
		if left<n and not seen.has(n):seen.append(n)

func end_early(p):
	start(p)
	p.usage[date].ended=true
	left=0.

func grant_five(p):
	start(p)
	var today=p.usage[date]
	if today.get("ended",false) or left<=0:
		today.cap=today.time
		today.extra=0
	today.ended=false
	today.extra=today.get("extra",0)+300
	start(p)
	# Only rearm thresholds the extended session will cross again.
	for n in [300,180,60,0]:
		if n<left:seen.erase(n)

func advance(dt,paused=false):
	var alerts=[]
	if paused:return alerts
	left=maxf(0,left-dt)
	active+=dt
	for n in [300,180,60,0]:
		if left<=n and not seen.has(n):
			seen.append(n)
			alerts.append(n)
	return alerts

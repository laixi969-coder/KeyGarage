extends RefCounted
var left=0.0
var seen=[]
var date=""
var active=0.0

func start(p):
	date=Time.get_date_string_from_system()
	var today=p.usage.get(date,{"time":0.0,"seen":[],"learn":0.0})
	p.usage[date]=today
	left=0.0 if today.get("ended",false) else maxf(0,p.settings.get("minutes",15)*60+today.get("extra",0)-today.time)
	seen=today.seen
	for n in [300,180,60]:
		if left<n and not seen.has(n):seen.append(n)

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

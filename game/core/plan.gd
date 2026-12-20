extends RefCounted

const NAMES={"撞击场":"blocks","积木场":"blocks","车库":"garage","赛道":"track","城市":"city"}
static func parse(line,p):
	var re=RegEx.new()
	re.compile("^(今天|明天)?在?(撞击场|积木场|车库|赛道|城市)(复习|练习)([A-Z](?:[和、,，][A-Z]){0,3})(?:[，,]?不考试)?[。]?$")
	var m=re.search(line.to_upper().replace(" ",""))
	if not m:return {}
	var zone=NAMES[m.get_string(2)]
	if zone in p.settings.get("off",[]):return {}
	var letters=[]
	for k in m.get_string(4):
		if k in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" and not letters.has(k):letters.append(k)
	var tomorrow=m.get_string(1)=="明天"
	var date=Time.get_date_string_from_system()
	if tomorrow:date=Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date+"T00:00:00")+86400)
	return {"when":date,"zone":zone,"label":m.get_string(2),"targets":letters,"progress":0,"max_trials":4,"mode":"practice","allow_skip":true}

static func approve(p,plan):
	if not plan or plan.zone in p.settings.get("off",[]):return false
	for existing in p.plans:
		if existing.when==plan.when and existing.zone==plan.zone and existing.targets==plan.targets and existing.progress<existing.targets.size():return true
	p.plans.append(plan.duplicate(true))
	return true

static func current(p):
	var today=Time.get_date_string_from_system()
	for item in p.plans:
		if item.get("skipped_on","")==today:continue
		if item.progress>=item.targets.size() or item.when>today:continue
		if item.zone not in p.settings.get("off",[]):return item
	return {}

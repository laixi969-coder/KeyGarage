extends RefCounted

const VERSION = 1
const Vocabulary=preload("res://core/vocabulary.gd")
const Gowns=preload("res://core/gowns.gd")
const Notes=preload("res://core/notes.gd")
const UNREADABLE="存档无法读取，已保留原文件"
const MAX_BYTES = 12*1024*1024
var root := "user://profiles/"
var error := ""

func id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func fresh() -> Dictionary:
	return {"version":VERSION,"id":id(),"nickname":"小车手","theme":"comet","paint":2,
	"coins":0,"awards":{},"trials":[],"skills":{},"checkpoint":{},"settings":{},
	"usage":{},"visits":{},"plans":[],"wardrobe":{"rim":2,"fin":0},"album":[]}

# All app-managed paths are under user://. Check each existing component
# before opening it. A user-selected external import is read-only.
static func local_path(path:String) -> bool:
	if not path.begins_with("user://"):return false
	var parent="user://"
	for name in path.trim_prefix("user://").split("/",false):
		if name in [".",".."]:return false
		var folder=DirAccess.open(parent)
		if folder and folder.is_link(name):return false
		parent=parent.path_join(name)
	return true

func plain_files(key,names):
	if not legal(key) or not local_path(root+key):return false
	var folder=DirAccess.open(root+key)
	if folder:
		for name in names:
			if folder.is_link(name):return false
	return true

func ids() -> PackedStringArray:
	var result := PackedStringArray()
	if local_path(root) and DirAccess.dir_exists_absolute(root):
		for key in DirAccess.get_directories_at(root):
			if legal(key): result.append(key)
	return result

func legal(key:String) -> bool:
	return key.length()==32 and key.is_valid_hex_number(false) and not key.begins_with("-") and not key.begins_with("+")

func read(path:String, key:String, expected_body="") -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES:
		error="无法打开档案或文件超过 12 MiB"
		return {}
	var json=JSON.new()
	if json.parse(file.get_as_text())!=OK:return {}
	var doc=json.data
	if not doc is Dictionary or not number(doc.get("version",0)): return {}
	if doc.get("version",0)>VERSION:
		error = "此档案需要新版小小车库"
		return {}
	if doc.get("version")!=VERSION:return {}
	var body = doc.get("body","")
	if not body is String or body.sha256_text()!=doc.get("digest"): return {}
	if expected_body!="" and body!=expected_body:return {}
	if json.parse(body)!=OK:return {}
	var data=json.data
	if data is Dictionary and number(data.get("version")) and data.version>VERSION:
		error="此档案需要新版小小车库"
		return {}
	if not data is Dictionary or not data.get("id") is String or not legal(data.id) or (key!="" and data.id!=key) or data.get("version")!=VERSION: return {}
	var template = fresh()
	for field in template:
		var kind = typeof(data.get(field))
		if kind != typeof(template[field]) and not (kind==TYPE_FLOAT and typeof(template[field])==TYPE_INT): return {}
	return validated(data)

func load_profile(key:String) -> Dictionary:
	error = ""
	if not plain_files(key,["save.json","save.bak","save.tmp"]):
		error="档案路径不可用，请检查是否为链接"
		return {}
	for suffix in ["json","bak","tmp"]:
		var p = read(root+key+"/save."+suffix,key)
		if error!="": return {}
		if not p.is_empty(): return p
	error=UNREADABLE
	return {}

const DETAIL_DAYS=30
var retention_warning=false

static func trim(p):
	var cutoff=int(Time.get_unix_time_from_system())-DETAIL_DAYS*86400
	var changed=false
	for q in [p.get("course",{}),p.checkpoint]:
		if not q is Dictionary or not q.get("attempt") is Dictionary:continue
		var at=q.attempt.get("at")
		if (at is int or at is float) and at<cutoff:
			q.erase("attempt")
			changed=true
	var current=p.trials.filter(func(t):return t.at>=cutoff)
	if current.size()==p.trials.size():return changed
	p.trials=current
	return true

# Only handle this application's snapshots. Unknown files and unreadable
# originals are never removed or rewritten.
func expire_details():
	retention_warning=false
	for key in ids():
		var folder=root+key+"/"
		var dir=DirAccess.open(folder)
		if not dir or DirAccess.open(root).is_link(key) or dir.is_link("trim.tmp"):
			retention_warning=true
			continue
		for name in dir.get_files():
			if name in ["certificate.html","trim.tmp"] or not owned(name):continue
			if dir.is_link(name):
				retention_warning=true
				continue
			var data=read(folder+name,key)
			if not data:
				retention_warning=true
				continue
			if not trim(data):continue
			var temp=folder+"trim.tmp"
			if not write(temp,data) or DirAccess.rename_absolute(temp,folder+name)!=OK:
				retention_warning=true
	error=""

# A v1 reader only knows three dresses and three roads. Keep their short
# formats on disk. Never mutate the live profile for the benefit of old builds.
func snapshot_body(p):
	var copy=p.duplicate()
	var outfit=p.get("palace",{})
	var slot=outfit.get("dress",0) if outfit is Dictionary else 0
	if whole(slot,3,Gowns.SETS.size()-1):
		copy.palace=outfit.duplicate()
		copy.palace.gown=slot
		copy.palace.dress=Gowns.legacy_slot(slot)
	var d=p.get("dispatch",{})
	if d is Dictionary and d.get("zone")=="track" and d.get("island")==true and d.has("station") and d.has("backward") and d.has("route") and not p.has("road_start"):
		copy.dispatch=d.duplicate()
		copy.road_start={"route":d.route,"station":d.station,"backward":d.backward,"card":d.get("card")}
		copy.dispatch.erase("station")
		copy.dispatch.erase("backward")
		if whole(d.route,4,4):copy.dispatch.erase("route")
	return JSON.stringify(copy)

func write(path:String, p:Dictionary) -> bool:
	trim(p)
	var body = snapshot_body(p)
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"version":VERSION,"body":body,"digest":body.sha256_text()}))
	f.close()
	return not read(path,p.id,body).is_empty()

# JSON reads every number as a float. Deep dictionary equality treats
# rebuilt integer fields as edits, losing the last distinct recovery point.
static func same_progress(a,b):
	if typeof(a)!=typeof(b):
		return (a is int and b is float or a is float and b is int) and a==b
	if a==b:return true
	# Fractional play time can round at the last decimal written to disk.
	if a is float:return JSON.stringify(a)==JSON.stringify(b)
	if a is Dictionary:
		if a.size()!=b.size():return false
		for key in a:
			if not b.has(key) or not same_progress(a[key],b[key]):return false
		return true
	if a is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not same_progress(a[i],b[i]):return false
		return true
	return false

func commit_snapshot(p:Dictionary) -> bool:
	error=""
	if p.version!=VERSION or not plain_files(p.id,["save.json","save.bak","save.tmp","write.tmp","prior.tmp"]):
		error="请检查档案版本和存档路径，不能使用链接"
		return false
	var dir = root+p.id+"/"
	if DirAccess.make_dir_recursive_absolute(dir)!=OK: return false
	var dest = dir+"save.json"
	var previous = read(dest,p.id)
	if error!="": return false
	var backup=read(dir+"save.bak",p.id)
	if error!="":return false
	trim(p)
	# Opening a profile or returning home must not rotate away the last
	# distinct recovery point. Keep the first backup on a new profile.
	if previous and backup and same_progress(previous,p):return true
	var temp=dir+"save.tmp"
	if FileAccess.file_exists(temp):
		# After interruption this file can be the only readable copy.
		read(temp,p.id)
		if error or not write(dir+"write.tmp",p):return false
		if DirAccess.rename_absolute(dir+"write.tmp",temp)!=OK:return false
	elif not write(temp,p):return false
	if not previous.is_empty():
		if trim(previous):
			if not write(dir+"prior.tmp",previous):return false
		elif DirAccess.copy_absolute(dest,dir+"prior.tmp")!=OK:return false
		if DirAccess.rename_absolute(dir+"prior.tmp",dir+"save.bak")!=OK: return false
	elif FileAccess.file_exists(dest):
		if DirAccess.copy_absolute(dest,dir+"damaged-"+id())!=OK: return false
	return DirAccess.rename_absolute(temp,dest)==OK

func export_profile(p):
	if not plain_files(p.id,["archive.tmp","export.json"]):return false
	var folder=root+p.id+"/"
	return write(folder+"archive.tmp",p) and DirAccess.rename_absolute(folder+"archive.tmp",folder+"export.json")==OK

func restore(key):
	if not plain_files(key,["save.json","export.json"]):return {}
	var path=root+key+"/"
	error=""
	read(path+"save.json",key)
	if error:return {}
	var data=read(path+"export.json",key)
	if not data:return {}
	var current=load_profile(key)
	if current:
		if data.theme!=current.theme:return {}
		data.usage=current.usage
		data.settings=current.settings
	elif error!=UNREADABLE:return {}
	if not commit_snapshot(data):return {}
	return data

const OWNED_FILES=["save.json","save.bak","save.tmp","write.tmp","prior.tmp","archive.tmp","export.json","certificate.html","trim.tmp"]
const REMOVING="removing-"
var cleanup_pending=false

func owned(name):
	return name in OWNED_FILES or (name.begins_with("damaged-") and legal(name.trim_prefix("damaged-")))

func checked_files(name):
	if not local_path(root):return null
	var base=DirAccess.open(root)
	if not base or base.is_link(name):return null
	var dir=DirAccess.open(root+name)
	if not dir:return null
	dir.include_hidden=true
	if dir.get_directories().size()>0:return null
	var files=dir.get_files()
	for file in files:
		if dir.is_link(file):return null
		if not owned(file):
			return null
	return files

func finish_removal(name):
	var files=checked_files(name)
	if files==null:return false
	for file in files:
		if DirAccess.remove_absolute(root+name+"/"+file)!=OK:return false
	return DirAccess.remove_absolute(root+name)==OK

func retry_removals():
	cleanup_pending=false
	if not local_path(root) or not DirAccess.dir_exists_absolute(root):return
	for name in DirAccess.get_directories_at(root):
		if name.begins_with(REMOVING) and legal(name.trim_prefix(REMOVING)):
			if not finish_removal(name):cleanup_pending=true

func erase_profile(key):
	if not legal(key) or checked_files(key)==null:return false
	var pending=REMOVING+key
	if DirAccess.dir_exists_absolute(root+pending):return false
	# This rename is the commit point. Never expose a half-deleted active driver.
	if DirAccess.rename_absolute(root+key,root+pending)!=OK:return false
	if not finish_removal(pending):cleanup_pending=true
	return true

func number(n,lo=0,hi=100000000000):
	return (n is float or n is int) and is_finite(n) and n>=lo and n<=hi

func alphabet(s,limit):
	if not s is String or not s or s.length()>limit:return false
	for c in s:
		if c not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":return false
	return true

# Treat a selected backup as untrusted input. Never use the incoming path or ID to write.
func preview(path):
	error=""
	return read(path,"")

func whole(n,lo=0,hi=100000000000):
	return number(n,lo,hi) and floor(n)==n

func validated(p):
	if not p or p.theme not in ["comet","castle"] or p.nickname.length()>10:return {}
	if p.has("notebook") and not Notes.valid(p.notebook):return {}
	# A v1 reader can replace or finish a task without removing its departure.
	# Validate the two formats separately before matching them by task and route.
	var start=p.get("road_start",{})
	if p.has("road_start"):
		if not start is Dictionary or start.size()!=4 or not Notes.valid_card(start.get("card")):return {}
		if not whole(start.get("route"),1,4) or not whole(start.get("station"),0,7) or not start.get("backward") is bool:return {}
		p.erase("road_start")
	if p.has("dispatch"):
		var d=p.dispatch
		if not d is Dictionary or p.theme!="comet":return {}
		if not Notes.valid_card(d.get("card")) or d.get("zone") not in ["city","track","stunt","blocks"]:return {}
		for field in ["island","review","helped","corrected"]:
			if not d.get(field) is bool:return {}
		if d.island and d.zone!="track":return {}
		if d.has("route"):
			if not d.island:return {}
			if d.has("station"):
				if start or d.size()!=9 or not whole(d.route,1,4) or not whole(d.station,0,7) or not d.get("backward") is bool:return {}
			elif d.size()!=7 or not whole(d.route,1,3):return {}
		elif d.size()!=6:return {}
		if start and start.card==d.card and d.island and d.get("route",4)==start.route:
			d.route=int(start.route)
			d.station=int(start.station)
			d.backward=start.backward
	var palace=p.get("palace",{})
	if not palace is Dictionary:return {}
	if not whole(palace.get("dress",0),0,Gowns.SETS.size()-1):return {}
	var styles=[]
	if palace.has("looks"):
		var looks=palace.looks
		if not looks is Array or looks.size()!=3:return {}
		for style in looks:
			if not style is Dictionary:return {}
			if not style.is_empty():styles.append(style)
	if palace.has("show"):
		var play=palace.show
		if p.theme!="castle" or not play is Dictionary or play.size()!=2:return {}
		if not play.get("acts") is Array or play.acts.size()!=3 or not play.get("costume") is Dictionary:return {}
		for i in 3:
			if not whole(play.acts[i],0,2):return {}
			play.acts[i]=int(play.acts[i])
		styles.append(play.costume)
	for style in styles:
		if style.size()!=Gowns.FIELDS.size():return {}
		for field in Gowns.FIELDS:
			var limit=Gowns.SETS.size()-1 if field=="dress" else 2
			if not whole(style.get(field),0,limit):return {}
			style[field]=int(style[field])
	if palace.has("gown"):
		if not whole(palace.gown,3,Gowns.SETS.size()-1) or not whole(palace.get("dress"),0,2):return {}
		# If the old app switched dresses, honour the newly chosen colour.
		if palace.dress==Gowns.legacy_slot(palace.gown):palace.dress=palace.gown
		palace.erase("gown")
	for k in ["hair","crown","sticker","cheek","lips","roof","food"]:
		if not whole(palace.get(k,0),0,2):return {}
	if not whole(palace.get("built",0),0,9) or not whole(palace.get("sleep",0),0,3) or not whole(palace.get("meal",0),0,3):return {}
	if palace.get("room","build") not in ["build","dress","make","eat","bed","flowers","rabbit"]:return {}
	if not whole(palace.get("hops",0),0,6):return {}
	var flowers=palace.get("flowers",[])
	if not flowers is Array or flowers.size()>3:return {}
	for tint in flowers:
		if not whole(tint,0,2):return {}
	for k in ["typed","clean_typing","edits"]:
		if not whole(p.get(k,0)):return {}
	if p.get("clean_typing",0)>p.get("typed",0):return {}
	var s=p.settings
	for k in p:
		if k in ["index","week","coins"] or k.ends_with("_index"):
			if not whole(p[k]):return {}
	if not whole(p.get("ratio",0),0,50):return {}
	for k in ["low","quiet","voice","no_class"]:
		if not s.get(k,false) is bool:return {}
	if not p.wardrobe.get("rally",false) is bool:return {}
	var bike=p.get("bike",{})
	if not bike is Dictionary or not bike.get("selected",false) is bool or not bike.get("wings",false) is bool:return {}
	if not whole(bike.get("paint",1),0,5) or not whole(bike.get("rim",0),0,3) or not whole(bike.get("screen",1),0,2):return {}
	for k in ["opened","redeemed"]:
		if not p.get(k,false) is bool:return {}
	for value in p.awards.values():
		if not number(value):return {}
	for k in ["paint","work_paint"]:
		if not whole(p.get(k,0),0,5):return {}
	if not whole(p.get("chain",0),-2,2) or not whole(p.get("level",1),1,5):return {}
	if not whole(s.get("minutes",15),1,180) or not whole(s.get("ratio",0),0,50):return {}
	if not whole(s.get("wait",6),1,60) or not whole(s.get("lock",0),0,5) or not whole(s.get("guide",0),0,3):return {}
	if not s.get("speaker","") is String or not s.get("off",[]) is Array or not s.get("hidden",[]) is Array:return {}
	for zone in s.get("off",[]):
		if zone not in ["blocks","city","track","stunt","base"]:return {}
	for kind in s.get("hidden",[]):
		if not kind is String:return {}
	if s.get("letters","")!="" and not alphabet(s.letters,26):return {}
	for k in ["rim","hat","fin"]:
		if not whole(p.wardrobe.get(k,0),0,3):return {}
	if not p.get("actions",[]) is Array or not p.get("transfer",{}) is Dictionary:return {}
	# Legacy saves can contain a key twice after a JSON round trip. Each action counts once.
	var actions=[]
	for code in p.get("actions",[]):
		if not whole(code) or int(code) not in [KEY_A,KEY_S,KEY_D]:return {}
		var key=int(code)
		if key not in actions:actions.append(key)
	if p.has("actions"):p.actions=actions
	for v in p.get("transfer",{}).values():
		if not v is Array or v.size()!=2 or not v[0] is String or not v[1] is String:return {}
	for v in p.visits.values():
		if not whole(v):return {}
	for k in ["gift","work"]:
		if not p.get(k,"") is String:return {}
	for k in p.album:
		if not k is String:return {}
	var c=p.get("course",{})
	if not c is Dictionary:return {}
	if c:
		if c.get("kind") not in ["word","case","home","pinyin","symbol","finger","sound","week","plan","review","assembly","release"]:return {}
		if not alphabet(c.get("sequence"),26) or not whole(c.get("pos"),0,c.sequence.length()-1) or not whole(c.get("index"),0,25):return {}
		if c.kind=="assembly" and c.sequence!="ASDFJ":return {}
		if c.kind in ["word","pinyin"]:
			var words=Vocabulary.WORDS if c.kind=="word" else Vocabulary.PINYIN
			if c.index>=words.size() or c.sequence!=words[int(c.index)]:return {}
	else:p.erase("course")
	for q in [c,p.checkpoint]:
		if not whole(q.get("hint",0),0,3):return {}
		if q.has("attempt"):
			var a=q.attempt
			if not a is Dictionary or a.size()!=4 or not alphabet(a.get("key"),1) or not q.get("hint",0):return {}
			for field in ["shown","at","latency"]:
				if not whole(a.get(field)):return {}
	if p.checkpoint:
		if not alphabet(p.checkpoint.get("target"),1):return {}
		if p.checkpoint.has("skill") and p.checkpoint.skill!="symbol."+p.checkpoint.target:return {}
	for plan in p.plans:
		if not plan is Dictionary or not plan.get("targets") is Array or plan.targets.is_empty() or plan.targets.size()>4:return {}
		if not whole(plan.get("skips",0)) or not plan.get("skipped_on","") is String:return {}
		if plan.get("zone") not in ["garage","blocks","track","city"] or not plan.get("label") is String:return {}
		if not plan.get("when") is String or not whole(plan.get("progress"),0,plan.targets.size()):return {}
		for k in plan.targets:
			if not alphabet(k,1):return {}
	for day in p.usage.values():
		if not day is Dictionary or not day.get("ended",false) is bool or not number(day.get("cap",0)) or not number(day.get("time")) or not number(day.get("learn")) or not day.get("seen") is Array or not whole(day.get("extra",0)):return {}
		for n in day.seen:
			if not whole(n) or int(n) not in [0,60,180,300]:return {}
		day.seen=day.seen.map(func(value):return int(value))
	for k in p.skills:
		var m=p.skills[k]
		if not m is Dictionary or not m.get("wait_day","") is String or not m.get("waiting") is bool or not whole(m.get("level"),0,5) or not whole(m.get("last_hint"),0,3):return {}
		if k.begins_with("symbol.") and not alphabet(k.trim_prefix("symbol."),1):return {}
		if not whole(m.get("finds",0)):return {}
		for field in ["since","streak","due"]:
			if not whole(m.get(field)):return {}
		for field in ["actions","zones","history"]:
			if not m.get(field) is Array:return {}
		for field in ["actions","zones"]:
			for label in m[field]:
				if not label is String:return {}
		for row in m.history:
			if not row is Array or row.size()!=2 or not row[0] is String or not row[1] is bool:return {}
	for t in p.trials:
		if not t is Dictionary or not alphabet(t.get("target"),1) or not whole(t.get("at")) or not whole(t.get("hint"),0,3):return {}
		if not t.has("first_key") or (t.first_key!=null and not alphabet(t.first_key,1)):return {}
		if t.get("result") not in ["independent","assisted","demo","skip","retry"] or not t.get("day") is String or not t.get("skill") is String or not whole(t.get("latency",0)):return {}
	return p

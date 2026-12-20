extends RefCounted

const VERSION = 1
var root := "user://profiles/"
var error := ""

func id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func fresh() -> Dictionary:
	return {"version":VERSION,"id":id(),"nickname":"小车手","theme":"comet","paint":0,
	"coins":0,"awards":{},"trials":[],"skills":{},"checkpoint":{},"settings":{},
	"usage":{},"visits":{},"plans":[],"wardrobe":{},"album":[]}

func ids() -> PackedStringArray:
	var result := PackedStringArray()
	if DirAccess.dir_exists_absolute(root):
		for key in DirAccess.get_directories_at(root):
			if legal(key): result.append(key)
	return result

func legal(key:String) -> bool:
	return key.length()==32 and key.is_valid_hex_number(false) and not key.begins_with("-") and not key.begins_with("+")

func read(path:String, key:String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not doc is Dictionary or not number(doc.get("version",0)): return {}
	if int(doc.get("version",0))>VERSION:
		error = "此档案需要新版小小车库"
		return {}
	var body = doc.get("body","")
	if not body is String or body.sha256_text()!=doc.get("digest"): return {}
	var data = JSON.parse_string(body)
	if not data is Dictionary or not data.get("id") is String or not legal(data.id) or (key!="" and data.id!=key) or data.get("version")!=VERSION: return {}
	var template = fresh()
	for field in template:
		var kind = typeof(data.get(field))
		if kind != typeof(template[field]) and not (kind==TYPE_FLOAT and typeof(template[field])==TYPE_INT): return {}
	return data

func load_profile(key:String) -> Dictionary:
	error = ""
	if not legal(key): return {}
	for suffix in ["json","bak","tmp"]:
		var p = read(root+key+"/save."+suffix,key)
		if error!="": return {}
		if not p.is_empty(): return p
	error="存档无法读取，已保留原文件"
	return {}

func write(path:String, p:Dictionary) -> bool:
	var body = JSON.stringify(p)
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"version":VERSION,"body":body,"digest":body.sha256_text()}))
	f.close()
	var confirmed=read(path,p.id)
	return not confirmed.is_empty() and JSON.stringify(confirmed)==JSON.stringify(JSON.parse_string(body))

func commit_snapshot(p:Dictionary) -> bool:
	error=""
	if not legal(p.id) or p.version!=VERSION: return false
	var dir = root+p.id+"/"
	if DirAccess.make_dir_recursive_absolute(dir)!=OK: return false
	var dest = dir+"save.json"
	var previous = read(dest,p.id)
	if error!="": return false
	if not write(dir+"save.tmp",p): return false
	if not previous.is_empty():
		if DirAccess.copy_absolute(dest,dir+"prior.tmp")!=OK: return false
		if DirAccess.rename_absolute(dir+"prior.tmp",dir+"save.bak")!=OK: return false
	elif FileAccess.file_exists(dest):
		if DirAccess.copy_absolute(dest,dir+"damaged-"+id())!=OK: return false
	return DirAccess.rename_absolute(dir+"save.tmp",dest)==OK

func export_profile(p):
	var folder=root+p.id+"/"
	return write(folder+"archive.tmp",p) and DirAccess.rename_absolute(folder+"archive.tmp",folder+"export.json")==OK

func restore(key):
	if not legal(key):return {}
	var path=root+key+"/"
	error=""
	read(path+"save.json",key)
	if error:return {}
	var data=read(path+"export.json",key)
	if not data:return {}
	var current=load_profile(key)
	if current:
		data.usage=current.usage
	if not commit_snapshot(data):return {}
	return data

func erase_profile(key):
	if not legal(key):return false
	var dir=root+key+"/"
	var files=DirAccess.get_files_at(dir)
	for name in files:
		if name not in ["save.json","save.bak","save.tmp","prior.tmp","archive.tmp","export.json","certificate.html"] and not name.begins_with("damaged-"):
			return false
	for name in files:
		if DirAccess.remove_absolute(dir+name)!=OK:return false
	return DirAccess.remove_absolute(root+key)==OK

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
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>12*1024*1024:return {}
	f.close()
	var p=read(path,"")
	if not p or p.theme!="comet" or p.nickname.length()>10:return {}
	var s=p.settings
	for k in ["index","week","finger_index","word_index","pinyin_index","han_index","ratio","coins"]:
		if not number(p.get(k,0)):return {}
	for k in ["paint","work_paint"]:
		if not number(p.get(k,0),0,5):return {}
	if not number(p.get("chain",0),-2,2) or not number(p.get("level",1),1,5):return {}
	if not number(s.get("minutes",15),1,180) or not number(s.get("ratio",0),0,50):return {}
	if not number(s.get("wait",6),1,60) or not number(s.get("lock",0),0,5) or not number(s.get("guide",0),0,3):return {}
	if not s.get("speaker","") is String or not s.get("off",[]) is Array or not s.get("hidden",[]) is Array:return {}
	if s.get("letters","")!="" and not alphabet(s.letters,26):return {}
	for k in ["rim","hat","fin"]:
		if not number(p.wardrobe.get(k,0),0,3):return {}
	if not p.get("actions",[]) is Array or not p.get("transfer",{}) is Dictionary:return {}
	for v in p.get("transfer",{}).values():
		if not v is Array or v.size()!=2 or not v[0] is String or not v[1] is String:return {}
	for v in p.visits.values():
		if not number(v):return {}
	for k in ["gift","work"]:
		if not p.get(k,"") is String:return {}
	for k in p.album:
		if not k is String:return {}
	var c=p.get("course",{})
	if not c is Dictionary:return {}
	if c:
		if c.get("kind") not in ["word","case","home","pinyin","symbol","finger","sound","week","plan","review","assembly","release"]:return {}
		if not alphabet(c.get("sequence"),26) or not number(c.get("pos"),0,c.sequence.length()-1) or not number(c.get("index"),0,25):return {}
		if c.kind=="assembly" and c.sequence!="ASDFJ":return {}
	if p.checkpoint:
		if not alphabet(p.checkpoint.get("target"),1) or not number(p.checkpoint.get("hint",0),0,3):return {}
		if not p.checkpoint.get("skill","") is String:return {}
	for plan in p.plans:
		if not plan is Dictionary or not plan.get("targets") is Array or plan.targets.size()>4:return {}
		if plan.get("zone") not in ["garage","blocks","track","city"] or not plan.get("label") is String:return {}
		if not plan.get("when") is String or not number(plan.get("progress"),0,plan.targets.size()):return {}
		for k in plan.targets:
			if not alphabet(k,1):return {}
	for day in p.usage.values():
		if not day is Dictionary or not number(day.get("time")) or not number(day.get("learn")) or not day.get("seen") is Array or not number(day.get("extra",0)):return {}
	for k in p.skills:
		var m=p.skills[k]
		if not m is Dictionary or not m.has("waiting") or not number(m.get("level"),0,5) or not number(m.get("last_hint"),0,3):return {}
		if k.begins_with("symbol.") and not alphabet(k.trim_prefix("symbol."),1):return {}
		for field in ["since","streak","due"]:
			if not number(m.get(field)):return {}
		for field in ["actions","zones","history"]:
			if not m.get(field) is Array:return {}
		for row in m.history:
			if not row is Array or row.size()!=2 or not row[0] is String:return {}
	for t in p.trials:
		if not t is Dictionary or not alphabet(t.get("target"),1) or not number(t.get("at")) or not number(t.get("hint"),0,3):return {}
		if not t.has("first_key") or (t.first_key!=null and not alphabet(t.first_key,1)):return {}
		if not t.get("result") is String or not t.get("day") is String or not t.get("skill") is String or not number(t.get("latency",0)):return {}
	return p

extends RefCounted

var file="user://guardian.json"
var failed=0
var until=0

func executable():
	var path=OS.get_executable_path().get_base_dir()+"/KeyLock"
	if OS.has_feature("editor"):path=ProjectSettings.globalize_path("res://../.tools/KeyLock")
	return path if FileAccess.file_exists(path) else ""

var lease={}
func claim(location):
	if lease:return "locked"
	var path=executable()
	if not path:return ""
	var proc=OS.execute_with_pipe(path,["--lease",ProjectSettings.globalize_path(location)])
	if not proc:return ""
	var status=proc.stdio.get_line().strip_edges()
	if status=="locked":lease=proc
	else:proc.stdio.close()
	return status

func release():
	if lease:
		lease.stdio.store_line("end")
		lease.stdio.flush()
		lease.stdio.close()
		lease={}

func derive(pin,salt):
	var path=executable()
	if not path or "\n" in pin or "\r" in pin:return ""
	var proc=OS.execute_with_pipe(path,[])
	if not proc:return ""
	proc.stdio.store_line(salt)
	proc.stdio.store_line(pin)
	proc.stdio.flush()
	var answer=proc.stdio.get_line().strip_edges()
	proc.stdio.close()
	return answer if answer.length()==64 else ""

func exists():
	return FileAccess.file_exists(file)

func verify(pin,rescue=false):
	if Time.get_ticks_msec()<until:return false
	var doc=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not doc is Dictionary:return false
	if rescue:doc=doc.get("recovery",{})
	if not doc.has("salt"):return false
	var key=derive(pin,doc.salt)
	if key!="" and key==doc.get("hash"):
		failed=0
		return true
	failed+=1
	until=Time.get_ticks_msec()+mini(60000,1000*int(pow(2,mini(failed,6))))
	return false

func create(pin):
	return not exists() and replace(pin)

func credential(pin):
	if pin.length()<4 or pin.length()>32 or pin.strip_edges().length()<4:return {}
	var salt=Crypto.new().generate_random_bytes(32).hex_encode()
	var key=derive(pin,salt)
	return {"salt":salt,"hash":key} if key else {}

func replace(pin):
	var doc=credential(pin)
	return doc and write(doc)

func issue():
	var doc=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not doc is Dictionary or not doc.has("hash"):return ""
	var token=Crypto.new().generate_random_bytes(12).hex_encode()
	doc.recovery=credential(token)
	if not doc.recovery or not write(doc):return ""
	return token

func write(doc):
	var store=preload("res://core/store.gd")
	if not store.local_path(file) or not store.local_path(file+".tmp"):return false
	var f=FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify(doc))
	f.close()
	if JSON.parse_string(FileAccess.get_file_as_string(file+".tmp"))!=doc:return false
	return DirAccess.rename_absolute(file+".tmp",file)==OK

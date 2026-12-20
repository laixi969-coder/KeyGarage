extends SceneTree
func _initialize():test.call_deferred()
func test():
	var guard=preload("res://core/guard.gd").new()
	var second=guard.get_script().new()
	var folder="user://qa/"+Crypto.new().generate_random_bytes(10).hex_encode()+"/"
	DirAccess.make_dir_recursive_absolute(folder)
	guard.file=folder+"guard.json"
	var ok=guard.create("test123") and guard.verify("test123") and not guard.verify("test321") and not guard.verify("test123")
	print("Guard create, verify, reject, throttle ",ok)
	second.file=guard.file
	var code=second.issue()
	var reset_ok=code.length()==24 and second.verify(code,true) and second.replace("changed123") and second.verify("changed123") and not second.verify(code,true)
	print("Single use recovery ",reset_ok)
	var path=folder+"test.lock"
	var lock_ok=guard.claim(path)=="locked" and second.claim(path)=="busy"
	guard.release()
	for i in 4:await process_frame
	lock_ok=lock_ok and second.claim(path)=="locked"
	second.release()
	print("Exclusive write lease and release ",lock_ok)
	quit(0 if ok and reset_ok and lock_ok else 1)

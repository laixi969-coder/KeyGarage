extends SceneTree
const Notes=preload("res://core/notes.gd")
var g
func _initialize():run.call_deferred()
func run():
	if OS.get_environment("KEYGARAGE_TEMP").is_empty() or not OS.get_user_data_dir().begins_with(OS.get_environment("KEYGARAGE_TEMP")+"/"):
		quit(1)
		return
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	g.typing.open(g)
	var t=g.typing
	var count=0
	var total=0
	for name in Notes.CARDS:
		if name=="tower":
			if not g.save() or g.db.load_profile(g.p.id).notebook.cards.size()!=45:
				print("FAIL driver save")
				quit(1)
				return
			g.home()
			g.welcome.enter(g,"castle")
			g.typing.open(g)
			t=g.typing
			count=0
		for kind in ["sentence","pinyin","pinyin+"]:
			t.topic=name
			t.requested=kind.trim_suffix("+")
			t.round_number=0
			t.next(g)
			if kind=="pinyin+":t.change_length(g)
			var row=(Notes.PHRASES if kind=="pinyin+" else Notes.CARDS)[name]
			if kind=="sentence":
				for k in row[2]:t.key(g,k.unicode_at(0))
				t.key(g,KEY_ENTER)
			else:
				for i in row[0].length():
					var code=Notes.spelling(row[1].split(" ")[i])
					for k in code:t.key(g,k.unicode_at(0))
					t.key(g,KEY_1+t.choices.find(row[0][i]))
			count+=1
			total+=1
			if not t.success or g.p.get("typed",0)!=count or g.p.get("clean_typing",0)!=count:
				print("FAIL ",kind," ",name)
				quit(1)
				return
			await process_frame
	if not g.save():
		quit(1)
		return
	var reloaded=g.db.load_profile(g.p.id)
	if not reloaded or reloaded.notebook.cards.size()!=63 or reloaded.notebook.sentence!=21 or reloaded.notebook.pinyin!=42 or total!=108:
		print("FAIL persisted deck")
		quit(1)
		return
	print("PASS 108 complete deliveries, including all words and sentences, survived save and reload")
	g.voice.enabled=true
	for line in g.voice.clips:
		var stream=g.voice.recording(line)
		if not stream or stream.get_length()<.12:
			print("FAIL missing offline audio")
			quit(1)
			return
	print("PASS ",g.voice.clips.size()," offline speech resources loaded from the release")
	g.quit()

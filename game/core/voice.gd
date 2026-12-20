extends Node
const BANK="res://assets/driver/"
var clips:Dictionary={}
var voices=[]
var last := ""
var quiet=false
var enabled := true:
	set(value):
		if not value:stop_speech()
		enabled=value
var english := false
var selected := "":
	set(value):
		if selected!=value:stop_speech()
		selected=value
var soft=false
var notes = AudioStreamPlayer.new()
var motor = AudioStreamPlayer.new()
var effects = AudioStreamPlayer.new()
var narration=AudioStreamPlayer.new()

# Only a completed listening question may unlock scoring. Menu speech and old
# callbacks have their own IDs so they cannot complete or revoke that question.
var ticket=0
var active=0
var question=0
var finished=0
var canceled=0

func _ready():
	if FileAccess.file_exists("res://data/voice.json"):
		var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/voice.json"))
		if data is Dictionary:clips=data
	if DisplayServer.get_name()!="headless":voices=DisplayServer.tts_get_voices()
	if voices:
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,on_finished)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED,on_canceled)
	motor.stream=wave(51,1.0,0,true)
	effects.max_polyphony=3
	add_child(motor)
	add_child(effects)
	add_child(notes)
	add_child(narration)
	if enabled:notes.stream=chord()

func mandarin():
	return voices.filter(func(v):return v.language.to_lower().replace("_","-") in ["zh-cn","zh-hans","zh-hans-cn"])

func speaker(en=false):
	if not enabled:return ""
	var choice=""
	for v in voices if en else mandarin():
		if en and not v.language.to_lower().replace("_","-").begins_with("en-us"):continue
		if not en and v.id==selected:return v.id
		if not choice or ("samantha" if en else "tingting") in v.id.to_lower():choice=v.id
	return choice

func recording(line):
	if not enabled or not clips.has(line):return null
	if selected and speaker()==selected:return null
	var name_id=clips[line]
	if not name_id is String or not name_id.is_valid_identifier():return null
	var path=BANK+name_id+".mp3"
	if not ResourceLoader.exists(path):return null
	var audio=load(path)
	if audio is AudioStreamMP3 and not audio.loop and audio.get_length()>0.:return audio
	return null

func can_listen(letter):
	return recording("找一找 "+letter)!=null or speaker()!=""

func speaking():
	return active!=0 or narration.playing

func say(line,en=false):
	speak(line,en,false)

func listen(letter):
	return speak("找一找 "+letter,false,true)

func speak(line,en,test):
	stop_speech()
	last=line
	english=en
	if not enabled or not line:return 0
	ticket+=1
	active=ticket
	if test:question=ticket
	var audio=null if en else recording(line)
	if audio:
		narration.stream=audio
		narration.finished.connect(on_finished.bind(ticket),CONNECT_ONE_SHOT)
		narration.play()
		if narration.playing:return ticket
		narration.finished.disconnect(on_finished.bind(ticket))
	var choice=speaker(en)
	if choice:
		DisplayServer.tts_speak(line,choice,82,1.06,.93,ticket,true)
		return ticket
	on_canceled(ticket)
	return 0

func on_finished(id):
	if not id or id!=active:return
	if id==question:finished=id
	active=0

func on_canceled(id):
	if not id or id!=active:return
	if id==question:canceled=id
	active=0

func stop_speech():
	if not active:return
	var id=active
	on_canceled(id)
	if narration.finished.is_connected(on_finished.bind(id)):
		narration.finished.disconnect(on_finished.bind(id))
		narration.stop()
	elif voices:
		DisplayServer.tts_stop()

func _exit_tree():
	if voices:
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,Callable())
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED,Callable())

func repeat():
	say(last,english)

func stop():
	stop_speech()
	motor.stop()
	effects.stop()
	notes.stop()

func wave(freq,duration,noise,loop=false):
	var samples=PackedByteArray()
	var length=int(duration*22050)
	samples.resize(length*2)
	for i in length:
		var t=i/22050.0
		var a=TAU*freq*t
		var f=sin(a)+.37*sin(2*a)+.21*sin(4*a)
		if loop: f+=.17*sin(7*a)
		else: f=(f+noise*randf_range(-1,1))*minf(1,t*60)*pow(1-t/duration,2)
		samples.encode_s16(i*2,clampi(int(f*9300),-32760,32760))
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	wav.data=samples
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=length
	return wav

func fx(crash=false):
	if quiet or not enabled: return
	effects.stream=wave(76 if crash else 660,.53 if crash else .26,1.45 if crash else 0.0)
	effects.volume_db=-9
	effects.play()

func rev(speed):
	if quiet or not enabled or abs(speed)<.2:
		motor.stop()
		return
	motor.volume_db=-24 if speaking() else -16
	motor.pitch_scale=1+minf(2.6,abs(speed)*.088)
	if not motor.playing: motor.play()

# Short, locally synthesized arrival chime. No backing track during lessons.
func chord():
	var wav=AudioStreamWAV.new()
	var samples=PackedByteArray()
	samples.resize(22050*3)
	for i in 33075:
		var v=0.
		for j in 4:
			var seconds=i/22050.-j*.136
			if seconds>0.:
				var a=seconds*TAU*[392.,493.88,587.33,783.99][j]
				v+=(sin(a)+.23*sin(2*a))*minf(seconds*85.,1.)*exp(-seconds*5.4)
		samples.encode_s16(i*2,int(v*6800))
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.data=samples
	return wav

func chime():
	if not enabled or quiet or soft:return
	notes.volume_db=-15
	notes.play()

func clack(phase):
	if quiet or soft or not enabled:return
	effects.stream=wave(121+phase*156,.142,.32)
	effects.volume_db=-15
	effects.play()

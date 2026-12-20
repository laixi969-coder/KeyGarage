extends Node
var voices = []
var last := ""
var quiet=false
var enabled := true
var english := false
var selected := ""
var soft=false
var notes = AudioStreamPlayer.new()
var motor = AudioStreamPlayer.new()
var effects = AudioStreamPlayer.new()

func _ready():
	if DisplayServer.get_name()!="headless": voices=DisplayServer.tts_get_voices()
	motor.stream=wave(51,1.0,0,true)
	effects.max_polyphony=3
	add_child(motor)
	add_child(effects)
	add_child(notes)
	if enabled:notes.stream=chord()

var ticket=0
var finished=0
var canceled=0

func speaker(en=false):
	if not enabled:return ""
	var choice=""
	for v in voices:
		var lang=v.language.to_lower().replace("_","-")
		if (lang.begins_with("en-us") if en else lang in ["zh-cn","zh-hans","zh-hans-cn"]):
			choice=v.id
			if v.id==selected or (not selected and "tingting" in v.id.to_lower()) or (en and "samantha" in v.id.to_lower()):break
	return choice

func say(line,en=false):
	last=line
	english=en
	var choice=speaker(en)
	if choice and line:DisplayServer.tts_speak(line,choice,82,1.06,.93,0,true)

func listen(letter):
	var choice=speaker()
	if not choice:return 0
	ticket+=1
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,on_finished)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED,on_canceled)
	last="找一找 "+letter
	english=false
	DisplayServer.tts_speak(last,choice,82,1.06,.93,ticket,true)
	return ticket

func on_finished(id):
	if id==ticket:finished=id

func on_canceled(id):
	if id==ticket:canceled=id

func _exit_tree():
	if ticket:
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,Callable())
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED,Callable())

func repeat():
	say(last,english)

func stop():
	if voices: DisplayServer.tts_stop()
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
	motor.volume_db=-24 if voices and DisplayServer.tts_is_speaking() else -16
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

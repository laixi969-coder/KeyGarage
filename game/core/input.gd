extends RefCounted
var held = {}
var waiting := false

func clear():
	held.clear()
	waiting=false

func fence():
	waiting=not held.is_empty()

func press(e:InputEventKey,typing=false) -> int:
	var k = e.physical_keycode if e.physical_keycode else e.keycode
	if not e.pressed:
		held.erase(k)
		if held.is_empty(): waiting=false
		return 0
	if e.echo or e.meta_pressed or e.ctrl_pressed or e.alt_pressed or held.has(k): return 0
	if not ((typing and k in [KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE]) or (k>=KEY_A and k<=KEY_Z) or (k>=KEY_0 and k<=KEY_9) or k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_SPACE,KEY_SHIFT]): return 0
	held[k]=true
	if waiting or k==KEY_SHIFT or e.shift_pressed: return 0
	return k

# A consumed key is still physically held, but cannot become a steering input.
func consume(k):
	if held.has(k):held[k]=false

func down(k):
	return not waiting and held.get(k,false)

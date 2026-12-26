extends Control
# Render the same distance samples as the in-car map. The highlighted segment
# remains at the same landmark while reversing the arrow and start line.
signal depart(station)
var pressed=-1
var points=PackedVector2Array()
var selected=0
var backward=false
var tint:Color
var small=false

func _init(road,color,mini=false,reverse=false):
	mouse_filter=MOUSE_FILTER_IGNORE if mini else MOUSE_FILTER_STOP
	tint=Color(color)
	small=mini
	backward=reverse
	for p in road.map:
		points.append((p-Vector2(85,85))*(.39 if mini else 2.13)+Vector2.ONE*(31 if mini else 179))

func marker(i):
	return points[i*20+(20 if backward else 0)]

func _gui_input(event):
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):return
	var nearest=-1
	var distance=24.
	for i in 8:
		var gap=marker(i).distance_to(event.position)
		if gap<distance:
			nearest=i
			distance=gap
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if nearest>=0 else CURSOR_ARROW
	if nearest>=0:highlight(nearest)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:pressed=nearest
		else:
			var go=pressed==nearest and nearest>=0
			pressed=-1
			if go:depart.emit(nearest)

func highlight(i):
	selected=i
	queue_redraw()

func _draw():
	if small:
		draw_polyline(points,Color("193353"),3.6,true)
		return
	var dark=Color("0b203a")
	for r in [63.,121.,170.]:
		draw_arc(Vector2(179,179),r,0,TAU,96,Color("739cca38"),1.5,true)
	draw_polyline(points,dark,26,true)
	draw_polyline(points,Color("496989"),15,true)
	draw_polyline(points,Color("9bb6cd"),2,true)
	var j=selected*20
	draw_polyline(points.slice(j,j+21),tint,16,true)
	var dir=-1 if backward else 1
	var center=points[j+10]
	var ahead=(points[j+10+dir]-center).normalized()
	var side=ahead.orthogonal()
	draw_colored_polygon(PackedVector2Array([center+ahead*9,center-ahead*7+side*6,center-ahead*7-side*6]),dark)
	for i in 8:
		var pt=marker(i)
		draw_circle(pt,16,dark)
		draw_circle(pt,13,tint if i==selected else Color("c9dfef"))
		draw_string(ThemeDB.fallback_font,pt+Vector2(-10,6),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,20,17,dark)

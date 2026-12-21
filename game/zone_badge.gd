extends Control

const INK=Color("12223e")
const PEARL=Color("fff9e9")
const LEMON=Color("ffcf47")
const AQUA=Color("56e3ea")
const CAR=Color("ff692b")
var kind

var paint:Color
var biking:bool

func _init(i,vehicle):
	paint=vehicle.active_paint().albedo_color
	biking=vehicle.biking
	kind=i
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(134,103)

func bar(x,y,w,h,c,r=4):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(x,y,w,h))

func _draw():
	draw_circle(Vector2(67,51),49,Color("102b48"))
	match kind:
		0:
			bar(24,32,86,59,PEARL)
			bar(34,40,66,51,INK)
			for j in 3:bar(38,42+6*j,58,4,AQUA,1)
			draw_polyline(PackedVector2Array([Vector2(14,38),Vector2(67,10),Vector2(120,38)]),LEMON,10,true)
			if biking:
				for x in [47,86]:draw_circle(Vector2(x,82),10,PEARL,false,5,true)
				draw_line(Vector2(86,82),Vector2(75,57),paint,6,true)
				draw_line(Vector2(47,82),Vector2(67,69),paint,7,true)
				bar(52,63,29,13,paint,6)
			else:
				bar(43,61,48,22,paint,11)
				bar(37,74,60,15,paint,6)
				for i in [44,81]:bar(i,77,10,6,PEARL,2)
		1:
			for i in 3:
				var x=[23,69,47][i]
				var y=[57,57,21][i]
				var c=[CAR,AQUA,LEMON][i]
				bar(x,y,43,33,c)
				bar(x+4,y+23,35,7,c.darkened(.18))
				for j in [5,25]:bar(x+j,y-6,12,7,c)
		2:
			draw_line(Vector2(34,10),Vector2(34,94),LEMON,7,true)
			draw_circle(Vector2(34,10),6,LEMON)
			for i in 4:
				for j in 5:
					bar(37+15*j,12+i*14+4*sin(j*1.2),15.5,14.5,PEARL if (i+j)%2==0 else INK,0)
		3:
			for i in 3:
				var h=[53,79,38][i]
				var x=23+31*i
				bar(x,90-h,27,h,[AQUA,PEARL,CAR][i])
				for j in int((h-5)/14):bar(x+5,97-h+j*14,17,6,INK,1)
			draw_circle(Vector2(98,20),12,LEMON)
		4:
			draw_arc(Vector2(90,37),27,0,TAU,44,LEMON,9,true)
			draw_colored_polygon(PackedVector2Array([Vector2(11,87),Vector2(84,54),Vector2(84,87)]),CAR)
			draw_line(Vector2(11,84),Vector2(84,51),PEARL,6,true)
			draw_line(Vector2(35,45),Vector2(59,34),AQUA,5,true)
			draw_line(Vector2(28,57),Vector2(64,41),AQUA,5,true)
		5:
			bar(64,11,6,25,PEARL)
			draw_circle(Vector2(67,10),7,LEMON)
			bar(14,40,107,30,paint,8)
			bar(23,23,89,66,PEARL,22)
			bar(28,32,79,46,INK,17)
			for x in [45,79]:bar(x,43,10,22,AQUA,5)

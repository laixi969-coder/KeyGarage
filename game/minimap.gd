extends Control
# North stays up. Coordinates come from the actual course, including collectibles.
const SEA=Color("5ed5e3")
const LANE=Color("537492")
const SUN=Color("ffd147")
const NAVY=Color("0b1e39ed")
const MID=Vector2(85,85)
var world

func _init(stage):
	world=stage
	position=Vector2(1076,125)
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(170,170)

func _process(_dt):
	if is_instance_valid(world) and (world.road or world.coast):queue_redraw()

func point(p):
	if world.coast:return world.coast.point(p)
	var offset=Vector2(p.x,p.z)
	if world.zone=="track":offset=(offset+Vector2(28,0))*1.66
	return MID+offset.limit_length(73)

func _draw():
	if not world.road and not world.coast:return
	draw_circle(MID,84,NAVY)
	draw_arc(MID,83,0,TAU,64,Color("dcfdffbd"),2,true)
	if world.coast:
		var trip=world.coast
		draw_polyline(trip.map,LANE,12,true)
		draw_polyline(trip.map,SEA,3,true)
		for i in 8:draw_circle(trip.map[i*20],4,Color(trip.COLORS[trip.stop_index(i)]))
		if trip.challenge and trip.challenge.chase:
			var race=trip.challenge.chase
			var arc=PackedVector2Array()
			for j in 25:arc.append(point(trip.position_at(race.start+race.LENGTH*j/24.)))
			draw_polyline(arc,SUN,6,true)
			draw_circle(arc[-1],6,Color.WHITE)
			draw_circle(arc[-1],3,NAVY)
		else:
			var start=trip.sector()*20
			draw_polyline(trip.map.slice(start,start+21),SUN,6,true)
	elif world.zone=="track":
		draw_arc(MID,46.5,0,TAU,64,LANE,21,true)
		draw_arc(MID,57,0,TAU,64,SEA,2,true)
		draw_arc(MID,36,0,TAU,64,SEA,2,true)
		draw_line(MID+Vector2(35,-5),MID+Vector2(56,-5),Color.WHITE,5)
	else:
		for j in range(-2,3):
			var end=sqrt(71*71-28*28*j*j)
			draw_line(MID+Vector2(j*28,-end),MID+Vector2(j*28,end),LANE,12)
			draw_line(MID+Vector2(-end,j*28),MID+Vector2(end,j*28),LANE,12)
		for s in [-1,1]:draw_line(MID+Vector2(5*s,15),MID+Vector2(5*s,41),Color("ff9068"),2)
		draw_circle(MID+Vector2(0,-42),11,SEA)
		draw_string(ThemeDB.fallback_font,MID+Vector2(-9,-36),"P",HORIZONTAL_ALIGNMENT_CENTER,18,17,NAVY)
	if world.traffic and not world.coast:
		for car in world.traffic.cars:
			if car.visible:draw_circle(point(car.position),4,car.paint.albedo_color)
	if world.road and world.road.star.visible:
		var star=world.road.star
		var corona=PackedVector2Array()
		for i in 10:corona.append(point(star.position)+Vector2.UP.rotated(i*PI/5)*(10 if i%2==0 else 5))
		draw_colored_polygon(corona,SUN)
	var d=world.driver
	var arrow=PackedVector2Array()
	for v in [Vector2(0,-12),Vector2(9,9),Vector2(0,5),Vector2(-9,9)]:
		arrow.append(point(d.position)+v.rotated(-d.rotation.y))
	draw_colored_polygon(arrow,Color("ff6130"))
	arrow.append(arrow[0])
	draw_polyline(arrow,Color.WHITE,2,true)

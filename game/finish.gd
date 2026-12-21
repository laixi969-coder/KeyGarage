extends ShaderMaterial

enum Surface { PAINT, GLASS, CARBON, ALLOY, RUBBER }
var albedo_color:Color:
	set(value):
		albedo_color=value
		set_shader_parameter("pigment",value)

func _init(kind=Surface.PAINT,color=Color.WHITE):
	shader=preload("res://studio.gdshader")
	set_shader_parameter("finish",kind)
	if kind in [Surface.PAINT,Surface.ALLOY,Surface.GLASS]:set_shader_parameter("vista",preload("res://assets/comet/riviera.png"))
	albedo_color=color

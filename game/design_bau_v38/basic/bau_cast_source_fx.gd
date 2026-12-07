extends Node2D
const Orb:=preload("res://design_bau_v38/basic/Bau-Orb-Impact-FX.gd")
var flame
var t:=-1.
var style:=0
var top:=Vector2.ZERO
var hands:Array[Vector2]=[]
func _ready():
	flame=Orb.new();add_child(flame)
func present(age:float,variant:int,point:Vector2,right:Vector2,left:Vector2):
	t=age;style=variant;top=point;hands=[right,left];visible=true
	flame.veil.visible=style==1 and t<1.34
	if flame.veil.visible:
		flame.veil.position=top+Vector2.UP*4.
		flame.veil.scale=Vector2(1.05,1.85)*(1.+.075*sin(t*19.))
		flame.light.set_shader_parameter("phase",t*1.7)
	queue_redraw()
# No totem-to-hand connector strokes for either hand.

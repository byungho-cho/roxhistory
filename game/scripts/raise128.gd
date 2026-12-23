extends Node2D

# Local construction only. The committed sprite, building data and material cache stay untouched.
const Yard=preload("res://scripts/village_yard.gd")
const Dust=preload("res://assets/ui/d0019/ground-dust-soft.png")
const Mask=preload("res://shaders/raise128.gdshader")
var foot:Sprite2D
var body:Sprite2D
var frame:Sprite2D
var extent:Vector2
var span:float
var stage:=0.
var age:=2.
var hit:=0
var reduced:=false
var impact:=Vector2.ZERO
var origin:Vector2
var prev:=-1.
func prepare(effect,kind:String,at:Vector2)->void:
	visibility_layer=2
	z_index=2
	position=at+VillageLayout.offset_for(kind)
	body=effect.planned_building
	frame=effect.scaffold
	extent=body.get_rect().size*body.scale
	origin=body.get_rect().position*body.scale
	span=VillageLayout.lot_span(kind)*32.
	reduced=effect.app.reduced_ui_motion()
	frame.hide()
	body.visible=effect.app.building_workflow.translucent129
	body.z_index=-1
	if effect.app.model.chief_level()<5 and effect.app.model.fixed_plots():
		foot=Sprite2D.new()
		foot.visibility_layer=2
		foot.name="GroundDuringWork"
		Yard.style(foot,kind,1)
		var bounds:Array=AssetCatalog.entry(Yard.pad(kind,1)).alpha_bounds
		foot.scale=Vector2(2.*span,span)/Vector2(bounds[2],bounds[3])
		foot.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		foot.position=position
		foot.z_index=-13
		effect.add_child(foot)
	advance(0.,0.)

func advance(k:float,dt:float)->void:
	stage=k
	if foot:foot.modulate.a=1.
	if reduced or is_instance_valid(get_parent().cover):return
	age+=dt
	if prev>=0. and k>=prev and k-prev<.085:
		for n in 3:
			var mark:float=[.18,.51,.83][n]
			if prev<mark and k>=mark:
				hit=n
				age=0.
				impact=Vector2(extent.x*(-.33 if n==0 else .30 if n==1 else -.11),-extent.y*.22)
	prev=k
	if age<.64:queue_redraw()

func cloud(p:Vector2,r:float,alpha:float)->void:
	var sz:=Vector2(1.,.55)*r
	draw_texture_rect(Dust,Rect2(p-sz*.5,sz),false,Color(1.,.84,.63,alpha))

func _draw()->void:
	if reduced:return
	if age>=.58:return
	var flash:=1.-smoothstep(0.,.18,age)
	if flash>0.:
		draw_circle(impact,12.*flash,Color(1.,.85,.49,flash*.72),true,-1,true)
		draw_circle(impact,5.*flash,Color(1.,.99,.83,flash),true,-1,true)
	for i in 9:
		var t:=clampf(age/(.31+.033*(i%7)),0.,1.)
		var side:=1. if i%2==0 else -1.
		var v:=Vector2(side*(16.+fmod(i*31.,50.)),-(22.+fmod(i*17.,34.)))
		var p:=impact+Vector2(v.x*t,v.y*3.1*t*(1.-t)+t*t*15.)
		var c:=Color("ffde8d") if i%3 else Color("ba733e")
		c.a=1.-smoothstep(.42,1.,t)
		draw_line(p,p+Vector2.from_angle(5.*t+2.7*i)*(3.+i%4),c,2.4,true)
	var f:=age/.58
	cloud(impact-Vector2(0,15.*f),48.+55.*f,sin(f*PI)*.51)

extends Node2D
# Belongs to the existing map reveal. Skipping that reveal also removes the spark.
var source:Vector2
var target:Vector2
var bend:Vector2
var opening:Node2D

func start(at:Vector2,view:Control)->void:
	source=at
	var hut:Rect2=view.markers.artifact_rect("amsa")
	target=hut.position+hut.size*Vector2(.51,.80)
	bend=(source+target)*.5+Vector2(-16,-minf(65,source.distance_to(target)*.4))
	opening=view.opening
	opening.add_child(self)

func _process(_delta:float)->void:queue_redraw()

func at_progress(t:float)->Vector2:
	var u:=smoothstep(0.,.74,t)
	return source.lerp(bend,u).lerp(bend.lerp(target,u),u)

func _draw()->void:
	var t:float=opening.time
	var energy:=1.-smoothstep(.72,1.05,t)
	var tip:=at_progress(t)
	for i in range(17,0,-1):
		var u:=i/17.
		var p:=at_progress(maxf(0.,t-.24*u))
		draw_circle(p,2.7*(1.-u)+1,Color(1.,.61,.09,.36*energy*(1.-u)),true,-1.,true)
		if t>.24*u:
			p+=Vector2(8.*cos(i*5.7),11.*sin(i*17.)-12.)*u
			draw_circle(p,1.3,Color(1.,.91,.53,.88*(1.-u)*energy),true,-1.,true)
	var radius:=20.+13.*smoothstep(.66,.8,t)
	for i in range(14,0,-1):
		draw_circle(tip,radius*i/14.,Color(1.,.55,.055,.116*energy*(1.-i/15.)),true,-1.,true)
	draw_circle(tip,4.*energy,Color(1.,.95,.64,energy),true,-1.,true)

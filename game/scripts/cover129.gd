extends Node2D
# A steady, reusable canopy. No animation ever uses elapsed job fraction.
const FABRIC=preload("res://scripts/fabric129.res")
const POLES=preload("res://scripts/poles129.res")
const CLOTH=preload("res://shaders/cloth129.gdshader")
var linen:Sprite2D
var poles:Sprite2D
var at:Vector2
var kind:String
var width:float
var height:float
var departing:=false
var age:=0.
var style:bool
var cover_rect:Rect2
func setup(parent:Node2D,point:Vector2,site:String,model:Sprite2D,obscured:bool)->void:
	name="WorkCover"
	visibility_layer=2
	z_index=3
	at=point
	kind=BuildingRules.canonical(site)
	style=obscured
	position=point+VillageLayout.offset_for(kind)
	parent.add_child(self)
	add_to_group(&"work_sites129")
	add_to_group(&"canopies129")
	var w:=VillageLayout.lot_span(kind)*64.
	var need:=Vector2(0,0)
	if is_instance_valid(model) and model.texture:
		need=BuildingVisuals.visible_rect(model).size*model.scale.abs()
	width=maxf(w*.76,need.x*1.32)
	height=maxf(width*.78,need.y*1.49)
	cover_rect=Rect2(-width*.5,-height*.72,width,height)
	for texture in [FABRIC,POLES]:
		var layer:=Sprite2D.new()
		layer.visibility_layer=2
		layer.texture=texture
		layer.scale=cover_rect.size/texture.get_size()
		layer.position=cover_rect.get_center()
		layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(layer)
		if texture==FABRIC:
			linen=layer
			var mat:=ShaderMaterial.new()
			mat.shader=CLOTH
			mat.set_shader_parameter("clarity",.43 if style else 0.)
			linen.material=mat
		else:poles=layer
	set_process(true)
func _draw()->void:
	for i in 4:
		draw_set_transform(Vector2(0,height*.015),0.,Vector2(1.,.46))
		draw_circle(Vector2.ZERO,width*(.41+.023*i),Color(.22,.095,.031,.082),true,-1,true)
	draw_set_transform(Vector2.ZERO)
func hit(screen:Vector2)->bool:
	var p:=get_global_transform_with_canvas().affine_inverse()*screen
	var norm:Vector2=(p-cover_rect.position)/cover_rect.size
	return absf(norm.x-.5)<.46 and norm.y>.06+.62*absf(norm.x-.5) and norm.y<.93-.48*absf(norm.x-.5)
func release()->void:
	departing=true
	stop132()
	set_process(true)
func _process(dt:float)->void:
	if not departing:
		work132(dt)
		return
	age+=dt
	var k:=smoothstep(.015,.43,age)
	linen.material.set_shader_parameter("lift",k)
	linen.material.set_shader_parameter("clarity",lerpf(.43 if style else 0.,1.,k*k))
	linen.position.y=cover_rect.get_center().y-7.*k
	poles.modulate.a=1.-smoothstep(.10,.36,age)
	modulate.a=1.-smoothstep(.15,.44,age)
	if age>=.44:queue_free()

var live132:=false
var probe132:=.12
var next132:=0.
var rounds132:=0
var visitor132:TrialResident
var puff132:Node2D
func stop132()->void:
	live132=false
	if is_instance_valid(visitor132) and visitor132.site132==self:visitor132.leave132()
	visitor132=null
	if is_instance_valid(puff132):puff132.queue_free()
func _exit_tree()->void:
	stop132()

func work132(dt:float)->void:
	probe132-=dt
	next132-=dt
	if probe132>0.:return
	probe132=.20
	var app=get_parent().app
	if not is_visible_in_tree() or app.screen!="play" or app.world_map_open or not app.application_active or app.reduced_ui_motion() or app.modal or app.choosing_plot or app.world.simulation_paused or not Rect2(0,0,app.w,app.h).has_point(get_global_transform_with_canvas().origin):
		stop132()
		probe132=.43
		return
	live132=true
	if next132>0.:return
	next132=1.4
	var job:Dictionary=get_parent().job_data()
	var remain:=float(job.get("finishes_at",0.))-Time.get_unix_time_from_system()
	if remain<3.:return
	var closest:=288.
	var candidate:TrialResident
	var place:Vector2
	var side:=1.
	var active_count:=0
	for actor in app.world.residents:
		if not actor.task132.is_empty():
			active_count+=1
			if active_count>=2:return
			continue
		if not actor.resident_sprite:continue
		var dir:=signf(actor.position.x-position.x)
		if dir==0.:continue
		var stand:=position+Vector2(dir*(width*.398+56.),height*.10+21.)
		var offset:Vector2=actor.position-stand
		var dist:=offset.length()
		if offset.x*dir< -25. or absf(offset.y)>143. or dist>=closest or dist>maxf(26.,(remain-2.86)*ActorMovement.speed()*.45):continue
		if stand.distance_to(app.world.player.position)<62.:continue
		if not actor.candidate132(stand):continue
		closest=dist
		candidate=actor
		place=stand
		side=dir
	if candidate:
		visitor132=candidate
		visitor132.visit132(self,place,side)
		rounds132+=1
		next132=minf(54.,rounds132*17.)+fposmod(at.x*.72+at.y*.15,7.)

func land132(actor:TrialResident,n:int)->void:
	if departing or not live132:return
	var app=get_parent().app
	if app.modal or not app.application_active or app.world_map_open or not Rect2(0,0,app.w,app.h).has_point(actor.get_global_transform_with_canvas().origin):return
	var mix=app.building_workflow
	if mix.work_cooldown<=0. and mix.sound_cooldown<=0. and mix.touch_lock129<=0.:
		app.audio.cue(["drop132","nail132","pin132"][n])
		mix.work_cooldown=.53
	if not is_instance_valid(puff132):
		puff132=preload("res://scripts/chips132.gd").new()
		add_child(puff132)
	puff132.emit_at(actor.position-position-Vector2(actor.side132*(42. if n==0 else 56.),6. if n==0 else 43.),actor.side132,n)

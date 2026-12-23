class_name UpgradeConstructionEffect
extends Node2D
## One existing effect vocabulary for every construction and upgrade job.
var app:Node
var building_key:="chief"
var construction_uid:=""
var scaffold:Sprite2D
var planned_building: Sprite2D
func _init(owner_app:Node)->void:app=owner_app
func _ready()->void:
	name=("ConstructionEffects_"+construction_uid.replace(":","_")) if not construction_uid.is_empty() else ("ChiefUpgradeEffects" if building_key=="chief" else "OwnedUpgradeEffects_"+building_key.replace(":","_"))
	visibility_layer=2;z_index=4
	if not construction_uid.is_empty():
		var job := job_data()
		if not job.is_empty():
			var kind := str(job.kind)
			planned_building = Sprite2D.new()
			planned_building.visibility_layer = 2
			planned_building.z_index = -1
			if is_instance_valid(app.world.dawn):app.world.dawn.preview(planned_building,kind,1,"")
			else:BuildingVisuals.apply(planned_building,kind,1,340 if kind=="chief" else 230)
			planned_building.position += job_position()
			add_child(planned_building)
	if not construction_uid.is_empty() or building_key!="chief":
		scaffold=Sprite2D.new();scaffold.texture=preload("res://assets/effects/construction-scaffold.png");scaffold.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;scaffold.visibility_layer=2
		scaffold.scale=Vector2.ONE*250/scaffold.texture.get_width();add_child(scaffold)
		if is_instance_valid(planned_building) and job_data().get("kind","")=="hut" and app.model.state.get("guided_intro",false) and FirstQuests.current(app.model.state)==3 and not app.reduced_ui_motion() and float(job_data().get("clock_duration",60.))<=12.:
			first_home=true
			for item in [planned_building,scaffold]:
				item.material=ShaderMaterial.new()
				item.material.shader=preload("res://scripts/reed_roof.gdshader")
			planned_building.z_index=1
		if is_instance_valid(planned_building) and not first_home and not (job_data().kind=="chief" and app.tutorial.active()):
			raising=preload("res://scripts/raise128.gd").new()
			add_child(raising)
			raising.prepare(self,str(job_data().kind),job_position())
var cover:Node2D
var raising:Node2D
var first_home:=false
var stage_k:=0.
var work_id:=""
var work_age:=9.
var next_hit:=0
const IMPACTS:=[.18,.51,.83]
const DUST116:=preload("res://assets/ui/d0019/ground-dust-soft.png")
func _process(_delta:float)->void:
	var job:=job_data()
	visible=not job.is_empty() and app.screen=="play" and not app.world_map_open and app.application_active
	if job.is_empty() and is_instance_valid(cover):
		cover.queue_free()
		cover=null
	if visible:
		if not raising and is_instance_valid(scaffold):scaffold.position=job_position()+Vector2(0,-scaffold.texture.get_height()*scaffold.scale.y*.5+40)
		stage_k=BuildingRules.progress(job)
		var token:=str(job.started_at)
		if token!=work_id:
			work_id=token
			work_age=9.
			next_hit=0
			while next_hit<3 and IMPACTS[next_hit]<stage_k:next_hit+=1
		work_age+=_delta
		if not first_home:
			if raising:raising.advance(stage_k,_delta)
			if raising or construction_uid.is_empty():
				if not is_instance_valid(cover):
					var model:=planned_building if raising else app.world.building_sprite(building_key) as Sprite2D
					cover=preload("res://scripts/cover129.gd").new()
					cover.setup(self,job_position(),str(job.kind),model,app.building_workflow.translucent129)
				if is_instance_valid(scaffold):scaffold.hide()
			elif is_instance_valid(planned_building):
				planned_building.modulate.a=.14+.86*smoothstep(.16,.95,stage_k)
			if not is_instance_valid(cover) and next_hit<3 and stage_k>=IMPACTS[next_hit]:
				next_hit+=1
				if raising and next_hit<=3 and not raising.reduced and not app.modal and not app.choosing_plot:
					for actor in app.world.residents:
						if actor.position.distance_squared_to(job_position())<295.*295. and actor.watch_site128(job_position()):break
				work_age=0.
				var duration:=float(job.get("clock_duration",job.finishes_at-job.started_at))
				var on_screen:=Rect2(0,0,app.w,app.h).has_point(get_global_transform_with_canvas()*job_position())
				if (duration*stage_k>1.46 and duration*(1.-stage_k)>.42) and on_screen and not app.modal and not app.choosing_plot and app.building_workflow.work_cooldown<=0. and app.building_workflow.sound_cooldown<=0.:
					app.audio.cue(("roof128" if next_hit==3 else "join128") if raising else "timber116")
					app.building_workflow.work_cooldown=1.4
		if first_home:
			scaffold.material.set_shader_parameter("completion",smoothstep(.105,.46,stage_k))
			scaffold.modulate.a=1.-smoothstep(.59,.88,stage_k)
			planned_building.material.set_shader_parameter("completion",smoothstep(.40,.966,stage_k))
		queue_redraw()
	elif (building_key!="chief" or not construction_uid.is_empty()) and job.is_empty():queue_free()
func _draw()->void:
	if raising:return
	var job:=job_data()
	if job.is_empty():return
	var duration:float=maxf(.001,float(job.get("clock_duration",job.finishes_at-job.started_at)))
	var elapsed:float=clampf(duration-maxf(0,float(job.finishes_at)-Time.get_unix_time_from_system()),0,duration)
	var at:=job_position()
	var shape:=EnvironmentProp.hut_footprint(300 if building_key=="chief" and construction_uid.is_empty() else 230)
	for i in shape.size():shape[i]+=at
	if first_home:
		var opacity:=smoothstep(0.,.1,stage_k)*(1.-smoothstep(.57,.89,stage_k))
		draw_set_transform(at,0,Vector2(1,.42))
		for i in 6:draw_circle(Vector2.ZERO,(101.-i*6.)*(.69+smoothstep(.0,.16,stage_k)*.31),Color(.32,.13,.035,opacity*.16),true,-1,true)
		for j in 26:
			var p:=Vector2.from_angle(j*2.4)*(45.+fmod(9.34*j,48.))
			draw_circle(p,3.+j%4,Color(.94,.58,.27,opacity*.47),true,-1,true)
		draw_set_transform(Vector2.ZERO)
		for j in 8:
			var v:=Vector2.from_angle(j*PI*.25+.16)
			var foot:=at+v*Vector2(74,27)
			var f:=smoothstep(.12+.023*j,.28+.023*j,stage_k)
			if f<=.001:continue
			var top:=foot-Vector2(v.x*9.,64.)*f
			draw_line(foot,top,Color(.29,.12,.04,opacity),9.,true)
			draw_line(foot-Vector2(1,0),top-Vector2(1,0),Color(.78,.43,.15,opacity),5.,true)
			draw_circle(top,4.,Color(1,.77,.43,opacity),true,-1,true)
		WorldFeedback.draw_build_activity(self,at,shape,elapsed,elapsed/duration)
		return
	if app.reduced_ui_motion():return
	var foot:=at+Vector2(-52. if next_hit%2 else 52.,13.)
	for j in 6:
		var f:=fposmod(elapsed*.73+j*.168,1.)
		var p:=at+Vector2(sin(2.4*j)*77.,20.-f*47.)
		var size:=Vector2(72.,37.)*(.6+f)
		draw_texture_rect(DUST116,Rect2(p-size*.5,size),false,Color(1,.93,.79,sin(f*PI)*.24))
	if work_age<.45:
		var t:=work_age/.45
		for i in 8:
			var offset:=Vector2(cos(i*2.4)*55.*t,-(22.+5.*i)*4.*t*(1.-t))
			draw_line(foot+offset,foot+offset+Vector2(2.,3.),Color(1.,.86,.51,1.-t),2.1,true)
func job_data()->Dictionary:
	if not construction_uid.is_empty():return app.building_workflow.construction_job(construction_uid)
	if building_key=="chief":return app.model.state.get("chief_upgrade",{})
	return app.model.lookup_building(building_key).get("data",{}).get("upgrade",{})
func job_position()->Vector2:
	if not construction_uid.is_empty():return DemoConfig.point(job_data().get("position",[0,0]))
	return app.model.building_position(building_key)

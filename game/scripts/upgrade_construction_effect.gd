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
		if is_instance_valid(planned_building) and job_data().get("kind","")=="hut" and app.model.state.get("guided_intro",false) and FirstQuests.current(app.model.state)==3 and not app.reduced_ui_motion():
			first_home=true
			for item in [planned_building,scaffold]:
				item.material=ShaderMaterial.new()
				item.material.shader=preload("res://scripts/reed_roof.gdshader")
			planned_building.z_index=1
var first_home:=false
var stage_k:=0.
func _process(_delta:float)->void:
	var job:=job_data()
	visible=not job.is_empty() and app.screen=="play" and not app.world_map_open and app.application_active
	if visible:
		if is_instance_valid(scaffold):scaffold.position=job_position()+Vector2(0,-scaffold.texture.get_height()*scaffold.scale.y*.5+40)
		if first_home:
			stage_k=BuildingRules.progress(job)
			scaffold.material.set_shader_parameter("completion",smoothstep(.105,.46,stage_k))
			scaffold.modulate.a=1.-smoothstep(.59,.88,stage_k)
			planned_building.material.set_shader_parameter("completion",smoothstep(.40,.966,stage_k))
		queue_redraw()
	elif (building_key!="chief" or not construction_uid.is_empty()) and job.is_empty():queue_free()
func _draw()->void:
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
func job_data()->Dictionary:
	if not construction_uid.is_empty():return app.building_workflow.construction_job(construction_uid)
	if building_key=="chief":return app.model.state.get("chief_upgrade",{})
	return app.model.lookup_building(building_key).get("data",{}).get("upgrade",{})
func job_position()->Vector2:
	if not construction_uid.is_empty():return DemoConfig.point(job_data().get("position",[0,0]))
	return app.model.building_position(building_key)

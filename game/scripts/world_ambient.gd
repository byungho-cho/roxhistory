class_name WorldAmbient
extends Node2D

var world: DemoWorld
var smoke: Array[Dictionary] = []
var fish: Sprite2D
var school:Array[Sprite2D]=[]
var clock := 0.0
var last_breeze:=-1.
var footfall:=-1
var puffs:Array[Vector3]=[]
var dust_layer:=Node2D.new()
const PUFF=preload("res://assets/effects/chimney-smoke.png")
var reduced:=false

func dust_draw()->void:
	for p in puffs:
		var half:=Vector2(14.,8.)*(.6+p.z)
		var center:=Vector2(p.x+12.*p.z,p.y-12.*p.z)
		dust_layer.draw_texture_rect(PUFF,Rect2(center-half,2.*half),false,Color(.94,.762,.49,.32*sin(p.z*PI)))

func village_air(delta:float)->void:
	var hero:=world.player
	var enabled:=not reduced and world.effects_enabled and not world.simulation_paused and not hero.presentation_paused and world.clay_enabled
	var strength:=smoothstep(.72,1.14,hero.zoom_factor) if enabled else 0.
	if strength!=last_breeze and is_instance_valid(world.ground_nature):
		world.ground_nature.batch.material.set_shader_parameter("breeze",strength)
		last_breeze=strength
	if strength<.10 or not world.is_visible_in_tree():
		if not puffs.is_empty():
			puffs.clear()
			dust_layer.queue_redraw()
		footfall=-1
		return
	var redraw:=not puffs.is_empty()
	for i in range(puffs.size()-1,-1,-1):
		puffs[i].z+=delta/.45
		if puffs[i].z>=1.:puffs.remove_at(i)
	if hero.motion_state=="walk":
		var step:=int(hero.phase/PI)
		if footfall>=0 and step!=footfall and puffs.size()<3:
			var pt:Vector2=hero.position-hero.direction.normalized()*9.+Vector2(-5 if step==0 else 5,-3)
			puffs.append(Vector3(pt.x,pt.y,0.))
			redraw=true
		footfall=step
	else:footfall=-1
	if redraw:dust_layer.queue_redraw()


func _init(owner_world: DemoWorld) -> void: world = owner_world

func _ready() -> void:
	var host:=world.get_parent()
	reduced=OS.get_cmdline_user_args().has("--reduce-motion") or (host!=null and host.has_method("reduced_ui_motion") and host.reduced_ui_motion())
	dust_layer.name="FootDust"
	dust_layer.visibility_layer=2
	dust_layer.z_index=-1
	add_child(dust_layer)
	dust_layer.draw.connect(dust_draw)
	for prop in world.environment_props:
		if prop.kind != "hut" or AssetCatalog.entry("BLD-HUT-L1").size()>0: continue # Level 1 has no chimney.
		for puff in 3:
			var sprite := Sprite2D.new()
			sprite.texture = preload("res://assets/effects/chimney-smoke.png")
			sprite.z_index = 6
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			prop.add_child(sprite)
			smoke.append({"hut":prop,"sprite":sprite,"phase":puff/3.0+prop.position.x*.001})

func _process(delta: float) -> void:
	village_air(delta)
	if not world.player.presentation_paused and world.effects_enabled: clock += delta
	for item in smoke:
		var hut: EnvironmentProp = item.hut
		var sprite: Sprite2D = item.sprite
		var t := fposmod(clock*0.18+item.phase,1.0)
		var width := lerpf(80,140,t)
		sprite.scale = Vector2.ONE*width/sprite.texture.get_width()
		sprite.position = hut.chimney_socket()+Vector2(sin(clock*0.45+item.phase)*8+t*18,-sprite.texture.get_height()*sprite.scale.y*0.50-t*50)
		sprite.modulate.a = sin(t*PI)*0.60
		sprite.visible = hut.visible and world.effects_enabled
	# Entire school follows a gentle closed route strictly inside the river polygon.
	for i in school.size():
		var individual:=school[i]
		individual.material.set_shader_parameter("clock",clock)
		var phase:=clock*.09+i*.65
		var x:=1240+i*37+sin(phase)*150
		individual.position=Vector2(x,x*.24+172+sin(clock*.19+i*.9)*13+i*3)
		individual.flip_h=cos(phase)<0
		individual.rotation=.22+sin(clock*.35+i)*.12
		individual.visible=world.effects_enabled

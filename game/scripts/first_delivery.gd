extends Control
# First guided load only. Storage remains authoritative, this layer has no input targets.
const CORN=preload("res://assets/ui/resource-bars/corn.png")
const GOLD=Color("f7cf86")
const IVORY=Color("fff5d8")
const TITLE=FigmaArt.TITLE
const BODY=FigmaArt.BODY
var app:Node
var actor:TrialResident
var key:=""
var step:=""
var age:=0.
var amount:=0
var deposited:=0
var balance:=0
var quiet:=false
var start_field:=Vector2.INF
var destination:=Vector2.INF
var hidden_trees:Dictionary={}
var hover:=Vector2.ZERO
var home:=Vector2.ZERO
var plot_pos:=Vector2.ZERO
var work:=0.
var pan:Tween
var plot:FarmPlotVisual
var lookup:=true
var amount_before:=0
var cropped:=false
var batch:=0
var lost_focus:=false
var on_road:=false
func bind_app(a:Node)->void:
	app=a
	visible=false
	mouse_filter=MOUSE_FILTER_IGNORE
	app.model.first_grain_stored.connect(on_deposit)
	app.model.changed.connect(recheck)

func recheck()->void:lookup=true
func stop_pan()->void:
	if pan and pan.is_running():pan.kill()
	pan=null
func _input(event:InputEvent)->void:
	if pan and (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventScreenDrag or event is InputEventKey):
		lost_focus=true
		stop_pan()
func _exit_tree()->void:
	stop_pan()
	clear_cover()

func clear_cover()->void:
	for n in hidden_trees:
		if is_instance_valid(n):n.modulate.a=hidden_trees[n]
	hidden_trees.clear()
	if is_instance_valid(plot):plot.cutting(-1.)

func shade_cover(dt:float)->void:
	var body:=Rect2(actor.global_position-Vector2(35,147),Vector2(70,152))
	for prop in app.world.art_nodes.values():
		if not is_instance_valid(prop) or not prop.visible or not prop.get_child_count():continue
		var sprite:=prop.get_child(0) as Sprite2D
		if not sprite:continue
		var cover:bool=prop.global_position.y>actor.global_position.y-5. and (sprite.global_transform*sprite.get_rect()).grow(10.).intersects(body)
		if cover and not hidden_trees.has(sprite):hidden_trees[sprite]=sprite.modulate.a
		if not hidden_trees.has(sprite):continue
		var target:float=.23*hidden_trees[sprite] if cover else hidden_trees[sprite]
		sprite.modulate.a=target if quiet else move_toward(sprite.modulate.a,target,dt*3.5)
		if not cover and is_equal_approx(sprite.modulate.a,target):hidden_trees.erase(sprite)

func unobstructed()->bool:
	return is_instance_valid(app.world) and app.tutorial.farm_guided() and app.application_active and not (app.modal or app.world_map_open or app.village_entry_active() or app.choosing_plot or app.build_side.visible or app.building_menu.visible or not app.task.is_empty())
func set_step(value:String)->void:
	if step==value:return
	age=0.
	step=value

func on_deposit(who:String,accepted:int,left:int)->void:
	if accepted<=0 or not is_instance_valid(actor) or actor.resident_id!=who:return
	stop_pan()
	clear_cover()
	deposited=accepted
	balance=int(app.model.state.grain)
	amount_before=balance-accepted
	amount=left
	set_step("full" if left>0 else "stored")
	if not unobstructed() or (not visible and not get_viewport_rect().has_point(actor.get_global_transform_with_canvas().origin)):
		if left==0:reset()
		return
	var ui:Control=app.chrome
	var source:Vector2=actor.get_global_transform_with_canvas().origin-Vector2(0.,46.)
	if quiet or not get_viewport_rect().has_point(source):
		ui.pulse["tokens"]=1.
		app.audio.story_cue("arrive")
	else:
		ui.story_receipts.append(PlayChrome.Pickup.new("tokens",source,accepted,false))
		ui.quest_fx.queue_redraw()

func reset()->void:
	stop_pan()
	clear_cover()
	set_step("")
	key=""
	actor=null
	plot=null
	visible=false
	on_road=false
	start_field=Vector2.INF
	destination=Vector2.INF
	deposited=0
	batch=0
	lost_focus=false
	cropped=false
	lookup=true

func find_harvest()->void:
	if app.world.residents.is_empty():return
	lookup=false
	for who in app.world.residents:
		var task:Dictionary=app.model.state.get("resident_jobs",{}).get(who.resident_id,{})
		var load_item:Dictionary=task.get("cargo",{})
		var field:String=load_item.get("first_plot",task.get("building",""))
		var cycle:Dictionary=app.model.state.get("farm_cycles",{}).get(field,{})
		if not load_item.has("first_plot") and not (cycle.get("first_sowing",false) and cycle.get("phase")=="ready" and task.get("job")=="farmer"):continue
		actor=who
		key=field
		quiet=app.reduced_ui_motion()
		var found:Dictionary=app.model.lookup_building(key)
		if not found.is_empty():
			start_field=found.position
			plot=app.world.get_node_or_null("Facility_"+str(found.data.uid)+"/TemporaryCropVisual") as FarmPlotVisual
		return

func update_run(dt:float)->void:
	visible=false
	if not is_instance_valid(app.world) or app.screen!="play" or not app.tutorial.farm_guided():
		if actor!=null or step!="":reset()
		return
	if not app.application_active:
		stop_pan()
		clear_cover()
		return
	if not is_instance_valid(actor):
		if step!="" or not key.is_empty():reset()
		if lookup:find_harvest()
		if not is_instance_valid(actor):return
	age+=dt
	var task:Dictionary=app.model.state.get("resident_jobs",{}).get(actor.resident_id,{})
	var load_item:Dictionary=task.get("cargo",{})
	if step=="stored":
		if age>4.7:reset();return
	elif load_item.has("first_plot"):
		amount=int(load_item.amount)
		batch=int(load_item.get("first_batch",amount))
		var blocked:=ResourceStorage.room(app.model,"grain")<=0
		var site:=ResourceStorage.destination(app.model,"grain",actor.position)
		destination=actor.depot_home if actor.depot_home.is_finite() and ResourceStorage.destination_exists(app.model,"grain",actor.depot_home) else site
		set_step("full" if blocked else ("moving" if destination.is_finite() else "missing"))
		if is_instance_valid(plot):plot.cutting(-1.)
	elif task.get("building","")==key and task.get("job","")=="farmer" and app.model.state.get("farm_cycles",{}).get(key,{}).get("first_sowing",false):
		if actor.job_phase!="harvest" or actor.waiting_for_space:
			if is_instance_valid(plot):plot.cutting(-1.)
			if step=="cut":set_step("")
			return
		set_step("cut")
		cropped=true
		work=clampf(1.-actor.job_timer/1.2,0.,1.)
		if is_instance_valid(plot):plot.cutting(work)
	else:
		reset()
		return
	if not unobstructed():
		lost_focus=true
		stop_pan()
		clear_cover()
		return
	var xf:Transform2D=app.world.get_global_transform_with_canvas()
	hover=xf*actor.position
	home=xf*destination if destination.is_finite() else hover
	plot_pos=xf*start_field if start_field.is_finite() else hover
	if step in ["cut","moving"] and not Rect2(40,85,app.w-80,app.h-164).has_point(hover):
		stop_pan()
		clear_cover()
		return
	if step=="moving":
		if not on_road:
			on_road=true
			if age<.24:
				app.audio.story_cue("lift")
				var player:DemoPlayer=app.world.player
				if not quiet and cropped and not lost_focus and player.manual_camera and app.gestures.touches.is_empty() and not app.gestures.panning and not app.gestures.pinching:
					var aim:=actor.position.lerp(destination,.56)-Vector2(0,69)
					var z:=minf(player.zoom_factor,1.55*minf(1.,960./app.w))
					app.tutorial.move_view(aim,z,2.85)
					pan=app.tutorial.lens
		shade_cover(dt)
	elif step=="stored" and age<4.5:
		shade_cover(dt)
	elif step!="cut":
		clear_cover()
		stop_pan()
	if step in ["full","missing"] and age>5.2:return
	if step=="moving" and age>12.:
		clear_cover()
		return
	visible=true
	var begin:=.89 if deposited>0 and not quiet else 0.
	var fade:=1. if quiet else smoothstep(begin,begin+.245,age)
	if step=="stored" and not quiet:fade*=1.-smoothstep(4.08,4.64,age)
	modulate.a=fade
	queue_redraw()

func _draw()->void:
	if step=="cut":
		if not quiet:
			for i in 12:
				var progress:=clampf((work-.045*i)/.50,0.,1.)
				if progress<=.01 or progress>=.99:continue
				var a:=plot_pos+Vector2(cos(i*2.4)*38.,sin(i*2.4)*15.)
				var b:=hover-Vector2(0,50)
				var p:=a.lerp(b,progress)+Vector2(0,-sin(progress*PI)*(21.+fmod(i*9.,28.)))
				var r:float=4.+i%3
				draw_circle(p,r,Color(1.,.78,.23,.34*sin(progress*PI)),true,-1,true)
				draw_line(p,p+Vector2(2.,-2.),Color(1.,.95,.52,sin(progress*PI)),2.6,true)
		return
	if step=="moving":
		var spot:=hover-Vector2(0,112)
		if spot.y>app.safe.y+199.:
			var r:=Rect2(spot-Vector2(29,14),Vector2(58,28))
			app.first_book.panel(self,r,Color("182c25"),GOLD,13,1,4)
			draw_texture_rect(CORN,Rect2(spot-Vector2(24,12),Vector2(25,24)),false)
			draw_string(TITLE,spot+Vector2(4,6),str(amount),HORIZONTAL_ALIGNMENT_CENTER,18,16,IVORY)
		if not quiet and home.y>app.safe.y+174.:
			var p:=home+Vector2(0,36)
			var t:=fmod(age/1.48,1.)
			draw_set_transform(p,0.,Vector2(1.,.4))
			draw_arc(Vector2.ZERO,32+22*t,0.,TAU,64,Color(1.,.91,.40,sin(PI*t)*.88),2.4,true)
			draw_set_transform(Vector2.ZERO)
	var complete:=step=="stored"
	var t:=age-(.89 if deposited>0 and not quiet else 0.)
	if t<0.:return
	var k:=1. if quiet else smoothstep(0.,.28,t)
	if complete:k*=1.-smoothstep(4.1,4.65,age)
	if k<=.001:return
	var left:float=app.quest_hud.get_global_rect().end.x+14. if app.quest_hud.is_visible_in_tree() else app.safe.x+22.
	var right:float=app.w-app.safe.x-154.
	var z:=minf(1.,(right-left)/410.)
	if z<.72:return
	var center:=clampf(app.w*.5,left+205*z,right-205*z)
	draw_set_transform(Vector2(center-205*z,app.safe.y+62.-8.*(1.-k)),0.,Vector2.ONE*z)
	var art:Control=app.first_book
	var edge:=Color("f5cb7b") if complete else Color("d6bc79")
	art.panel(self,Rect2(0,0,410,100),Color("08191a"),Color("79420c"),19,2,8)
	art.panel(self,Rect2(3,3,404,94),Color("0b272c"),edge,16,1)
	art.panel(self,Rect2(7,7,396,86),Color("0f3431") if complete else Color("0b292e"),Color("566e56"),13)
	var p:=Vector2(54,50)
	for i in 9:draw_circle(p,39-i*3,Color("ffb74418"),true,-1,true)
	draw_arc(p,37,0,TAU,64,edge,1.5,true)
	if complete:draw_texture_rect(CORN,Rect2(19,17,70,66),false)
	else:art.fit(self,art.art("hut"),Rect2(15,13,78,74))
	var label:="첫 수확   ·   "+("입고 완료" if complete else ("운반 중" if step=="moving" else "운반 대기"))
	var h:="움집으로 곡식을 옮겨요"
	var room:=ResourceStorage.room(app.model,"grain")
	var msg:="도착하면 곡식 %d개가 쌓여요."%amount
	if room<amount:msg="지금은 %d개만 저장할 수 있어요."%room
	if complete:
		h="곡식 %d개를 저장했어요"%deposited

	elif step=="full":
		h="곡식 저장 공간이 가득 찼어요"
		msg="농부가 곡식 %d개를 들고 있어요."%amount
		if batch>amount:msg="%d개 입고  ·  남은 %d개는 농부가 보관해요."%[batch-amount,amount]
	elif step=="missing":
		h="저장할 움집이 필요해요"
		msg="움집을 지으면 운반을 이어가요."
	draw_string(BODY,Vector2(106,28),label,HORIZONTAL_ALIGNMENT_LEFT,200,14,GOLD)
	art.line(self,Vector2(250,23),Vector2(309,23),Color("957247"))
	for i in 3:art.diamond(self,Vector2(331+i*22,23),4.,GOLD if complete or i<=1 else Color("59746b"))
	draw_string(TITLE,Vector2(105,55),h,HORIZONTAL_ALIGNMENT_LEFT,293,20,IVORY)
	if complete:
		draw_string(BODY,Vector2(106,80),"마을 보유량",HORIZONTAL_ALIGNMENT_LEFT,89,15,Color("dceacb"))
		draw_string(BODY,Vector2(199,80),str(amount_before),HORIZONTAL_ALIGNMENT_CENTER,56,17,IVORY)
		art.line(self,Vector2(264,74),Vector2(285,74),GOLD,1.6)
		draw_polyline(PackedVector2Array([Vector2(279,69),Vector2(285,74),Vector2(279,79)]),GOLD,1.6,true)
		draw_string(TITLE,Vector2(295,81),str(balance)+"개",HORIZONTAL_ALIGNMENT_LEFT,96,20,Color("ffdc75"))
		if not quiet and t<2.:
			for i in 5:
				var u:=clampf((t-i*.19)/.95,0.,1.)
				var star:=p+Vector2.from_angle(i*2.38)*(33.+7.*u)
				if u>0. and u<1.:
					art.diamond(self,star,4.2*sin(u*PI),IVORY)
	else:
		draw_string(BODY,Vector2(106,80),msg,HORIZONTAL_ALIGNMENT_LEFT,293,16,Color("cbe7d9"))
	draw_set_transform(Vector2.ZERO)

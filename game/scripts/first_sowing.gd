extends Control
# Non-blocking cues listen to the first plot's persisted clock. No wall-clock rewards.
const SEED:=preload("res://assets/ui/resources-approved-v001/seeds.png")
const GRAIN:=preload("res://assets/ui/resource-bars/corn.png")
const TITLE:=FigmaArt.TITLE
const BODY:=FigmaArt.BODY
const GOLD:=Color("f4cb7a")
const CREAM:=Color("fff4db")
var field:=""
var step:=-1
var clock:=0.
var quiet:=false
var crop_point:=Vector2.ZERO
var owner_app:Node
var until:=0.
var state_id:=0
var near_plot:=false
func _init()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	visible=false
func follow(guide:Control,app:Node,dt:float)->void:
	visible=false
	if not guide.farm_guided() or not app.application_active:return
	if state_id!=app.world.get_instance_id():
		field=""
		step=-1
		state_id=app.world.get_instance_id()
	var cycles:Dictionary=app.model.state.get("farm_cycles",{})
	var cycle:Dictionary=cycles.get(field,{})
	if not cycle.get("first_sowing",false):
		if step==3 and clock<3.0 and visible_before_end(app) and cycles.has(field):
			clock+=dt
			modulate.a=1.-smoothstep(2.51,3.,clock)
			visible=true
			queue_redraw()
			return
		if not field.is_empty():
			field=""
			step=-1
		for id in cycles:
			if cycles[id].get("first_sowing",false):
				field=id
				cycle=cycles[id]
				break
		if field.is_empty():return
	var plot:Dictionary=app.model.lookup_building(field)
	if plot.is_empty() or guide.just_assigned:return
	var paused:bool=plot.data.has("upgrade")
	var empty:bool=cycle.phase in ["prepare","ready"] and ResidentJobs.new(app.model).assigned_to(field).is_empty()
	var moment:=0
	if cycle.phase=="grow":
		moment=1 if cycle.elapsed<FarmProduction.GROWTH*.75 else 2
	elif cycle.phase=="ready":moment=3
	elif cycle.phase!="prepare":return
	if moment==0 and empty:moment=4
	if moment==3 and empty:moment=6
	if moment==3 and ResourceStorage.crop_room(app.model,cycle)<=0:moment=7
	if paused:moment=5
	if step!=moment:quiet=app.reduced_ui_motion()
	var plot_node:=app.world.get_node_or_null("Facility_"+str(plot.data.uid)+"/TemporaryCropVisual") as FarmPlotVisual
	if plot_node:plot_node.still=quiet
	owner_app=app
	var quiet_screen:bool=app.modal or app.world_map_open or app.village_entry_active() or app.choosing_plot or app.build_side.visible or app.building_menu.visible or not app.task.is_empty()
	var origin:Vector2=app.world.get_global_transform_with_canvas()*app.model.building_position(field)
	near_plot=Rect2(70,145,app.w-140,app.h-247).has_point(origin)
	if moment!=step:
		var prior:=step
		step=moment
		clock=0.
		until=6.4 if step<=1 else 4.6
		if not quiet_screen and prior!=-1 and near_plot:
			if step==1 and prior==0:app.audio.story_cue("lift")
			elif step==3:app.audio.story_cue("home")
	clock+=dt
	if quiet_screen or clock>until or not near_plot:return
	var left:float=app.quest_hud.get_global_rect().end.x+12. if app.quest_hud.is_visible_in_tree() else app.safe.x+20.
	var right:float=app.w-app.safe.x-157.
	var k:=minf(1.,(right-left)/410.)
	if k<.76:return
	var x:=clampf(origin.x,left+205*k,right-205*k)
	var y:float=app.safe.y+64.
	if y+101*k>origin.y-70:return
	var reveal:=1. if quiet else smoothstep(0.,.35,clock)*(1.-smoothstep(until-.52,until,clock))
	modulate.a=reveal
	scale=Vector2.ONE*k
	position=Vector2(x-205*k,y-7.*(1.-reveal))
	crop_point=(origin-position)/k
	visible=true
	queue_redraw()
func visible_before_end(app:Node)->bool:
	return not (app.modal or app.world_map_open or app.choosing_plot or app.building_menu.visible or app.build_side.visible) and near_plot and is_same(app,owner_app)

func _draw()->void:
	var art:Control=owner_app.first_book
	var h:String=["농부가 밭을 준비해요","첫 싹이 돋았어요","이삭이 여물고 있어요","첫 곡식이 다 익었어요","농부가 필요해요","농장을 고치고 있어요","수확할 농부가 필요해요","곡식 창고가 가득 찼어요"][step]
	var msg:String=["준비는 1분, 성장은 10분 걸려요.","다른 마을 일을 해도 곡식은 자라요.","다 익으면 농부가 수확해요.","농부가 자동으로 수확해요.","농장에 농부를 배정해 주세요.","공사를 마치면 재배를 이어가요.","농장에 농부를 배정해 주세요.","곡식을 쓸 곳을 찾아보세요."][step]
	var marker:=mini(step,3) if step<=3 else (3 if step>=6 else 0)
	art.panel(self,Rect2(0,0,410,100),Color("08191a"),Color("643509"),19,2,8)
	art.panel(self,Rect2(3,3,404,94),Color("092c30"),Color("f3d397"),16,1)
	art.panel(self,Rect2(7,7,396,86),Color("0b292e"),Color("567053"),13)
	var p:=Vector2(54,50)
	for j in 9:draw_circle(p,40-j*3,Color("ffcc5111"),true,-1,true)
	draw_arc(p,35,0,TAU,64,Color("b5894c"),1.4,true)
	draw_arc(p,38,-1.5,-1.5+TAU*(marker+1)/4.,64,GOLD,2.,true)
	var bounce:=0. if quiet else sin(PI*smoothstep(.1,.94,clock))
	var d:=67.+5.*bounce
	var icon:Texture2D=SEED if marker==0 else (FarmPlotVisual.CROPS[0] if marker==1 else (FarmPlotVisual.CROPS[3] if marker==2 else GRAIN))
	var region:=Rect2(Vector2.ZERO,icon.get_size())
	if marker==1:region=Rect2(210,406,166,166)
	if marker==2:region=Rect2(49,100,522,475)
	draw_texture_rect_region(icon,Rect2(p-Vector2.ONE*d*.5,Vector2.ONE*d),region,Color.WHITE)
	draw_string(BODY,Vector2(108,28),"첫 농장   ·   "+["씨앗 심기","새싹","이삭","수확 준비"][marker],HORIZONTAL_ALIGNMENT_LEFT,175,14,GOLD)
	art.line(self,Vector2(244,23),Vector2(290,23),Color("957247"),1.)
	for i in 4:art.diamond(self,Vector2(309+i*23,23),5. if marker==i else 3.5,GOLD if i<=marker else Color("61756a"))
	draw_string(TITLE,Vector2(107,55),h,HORIZONTAL_ALIGNMENT_LEFT,292,21,CREAM)
	draw_string(BODY,Vector2(108,80),msg,HORIZONTAL_ALIGNMENT_LEFT,289,16,Color("d8ebd7"))

	if quiet:return
	if clock<1.75:
		for j in 3:
			var a:=clampf((clock-j*.21)/1.23,0.,1.)
			if a>0. and a<1.:spark(p+Vector2.from_angle(-1.2-j*1.95)*(31.+a*7.),3.+j,sin(a*PI))
		if step not in [1,3]:return
		var t:=clampf(clock/1.6,0.,1.)
		var energy:=1.-smoothstep(.05,.86,t)
		var fall:float=1.-pow(1.-t,3.)
		var radius:=float(owner_app.world.player.camera.zoom.x)*128./scale.x
		draw_set_transform(crop_point,0.,Vector2(radius, radius*.44))
		for i in 4:
			draw_arc(Vector2.ZERO,.33+.72*fall,0,TAU,72,Color(1.,.87,.42,energy*(.55 if i==0 else .105)),.023+i*.062,true)
		draw_set_transform(Vector2.ZERO)
		for j in 17:
			var u:=clampf((t-fposmod(j*.136,.33))/.67,0.,1.)
			if u<=0. or u>=1.:continue
			var axis:=Vector2.from_angle(j*2.4)*Vector2(1,.43)
			var at:=crop_point+axis*radius*(.24+.62*u)-Vector2(0.,u*(19.+j%6*5.))
			spark(at,2.+j%4,sin(PI*u))
func spark(at:Vector2,r:float,a:float)->void:
	draw_circle(at,r*1.36,Color(1.,.75,.07,.13*a),true,-1,true)
	var sh:=PackedVector2Array()
	for j in 8:sh.append(at+Vector2.from_angle(j*PI/4.)*Vector2(.77,1.19)*r*(1. if j%2==0 else .29))
	draw_colored_polygon(sh,Color(1.,.99,.79,a))

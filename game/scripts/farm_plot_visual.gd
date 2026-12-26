class_name FarmPlotVisual
extends Node2D
## PR 68 review assets: fixed root anchors, no baked-in crops or split fence layers.
static var layout_data:Dictionary={}
const CROPS:=[preload("res://assets/farm/v003/grain-growth-01.png"),preload("res://assets/farm/v003/grain-growth-02.png"),preload("res://assets/farm/v003/grain-growth-03.png"),preload("res://assets/farm/v003/grain-growth-04.png")]
var model:GameState
var key:String
var progress_track:=StyleBoxFlat.new()
const CLOCK_REST:=0.50
const CLOCK_ACTIVE:=0.90
const Notice126=preload("res://scripts/production_notice126.gd")
var clock_selected:=false
var hold_reason:=""
func can_offer_farmer()->bool:
	if first_sowing or detail<.99 or hold_reason!="농부 필요":return false
	return Notice126.work(model,"farmer",key)==hold_reason
var detail:=0.
var compact_track:=StyleBoxFlat.new()
var compact_fill:=StyleBoxFlat.new()
var compact_center:=-32.
const SLIM:=Vector2(146.,13.)
const INSPECT_SECONDS:=3.
func inspect_clock()->void:
	pulse_left=maxf(pulse_left,INSPECT_SECONDS)

var pulse_left:=0.
var last_phase:=""
var last_stock:=-1
var last_worker:=""
var stock_label:=false
var hud_bounds:=Rect2()
var hud_visible:=true
var crop_drop_progress := 1.0
var relocating := false
var last_grain:=-2
var fade_elapsed:=1.
var old_stage:=-1
var first_sowing:=false
var cut:=-1.
var active_cut:=-1.
func cutting(progress:float)->void:
	if is_equal_approx(cut,progress):return
	cut=progress
	queue_redraw()

var still:=false
func draw_ears(idx:int,at:Vector2,d:Vector2,opacity:float)->void:
	if idx<0 or opacity<.001:return
	var dim:=d*(2.48 if idx==0 else 1.29)
	for j in [1,0,-1]:
		var stem:Vector2=at+Vector2(.50,-.4)*j*d.x
		var extent:=dim*(1. if j==0 else .90)
		draw_texture_rect(CROPS[idx],Rect2(stem-Vector2(.5,.915)*extent,extent),false,Color(1.,1.,1.,opacity))


func _init(game:GameState,id:String)->void:model=game;key=id;name="TemporaryCropVisual";visibility_layer=2
var timer_art:=Node2D.new()
func _ready()->void:
	timer_art.visibility_layer=visibility_layer
	timer_art.z_index=11
	timer_art.name="FarmTimer"
	add_child(timer_art)
	timer_art.draw.connect(draw_timer)
	timer_art.modulate.a=CLOCK_REST
	compact_track.bg_color=Color("102526")
	compact_track.border_color=Color("e0bf83")
	compact_track.set_border_width_all(1)
	compact_track.set_corner_radius_all(7)
	compact_track.shadow_size=2
	compact_track.shadow_color=Color("1c0d07a0")
	compact_track.shadow_offset=Vector2(0,1)
	compact_fill.set_corner_radius_all(4)
	progress_track.bg_color=Color("10292d")
	progress_track.border_color=Color("dab473")
	progress_track.set_border_width_all(2)
	progress_track.set_corner_radius_all(16)
	progress_track.shadow_color=Color("28140888")
	progress_track.shadow_size=4
	progress_track.shadow_offset=Vector2(0,3)
	if layout_data.is_empty():layout_data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/farm/v003/manifest.json"))
	model.changed.connect(queue_redraw)
	model.farm_clock_changed.connect(on_farm_clock_changed)

func on_farm_clock_changed(keys:Array[String])->void:
	if key in keys:queue_redraw()

func set_relocation(active: bool, progress := 1.0) -> void:
	if relocating == active and is_equal_approx(crop_drop_progress,progress):return
	relocating = active
	crop_drop_progress = progress
	queue_redraw()

func _process(_delta:float)->void:
	# Redraw at viewport entry/exit even if the growth clock has not ticked.
	if first_sowing and still and fade_elapsed<1.:fade_elapsed=1.;queue_redraw()
	if first_sowing and fade_elapsed<1.:
		fade_elapsed=minf(1.,fade_elapsed+_delta)
		queue_redraw()
	if not hud_bounds.has_area():return
	pulse_left=maxf(0.,pulse_left-_delta)
	var lit:=clock_selected or first_sowing or pulse_left>0.
	var goal:=1. if lit else 0.
	if detail!=goal:
		detail=goal if still else move_toward(detail,goal,_delta*(7. if lit else 4.5))
		timer_art.queue_redraw()
	timer_art.modulate.a=lerpf(CLOCK_REST,CLOCK_ACTIVE,smoothstep(0.,1.,detail))
	var world:=get_parent().get_parent() as DemoWorld
	# Project real harvesting onto the rows it removes. First sowing has its own director.
	if not first_sowing and world and not world.simulation_paused:
		var fraction:=-1.
		if last_phase in ["ready","harvest"] and hud_visible and not relocating:
			for actor in world.residents:
				if actor.job_kind=="farmer" and actor.station_key==key and actor.job_phase=="harvest":
					fraction=snappedf(clampf(1.-actor.job_timer/1.2,0.,1.),.04)
					break
		if fraction!=active_cut:
			active_cut=fraction
			queue_redraw()
	var density:=1.
	if world and is_instance_valid(world.player) and not (clock_selected or first_sowing) and last_phase!="ready":
		density=BuildingUpgradeSigns.detail_amount(world.player.zoom_factor)
	timer_art.self_modulate.a=density
	var factor:=timer_scale()
	if not is_equal_approx(factor,last_scale) or not is_equal_approx(last_unit,get_global_transform_with_canvas().x.length()):
		place_timer(factor)
	var bounds:=get_global_transform_with_canvas()*hud_bounds
	var onscreen:=bounds.intersects(get_viewport_rect().grow(4))
	if onscreen!=hud_visible:
		hud_visible=onscreen
		timer_art.queue_redraw()
# The closed strip sits 10% of the cultivated field height below the old centre.
func clock_rect()->Rect2:
	var k:=smoothstep(0.,1.,detail)
	var extent:=SLIM.lerp(Vector2(242. if first_sowing or not hold_reason.is_empty() else 220.,49.),k)
	var cy:=lerpf(compact_center,-24.5,k)
	return Rect2(Vector2(-extent.x*.5,cy-extent.y*.5),extent)

var last_scale:=0.
var last_unit:=0.
func timer_scale()->float:
	return clampf(.50/maxf(.01,get_global_transform_with_canvas().x.length()),1.,2.3)
func place_timer(factor:float)->void:
	last_scale=factor
	timer_art.scale=Vector2.ONE*factor
	var unit:=maxf(.01,get_global_transform_with_canvas().x.length())
	last_unit=unit
	var previous:=-maxf(20.,12./unit)
	var shift:=.1*hud_bounds.size.y
	var ref_size:Vector2=VillageBounds.OVERVIEW_REFERENCE_SIZE
	var viewport:=get_viewport_rect().size
	var zoom:=clampf(unit/maxf(.01,maxf(viewport.x/ref_size.x,viewport.y/ref_size.y)),.78,1.6)
	var span:=VillageLayout.lot_span("farm") if model.fixed_plots() else 4
	var arrow_height:=40.*zoom
	var top:=(16.*span-14.)*unit-maxf(44.,arrow_height+4.)*.43-arrow_height*.5
	var bottom:=minf(previous+shift,(top-3.)/unit)
	timer_art.position=Vector2(0,bottom)
	var cy:=minf(-24.5+(previous+shift-bottom)/factor,(top-3.-bottom*unit)/(unit*factor)-SLIM.y*.5)
	if not is_equal_approx(compact_center,cy):
		compact_center=cy
		timer_art.queue_redraw()

func screen_clock()->Rect2:
	if timer_art.self_modulate.a<.3 or not hud_bounds.has_area() or not hud_visible or relocating or not is_visible_in_tree():return Rect2()
	var area:=clock_rect()
	if stock_label and detail>=.99:area=area.grow_side(SIDE_TOP,24.)
	return timer_art.get_global_transform_with_canvas()*area

func _draw()->void:
	timer_art.queue_redraw()
	var found:=model.lookup_building(key)
	if found.is_empty():return
	var cycle:=FarmProduction.entry(model,key)
	var progress:=float(cycle.elapsed)/FarmProduction.GROWTH if cycle.phase=="grow" else (1.0 if cycle.phase in ["ready","harvest"] else 0.0)
	var level:=clampi(int(found.data.get("level",1)),1,4)
	var layout:Dictionary=layout_data.levels[level-1]
	# Only the cultivated diamond receives crops, never the rack behind it.
	var width:=float([186,190,195,200,205][4 if model.visual_chief_level()>=5 else level-1])
	var rect:=Rect2(-width*.5,-width*.29,width,width*.56)
	hud_bounds=rect
	var anchors:Array=layout.crop_anchors.duplicate();anchors.sort_custom(func(a,b):return a[1]<b[1])
	var count:=anchors.size()
	if cycle.phase=="prepare":count=0
	elif cycle.phase=="harvest":count=ceili(count*(1.0-float(cycle.cuts)/FarmProduction.CUTS[int(cycle.cycle_level)-1]))
	first_sowing=cycle.get("first_sowing",false) and not model.state.get("tutorial_skipped",false)
	var idx:=-1 if cycle.phase=="prepare" else clampi(int(progress*4),0,3)
	if last_grain!=idx:
		old_stage=last_grain
		fade_elapsed=0. if first_sowing and not still and old_stage!=-2 and not relocating else 1.
		last_grain=idx
	var texture:Texture2D=CROPS[maxi(0,idx)]
	var dimensions:=Vector2.ONE*rect.size.x*float(layout.crop_canvas_width_fraction)
	for i in count:
		var at:=rect.position+Vector2(anchors[i][0],anchors[i][1])*rect.size
		at.y -= 34.0*(1.0-crop_drop_progress*crop_drop_progress)
		if first_sowing:
			var a:=smoothstep(.13*(i%2),.8+.13*(i%2),fade_elapsed)
			var f:=smoothstep(0.0,.6,crop_drop_progress)
			if cut>=0 and not still:
				var swept:=smoothstep(.16+.3*(i%2),.64+.3*(i%2),cut)
				f*=1.-swept
				at+=Vector2(12,-14)*swept
			draw_ears(old_stage,at,dimensions,(1.-a)*f)
			draw_ears(idx,at,dimensions,a*f)
			continue
		var alpha:=smoothstep(0.0,.6,crop_drop_progress)
		if active_cut>=0. and not still and cycle.phase in ["ready","harvest"]:
			var cuts:=int(FarmProduction.CUTS[int(cycle.cycle_level)-1])
			var left:=ceili(anchors.size()*(1.-(float(cycle.cuts)+1.)/cuts))
			if i>=left:
				var ripple:=float(count-1-i)/maxi(1,count-left)
				var bend:=smoothstep(.18+.42*ripple,.53+.42*ripple,active_cut)
				at+=Vector2(9.,-5.)*bend
				alpha*=1.-bend
		draw_texture_rect(texture,Rect2(at-Vector2(.5,.915)*dimensions,dimensions),false,Color(1,1,1,alpha))

func draw_timer()->void:
	if relocating or not hud_visible or not hud_bounds.has_area():return
	var found:=model.lookup_building(key)
	if found.is_empty():return
	var cycle:=FarmProduction.entry(model,key)
	var progress:=float(cycle.elapsed)/FarmProduction.GROWTH if cycle.phase=="grow" else (1.0 if cycle.phase in ["ready","harvest"] else 0.0)
	var worker:=ResidentJobs.new(model).assigned_to(key)
	var issue:="" if first_sowing else Notice126.farm(model,key,cycle,worker)
	if issue!=hold_reason:
		if last_phase!="":pulse_left=2.4
		hold_reason=issue
	if last_phase!="" and (last_phase!=cycle.phase or int(cycle.stock)!=last_stock or last_worker!=worker):
		pulse_left=2.4
	last_phase=cycle.phase
	last_stock=int(cycle.stock)
	last_worker=worker
	place_timer(timer_scale())
	var bar:=clock_rect()
	var ratio:=progress
	var status:="성장"
	var duration:=FarmProduction.GROWTH
	var accent:=Color("85e1c2")
	match cycle.phase:
		"prepare":
			status="준비"
			if first_sowing:status="대기" if worker.is_empty() else "파종"
			duration=FarmProduction.PREPARATION
			ratio=float(cycle.elapsed)/duration
			accent=Color("eedaaa")
		"ready":
			status="수확 대기"
			accent=Color("ffd178")
			if active_cut>=0. and not first_sowing:status="수확 중"
			if first_sowing and cut>=0.:
				status="수확 중"
				ratio=cut
		"harvest":
			status="수확 중"
			accent=Color("ffd178")
			ratio=1.0-float(cycle.cuts)/FarmProduction.CUTS[int(cycle.cycle_level)-1]
	ratio=clampf(ratio,0,1)
	if found.data.has("upgrade"):status="중단"
	if not hold_reason.is_empty():
		status=hold_reason
		accent=Color("ffd082") if hold_reason=="농부 필요" else Color("ffb29a")
	if detail<.99:
		stock_label=false
		var eased:=smoothstep(0.,1.,detail)
		compact_track.set_corner_radius_all(roundi(lerpf(7.,16.,eased)))
		timer_art.draw_style_box(compact_track,bar)
		var x_in:=lerpf(3.,16.,eased)
		var thickness:=lerpf(7.,4.,eased)
		var line_y:=lerpf(bar.get_center().y,bar.end.y-9.,eased)
		var width:=bar.size.x-2.*x_in
		if ratio>.0:
			compact_fill.bg_color=accent
			timer_art.draw_style_box(compact_fill,Rect2(bar.position.x+x_in,line_y-thickness*.5,maxf(3.,width*ratio),thickness))
		return
	timer_art.draw_style_box(progress_track,bar)
	var half:=bar.size.x*.5
	var x:=half-16.
	var sheen:=PackedVector2Array([Vector2(-x-7,-40),Vector2(-x,-46),Vector2(x,-46),Vector2(x+7,-40),Vector2(x+7,-13),Vector2(-x-7,-13)])
	var high:=Color("6a93812f")
	var low:=Color("12302c00")
	timer_art.draw_polygon(sheen,PackedColorArray([high,high,high,high,low,low]))
	timer_art.draw_line(Vector2(-x,-46),Vector2(x,-46),Color("ffe0a15e"),1.5,true)
	timer_art.draw_line(Vector2(-x,-9),Vector2(x,-9),Color("426060"),4.,true)
	if ratio>.001:
		var end:=Vector2(lerpf(-x,x,ratio),-9)
		timer_art.draw_line(Vector2(-x,-9),end,accent,4.,true)
		timer_art.draw_circle(end,2.5,accent.lightened(.3))
	var font:Font=FigmaArt.BODY if first_sowing else DemoArt.theme().default_font
	var timed:bool=cycle.phase in ["grow","prepare"]
	var stock:=int(cycle.stock)
	var right:=""
	if not hold_reason.is_empty():
		timed=false
		right=Notice126.remedy(hold_reason)
		if hold_reason=="농부 필요":
			status="파종 대기" if cycle.phase=="prepare" else "수확 대기"
			if clock_selected:right="농부 필요"
		elif hold_reason=="곡식 창고 가득":
			status="창고 가득"
			right="곡식 사용"
	elif timed:
		var remaining:=FarmProduction.seconds_left(cycle) if first_sowing and FirstQuests.on_path(model.state) else ceili(maxf(0,duration-float(cycle.elapsed)))
		status+=" %d%%"%mini(99,floori(ratio*100))
		right="%02d:%02d"%[remaining/60,remaining%60]
	elif stock>0:
		right="보관 %d"%stock
	if right.is_empty():
		draw_bar_text(font,Vector2(-x,-18),status,HORIZONTAL_ALIGNMENT_CENTER,x*2,accent)
	else:
		var split:=6. if timed else 0.
		timer_art.draw_line(Vector2(split,-37),Vector2(split,-17),Color("dfb67791"),1.3,true)
		timer_art.draw_colored_polygon(PackedVector2Array([Vector2(split,-31),Vector2(split+3,-27),Vector2(split,-23),Vector2(split-3,-27)]),Color("efcc87"))
		draw_bar_text(font,Vector2(-half+5,-18),status,HORIZONTAL_ALIGNMENT_CENTER,half+split-8.,accent)
		draw_bar_text(font,Vector2(split+2,-18),right,HORIZONTAL_ALIGNMENT_CENTER,half-split-7.,Color("fff3d3"))
	stock_label=stock>0 and timed
	if stock_label:
		var label:="보관 %d"%stock
		timer_art.draw_string_outline(font,Vector2(-x,-54),label,HORIZONTAL_ALIGNMENT_CENTER,x*2,18,5,Color("162019"))
		timer_art.draw_string(font,Vector2(-x,-54),label,HORIZONTAL_ALIGNMENT_CENTER,x*2,18,Color("ffe5ac"))

func draw_bar_text(font:Font,at:Vector2,label:String,alignment:HorizontalAlignment,width:float,ink:Color)->void:
	var px:=23
	while px>15 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:px-=1
	at.y-=(23-px)*.4
	timer_art.draw_string_outline(font,at,label,alignment,width,px,4,Color("091716"))
	timer_art.draw_string(font,at,label,alignment,width,px,ink)

class_name FarmPlotVisual
extends Node2D
## PR 68 review assets: fixed root anchors, no baked-in crops or split fence layers.
static var layout_data:Dictionary={}
const CROPS:=[preload("res://assets/farm/v003/grain-growth-01.png"),preload("res://assets/farm/v003/grain-growth-02.png"),preload("res://assets/farm/v003/grain-growth-03.png"),preload("res://assets/farm/v003/grain-growth-04.png")]
var model:GameState
var key:String
var progress_track:=StyleBoxFlat.new()
var progress_fill:=StyleBoxFlat.new()
var hud_bounds:=Rect2()
var hud_visible:=true
var crop_drop_progress := 1.0
var relocating := false
var last_grain:=-2
var fade_elapsed:=1.
var old_stage:=-1
var first_sowing:=false
var cut:=-1.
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
	progress_track.bg_color=Color("132724fc")
	progress_track.border_color=Color("e4b367")
	progress_track.set_border_width_all(2)
	progress_track.set_corner_radius_all(14)
	progress_fill.bg_color=Color("715629")
	progress_fill.set_corner_radius_all(12)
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
	var factor:=timer_scale()
	if not is_equal_approx(factor,last_scale):
		place_timer(factor)
	var bounds:=get_global_transform_with_canvas()*hud_bounds
	var onscreen:=bounds.intersects(get_viewport_rect().grow(4))
	if onscreen!=hud_visible:
		hud_visible=onscreen
		timer_art.queue_redraw()
var stored:=false
var harvesting:=false
func clock_rect()->Rect2:
	if first_sowing and not harvesting:return Rect2(-123,hud_bounds.end.y+9,246,49)
	return Rect2(-116,hud_bounds.end.y+24,232,45)

var last_scale:=0.
func timer_scale()->float:
	return clampf(.50/maxf(.01,get_global_transform_with_canvas().x.length()),1.,2.3)
# Scale around the top of the bar without rebuilding the field on every pinch.
func place_timer(factor:float)->void:
	last_scale=factor
	timer_art.scale=Vector2.ONE*factor
	timer_art.position=Vector2(0,clock_rect().position.y*(1.-factor))

func screen_clock()->Rect2:
	if not hud_bounds.has_area() or not hud_visible or relocating or not is_visible_in_tree():return Rect2()
	var box:=clock_rect()
	var factor:=timer_scale()
	box.position.x*=factor
	box.size*=factor
	if stored:box.size.y+=22.*factor
	return get_global_transform_with_canvas()*box

func _draw()->void:
	timer_art.queue_redraw()
	var found:=model.lookup_building(key)
	if found.is_empty():return
	var cycle:=FarmProduction.entry(model,key)
	var progress:=float(cycle.elapsed)/FarmProduction.GROWTH if cycle.phase=="grow" else (1.0 if cycle.phase in ["ready","harvest"] else 0.0)
	var level:=clampi(int(found.data.get("level",1)),1,4)
	var layout:Dictionary=layout_data.levels[level-1]
	# Only the cultivated diamond receives crops, never the rack behind it.
	var width:=float([186,190,195,200,205][4 if model.chief_level()>=5 else level-1])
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
		draw_texture_rect(texture,Rect2(at-Vector2(.5,.915)*dimensions,dimensions),false,Color(1,1,1,smoothstep(0.0,.6,crop_drop_progress)))

func draw_timer()->void:
	if relocating or not hud_visible or not hud_bounds.has_area():return
	var found:=model.lookup_building(key)
	if found.is_empty():return
	var cycle:=FarmProduction.entry(model,key)
	var progress:=float(cycle.elapsed)/FarmProduction.GROWTH if cycle.phase=="grow" else (1.0 if cycle.phase in ["ready","harvest"] else 0.0)
	var rect:=hud_bounds
	# Keep the bar under the field and clear of both side work positions.
	harvesting=cycle.phase=="harvest"
	stored=int(cycle.stock)>0
	var bar:=clock_rect()
	place_timer(timer_scale())
	var ratio:=progress
	var status:="성장"
	var duration:=FarmProduction.GROWTH
	match cycle.phase:
		"prepare":
			status="준비"
			duration=FarmProduction.PREPARATION
			ratio=float(cycle.elapsed)/duration
		"ready":
			status="수확 대기"
		"harvest":
			status="수확 중"
			ratio=1.0-float(cycle.cuts)/FarmProduction.CUTS[int(cycle.cycle_level)-1]
	ratio=clampf(ratio,0,1)
	if first_sowing and cycle.phase in ["grow","prepare","ready"]:
		var label:="파종" if cycle.phase=="prepare" else "성장"
		if cycle.phase=="prepare" and ResidentJobs.new(model).assigned_to(key).is_empty():label="대기"
		if found.data.has("upgrade"):label="중단"
		var rem:=ceili(maxf(0,duration-float(cycle.elapsed)))
		var txt:="수확 대기" if cycle.phase=="ready" else "%s %d%%    %02d:%02d"%[label,mini(99,floori(ratio*100)),rem/60,rem%60]
		if cut>=0. and cycle.phase=="ready":
			txt="수확 중"
			ratio=cut
		var rect_bar:=clock_rect()
		if not has_meta("sow_track"):
			var track:=progress_track.duplicate() as StyleBoxFlat
			track.bg_color=Color("0c292afa")
			track.border_color=Color("eaba67")
			track.shadow_color=Color("3518038a")
			track.shadow_size=5
			track.shadow_offset=Vector2(0,3)
			track.set_corner_radius_all(18)
			set_meta("sow_track",track)
		timer_art.draw_style_box(get_meta("sow_track"),rect_bar)
		timer_art.draw_string(FigmaArt.BODY,Vector2(-122,rect_bar.position.y+29),txt,HORIZONTAL_ALIGNMENT_CENTER,244,25,Color("fff2ce"))
		timer_art.draw_line(Vector2(-102,rect_bar.end.y-10),Vector2(102,rect_bar.end.y-10),Color("426056"),5.,true)
		if ratio>.001:timer_art.draw_line(Vector2(-102,rect_bar.end.y-10),Vector2(-102+204*ratio,rect_bar.end.y-10),Color("ffca53") if cycle.phase!="grow" else Color("a5e274"),5.,true)
		return
	timer_art.draw_style_box(progress_track,bar)
	if ratio>0:
		var inner:=bar.grow(-2)
		inner.size.x*=ratio
		timer_art.draw_style_box(progress_fill,inner)
		if inner.size.x>14:
			timer_art.draw_line(inner.position+Vector2(7,4),Vector2(inner.end.x-7,inner.position.y+4),Color("ffdc8f95"),1.7,true)
	if cycle.phase in ["grow","prepare"]:timer_art.draw_line(bar.get_center()+Vector2(10,-10),bar.get_center()+Vector2(10,10),Color("ffd69765"),1.4,true)

	var font:=DemoArt.theme().default_font
	var baseline:=bar.get_center().y+(font.get_ascent(22)-font.get_descent(22))*.5
	var left:=Vector2(bar.position.x+12,baseline)
	var width:=bar.size.x-24
	if cycle.phase in ["prepare","grow"]:
		var remaining:=ceili(maxf(0,duration-float(cycle.elapsed)))
		draw_bar_text(font,left,"%s %d%%"%[status,roundi(ratio*100)],HORIZONTAL_ALIGNMENT_LEFT,width)
		draw_bar_text(font,left,"%02d:%02d"%[remaining/60,remaining%60],HORIZONTAL_ALIGNMENT_RIGHT,width)
	else:
		draw_bar_text(font,left,status,HORIZONTAL_ALIGNMENT_CENTER,width)
	if int(cycle.stock)>0:
		timer_art.draw_string(font,Vector2(bar.position.x,bar.end.y+18),"보관 %d"%int(cycle.stock),HORIZONTAL_ALIGNMENT_CENTER,bar.size.x,15,Color("fff0d3"))

func draw_bar_text(font:Font,at:Vector2,label:String,alignment:HorizontalAlignment,width:float)->void:
	timer_art.draw_string_outline(font,at,label,alignment,width,22,4,Color("0e1917"))
	timer_art.draw_string(font,at,label,alignment,width,22,Color("fffae0"))

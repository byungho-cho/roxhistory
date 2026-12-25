extends Node2D
# One weak, encounter-local priority. Target identity must not survive slot reuse.
const Rules=preload("res://scripts/matchup24.gd")
var pending_order := false
var notice := ""
var notice_until := 0.0
var slot := -1
var chosen: Dictionary = {}
var mark_time := 0.0
var clock := 0.0

var orders:Dictionary={}
var speech:Label
var last_said:=-5.
var speaker:=-1

func _engaged(b,i:int,j:int)->bool:
	var enemy:Dictionary=b.units[j]
	if enemy.hp<=0 or enemy.get("story_dormant",false) or enemy.get("rear_protected",false):return false
	if enemy.feet.distance_to(b.units[i].feet)>b._campaign_standoff()+12.:return false
	if enemy.move in ["attack","skill"] and int(enemy.get("victim",-1))>=0:return enemy.victim==i
	if float(enemy.get("uram_taunted_until",0.))>b.elapsed and b.units[1].hp>0:return false
	var guard:int=enemy.get("front_guard",-1)
	if guard>=0 and guard<b.ally_slots and b.units[guard].hp>0:return guard==i
	return b._default_target(j)==i

func _reserve(b)->void:
	for i in b.ally_slots:
		var unit:Dictionary=b.units[i]
		if unit.hp<=0 or unit.focus_role!="ally-melee" or chosen.get("rear_protected",false):continue
		var blockers:=[]
		if not _engaged(b,i,slot):
			for j in range(b.ally_slots,b.units.size()):
				if j!=slot and _engaged(b,i,j):blockers.append(j)
		orders[i]=blockers
		if blockers.is_empty() or b.elapsed-last_said<1.5:continue
		speaker=i
		last_said=b.elapsed
		if not is_instance_valid(speech):
			speech=Label.new()
			speech.text="여기 정리하고 갈게!"
			speech.mouse_filter=Control.MOUSE_FILTER_IGNORE
			speech.add_theme_font_override("font",preload("res://scripts/hunt_guide_ink.gd").typeface(750))
			speech.add_theme_font_size_override("font_size",15)
			speech.add_theme_color_override("font_color",Color("fff2d1"))
			var bg:=StyleBoxFlat.new()
			bg.bg_color=Color("102336ed")
			bg.border_color=Color("deb575")
			bg.set_border_width_all(1)
			bg.set_corner_radius_all(12)
			bg.set_content_margin_all(7)
			speech.add_theme_stylebox_override("normal",bg)
			add_child(speech)

func melee_order(b,i:int)->int:
	if not orders.has(i) or not valid(b) or b.units[i].hp<=0:return -1
	if chosen.get("rear_protected",false) or not Rules.can_focus(Rules.profile(b.units[i]),"attack",false):return -1
	var blockers:Array=orders[i]
	while not blockers.is_empty():
		if _engaged(b,i,blockers[0]):return blockers[0]
		blockers.pop_front()
	return slot

func reset() -> void:
	orders.clear()
	speaker=-1
	if is_instance_valid(speech):speech.hide()
	pending_order = false
	notice = ""
	notice_until = 0.0
	slot = -1
	chosen = {}
	visible = false

func valid(b) -> bool:
	return slot >= b.ally_slots and slot < b.units.size() and is_same(b.units[slot],chosen) and chosen.hp > 0 and not chosen.get("story_dormant",false) and not b.ended

func pick(b, point:Vector2) -> int:
	var result := -1
	var best := 1.0
	for i in range(b.ally_slots,b.units.size()):
		var u:Dictionary=b.units[i]
		if u.hp<=0 or u.get("story_dormant",false):continue
		var d:Vector2=(point-Vector2(u.feet)-Vector2(u.get("visual_offset",Vector2.ZERO))+Vector2(0,31))/Vector2(43,47)
		if d.length_squared()<best:
			best=d.length_squared()
			result=i
	return result

func select_at(b,point:Vector2) -> void:
	if not b.story_encounter.get("free_formation",false) or b.ended or b.input_paused or b.story_demo_active() or b.story_entry_active() or b.han_cinema_active() or b.story_controls_locked() or b._story_teaching_first_charge():return
	if b.units.size()-b.ally_slots<2:return
	var who:=pick(b,point)
	if who<0:return
	var clearing:=valid(b) and slot==who
	reset()
	if not clearing:
		slot=who
		chosen=b.units[who]
		_reserve(b)
		mark_time=b.elapsed
		pending_order = b.line21.active and b.auto_skills and not b._scheduled_boss()
		refresh(b)
	if b.line21.active:
		notice = "집중 공격 해제" if clearing else order_text(b)
		notice_until = b.input_seconds + 1.6

func order_text(b) -> String:
	if not chosen.get("rear_protected",false):
		return "방패병 집중" if chosen.get("line_kind","")=="shield" else "집중 공격"
	var healer := false
	for i in b.ally_slots:
		var u:Dictionary=b.units[i]
		if u.hp<=0 or u.get("story_dormant",false):continue
		var p:Dictionary=Rules.profile(u)
		if not Rules.can_focus(p,"attack",true):continue
		if Rules.is_backline_attacker(p):return "궁병 집중  ·  근접은 전열 유지"
		if p.get("role","")=="healer":healer=true
	if healer:return "궁병 집중  ·  치유는 아군에게"
	return "전열을 돌파하면 궁병을 공격합니다"

# One preference for a deliberate mark. Never spend SP or change the cast clock here.
func preferred_skill(b) -> int:
	if not pending_order or not valid(b) or b._scheduled_boss():return -1
	for offset in b.ally_slots:
		var i:int=(b.assist_slot+offset)%b.ally_slots
		var u:Dictionary=b.units[i]
		if u.hp<=0 or u.get("story_dormant",false) or u.sp+.000001<2.:continue
		if Rules.profile(u).get("role","")!="attack":continue
		if u.get("uram_splash_stun_until",0.)>b.elapsed or not b._free_to_cast(i) or not b.story_allows(i,"skill"):continue
		if accepts(b,i,u.focus_role,"skill"):return i
	return -1

func refresh(b) -> void:
	if slot<0:return
	if not b.auto_skills:pending_order=false
	if not valid(b):
		reset()
		return
	visible=not b.han_cinema_active()
	position=Vector2(chosen.feet)+Vector2(chosen.get("visual_offset",Vector2.ZERO))
	clock=b.elapsed-mark_time
	for i in orders.keys():
		if b.units[i].hp<=0:orders.erase(i)
	if is_instance_valid(speech):
		speech.visible=orders.has(speaker) and not orders[speaker].is_empty() and b.elapsed-last_said<1.22
		if speech.visible:
			var point:Vector2=b.units[speaker].feet-Vector2(speech.size.x*.5,118)
			speech.position=point.clamp(Vector2(8,42),Vector2(952,510)-speech.size)-position
	queue_redraw()

func accepts(b,i:int,role:String, move_key:String="attack") -> bool:
	if not valid(b) or i>=b.ally_slots:return false
	var p:Dictionary=Rules.profile(b.units[i])
	if not Rules.can_focus(p,move_key,chosen.get("rear_protected",false)):return false
	# Authored point casts lock at launch. Projectiles already in flight are unchanged.
	if move_key in p.get("point_cast",[]):return true
	if move_key in ["skill","chain"] and role=="ally-melee" and b.story_han_view!=null and i==0:return true
	# A priority is not a movement order. Keep formation while a lane is blocked.
	var reach:float=b._gap(i)+(8. if i<2 or (i==2 and b.rear_support!=null and b.rear_support.enabled()) else 2.)
	return Vector2(b.units[i].feet).distance_squared_to(chosen.feet)<=reach*reach

func _draw() -> void:
	for blockers in orders.values():
		if blockers.is_empty():continue
		var pos:=Vector2(0,22)
		draw_circle(pos,7.,Color("102336"))
		draw_arc(pos,7.,0,TAU,20,Color("ffd576"),1.6,true)
		draw_polyline(PackedVector2Array([pos+Vector2(0,-4),pos,pos+Vector2(3,2)]),Color.WHITE,1.3,true)
		break
	var settle:=1.0-clampf(clock/.23,0.,1.)
	var r:=40.+10.*settle*settle+sin(clock*4.)*1.2
	# Open crescent brackets on the outer edges only, leaving heels and HP clear.
	for s in [-1.,1.]:
		var line:=PackedVector2Array()
		for k in range(-11,12):
			var a:=k*.077
			line.append(Vector2(s*cos(a)*r,sin(a)*r*.59))
		draw_polyline(line,Color("693108"),4.5,true)
		draw_polyline(line,Color("ffcf56"),2.5,true)
		draw_polyline(line,Color("fff6c6"),1.,true)
		var x:=r+3.
		var p:=PackedVector2Array([Vector2(s*(x-9),0),Vector2(s*(x+2),-7),Vector2(s*(x+7),0),Vector2(s*(x+2),7)])
		draw_colored_polygon(p,Color("ffb426"))
		p.append(p[0])
		draw_polyline(p,Color("552008"),2.,true)
		draw_line(Vector2(s*(x-6),0),Vector2(s*(x+2),-5),Color("fffee4"),2.,true)

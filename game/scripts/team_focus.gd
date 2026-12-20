extends Node2D
# One weak, encounter-local priority. Target identity must not survive slot reuse.
var slot := -1
var chosen: Dictionary = {}
var mark_time := 0.0
var clock := 0.0

func reset() -> void:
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
		mark_time=b.elapsed
		refresh(b)

func refresh(b) -> void:
	if slot<0:return
	if not valid(b):
		reset()
		return
	visible=not b.han_cinema_active()
	position=Vector2(chosen.feet)+Vector2(chosen.get("visual_offset",Vector2.ZERO))
	clock=b.elapsed-mark_time
	queue_redraw()

func accepts(b,i:int,role:String, move_key:String="attack") -> bool:
	if not valid(b) or i>=b.ally_slots:return false
	if b.line21.active:
		var profile=b.line21.Matchup.profile(b.units[i])
		if profile.get("anchor",false):return false
		if chosen.get("rear_protected",false) and not profile.get("reach",false):return false
	elif role=="ally-tank":return false
	if not b.line21.active and chosen.get("rear_protected",false) and role=="ally-melee":
		for j in range(b.ally_slots,b.units.size()):
			if b.units[j].hp>0 and not b.units[j].get("story_dormant",false) and not b.units[j].get("rear_protected",false):return false
	# Authored point casts lock their enemy when the action begins. Never retarget in flight.
	if move_key in ["skill","chain"]:
		if move_key=="chain" and role in ["ally-healer","ally-ranged"]:return false
		if role in ["ally-shaman","ally-healer"] or (role=="ally-melee" and b.story_han_view!=null and i==0):return true
	# A priority is not a movement order. Keep formation while a lane is blocked.
	var reach:float=b._gap(i)+(8. if i<2 or (i==2 and b.rear_support!=null and b.rear_support.enabled()) else 2.)
	return Vector2(b.units[i].feet).distance_squared_to(chosen.feet)<=reach*reach

func _draw() -> void:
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

extends RefCounted
## Free-formation field positioning only. Casting clocks, SP and hit events remain
## owned by the squad. Prepared depth picks the front line; no hero is mandatory.
var source:WeakRef
var flank_sign=0.0
func _init(b):source=weakref(b)
func frontline()->Array[int]:
	var b=source.get_ref();var result:Array[int]=[]
	if b==null or not b.story_encounter.get("free_formation",false) or b.parry_drill or b.get_meta("laboratory_reuse_grip",false):return result
	for i in [0,1]:
		if b.units[i].hp>0 and not b.units[i].get("story_dormant",false):result.append(i)
	return result
func enabled()->bool:
	var b=source.get_ref()
	return b!=null and b.approved_saebom!=null and b.units[2].hp>0 and not frontline().is_empty()
func axis()->Vector2:
	var b=source.get_ref()
	return Vector2(.81915204,-.57357644)
func side()->Vector2:
	var v=axis().orthogonal()
	return -v if v.y<0 else v
func depth()->float:return maxf(64.,source.get_ref()._campaign_standoff()*.7)
func flank()->float:return maxf(55.,source.get_ref()._campaign_standoff()*.6)
func attack_range()->float:
	return Vector2(source.get_ref()._campaign_standoff()+depth(),flank()).length()+8.
func prepared_depth(index:int)->float:
	var b=source.get_ref()
	if b.story_allied_cells.size()>index:
		var cell:int=b.story_allied_cells[index]
		return 2. if cell>=3 else 1. if cell>=1 else 0.
	return Vector2(b.units[index].home).dot(axis())
func guard(enemy:int)->int:
	var b=source.get_ref();var front=frontline()
	if front.is_empty():return -1
	# A committed ordinary engagement keeps its tank until death. Taunt is
	# evaluated by the owner before this function and never overwrites this lock.
	var held=int(b.units[enemy].get("front_guard",-1))
	if held in front:return held
	var leading=-INF
	for i in front:leading=maxf(leading,prepared_depth(i))
	var pick=-1;var distance=INF
	for i in front:
		if leading-prepared_depth(i)>.01:continue
		var d=Vector2(b.units[i].feet).distance_squared_to(b.units[enemy].feet)
		if d<distance:pick=i;distance=d
	return pick
func remember(enemy:int,target:int)->void:
	var b=source.get_ref()
	if target not in frontline() or float(b.units[enemy].get("uram_taunted_until",0.))>b.elapsed:return
	b.units[enemy].front_guard=target
func _at(index:int,opening:bool)->Vector2:
	var b=source.get_ref()
	return b.opening_goals[index].feet if opening and b.opening_goals.has(index) else b.units[index].feet
func goal(enemy:int,opening:=false)->Vector2:
	var b=source.get_ref();var tank=guard(enemy)
	if tank<0:return b.units[2].feet
	var anchor=_at(tank,opening)
	if flank_sign==0.:
		var preferred=signf((Vector2(b.units[2].home)-Vector2(b.units[tank].home)).dot(side()))
		if preferred==0.:preferred=-1.
		var best=-INF
		for sign_value in [preferred,-preferred]:
			var candidate=anchor-axis()*depth()+side()*flank()*sign_value
			var score=0.
			for i in b.ally_slots:
				if i==2 or b.units[i].hp<=0:continue
				var body=_at(i,opening)
				var nearest=Geometry2D.get_closest_point_to_segment(body,candidate,b.units[enemy].feet)
				score+=minf(80.,body.distance_to(nearest))
			if sign_value==preferred:score+=4.
			if score>best:best=score;flank_sign=sign_value
	var result:Vector2=anchor-axis()*depth()+side()*flank()*flank_sign
	result.y=clampf(result.y,139.,379.)
	if flank_sign>0. and b.units.size()==b.ally_slots+3:
		var dest:Vector2=_at(enemy,opening)
		var dy:float=result.y-dest.y
		var limit:float=attack_range()-5.
		result.x=maxf(anchor.x-depth()*1.58,dest.x-sqrt(maxf(0.,limit*limit-dy*dy)))
	return result
func adjust_opening()->void:
	var b=source.get_ref()
	if not enabled() or not b.opening_goals.has(2):return
	var enemy=b._target(2)
	if enemy>=b.ally_slots:b.opening_goals[2].feet=goal(enemy,true)
func position_step(enemy:int,dt:float)->bool:
	var b=source.get_ref();var u=b.units[2];var destination=goal(enemy)
	var delta:Vector2=destination-u.feet
	if delta.length()>8.:
		if u.move!="walk":b._play(u,"walk")
		b._campaign_step(2,delta.normalized(),minf(delta.length(),b.campaign_walk_speed*dt))
		return true
	# Do not chase through the front line while its melee partner is approaching.
	if Vector2(u.feet).distance_to(b.units[enemy].feet)>attack_range()+8.:
		if u.move!="idle":b._play(u,"idle")
		return true
	return false

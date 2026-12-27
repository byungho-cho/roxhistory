extends Node2D
# One readable response per encounter. No RNG, damage multipliers or extra casts.
var used:=false
var owner_slot:=-1
var mark:=-1
var partner:=-1
var plan:=""
var goal:=Vector2.ZERO
var depart:=Vector2.ZERO
var began:=-INF
var committed:=-INF
var counts:={}
var threat:={}
var stopped:=false
var edge:=Vector2.ZERO
var focus:=Vector2.ZERO
var escort:=Vector2.ZERO
var amount:=0.
var phase:=0.
var clock:=0.
var done:=false
var cause:=""

func incoming(b,i:int,src:int,hp:int)->void:
	if used or hp<=0:return
	if not threat.has(i):threat[i]={}
	threat[i][src]={"at":b.elapsed,"hp":hp}

func watching(i:int)->bool:
	return used and not done and i==owner_slot and not is_finite(committed) and plan in ["answer","turn","screen"]

func begin(b,i:int,key:String,target:int)->void:
	if key=="attack":
		counts[i]=int(counts.get(i,0))+1
	if i!=owner_slot or done:return
	if target!=mark or key!="attack":
		cancel("normal priority")
		return
	committed=b.elapsed

func cancel(reason:String)->void:
	done=true
	cause=reason
	hide()

func living(b,i:int)->bool:
	return i>=0 and i<b.units.size() and b.units[i].hp>0 and not b.units[i].get("story_dormant",false)

func can_act(b,i:int)->bool:
	if not living(b,i):return false
	var u:Dictionary=b.units[i]
	return float(u.get("uram_taunted_until",0.))<=b.elapsed and float(u.get("uram_spirit_taunt_start",0.))<=b.elapsed and float(u.get("uram_splash_stun_until",0.))<=b.elapsed and not b.story_uram_opening_targets.has(i)

func window(b)->bool:
	return not b.ended and b.charge_count==0 and b.next_charge-b.battle_elapsed()>1.86 and not b.chain_window.active() and not b.han_cinema_active() and not b.story_demo_active()

func live(b)->bool:
	return can_act(b,owner_slot) and living(b,mark) and (partner<0 or (living(b,partner) and float(b.units[partner].get("uram_splash_stun_until",0.))<=b.elapsed)) and window(b)

func other(b,i:int,leader:bool)->int:
	var u:Dictionary=b.units[i]
	var best:=-1
	var score:=-INF
	for k in b.ally_slots:
		if k==1 or k==int(u.victim) or not living(b,k):continue
		var hit:Dictionary=threat.get(i,{}).get(k,{})
		if hit.is_empty() or b.elapsed-hit.at>2.1 or b.elapsed<4.05 or b.next_charge-b.battle_elapsed()<3.38:continue
		var dist:float=u.feet.distance_to(b.units[k].feet)
		if dist>b._gap(i)+7.:continue
		var value:float=-dist
		if leader:
			value=float(hit.hp)
		if value>score:
			best=k
			score=value
	return best

func find_shield(b,actor:int,protect:bool)->int:
	var best:=-1
	var high:=-INF
	var kinds:Array=b.story_encounter.forest_species
	for j in range(b.ally_slots,b.units.size()):
		if j==actor or kinds[j-b.ally_slots]!="Shield" or not living(b,j):continue
		var wall:Dictionary=b.units[j]
		if wall.get("uram_splash_stun_until",0.)>b.elapsed or wall.move not in ["attack","idle"] or not living(b,wall.victim):continue
		if int(counts.get(j,0))<1:continue
		var score:float=absf(wall.feet.y-b.units[actor].feet.y) if protect else float(counts[j])
		if score>high:
			best=j
			high=score
	return best

func side_goal(b,i:int,target:int)->Vector2:
	var here:Vector2=b.units[i].feet
	var pivot:Vector2=b.units[target].feet
	var offset:=here-pivot
	if offset.length()>b._gap(i)+7.:return here
	var best:=here
	var room:=52.
	for angle in [.29,-.29,.22,-.22]:
		var p:=pivot+offset.rotated(angle)
		if p.y<144. or p.y>383. or (p-b.LANE_CENTER).dot(b.FORWARD)<b._campaign_standoff()*.22:continue
		var clearance:=100.
		for j in b.units.size():
			if j==i or not living(b,j):continue
			var dist:float=p.distance_to(b.units[j].feet)
			if j<b.ally_slots:
				if j!=target and dist<b._campaign_standoff():clearance=0.
			else:clearance=minf(clearance,dist)
		if clearance>room:
			room=clearance
			best=p
	return best

func consider(b,i:int)->void:
	if used or not counts.has(i) or b.elapsed<1.75 or not window(b) or not can_act(b,i):return
	var u:Dictionary=b.units[i]
	if u.move!="idle" or not living(b,u.victim):return
	var id:String=b.story_encounter.forest_species[i-b.ally_slots]
	var slot:int=b.story_encounter.number
	var chosen:=int(u.victim)
	var wall:=-1
	var pos:Vector2=u.feet
	var action:=""
	match id:
		"Spearman":
			wall=find_shield(b,i,false)
			if b._asadal():
				chosen=other(b,i,false)
				if chosen<0:return
				action="turn"
			else:
				if wall<0:return
				pos=side_goal(b,i,chosen)
				if pos.distance_to(u.feet)<25.:return
				action="flank"
		"Shield":
			if slot!=47:return
			wall=find_shield(b,i,false)
			if wall<0:return
			chosen=other(b,i,false)
			if chosen<0:return
			action="screen"
		"Archer":
			if b.line21.phase!=0 or not u.get("rear_protected",false):return
			wall=find_shield(b,i,true)
			if wall<0:return
			var front:Vector2=b.units[wall].feet
			var attacker:Vector2=b.units[b.units[wall].victim].feet
			var retreat:=attacker.direction_to(front)
			pos=front+retreat*clampf(u.feet.distance_to(front),128.,168.)
			pos.y=clampf(pos.y,168.,336.)
			pos.x=clampf(pos.x,front.x+95.,788.)
			pos=u.feet+Vector2(pos-u.feet).limit_length(72.)
			if pos.distance_to(u.feet)<27. or pos.distance_to(b.units[chosen].feet)>b._gap(i)+6.:return
			action="cover"
		"Captain","Chief":
			if id=="Chief" and counts[i]<2:return
			chosen=other(b,i,id=="Chief")
			if chosen<0:return
			action="answer" if id=="Chief" else "turn"
		_:return
	used=true
	owner_slot=i
	mark=chosen
	partner=wall
	goal=pos
	depart=u.feet
	began=b.elapsed
	plan=action
	stopped=pos==depart
	z_index=13

# Never replace a committed attack, interrupt a guard window or bypass collision.
func advance(b,i:int,dt:float)->int:
	if done:return -1
	if not used:consider(b,i)
	if owner_slot!=i:return -1
	var u:Dictionary=b.units[i]
	if not live(b) or u.move not in ["walk","idle"] or b.elapsed-began>1.66:
		cancel("priority")
		return -1
	if watching(i) and b.elapsed-began<1.38:return -2
	var foe:Vector2=b.units[mark].feet
	if not stopped:
		var p:Vector2=u.feet
		var offset:=goal-p
		if offset.length()>2. and b.elapsed-began<.59:
			var stride:float=minf(float(b.campaign_walk_speed)*dt,offset.length())
			var heading:=offset.normalized()
			if plan=="flank":
				var r:=p-foe
				heading=(heading-r.normalized()*minf(0.,heading.dot(r.normalized()))).normalized()
			b._campaign_step(i,heading,stride)
			if u.feet.distance_to(goal)<offset.length()-.0001:
				if u.move!="walk":b._play(u,"walk")
				return -2
		stopped=true
	if u.feet.distance_to(foe)>b._gap(i)+7.:
		cancel("reach")
		return -1
	return mark

func pulse(b)->void:
	if done or not used:return
	if not live(b):
		cancel("interrupted")
		return
	var u:Dictionary=b.units[owner_slot]
	if is_finite(committed) and (u.move!="attack" or u.contact<0. or u.victim!=mark):
		cancel("resolved")
		return
	if b.effect_level>=2:
		hide()
		return
	phase=b.elapsed-began
	amount=smoothstep(0.,.11,phase)
	if is_finite(committed):amount*=1.-smoothstep(.04,.31,b.elapsed-committed)
	edge=u.feet
	focus=b.units[mark].feet
	if partner>=0:escort=b.units[partner].feet
	visible=amount>.005
	queue_redraw()

func arc_mark(p:Vector2,radius:float,start:float,span:float,tint:Color)->void:
	var path:=PackedVector2Array()
	for i in 23:
		var a:=start+span*(i/22.-.5)
		path.append(p+Vector2(cos(a),sin(a)*.50)*radius)
	draw_polyline(path,Color("462615",.42*amount),4.4,true)
	draw_polyline(path,Color(tint,.92*amount),2.1,true)

func _draw()->void:
	if amount<=0.:return
	var tone:=Color("ffe995")
	if plan=="cover":
		arc_mark(escort,45.,PI,2.35,tone)
		arc_mark(edge,43.,PI,2.2,tone)
	else:
		arc_mark(edge,43.,PI,2.25,tone)
		arc_mark(focus,43.,0.,2.35,Color("ffac62"))
		var p:=focus+Vector2(50.+6.*(1.-smoothstep(0.,.25,phase)),0.)
		for i in 2:
			var x:=p+Vector2(7.*i,0)
			draw_polyline(PackedVector2Array([x+Vector2(6,-5),x,x+Vector2(6,5)]),Color("ffed9d",amount),2.6,true)

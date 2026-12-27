extends Node2D
# Ch.5 only. Sample the actual Guard rig and render in battle-canvas space.
# Neither simulation positions nor the authored contact frame are retimed.
const KIT = {
	"Spearman":["Pole",1.34,1.,.088,.080,24.,"ffad49"],
	"Shield":["Shield",.205,.63,.115,.112,18.,"f9c262"],
	"Archer":["Pole",.0,.82,.052,.058,19.,"ffda77"],
	"Captain":["Axe",.64,.78,.138,.121,18.,"50e4ff"],
	"Chief":["Mace",.674,.62,.172,.144,14.,"ff6325"]
}
var unit_slot:=-1
var role:String
var rig:Skeleton3D
var kit:Array
var chest:int
var weapon:int
var head:int
var color:Color
var ready_pose:=false
var chest_bind:Transform3D
var weapon_bind:Transform3D
var head_bind:Transform3D
var punch:=-INF
var jolt:=0.
var handed:=1.
var rest:=0.
var elapsed:=-INF
var past:=""
var strike:=-INF
var shine:=0.
var weight:=0.
var point:=Vector2.ZERO
var axis:=Vector2.LEFT
var ribbon:=PackedVector2Array()
var times:=PackedFloat64Array()
var archery:=false
var arrow:=false
var heavy:=false

func bind(scene:Node,kind:String,slot:int)->bool:
	var skins=scene.find_children("*","Skeleton3D",true,false)
	if skins.is_empty():return false
	unit_slot=slot
	role=kind
	rig=skins[0]
	kit=KIT[kind]
	chest=rig.find_bone("Chest")
	weapon=rig.find_bone(kit[0])
	head=rig.find_bone("Head")
	color=Color(kit[6])
	rest=float(slot)*2.4
	z_index=576
	return mini(head,mini(chest,weapon))>=0

func struck(clock:float,dir:Vector2,power:float)->void:
	if clock-punch<.097:return
	punch=clock
	handed=1. if dir.y>=0. else -1.
	jolt=clampf(power/5.6,.25,1.52)*float(kit[2])

func clear_pose()->void:
	if not ready_pose:return
	rig.set_bone_pose(chest,chest_bind)
	rig.set_bone_pose(weapon,weapon_bind)
	rig.set_bone_pose(head,head_bind)
	ready_pose=false

func pose(clock:float,action:String,age:float,contact:float,alt:int)->void:
	if action in ["brace","settle","walk"]:return
	var hit:=clock-punch
	var beat:=age-contact
	var working:=action in ["skill","attack"]
	var power:=1.12 if action=="skill" else 1.
	var lean:=0.
	var turn:=0.
	var roll:=0.
	if working and role!="Archer":
		var build:=smoothstep(-.43,-.15,beat)*(1.-smoothstep(-.13,-.038,beat))*smoothstep(0.,.12,age)
		var drive:=smoothstep(-.109,-.007,beat)*(1.-smoothstep(.029,.26,beat))
		lean=power*float(kit[3])*(drive-build*.78)
		turn=(build-drive)*float(kit[4])*(-1. if alt==1 else 1.)
		if role=="Shield":turn*=.36
		if role=="Chief" and alt==2:turn*=.22
	elif not working:
		var breath:=sin(clock*2.92+rest)
		lean=breath*.024
		turn=cos(clock*2.92+rest)*.019
	var response:=0.
	if hit>=0. and hit<.31:
		response=jolt*(smoothstep(0.,.045,hit)*(1.-smoothstep(.045,.205,hit))-.14*smoothstep(.12,.22,hit)*(1.-smoothstep(.22,.31,hit)))
		if working:response*=.18+.55*smoothstep(.048,.21,absf(beat))
		lean-=.154*response
		roll=.058*response*handed
		turn-=.094*response*handed
	if absf(lean)+absf(turn)+absf(roll)<.0001:return
	chest_bind=rig.get_bone_pose(chest)
	weapon_bind=rig.get_bone_pose(weapon)
	head_bind=rig.get_bone_pose(head)
	ready_pose=true
	# The separate weapon track is a sibling of Hip. Move both grips together.
	var pivot:=rig.get_bone_global_pose(chest)
	var delta:=Basis.from_euler(Vector3(lean,turn,roll))
	var around:=Transform3D(delta,pivot.origin-delta*pivot.origin)
	var tool:=rig.get_bone_global_pose(weapon)
	rig.set_bone_global_pose(chest,around*pivot)
	rig.set_bone_global_pose(weapon,around*tool)
	rig.set_bone_pose_rotation(head,head_bind.basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,-lean*.4-response*.055))

func retreat(t:float)->float:
	return .83*smoothstep(.01,.236,t)+.17*smoothstep(.235,.376,t)

func backstep(t:float)->float:
	return 1.-.52*smoothstep(1.83,2.11,t)-.48*smoothstep(2.27,2.60,t)

func sample(b,actor,clock:float,action:String,time:float,contact:float,to:Vector2,fx:bool)->void:
	var drawing:=fx and action in ["attack","skill"]
	if not drawing or past!=action or time<strike or clock-elapsed>.095:
		ribbon.clear()
		times.clear()
	past=action
	strike=time
	elapsed=clock
	if not drawing:
		hide()
		return
	var beat:=time-contact
	heavy=action=="skill"
	archery=role=="Archer"
	arrow=false
	axis=Vector2(actor.position).direction_to(to)
	if axis.length_squared()<.01:axis=Vector2.LEFT
	var lead:=.23 if heavy else .164
	shine=smoothstep(-lead-.145,-lead,beat)*(1.-smoothstep(-lead,.02,beat))
	weight=smoothstep(-lead,-.018,beat)*(1.-smoothstep(.015,.153,beat))
	if archery:
		var arrow_view=b.line21.shot(unit_slot)
		if not b.line21.active or not arrow_view.airborne:
			hide()
			return
		arrow=true
		point=arrow_view.tip
		axis=arrow_view.dir
		weight=.88
		shine=.0
	else:
		if maxf(weight,shine)<.001:
			hide()
			return
		var t:=rig.global_transform*rig.get_bone_global_pose(weapon)
		point=b._project_actor_point(actor,t*Vector3(0,kit[1],0))
		if beat<=.017:
			if ribbon.is_empty() or point.distance_squared_to(ribbon[-1])>.25:
				ribbon.append(point)
				times.append(clock)
		while not times.is_empty() and (clock-times[0]>.155 or times.size()>12):
			times.remove_at(0)
			ribbon.remove_at(0)
	show()
	queue_redraw()

func star(p:Vector2,amount:float,size:float)->void:
	if amount<.01:return
	for i in [3,2,1]:
		draw_circle(p,size*i*.63,Color(color,.115*amount),true,-1.,true)
	for i in 2:
		var u:=Vector2.RIGHT.rotated(.31+i*PI*.5)
		var v:=u.orthogonal()*1.45
		var length:=size*(.72 if i==0 else 1.21)
		draw_colored_polygon(PackedVector2Array([p+u*length,p+v,p-u*length,p-v]),Color("fff8d0",amount))
	draw_circle(p,1.55,Color(Color.WHITE,amount),true,-1.,true)

func _draw()->void:
	if arrow:
		for i in 3:
			draw_line(point-8.*axis,point-(38.+i*13.)*axis,Color(color,.11),3.+i*2.,true)
		star(point-axis*4.,.78,4.)
		return
	var shield:=role=="Shield"
	var lance:=role=="Spearman"
	star(point,shine*(.65 if shield else .92),6. if lance else (7. if shield else 10.))
	if weight<=.01:return
	if shield:
		# Compression rings stay on the shield face and never cross the target.
		for i in 2:
			var curve:=PackedVector2Array()
			for k in 17:
				var u:=(k-8.)/8.
				curve.append(point+axis*(9.-i*6.-12.*u*u)+axis.orthogonal()*u*(19.+i*2.))
			draw_polyline(curve,Color(color,weight*.26),7.,true)
			draw_polyline(curve,Color("fff7ce",weight*(1.-.56*i)),1.8,true)
	elif ribbon.size()>1:
		var length:=ribbon.size()
		for i in range(1,length):
			var f:=float(i)/(length-1)
			var p:=ribbon[i-1]
			var q:=ribbon[i]
			var w:=(4. if lance else (14. if heavy else 10.))*f
			draw_line(p,q,Color(color,.36*weight*f),w*1.8,true)
			draw_line(p,q,Color(color,.92*weight*f),w*.83,true)
			draw_line(p,q,Color("fffadd",weight*f),1.6+f,true)
		if not lance:star(ribbon[-1],weight*.72,7.)

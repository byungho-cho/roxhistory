extends RefCounted

# RES-061 approved single cut.
const MOTION := "res://data/han_res061_single_cut.json"
var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MOTION))

func apply_res066_timing() -> void:
	# Resample the approved two-handed cut. Its grip solver, blade trail,
	# projectile release and combat clock still come from the hunting scene.
	var original: Array = authored.single
	var poses := []
	var timing := PackedVector2Array([Vector2(0,0),Vector2(7,12),Vector2(10,14),
		Vector2(14,19),Vector2(18,23),Vector2(24,25),Vector2(37,37)])
	for frame in original.size():
		var seg := 0
		while seg < timing.size()-2 and frame > timing[seg+1].x:
			seg += 1
		var source := remap(frame,timing[seg].x,timing[seg+1].x,timing[seg].y,timing[seg+1].y)
		var index := floori(source)
		var row: Array = original[index].duplicate()
		for j in row.size():
			row[j] = lerpf(original[index][j],original[mini(index+1,original.size()-1)][j],source-index)
		var brace := smoothstep(0.,6.,frame)*(1.-smoothstep(10.,14.,frame))
		var follow := smoothstep(11.,17.,frame)*(1.-smoothstep(22.,34.,frame))
		row[0] += -.038*brace + .018*follow  # hand center in camera space
		row[1] += .046*brace
		row[6] += -.046*brace + .035*follow  # hip transfer across planted feet
		row[7] += .045*brace + .024*follow
		row[8] += -4.*brace + 3.*follow
		poses.append(row)
	authored.single = poses

func v(row:Array,n:=0)->Vector3:
	return Vector3(row[n],row[n+1],row[n+2])

func palm_frame(shaft:Vector3,entry:Vector3)->Basis:
	var x:=shaft.normalized()
	var y:=entry.slide(x).normalized()
	return Basis(x,y,x.cross(y)).orthonormalized()

func world_turn(m,id:int,rot:Basis)->void:
	var parent:Basis=m.bone_world(m.rig.get_bone_parent(id)).basis.orthonormalized()
	m.rig.set_bone_pose_rotation(id,(parent.inverse()*rot).orthonormalized().get_rotation_quaternion())
	m.rig.force_update_all_bone_transforms()

func arm_data(m,side:String)->Dictionary:
	var a:int=m.rig.find_bone(side+"Arm")
	var b:int=m.rig.find_bone(side+"ForeArm")
	var h:int=m.rig.find_bone(side+"Hand")
	var shoulder:Vector3=m.bone_world(a).origin
	var elbow:Vector3=m.bone_world(b).origin
	var wrist:Transform3D=m.bone_world(h)
	return {"a":a,"b":b,"h":h,"root":shoulder,"l1":shoulder.distance_to(elbow),"l2":elbow.distance_to(wrist.origin),"elbow":elbow,"wrist":wrist}

func elbow_at(arm:Dictionary,wrist:Vector3,out:Vector3)->Vector3:
	var delta:Vector3=wrist-arm.root
	var ray:=delta.normalized()
	var span:=clampf(delta.length(),absf(arm.l1-arm.l2)+.0002,arm.l1+arm.l2-.0002)
	var along:float=(arm.l1*arm.l1-arm.l2*arm.l2+span*span)/(2.*span)
	var bend:float=sqrt(maxf(0.,arm.l1*arm.l1-along*along))
	return arm.root+ray*along+out.slide(ray).normalized()*bend

func settle_arm(m,arm:Dictionary,target:Vector3,orient:Basis,pole:Vector3,weight:float)->void:
	var goal:Vector3=arm.wrist.origin.lerp(target,weight)
	var elbow:Vector3=arm.elbow.lerp(elbow_at(arm,goal,pole),weight)
	m.aim_bone(arm.a,arm.b,elbow)
	m.aim_bone(arm.b,arm.h,goal)
	var wanted:Basis=arm.wrist.basis.orthonormalized().slerp(orient,weight)
	var fore:Basis=m.bone_world(arm.b).basis.orthonormalized()
	var axis:Vector3=m.bone_world(arm.b).origin.direction_to(m.bone_world(arm.h).origin)
	var neutral:Basis=m.rig.get_bone_rest(arm.h).basis.orthonormalized()
	var fore_goal:=wanted*neutral.inverse()
	var marker:=Vector3.RIGHT if absf(fore.x.dot(axis))<.80 else Vector3.FORWARD
	var twist:float=(fore*marker).slide(axis).signed_angle_to((fore_goal*marker).slide(axis),axis)
	world_turn(m,arm.b,Basis(axis,clampf(twist,-1.05,1.05)*.72*weight)*fore)
	world_turn(m,arm.h,wanted)

func sample(m, camera: Camera3D, ready_time: float, t: float) -> void:
	m.show_battle_ready(ready_time)
	var blend:=smoothstep(0.,8.,t)*(1.-smoothstep(26.,37.,t))
	if blend<=.00001:return
	var table:Array=authored.single
	var n:=clampi(floori(t),0,37)
	var row:Array=table[n].duplicate()
	for j in row.size():row[j]=lerpf(row[j],table[mini(n+1,37)][j],clampf(t-n,0.,1.))
	var view:Basis=camera.global_transform.basis.orthonormalized()
	var forward:Vector3=view.x.slide(Vector3.UP).normalized()
	var ra:=arm_data(m,"Right")
	var unit:float=ra.l1/.205553886
	var guard_grip:Transform3D=ra.wrist.affine_inverse()*m.approved_weapon.global_transform
	var boots=[m.bone_world(m.rig.find_bone("LeftFoot")),m.bone_world(m.rig.find_bone("RightFoot"))]
	var hip:int=m.rig.find_bone("Hips")
	var h:Transform3D=m.bone_world(hip)
	h.origin+=(forward*float(row[6])+Vector3.DOWN*float(row[7]))*unit*blend
	h.basis=Basis(Vector3.UP,deg_to_rad(row[8])*blend)*h.basis
	m.rig.set_bone_global_pose(hip,m.rig.global_transform.affine_inverse()*h)
	m.rig.force_update_all_bone_transforms()
	m._plant_duel_boot("Left",boots[0])
	m._plant_duel_boot("Right",boots[1])
	for seg in ["Spine02","Spine01"]:
		var si:int=m.rig.find_bone(seg)
		var basis:Basis=m.bone_world(si).basis.orthonormalized()
		world_turn(m,si,Basis(Vector3.UP,deg_to_rad(row[9])*.50*blend)*Basis(Vector3.UP.cross(forward),deg_to_rad(row[10])*.5*blend)*basis)
	for side in ["Left","Right"]:
		var clav:int=m.rig.find_bone(side+"Shoulder")
		var arm:int=m.rig.find_bone(side+"Arm")
		var lift:Vector3=(Vector3.UP+forward*.32)*float(row[11])*unit*blend
		m.aim_bone(clav,arm,m.bone_world(arm).origin+lift)
	ra=arm_data(m,"Right")
	var la:=arm_data(m,"Left")
	var across:Vector3=la.root.direction_to(ra.root)
	var direction:Vector3=(view*v(row,3)).normalized()
	var center:Vector3=(ra.root+la.root)*.5+view*v(row)*unit
	var rs:=v(authored.rseat)
	var ls:=v(authored.lseat)
	var local_r:=palm_frame(v(authored.rshaft),rs).inverse()
	var local_l:=palm_frame(v(authored.lshaft),ls).inverse()
	var pole_r:Vector3=(across*.74+Vector3.DOWN*.62-forward*.45+view.z*.18).normalized()
	var pole_l:Vector3=(-across*.80+Vector3.DOWN*.60-forward*.38-view.z*.08).normalized()
	var rb:Basis=ra.wrist.basis.orthonormalized()
	var lb:Basis=la.wrist.basis.orthonormalized()
	# Rotate each palm independently around the cylindrical grip. Aim the palm
	# from the elbow into the grip to avoid bending the wrist back on itself.
	for k in 9:
		var other:=center+direction*.128*unit
		var el_r:=elbow_at(ra,center-rb*rs*unit,pole_r)
		var el_l:=elbow_at(la,other-lb*ls*unit,pole_l)
		rb=palm_frame(direction,(center-el_r).normalized()+pole_r*-.13)*local_r
		lb=palm_frame(direction,(other-el_l).normalized()+pole_l*-.13)*local_l
		for item in [[ra,-(rb*rs)*unit],[la,direction*.128*unit-lb*ls*unit]]:
			var arm:Dictionary=item[0]
			var off:Vector3=item[1]
			var range_limit:float=arm.l1+arm.l2-.025*unit
			center=arm.root-off+(center+off-arm.root).limit_length(range_limit)
	settle_arm(m,ra,center-rb*rs*unit,rb,pole_r,blend)
	settle_arm(m,la,center+direction*.128*unit-lb*ls*unit,lb,pole_l,blend)
	var wrist:Transform3D=m.bone_world(ra.h)
	var mat:Array=authored.socket
	var fitted:=Transform3D(Basis(v(mat[1]),v(mat[2]),v(mat[3])),v(mat[0]))
	var held:=Transform3D(wrist.basis.orthonormalized().scaled(Vector3.ONE*unit),wrist.origin)*fitted
	m.approved_weapon.global_transform=(wrist*guard_grip).interpolate_with(held,blend)

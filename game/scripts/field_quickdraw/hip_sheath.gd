extends Node3D
const IK=preload("res://scripts/hunt_deer_approved_pose.gd")
const HANDLE=Vector3(.81198784,-.00269781,.00090869)
var m
var h
var bands:Array=[]
var length:=0.
func sleeve(radius:float,other:float,height:float,at:float,color:Color):
	var cm=CylinderMesh.new()
	cm.radial_segments=12;cm.rings=1
	cm.bottom_radius=radius;cm.top_radius=other;cm.height=height
	var mat=StandardMaterial3D.new()
	mat.albedo_color=color;mat.roughness=.8
	cm.material=mat
	var part=MeshInstance3D.new()
	part.mesh=cm;part.position.y=at;part.scale.z=.7
	add_child(part)
func setup(model,hunt):
	m=model;h=hunt
	length=(m.approved_weapon.global_basis*(m.APPROVED_BLADE_TIP-HANDLE)).length()*.82
	var r=length*.086
	sleeve(r,r*.62,length,length*.5,Color("#59351f"))
	for t in [.025,.13,.82,.965]:
		var width=r*lerpf(1.08,.7,t)
		sleeve(width,width,length*.036,length*t,Color("#c3a172"))
func sample(f:int):
	var hip:Vector3=m.bone_world(m.rig.find_bone("Hips")).origin
	var cam:Basis=h.global_basis.orthonormalized()
	var right=cam.x
	var up=cam.y
	var outward=cam.z
	var body_scale:float=hip.distance_to(m.bone_world(m.rig.find_bone("Head")).origin)
	var along=(-right*.90-up*.39-outward*.14).normalized()
	var pull=smoothstep(28.,33.,f)
	var cut=smoothstep(32.,36.,f)
	var recovery=smoothstep(64.,83.,f)
	var mouth=hip+(right*.13+outward*.26+up*.07)*body_scale+along*.10*body_scale*pull
	var side=along.cross(outward).normalized()
	global_transform=Transform3D(Basis(side,along,side.cross(along)).orthonormalized(),mouth)
	var palm=mouth-along*body_scale*(.065+.30*pull)+up*body_scale*.085*cut
	var grip:Transform3D=m.duel_skill_grip
	var blade:Transform3D=m.bone_world(m.hand_index)*grip
	var direction=along.rotated(outward,-2.83*cut).normalized()
	var ready=(blade.basis*(m.APPROVED_BLADE_TIP-HANDLE)).normalized()
	direction=direction.slerp(ready,recovery).normalized()
	var wrist_delta:Vector3=m.bone_world(m.hand_index).origin-blade*HANDLE
	var turn=Basis(Quaternion(ready,direction))
	var left_hand=m.rig.find_bone("LeftHand")
	var left_elbow=m.rig.find_bone("LeftForeArm")
	var left_shoulder=m.rig.find_bone("LeftArm")
	var elbow_pole:Vector3=m.rig.get_bone_global_pose(left_elbow).origin-m.rig.get_bone_global_pose(left_shoulder).origin
	var left_rest:Vector3=m.bone_world(left_hand).origin
	var brace_point=mouth+along*.085*body_scale-outward*.06*body_scale
	IK._solve_hoof(m.rig,left_hand,m.rig.to_local(brace_point.lerp(left_rest,recovery)),elbow_pole)
	var wrist_target=palm+turn*wrist_delta
	var original_wrist:Transform3D=m.bone_world(m.hand_index)
	m.guide_hand(wrist_target.lerp(original_wrist.origin,recovery),outward,right)
	var wrist:Transform3D=m.bone_world(m.hand_index)
	wrist.basis=turn*original_wrist.basis
	m.rig.set_bone_global_pose(m.hand_index,m.rig.global_transform.affine_inverse()*wrist)
	m.rig.force_update_all_bone_transforms()
	var held:Transform3D=m.bone_world(m.hand_index)*grip
	var anchor=held*HANDLE
	# Keep the stone tip inside its case until the draw clears the mouth.
	var x=lerpf(.50,1.,pull)
	held.basis=held.basis.scaled_local(Vector3(x,1.,1.))
	held.origin=anchor-held.basis*HANDLE
	m.approved_weapon.global_transform=held

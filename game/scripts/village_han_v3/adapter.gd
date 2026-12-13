extends Node
const MODEL=preload("res://assets/characters/village_han_v3/Han-V3-Village-Soft-Tips-10000.glb")
const IDENTITY=preload("res://scripts/village_han_v3/village_identity_v13.gdshader")
const CLOTH=preload("res://scripts/village_han_v3/cloth.gdshader")
var model_meshes:Array=[]
var donor_meshes:Array=[]
var gather_rig:Skeleton3D
var tool_head:MeshInstance3D
var draw_origin:Transform3D
var stow_origin:Transform3D
var draw_from_current=false
var stow_from_current=false
var right_grip_weight=0.
var left_grip_weight=0.
var draw_right_weight=0.
var draw_left_weight=0.
var stow_right_weight=1.
var stow_left_weight=1.
var view
var model:Node3D
var rig:Skeleton3D
var old:Skeleton3D
var visible=true
var show_tool=false
var tool:Node3D
var rest_camera:Transform3D
var rest_size=3.5
var enabled=true
var grip=Transform3D.IDENTITY
var samples=0
var bad=0
var fixed_scale=1.7/1.9019856
var base_y=0.
var previous_gather=false
var transition_age=1.
var entry_pose=[]
var camera_saved:Transform3D
var size_saved=0.
var max_grip_error=0.
var max_scale_error=0.
var walking=false
var gesturing=false
var hand_relax=0.
var idle_tuck_weight=0.
var relaxed_palm_weight=0.
var active_left_grip=Vector3(0,-.03,0)
var mode="carry"
var mode_age=0.
var mode_duration=1.
var max_left_grip_error=0.
var poles={}
var mode_errors={}
var dumped=false
const RG=Vector3(0,-.25,0)
const LG=Vector3(0,-.03,0)
func _ready():set_process(false)
func create():
 model=MODEL.instantiate();view.pivot.add_child(model);rig=model.find_children("*","Skeleton3D",true,false)[0]
 model_meshes=model.find_children("*","MeshInstance3D",true,false)
 donor_meshes=view.village_model.find_children("*","MeshInstance3D",true,false)+view.approved_gather.find_children("*","MeshInstance3D",true,false)
 gather_rig=view.approved_gather.find_children("*","Skeleton3D",true,false)[0]

 for mesh in model_meshes:
  if "Identity" in String(mesh.name) or "HanV3Body" in String(mesh.name):
   var mat=ShaderMaterial.new();mat.shader=IDENTITY
   for i in mesh.mesh.get_surface_count():
    var source=mesh.mesh.surface_get_material(i);var n=String(source.resource_name);var key="front_map" if "01_Front" in n else "back_map" if "03_Back" in n else "left_map" if "02_Profile" in n else "right_map"
    mat.set_shader_parameter(key,source.albedo_texture)
   mesh.material_override=mat
  else:
   var mat=ShaderMaterial.new();mat.shader=CLOTH
   var n=String(mesh.name);var color="59402D" if "Trousers" in n else "C8AD7A" if "Rope" in n or "Tie" in n else "765238" if "Seam" in n else "A7794F"
   mat.set_shader_parameter("flat_color",Color(color));mat.set_shader_parameter("wrap_seam","Hide" in n);mesh.material_override=mat
 add_clothing_mask()
 camera_saved=view.camera.transform;size_saved=view.camera.size
 base_y=view.rig.to_global(view.rig.get_bone_global_rest(view.rig.find_bone("LeftToeBase")).origin).y-view.pivot.global_position.y-.065*fixed_scale
 tool=view.axe_visual.duplicate();view.pivot.add_child(tool);tool.hide()
 tool_head=tool.find_children("*stone axe head*","MeshInstance3D",true,false)[0]
 # Existing gathering axe grip relative to the donor right hand.
 view._show_gather(0.)
 var donor=view.approved_gather.find_children("*","Skeleton3D",true,false)[0]
 var hand=donor.global_transform*donor.get_bone_global_pose(donor.find_bone("RightHand"))
 hand.basis=hand.basis.orthonormalized()
 grip=hand.affine_inverse()*view.axe_visual.global_transform
 grip.origin*=.5;grip.basis=grip.basis.scaled(Vector3.ONE*.5)
 view._end_gather_display()
 print("V3_MESHES ",model.find_children("*","MeshInstance3D",true,false).size()," bones=",rig.get_bone_count())
func sample(_dt):
 if view==null:return
 assert(model!=null)
 var gathering=view.approved_gather.visible
 view.camera.transform=camera_saved;view.camera.size=size_saved
 if gathering!=previous_gather:
  entry_pose.clear()
  for i in rig.get_bone_count():entry_pose.append(rig.get_bone_pose(i))
  transition_age=0.;previous_gather=gathering
 transition_age+=_dt
 old=gather_rig if gathering else view.rig
 var sc=fixed_scale
 model.scale=Vector3.ONE*sc
 model.position.y=base_y
 model.visible=enabled
 for mesh in donor_meshes:mesh.hide()
 if not enabled:tool.hide();return
 var ng=rig.global_basis.orthonormalized();var og=old.global_basis.orthonormalized();var target=[]
 for i in rig.get_bone_count():
  var oi=old.find_bone(rig.get_bone_name(i));assert(oi>=0)
  var nb=rig.get_bone_global_rest(i).basis.orthonormalized();var rb=old.get_bone_global_rest(oi).basis.orthonormalized();var ab=old.get_bone_global_pose(oi).basis.orthonormalized()
  target.append((ng.inverse()*(og*ab)*(og*rb).inverse()*(ng*nb)).orthonormalized())
 for i in rig.get_bone_count():
  var parent=rig.get_bone_parent(i);var b=target[parent].inverse()*target[i] if parent>=0 else target[i]
  rig.set_bone_pose_position(i,rig.get_bone_rest(i).origin);rig.set_bone_pose_rotation(i,b.get_rotation_quaternion().normalized());rig.set_bone_pose_scale(i,Vector3.ONE)
  if rig.get_bone_name(i)=="Hips":
   var oi=old.find_bone("Hips");var shift=old.global_basis*(old.get_bone_global_pose(oi).origin-old.get_bone_global_rest(oi).origin)
   if gathering:shift*=.5
   rig.set_bone_pose_position(i,rig.get_bone_rest(i).origin+rig.global_basis.inverse()*shift)
 if mode in ["chop","recover"]:
  var phase=(.70 if mode_age>=2.70 else fposmod(mode_age,1.)) if mode=="chop" else .70
  var load=smoothstep(.03,.28,phase)*(1.-smoothstep(.40,.57,phase))
  for name in ["Spine02","Spine01","Spine"]:
   var i=rig.find_bone(name);var rest=rig.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
   rig.set_bone_pose_rotation(i,rest.slerp(rig.get_bone_pose_rotation(i),lerpf(.90,.68,load)))
  var twist=(deg_to_rad(8.)*load-deg_to_rad(4.)*smoothstep(.43,.60,phase)*(1.-smoothstep(.72,.98,phase)))
  var spine_index=rig.find_bone("Spine01")
  rig.set_bone_pose_rotation(spine_index,(rig.get_bone_pose_rotation(spine_index)*Quaternion(Vector3.UP,twist)).normalized())
 rig.force_update_all_bone_transforms()
 for side in ["Left","Right"]:
  for pair in [[side+"Arm",side+"ForeArm"],[side+"ForeArm",side+"Hand"],[side+"UpLeg",side+"Leg"],[side+"Leg",side+"Foot"]]:align_direction(pair[0],pair[1])
 # Preserve the wrist motion relative to the forearm after the limb direction alignment.
 for side in ["Left","Right"]:
  var e=rig.find_bone(side+"ForeArm");var h=rig.find_bone(side+"Hand");var oe=old.find_bone(side+"ForeArm");var oh=old.find_bone(side+"Hand")
  var relative=old.get_bone_global_pose(oe).basis.orthonormalized().inverse()*old.get_bone_global_pose(oh).basis.orthonormalized()
  var bind=old.get_bone_global_rest(oe).basis.orthonormalized().inverse()*old.get_bone_global_rest(oh).basis.orthonormalized()
  var q=(relative*bind.inverse()).orthonormalized().get_rotation_quaternion().normalized()
  var angle=Quaternion.IDENTITY.angle_to(q)
  if angle>deg_to_rad(32.):q=Quaternion.IDENTITY.slerp(q,deg_to_rad(32.)/angle)
  var new_bind=rig.get_bone_global_rest(e).basis.orthonormalized().inverse()*rig.get_bone_global_rest(h).basis.orthonormalized()
  var wanted=(rig.global_basis*rig.get_bone_global_pose(e).basis*Basis(q)*new_bind).orthonormalized().get_rotation_quaternion()
  var current=(rig.global_basis*rig.get_bone_global_pose(h).basis).orthonormalized().get_rotation_quaternion();rotate_world(h,wanted*current.inverse())
 if transition_age<.20 and entry_pose.size()==rig.get_bone_count():
  for i in rig.get_bone_count():rig.set_bone_pose(i,entry_pose[i].interpolate_with(rig.get_bone_pose(i),smoothstep(0.,.20,transition_age)))
  rig.force_update_all_bone_transforms()
 max_scale_error=maxf(max_scale_error,absf(model.scale.y-fixed_scale))
 relaxed_arm_alignment(_dt)
 pose_axe_and_arms(_dt)

 for i in rig.get_bone_count():
  if not rig.get_bone_global_pose(i).is_finite():bad+=1
 samples+=1
func rotate_world(index:int,q:Quaternion):
 var target=rig.global_basis.inverse()*Basis(q)*rig.global_basis*rig.get_bone_global_pose(index).basis
 var parent=rig.get_bone_parent(index);var local=rig.get_bone_global_pose(parent).basis.inverse()*target if parent>=0 else target
 rig.set_bone_pose_rotation(index,local.orthonormalized().get_rotation_quaternion());rig.force_update_all_bone_transforms()
func align_direction(joint:String,tip:String):
 var j=rig.find_bone(joint);var t=rig.find_bone(tip);var oj=old.find_bone(joint);var ot=old.find_bone(tip)
 var a=(rig.to_global(rig.get_bone_global_pose(t).origin)-rig.to_global(rig.get_bone_global_pose(j).origin)).normalized();var b=(old.to_global(old.get_bone_global_pose(ot).origin)-old.to_global(old.get_bone_global_pose(oj).origin)).normalized()
 if a.length_squared()>.5 and b.length_squared()>.5:rotate_world(j,Quaternion(a,b))
func carry_transform()->Transform3D:
 var spine=rig.find_bone("Spine01")
 var delta=rig.get_bone_global_pose(spine).basis.orthonormalized()*rig.get_bone_global_rest(spine).basis.orthonormalized().inverse()
 var orientation=rig.global_basis*delta*Basis(Vector3.FORWARD,deg_to_rad(-30.))
 var p=rig.to_global(rig.get_bone_global_pose(spine).origin)+model.global_basis*Vector3(-.03,-.06,-.33)
 return Transform3D(orientation,p)
func held_transform(y:float,z:float,axis_y:float,axis_z:float)->Transform3D:
 var center=(rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightArm")).origin)+rig.to_global(rig.get_bone_global_pose(rig.find_bone("LeftArm")).origin))*.5
 var x=model.global_basis.x.normalized();var up=model.global_basis.y.normalized();var forward=model.global_basis.z.normalized()
 var shaft=(up*axis_y+forward*axis_z).normalized()
 var basis=Basis(x,shaft,x.cross(shaft).normalized()).scaled(Vector3.ONE*fixed_scale)
 var right_palm=center-x*.02+up*y+forward*z
 return Transform3D(basis,right_palm-basis*RG)
func curve_slope(a:float,b:float)->float:
 if a*b<=0.:return 0.
 return 2.*a*b/(a+b)
func swing_transform(t:float)->Transform3D:
 # Continuous velocities through the power stroke; pause only at natural extrema.
 var times=[0.,.37,.60,.70,1.]
 var poses=[Vector3(-.22,.29,deg_to_rad(10.)),Vector3(.29,.16,deg_to_rad(-30.)),Vector3(-.19,.52,deg_to_rad(92.)),Vector3(-.24,.50,deg_to_rad(104.)),Vector3(-.22,.29,deg_to_rad(10.))]
 var tangents=[]
 for i in times.size():
  var prev=i-1 if i>0 else times.size()-2;var next=i+1 if i<times.size()-1 else 1
  var pt=float(times[prev])-(1. if i==0 else 0.);var nt=float(times[next])+(1. if i==times.size()-1 else 0.)
  var before=(poses[i]-poses[prev])/maxf(.001,float(times[i])-pt)
  var after=(poses[next]-poses[i])/maxf(.001,nt-float(times[i]))
  tangents.append(Vector3(curve_slope(before.x,after.x),curve_slope(before.y,after.y),curve_slope(before.z,after.z)))
 var i=1
 while i<times.size()-1 and t>times[i]:i+=1
 var span=float(times[i])-float(times[i-1]);var f=clampf((t-float(times[i-1]))/span,0.,1.)
 var f2=f*f;var f3=f2*f
 var v=poses[i-1]*(2.*f3-3.*f2+1.)+tangents[i-1]*span*(f3-2.*f2+f)+poses[i]*(-2.*f3+3.*f2)+tangents[i]*span*(f3-f2)
 return held_transform(v.x,v.y,cos(v.z),sin(v.z))
func pose_axe_and_arms(dt:float):
 tool.show()
 active_left_grip=LG
 var slide=0.
 if mode=="chop":
  var beat=.70 if mode_age>=2.70 else fposmod(mode_age,1.)
  slide=smoothstep(.30,.57,beat)*(1.-smoothstep(.75,.98,beat))
 elif mode=="recover":slide=1.-smoothstep(0.,1.,clampf(mode_age/maxf(.01,mode_duration),0.,1.))
 active_left_grip.y=lerpf(-.09,-.13,slide)
 var back=carry_transform();var ready=held_transform(-.22,.29,cos(deg_to_rad(10.)),sin(deg_to_rad(10.)));var wanted=back
 if mode=="draw" and draw_from_current:back=draw_origin
 if mode=="stow" and stow_from_current:ready=stow_origin
 var wr=0.;var wl=0.
 var p=clampf(mode_age/maxf(.01,mode_duration),0.,1.)
 if mode=="draw":
  var f=smoothstep(.26,1.,p)
  wanted=back.interpolate_with(ready,f)
  wanted.origin+=model.global_basis.y.normalized()*.12*sin(PI*f)
  wr=lerpf(draw_right_weight,1.,smoothstep(0.,.70,p));wl=lerpf(draw_left_weight,1.,smoothstep(.50,.94,p))
 elif mode=="ready":wanted=ready;wr=1.;wl=1.
 elif mode=="chop":wanted=swing_transform(.70 if mode_age>=2.70 else fposmod(mode_age,1.));wr=1.;wl=1.
 elif mode=="recover":
  wanted=swing_transform(.70).interpolate_with(ready,smoothstep(0.,1.,p));wr=1.;wl=1.
 elif mode=="stow":
  var f=smoothstep(0.,.72,p)
  wanted=ready.interpolate_with(back,f);wanted.origin+=model.global_basis.y.normalized()*.12*sin(PI*f)
  wr=1.-smoothstep(.40,.85,p);wl=1.-smoothstep(0.,.40,p)
 if mode=="stow" and stow_from_current:
  wr*=stow_right_weight;wl*=stow_left_weight
 right_grip_weight=wr;left_grip_weight=wl
 if mode in ["draw","ready","chop","recover","stow"]:wanted=extend_both_arms(wanted)
 if mode in ["ready","chop","recover"] or (mode=="stow" and stow_from_current) or (mode=="draw" and draw_from_current and maxf(draw_right_weight,draw_left_weight)>.999):
  for iteration in 12:
   for side in ["Right","Left"]:
    var ai=rig.find_bone(side+"Arm");var ei=rig.find_bone(side+"ForeArm");var hi=rig.find_bone(side+"Hand")
    var a=rig.to_global(rig.get_bone_global_pose(ai).origin);var e=rig.to_global(rig.get_bone_global_pose(ei).origin);var h=rig.to_global(rig.get_bone_global_pose(hi).origin)
    var maximum=(a.distance_to(e)+e.distance_to(h))*.98+.045*fixed_scale
    var anchor=RG if side=="Right" else active_left_grip;var grip_world=wanted*anchor
    var distance=a.distance_to(grip_world)
    if distance>maximum:wanted.origin-=(grip_world-a).normalized()*(distance-maximum)
 # Rotate around the handle axis: grip anchors stay fixed, cutting edge faces the strike.
 wanted.basis=wanted.basis*Basis(Vector3.UP,PI)
 tool.global_transform=wanted
 for side in ["Right","Left"]:
  var weight=wr if side=="Right" else wl
  if weight<=.001:continue
  var hand=rig.find_bone(side+"Hand");var elbow=rig.find_bone(side+"ForeArm")
  var anchor=RG if side=="Right" else active_left_grip
  var grip_world=tool.to_global(anchor)
  var initial=rig.to_global(rig.get_bone_global_pose(hand).origin)
  for iteration in 6:
   var forearm=(rig.to_global(rig.get_bone_global_pose(hand).origin)-rig.to_global(rig.get_bone_global_pose(elbow).origin)).normalized()
   var desired=grip_world-forearm*.045*fixed_scale
   solve_to(side,initial.lerp(desired,weight),dt)
  if weight>.001:orient_grip(side,weight)
  var palm=rig.to_global(rig.get_bone_global_pose(hand).origin)+(rig.to_global(rig.get_bone_global_pose(hand).origin)-rig.to_global(rig.get_bone_global_pose(elbow).origin)).normalized()*.045*fixed_scale
  if weight>.999:
   mode_errors[mode+side]=maxf(mode_errors.get(mode+side,0.),palm.distance_to(grip_world))
   if side=="Right":max_grip_error=maxf(max_grip_error,palm.distance_to(grip_world))
   else:max_left_grip_error=maxf(max_left_grip_error,palm.distance_to(grip_world))
 var relax_target=.44 if walking else .38
 if gesturing:
  var key=String(view.village_gesture)
  relax_target=.18 if key in ["angry","cheer"] else .04
 hand_relax=move_toward(hand_relax,relax_target,dt*1.4)
 for mesh in model_meshes:
  for index in mesh.mesh.get_blend_shape_count():
   var name=String(mesh.mesh.get_blend_shape_name(index))
   mesh.set_blend_shape_value(index,lerpf(hand_relax,1.,wr) if name=="HoldRight" else lerpf(hand_relax,1.,wl) if name=="HoldLeft" else 0.)
func solve_to(side:String,goal:Vector3,dt:float):
 var aidx=rig.find_bone(side+"Arm");var eidx=rig.find_bone(side+"ForeArm");var hidx=rig.find_bone(side+"Hand")
 var a=rig.to_global(rig.get_bone_global_pose(aidx).origin);var b=rig.to_global(rig.get_bone_global_pose(eidx).origin);var c=rig.to_global(rig.get_bone_global_pose(hidx).origin)
 var upper=a.distance_to(b);var lower=b.distance_to(c);var direction=(goal-a).normalized();var distance=clampf(a.distance_to(goal),absf(upper-lower)+.003,(upper+lower)*.985)
 goal=a+direction*distance
 var outward=model.global_basis.x.normalized()*(1. if side=="Left" else -1.)
 var pole=outward*.8-model.global_basis.z.normalized()*.25-Vector3.UP*.18
 pole=(pole-direction*pole.dot(direction)).normalized()
 if poles.has(side):pole=Vector3(poles[side]).lerp(pole,1.-exp(-clampf(dt,.001,.05)/6./.045)).normalized()
 pole=(pole-direction*pole.dot(direction)).normalized();poles[side]=pole
 var along=(upper*upper-lower*lower+distance*distance)/(2.*distance);var height=sqrt(maxf(0.,upper*upper-along*along))
 var elbow_goal=a+direction*along+pole*height
 if (b-a).length_squared()>.00001:rotate_world(aidx,Quaternion((b-a).normalized(),(elbow_goal-a).normalized()))
 b=rig.to_global(rig.get_bone_global_pose(eidx).origin);c=rig.to_global(rig.get_bone_global_pose(hidx).origin)
 if (c-b).length_squared()>.00001:rotate_world(eidx,Quaternion((c-b).normalized(),(goal-b).normalized()))
func orient_grip(side:String,weight:float):
 var e=rig.find_bone(side+"ForeArm");var h=rig.find_bone(side+"Hand")
 var bind=rig.get_bone_global_rest(e).basis.orthonormalized().inverse()*rig.get_bone_global_rest(h).basis.orthonormalized()
 var wanted=(rig.global_basis*rig.get_bone_global_pose(e).basis*bind).orthonormalized()
 var axis=wanted.y.normalized();var width=wanted.x.normalized();var shaft=tool.global_basis.y.normalized()*(1. if side=="Right" else -1.)
 var projected=(shaft-axis*shaft.dot(axis)).normalized()
 var roll=clampf(width.signed_angle_to(projected,axis),deg_to_rad(-75.),deg_to_rad(75.))
 wanted=Basis(axis,roll)*wanted
 var current=(rig.global_basis*rig.get_bone_global_pose(h).basis).orthonormalized().get_rotation_quaternion()
 var goal=current.slerp(wanted.get_rotation_quaternion(),weight)
 rotate_world(h,goal*current.inverse())

func add_clothing_mask():
 # The dummy renderer cannot read blend shapes and never draws clothing.
 if DisplayServer.get_name()=="headless":return
 for node in model.find_children("*","MeshInstance3D",true,false):
  var original:Mesh=node.mesh;var replacement=ArrayMesh.new();replacement.blend_shape_mode=original.blend_shape_mode
  for index in original.get_blend_shape_count():replacement.add_blend_shape(original.get_blend_shape_name(index))
  # Resolve the skin palette once, including the hand associated with each forearm.
  var arms:=PackedByteArray()
  var upper:=PackedByteArray()
  var hands:=PackedInt32Array()
  for bind in node.skin.get_bind_count():
   var bone=node.skin.get_bind_bone(bind)
   if bone<0:bone=rig.find_bone(node.skin.get_bind_name(bind))
   var name_key=String(rig.get_bone_name(bone)) if bone>=0 else ""
   var is_hand=name_key in ["RightHand","LeftHand","RightForeArm","LeftForeArm"]
   var is_upper=name_key in ["RightArm","LeftArm"]
   arms.append(int(is_hand or is_upper or name_key in ["RightShoulder","LeftShoulder"]))
   upper.append(int(is_upper))
   hands.append(rig.find_bone("RightHand" if name_key.begins_with("Right") else "LeftHand") if is_hand else -1)
  for si in original.get_surface_count():
   var arr=original.surface_get_arrays(si);var masks=PackedFloat32Array()
   var vertex_index=0
   var influence_count=arr[Mesh.ARRAY_BONES].size()/arr[Mesh.ARRAY_VERTEX].size()
   for pos:Vector3 in arr[Mesh.ARRAY_VERTEX]:
    var arm_weight=0.;var hand_weight=0.;var hand_bone=-1;var upper_arm_weight=0.
    for k in influence_count:
     var offset=vertex_index*influence_count+k
     var bind=arr[Mesh.ARRAY_BONES][offset]
     if not arms[bind]:continue
     var weight=arr[Mesh.ARRAY_WEIGHTS][offset]
     arm_weight+=weight
     if upper[bind]:upper_arm_weight+=weight
     if hands[bind]>=0:
      hand_weight+=weight
      hand_bone=hands[bind]
    var side=smoothstep(.10,.15,-pos.x)*(1.-smoothstep(.32,.39,-pos.x))
    var height=smoothstep(.59,.65,pos.y)*(1.-smoothstep(1.17,1.25,pos.y))
    var depth=smoothstep(-.12,-.07,pos.z)
    var hand_tip=0.;var hand_surface=0.
    if hand_bone>=0 and hand_weight>.08:
     var local=rig.get_bone_global_rest(hand_bone).affine_inverse()*rig.to_local(node.to_global(pos))
     var fingers=smoothstep(.065,.115,local.y)
     var thumb=smoothstep(.043,.068,absf(local.x))*smoothstep(.025,.06,local.y)
     hand_tip=maxf(fingers,thumb)*smoothstep(.08,.24,hand_weight)
     hand_surface=smoothstep(.005,.025,local.y)*smoothstep(.08,.24,hand_weight)
    masks.append(side*height*depth*(1.-smoothstep(.08,.24,arm_weight)));masks.append(pos.y);masks.append(hand_tip);masks.append(maxf(smoothstep(.32,.72,upper_arm_weight),hand_surface))
    vertex_index+=1
   arr[Mesh.ARRAY_CUSTOM0]=masks
   var flags=(original.surface_get_format(si)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
   replacement.add_surface_from_arrays(original.surface_get_primitive_type(si),arr,original.surface_get_blend_shape_arrays(si),{},flags)
   replacement.surface_set_material(si,original.surface_get_material(si))
  node.mesh=replacement


func relaxed_arm_alignment(dt:float):
 var standing=mode=="carry" and not walking and not gesturing
 idle_tuck_weight=move_toward(idle_tuck_weight,1. if standing else 0.,dt*5.)
 relaxed_palm_weight=move_toward(relaxed_palm_weight,1. if mode=="carry" and not gesturing else 0.,dt*5.)
 for side in ["Right","Left"]:
  var a=rig.find_bone(side+"Arm");var e=rig.find_bone(side+"ForeArm");var h=rig.find_bone(side+"Hand")
  # Small adduction at the upper arm preserves the original relaxed elbow.
  var inward=deg_to_rad(3.)*idle_tuck_weight*(1. if side=="Right" else -1.)
  rotate_world(a,Quaternion(model.global_basis.z.normalized(),inward))
  if relaxed_palm_weight<=.001:continue
  var elbow=rig.to_global(rig.get_bone_global_pose(e).origin);var hand=rig.to_global(rig.get_bone_global_pose(h).origin)
  var axis=(hand-elbow).normalized()
  var palm=model.global_basis.z.normalized()
  var center=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Spine01")).origin)
  var inside=center-hand;inside-=axis*inside.dot(axis)
  palm-=axis*palm.dot(axis)
  if inside.length_squared()<.00001 or palm.length_squared()<.00001:continue
  var roll=clampf(palm.normalized().signed_angle_to(inside.normalized(),axis),deg_to_rad(-28.),deg_to_rad(28.))*relaxed_palm_weight
  rotate_world(e,Quaternion(axis,roll*.75))
  rotate_world(h,Quaternion(axis,roll*.25))

func extend_both_arms(wanted:Transform3D)->Transform3D:
 var weight=1.
 var progress=clampf(mode_age/maxf(.01,mode_duration),0.,1.)
 if mode=="draw":weight=smoothstep(.45,1.,progress)
 elif mode=="stow":weight=1.-smoothstep(0.,.42,progress)
 if mode=="stow" and stow_from_current:weight*=maxf(stow_right_weight,stow_left_weight)
 if weight<=.001:return wanted
 var centers=[];var radii=[]
 for side in ["Right","Left"]:
  var a=rig.to_global(rig.get_bone_global_pose(rig.find_bone(side+"Arm")).origin)
  var e=rig.to_global(rig.get_bone_global_pose(rig.find_bone(side+"ForeArm")).origin)
  var h=rig.to_global(rig.get_bone_global_pose(rig.find_bone(side+"Hand")).origin)
  centers.append(a);radii.append((a.distance_to(e)+e.distance_to(h))*.97+.045*fixed_scale)
 # The two grip anchors share one rigid handle. Fit both to almost full arm reach.
 var d=wanted.basis*(active_left_grip-RG)
 var c0=Vector3(centers[0]);var c1=Vector3(centers[1])-d
 var axis=c1-c0;var distance=axis.length()
 if distance<.001 or distance>=float(radii[0])+float(radii[1]):return wanted
 axis/=distance
 var along=(float(radii[0])*float(radii[0])-float(radii[1])*float(radii[1])+distance*distance)/(2.*distance)
 var circle=c0+axis*along;var radius=sqrt(maxf(0.,float(radii[0])*float(radii[0])-along*along))
 var original=wanted*RG;var radial=original-circle+model.global_basis.z.normalized()*.20;radial-=axis*radial.dot(axis)
 if radial.length_squared()<.00001:radial=model.global_basis.z.normalized()-axis*model.global_basis.z.normalized().dot(axis)
 var goal=circle+radial.normalized()*radius
 wanted.origin+=(goal-original)*weight
 return wanted

func _exit_tree():
 view=null;old=null;rig=null;model=null;tool=null;tool_head=null;gather_rig=null;model_meshes.clear();donor_meshes.clear();entry_pose.clear();poles.clear()

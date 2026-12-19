extends Node2D
const Ink=preload("res://scripts/hunt_guide_ink.gd")
const Trio=preload("res://data/yeol203_trinity.json")
const COLORS=[Color("ff6836"),Color("ffc137"),Color("4acfff")]
var panes=[]
var f=0.
var b
var goal
var actors=[]
var rigs=[]
var start=[]
var front:Node2D
var soft=GradientTexture2D.new()
var title_word:String
var title_at:Vector2
var tracks:Array
var slots:Array[int]=[]
var target:int
var audio:AudioStreamPlayer
var poses:Array=[]
var shield_transform:Transform3D
var split:=false
var prime_index:=0
var indices:=PackedInt32Array()
var saved: Array[Array] = []

func bind(game,choice,locked:int)->bool:
 b=game
 title_word=" ".join(choice.name.split(""))
 tracks=choice.parts
 target=locked
 if not is_instance_valid(b.campaign_saebom) or not is_instance_valid(b.story_han_view):return false
 for member in choice.members:
  var slot=b._role_index(member)
  if slot<0 or not b.story_allows(slot,"chain"):return false
  var actor=b.units[slot].get("actor")
  if actor==null or not is_instance_valid(actor.preview):return false
  slots.append(slot)
  actors.append(actor.preview)
 if actors[0].combat_art==null or not is_instance_valid(actors[0].combat_art.shield):return false
 if b.campaign_saebom.v3_adapter==null or b.story_han_view.v3_adapter==null:return false
 rigs=[actors[0].combat_art.skeleton,b.campaign_saebom.v3_adapter.rig,b.story_han_view.v3_adapter.rig]
 for j in 3:
  if not is_instance_valid(rigs[j]) or not is_instance_valid(actors[j].camera):return false
  for suffix in ["Head","RightHand"]:
   if rigs[j].find_bone(("mixamorig_" if j==2 else "")+suffix)<0:return false
 return true

func active()->bool:
 if b.ended or target<b.ally_slots or target>=b.units.size() or b.units[target].hp<=0:return false
 var han=b.units[slots[2]]
 if han.move!="chain" or not han.has("parry_finisher") or han.get("single_lock",-1)!=target:return false
 for i in 3:
  if not b.story_allows(slots[i],"chain") or not is_instance_valid(actors[i]) or not is_instance_valid(rigs[i]):return false
  if not is_instance_valid(actors[i].camera) or b.units[slots[i]].actor.preview!=actors[i]:return false
 return true

func prepare(full:bool):
 for m in 42:
  var n=2*m
  indices.append_array(PackedInt32Array([n,n+1,n+2,n+2,n+1,n+3]))
 for rig in rigs:
  var bones=[]
  bones.resize(rig.get_bone_count())
  saved.append(bones)
 z_index=1550
 visible=false
 audio=AudioStreamPlayer.new()
 audio.stream=preload("res://assets/yeol203/Samhon_from_launch.wav")
 audio.bus=&"Combat"
 add_child(audio)
 if full:
  make_panes()
 front=Node2D.new()
 add_child(front)
 front.draw.connect(trim)
 var grd=Gradient.new()
 grd.offsets=PackedFloat32Array([0.,.14,.42,1.])
 grd.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.64),Color(1,1,1,.17),Color.TRANSPARENT])
 soft.gradient=grd
 soft.fill=GradientTexture2D.FILL_RADIAL
 soft.fill_from=Vector2(.5,.5)
 soft.fill_to=Vector2(1.,.5)

func _prime_title(stamp:Node2D):
 _draw_title(stamp,Vector2(12,54),1.)
 stamp.draw_texture_rect(soft,Rect2(12,80,32,32),false)
 stamp.queue_free()

func _draw_title(canvas:Node2D,at:Vector2,fade:float):
 canvas.draw_string_outline(Ink.SERIF,at,title_word,HORIZONTAL_ALIGNMENT_LEFT,-1,28,6,Color(.033,.036,.06,fade))
 canvas.draw_string(Ink.SERIF,at,title_word,HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color(1.,.869,.56,fade))

# Warm one offscreen target per rendered frame without advancing any animation.
func prime_next():
 if prime_index>=panes.size():return
 var j=prime_index
 prime_index+=1
 if not is_instance_valid(actors[j]) or not is_instance_valid(actors[j].camera):return
 if j==0:
  # Populate the glyph and outline atlases on the first isolated camera warm-up.
  var stamp=Node2D.new()
  panes[0][0].add_child(stamp)
  stamp.draw.connect(_prime_title.bind(stamp),CONNECT_ONE_SHOT)
 var cam:Camera3D=panes[j][1]
 cam.global_transform=actors[j].camera.global_transform
 cam.size=actors[j].camera.size
 panes[j][0].render_target_update_mode=SubViewport.UPDATE_ONCE

func launch():
 f=0.
 split=b.effect_level==0 and DisplayServer.get_name()!="headless"
 if split and panes.is_empty():make_panes()
 prime_index=panes.size()
 if b.hud_sound_enabled:
  audio.stream_paused=false
  audio.volume_db=0.
  audio.pitch_scale=clampf(b.hud_charge_rate*b._action_rate(b.units[slots[2]]),.1,4.)
  audio.play()

func make_panes():
 title_at=Vector2(502.-Ink.SERIF.get_string_size(title_word,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x/2.,385)
 for j in 3:
  var vp=SubViewport.new()
  vp.size=Vector2i(520,344)
  vp.gui_disable_input=true
  vp.transparent_bg=true
  vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
  vp.msaa_3d=Viewport.MSAA_DISABLED
  vp.world_3d=actors[j].camera.get_world_3d()
  add_child(vp)
  var cam=Camera3D.new()
  vp.add_child(cam)
  cam.projection=Camera3D.PROJECTION_ORTHOGONAL
  cam.current=true
  var rect=ColorRect.new()
  rect.hide()
  rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
  rect.material=ShaderMaterial.new()
  rect.material.shader=preload("res://scripts/yeol203/tri.gdshader")
  rect.material.set_shader_parameter("figure",vp.get_texture())
  rect.material.set_shader_parameter("hue",COLORS[j])
  rect.material.set_shader_parameter("seed",float(j)*10.)
  rect.size=Vector2(412,273)
  add_child(rect)
  panes.append([vp,cam,rect])

# Restore the live animation before the next battle sample or an interruption.
func restore():
 if poses.is_empty():return
 for j in 3:
  if not is_instance_valid(rigs[j]):continue
  if poses[j]==null:continue
  for i in poses[j].size():rigs[j].set_bone_pose(i,poses[j][i])
  rigs[j].force_update_all_bone_transforms()
 if is_instance_valid(actors[0]) and is_instance_valid(actors[0].combat_art.shield):
  actors[0].combat_art.shield.transform=shield_transform
 poses.clear()

func stop():
 restore()
 hide()
 audio.stop()
 for pane in panes:
  pane[0].render_target_update_mode=SubViewport.UPDATE_DISABLED
  pane[2].hide()
 target=-1

func offset(j,row,k):
 var r=rigs[j]
 for bon in row[1]:
  var id=r.find_bone(("mixamorig_" if j==2 else "")+bon)
  if id<0:continue
  var a=row[1][bon]
  var rot=Quaternion(a[0],a[1],a[2],a[3]).normalized()
  r.set_bone_pose_rotation(id,(r.get_bone_pose_rotation(id)*Quaternion.IDENTITY.slerp(rot,k)).normalized())
 r.force_update_all_bone_transforms()
func frame(time):
 f=time
 if audio.playing or audio.stream_paused:
  audio.stream_paused=b.input_paused
  audio.volume_db=0. if b.hud_sound_enabled else -80.
  if not b.input_paused:
   audio.pitch_scale=clampf(b.hud_charge_rate*b.hud_clock_scale*b._action_rate(b.units[slots[2]]),.1,4.)
   if absf(audio.get_playback_position()-time/60.)>.11:audio.seek(time/60.)
 visible=f>=(68. if split else 173.) and f<268.
 if not visible:return
 goal=b.units[target].feet-Vector2(0,34)
 start=[]
 shield_transform=actors[0].combat_art.shield.transform
 for j in 3:
  var r=rigs[j]
  var row=Trio.data[tracks[j]][roundi(f)]
  var k=smoothstep(80.+j*6.,103.+j*6.,f)*(1.-smoothstep(222.,251.,f))
  poses.append(null)
  if k>0.:
   var orig=saved[j]
   for i in orig.size():orig[i]=r.get_bone_pose(i)
   poses[j]=orig
   var t=row[0]/60.
   if j==0:actors[0].combat_art.sample_review_slam(t)
   if j==1:b.campaign_saebom.v3_adapter.sample("chain",t)
   if j==2:b.story_han_view.v3_adapter.pose("chain",0.,t)
   offset(j,row,1.)
   if k<1.:
    for i in orig.size():r.set_bone_pose(i,orig[i].interpolate_with(r.get_bone_pose(i),k))
    r.force_update_all_bone_transforms()
   actors[j].viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
  if not split or f>=196.:
   if split:panes[j][2].hide()
   var pin=r.to_global(r.get_bone_global_pose(r.find_bone(("mixamorig_" if j==2 else "")+"RightHand")).origin)
   if j==0:pin=actors[j].combat_art.shield.global_position
   start.append(b._project_actor_point(actors[j],pin))
   continue
  var vp=panes[j][0]
  var cam=panes[j][1]
  var pane=panes[j][2]
  var enter=smoothstep(72.+j*8.,85.+j*8.,f)
  var leave=smoothstep(157.+j*3.,171.+j*3.,f)
  pane.visible=enter>0. and leave<1.
  var prefix="mixamorig_" if j==2 else ""
  var point=r.to_global(r.get_bone_global_pose(r.find_bone(prefix+"RightHand")).origin)
  if j==0:point=actors[j].combat_art.shield.global_position
  start.append(b._project_actor_point(actors[j],point))
  if not pane.visible:continue
  vp.render_target_update_mode=SubViewport.UPDATE_ONCE
  var ratio=(f-72.)/110.
  var hd=r.to_global(r.get_bone_global_pose(r.find_bone(prefix+"Head")).origin)
  var head=hd+Vector3.UP*.04
  var focus=head-Vector3.UP*[.084,.096,.065][j]
  var yaw=deg_to_rad([-54.,-23.,20.][j]+[-22.,18.,13.][j]*ratio)
  var direction=(r.global_basis.orthonormalized()*Vector3(sin(yaw),.07,cos(yaw))).normalized()
  cam.size=[1.75,1.64,.97][j]-.20*ratio
  cam.look_at_from_position(focus+direction*5.,focus,Vector3.UP)
  pane.position=Vector2(-22+j*320,107.+(1.-enter)*24.-leave*38.)
  pane.material.set_shader_parameter("phase",ratio)
  pane.material.set_shader_parameter("reveal",min(enter,1.-leave))
 queue_redraw()
 front.queue_redraw()

func _draw():
 if not split:return
 draw_rect(Rect2(-1100,-1100,3200,2800),Color(.012,.022,.049,.64*smoothstep(68.,88.,f)*(1.-smoothstep(158.,184.,f))))
func trim():
 var fade=smoothstep(93.,105.,f)*(1.-smoothstep(154.,167.,f))
 if fade>0.:
  flare(Vector2(502,375),Vector2(235,48),Color("061122"),fade)
  front.draw_colored_polygon(PackedVector2Array([Vector2(393,375),Vector2(421,355),Vector2(583,355),Vector2(611,375),Vector2(583,395),Vector2(421,395)]),Color(.02,.055,.095,.96*fade))
  for signum in [-1,1]:front.draw_line(Vector2(422,375+signum*20),Vector2(582,375+signum*20),Color(1.,.78,.38,.74*fade),1.2,true)
  _draw_title(front,title_at,fade)
  for dir in [-1,1]:
   var a=Vector2(502.+dir*85.,375.)
   var c=Color(1.,.79,.36,fade)
   front.draw_line(a,a+Vector2(dir*106,0),c,1.2,true)
   jewel(a,4.,c)
   jewel(a+Vector2(dir*112.,0.),2.5,c)
 if f<173. or f>266.:return
 for idx in 3:
  var c=COLORS[idx]
  var t=clampf((f-161.-idx*5.)/(49.-idx*5.),0.,1.)
  var trail=1.-smoothstep(209.,221.,f)
  var alpha=smoothstep(.0,.28,t)*trail
  if alpha<=.001:continue
  var a=start[idx]
  if idx==1:a+=Vector2(-4,-9)
  if idx==0:a+=Vector2(0,-6)
  var hit=goal
  var mid=a.lerp(hit,.5)+[Vector2(125,106),Vector2(-123,-73),Vector2(36,-99)][idx]
  var h=a.lerp(mid,.55)
  var q=mid.lerp(hit,.42)
  var prog=pow(t,1.42)
  var born=b.units[slots[idx]].feet
  var halo=alpha*(1.-smoothstep(205.,217.,f))
  for ray in 2:
   var path=PackedVector2Array()
   for s in 22:
    var theta=s*.10+ray*PI+f*.16
    path.append(born+Vector2(cos(theta),sin(theta)*.43)*(38.+13.*t))
   front.draw_polyline(path,Color(c,.26*halo),5.,true)
   front.draw_polyline(path,Color(c.lerp(Color.WHITE,.42),.95*halo),1.6,true)
  var u=a.bezier_interpolate(h,q,hit,prog)
  flare(a,Vector2(37,37),c,alpha)
  flare(u,Vector2(64,64),c,alpha*.85)
  flare(u,Vector2(12,12),Color.WHITE,alpha)
  # All three bands use the same curve and normals. Keep the original draw order.
  var bands=[PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
  var colors=[PackedColorArray(),PackedColorArray(),PackedColorArray()]
  var shades=[c,c.lerp(Color.WHITE,.16),c.lerp(Color.WHITE,.95)]
  for m in 43:
   var r=m/42.
   var v=lerpf(maxf(0.,prog-.76),prog,r)
   var pos=a.bezier_interpolate(h,q,hit,v)
   var perp=(a.bezier_interpolate(h,q,hit,v+.002)-pos).normalized().orthogonal()
   var center=pos+perp*(sin(PI*r)*sin(11.*v+idx*4.)*5.)
   var width=perp*pow(r,.68)
   var opacity=alpha*sqrt(r)
   for z in 3:
    var delta=width*[21.,8.,2.05][z]
    var tint=Color(shades[z],opacity*[.33,.87,1.][z])
    bands[z].append(center-delta)
    bands[z].append(center+delta)
    colors[z].append(tint)
    colors[z].append(tint)
   if m%4==0:
    var s=pos+perp*17.*sin(m*43.+idx+f*.11)
    jewel(s,2.2*r,Color(c,alpha))
  for z in 3:
   RenderingServer.canvas_item_add_triangle_array(front.get_canvas_item(),indices,bands[z],colors[z])
 if f<209.:return
 var age=f-209.
 var fill=1.-smoothstep(0.,13.,age)
 var life=1.-smoothstep(7.,39.,age)
 var radius=12.+107.*(1.-pow(1.-minf(age/38.,1.),3.))
 flare(goal,Vector2(170.,95.),Color("fff0ac"),fill*.79)
 flare(goal,Vector2(260.,7.),Color("fff5bc"),fill)
 for i in 3:
  var c=COLORS[i]
  var ang=i*TAU/3.+.18+age*.026
  var line=PackedVector2Array()
  for m in 42:
   var d=m/41.
   var v=Vector2.from_angle(ang+d*1.91)
   line.append(goal+v*Vector2(1.23,.85)*radius)
  front.draw_polyline(line,Color(c,life*.29),8.*life+.1,true)
  front.draw_polyline(line,Color(c.lerp(Color.WHITE,.44),life),1.9*life+.1,true)
  jewel(line[0],5.*life,Color(c,life))
  for j in 13:
   var v=Vector2.from_angle(ang+j*2.4)
   var length=43.+75.*(.5+.5*sin(j*412.+i))
   var pos=goal+v*(radius*length/83.)+Vector2(0.,age*age*.014)
   front.draw_line(pos,pos+v*(13.+9.*cos(j))*life,Color(c,life),1.7,true)
   flare(pos,Vector2(9,9),c,life*.65)

func jewel(p,r,c):
 if r<.12:return
 front.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r*1.4,p+Vector2.RIGHT*r,p+Vector2.DOWN*r*1.4,p+Vector2.LEFT*r]),c)
func flare(p,r,c,a):
 front.draw_texture_rect(soft,Rect2(p-r,2.*r),false,Color(c,a))

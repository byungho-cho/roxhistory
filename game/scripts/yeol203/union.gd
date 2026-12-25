extends Node2D
const Ink=preload("res://scripts/hunt_guide_ink.gd")
const Trio=preload("res://data/yeol203_trinity.json")
const COLORS=[Color("ff6836"),Color("ffc137"),Color("4acfff")]
var panels
var ink
var blessing:=false
var end_frame:=268
var f=0.
var b
var goal
var actors=[]
var rigs=[]
var start=[]
var front:Node2D
var soft=GradientTexture2D.new()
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
 blessing=choice.id=="gaegukseoyak"
 end_frame=int(choice.end_frame)
 tracks=choice.parts
 target=locked
 if not is_instance_valid(b.campaign_saebom) or (not blessing and not is_instance_valid(b.story_han_view)):return false
 for member in choice.members:
  var slot=b._role_index(member)
  if slot<0 or not b.story_allows(slot,"chain"):return false
  var actor=b.units[slot].get("actor")
  if actor==null or not is_instance_valid(actor.preview):return false
  slots.append(slot)
  actors.append(actor.preview)
 if actors[0].combat_art==null or not is_instance_valid(actors[0].combat_art.shield):return false
 if b.campaign_saebom.v3_adapter==null or (not blessing and b.story_han_view.v3_adapter==null):return false
 rigs=[actors[0].combat_art.skeleton,b.campaign_saebom.v3_adapter.rig,null if blessing else b.story_han_view.v3_adapter.rig]
 for j in (2 if blessing else 3):
  if not is_instance_valid(rigs[j]) or not is_instance_valid(actors[j].camera):return false
  for suffix in ["Head","RightHand"]:
   if rigs[j].find_bone(("mixamorig_" if j==2 else "")+suffix)<0:return false
 return true

func active()->bool:
 if b.ended:return false
 if blessing:
  for j in 3:
   if not b.story_allows(slots[j],"chain") or not is_instance_valid(actors[j]):return false
   if j<2 and not is_instance_valid(rigs[j]):return false
  return b.units[slots[2]].get("oath_cast",false) and b.units[slots[2]].move=="chain"
 if target<b.ally_slots or target>=b.units.size() or b.units[target].hp<=0:return false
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
  if rig!=null:bones.resize(rig.get_bone_count())
  saved.append(bones)
 z_index=1550
 visible=false
 audio=AudioStreamPlayer.new()
 audio.stream=load("res://assets/links211/Oath/Oath_from_launch.wav" if blessing else "res://assets/links211/Trinity/Trinity_from_launch.wav")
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

# Warm one portrait at a time. No duplicate 3D scene or camera is required.
func prime_next():
 if panels==null or prime_index>=3 or b.effect_level!=0:return
 visible=true
 panels.visible=true
 var p=panels.frames[prime_index]
 p.visible=true
 p.position=Vector2.ZERO
 p.modulate.a=.001
 p.material.set_shader_parameter("enter",1.)
 prime_index+=1
 get_tree().process_frame.connect(_end_prime.bind(p),CONNECT_ONE_SHOT)

func _end_prime(p):
 if not is_instance_valid(p) or prime_index>3:return
 p.hide()
 p.modulate.a=1.
 hide()

var reprises:=0
var reprise_gain:=0.
func launch():
 if b.soft_field():
  reprises+=1
  reprise_gain=-1.8 if reprises>1 else 0.
 tail=-1.
 modulate.a=1.
 f=0.
 split=b.effect_level==0 and DisplayServer.get_name()!="headless"
 if split and panels==null:make_panes()
 prime_index=4
 if panels!=null:
  panels.visible=split
  for panel in panels.frames:
   panel.modulate.a=1.
   panel.hide()
 if b.hud_sound_enabled:
  audio.stream_paused=false
  audio.volume_db=reprise_gain
  audio.pitch_scale=clampf(b.hud_charge_rate*b._action_rate(b.units[slots[2]]),.1,4.)
  audio.play()

func make_panes():
 var folder="res://scripts/yeol203/Oath/" if blessing else "res://scripts/yeol203/Trinity/"
 panels=load(folder+"portrait_cutin.gd").new()
 ink=load(folder+"ink.gd").new()
 if not blessing:
  panels.scale=Vector2(.70,.70)
  panels.position=Vector2(144,70)
 add_child(panels)
 if front!=null:front.move_to_front()

func restore():
 if poses.is_empty():return
 for j in (2 if blessing else 3):
  if not is_instance_valid(rigs[j]):continue
  if poses[j]==null:continue
  for i in poses[j].size():rigs[j].set_bone_pose(i,poses[j][i])
  rigs[j].force_update_all_bone_transforms()
 if is_instance_valid(actors[0]) and is_instance_valid(actors[0].combat_art.shield):
  actors[0].combat_art.shield.transform=shield_transform
 poses.clear()

# Only the portrait artwork and ink continue during the existing victory hold.
# Combat, bones, hit times and audio have already stopped.
var finish_from := -1.
var close_title := false
var tail:=-1.
func stop(soft:=false):
 restore()
 audio.stop()
 target=-1
 if soft and split and visible and f>=68. and f<184.:
  finish_from=f
  close_title=b.story_outcome=="win" and f<146.
  tail=0.
 else:
  finish_tail()

func finish_tail():
 tail=-1.
 close_title=false
 hide()
 if panels!=null:panels.hide()
 modulate.a=1.

func settle(dt:float):
 if tail<0.:return
 tail+=dt
 var span:=.26
 if close_title:
  # Keep the final seal legible even when the attack kills during the second glyph.
  span=.80
  f=lerpf(finish_from,maxf(138. if blessing else 160.,finish_from),smoothstep(0.,.21,tail))
  if tail<=.24:
   panels.sample(f)
   queue_redraw()
   front.queue_redraw()
 modulate.a=1.-smoothstep(span-.26,span,tail)
 if tail>=span or b.effect_level!=0:finish_tail()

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
  audio.volume_db=reprise_gain if b.hud_sound_enabled else -80.
  if not b.input_paused:
   audio.pitch_scale=clampf(b.hud_charge_rate*b.hud_clock_scale*b._action_rate(b.units[slots[2]]),.1,4.)
   if absf(audio.get_playback_position()-time/60.)>.11:audio.seek(time/60.)
 visible=f>=(68. if split else 173.) and f<end_frame
 if not visible:return
 if blessing:
  goal=(b.units[slots[0]].feet+b.units[slots[1]].feet+b.units[slots[2]].feet)/3.+Vector2(-97,-133)
 else:goal=b.units[target].feet-Vector2(0,34)
 start=[]
 shield_transform=actors[0].combat_art.shield.transform
 for j in 3:
  var r=rigs[j]
  if blessing and (j==2 or f>=251. or b.units[slots[j]].hp<=0):
   poses.append(null)
   start.append(b.units[slots[j]].feet+Vector2(13,-61))
   continue
  var row=Trio.data[tracks[j]][mini(roundi(f),Trio.data[tracks[j]].size()-1)]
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
  if f>=173.:
   var pin=r.to_global(r.get_bone_global_pose(r.find_bone(("mixamorig_" if j==2 else "")+"RightHand")).origin)
   if j==0:pin=actors[j].combat_art.shield.global_position
   start.append(b._project_actor_point(actors[j],pin))
 if split:panels.sample(f)
 queue_redraw()
 front.queue_redraw()

func _draw():
 if not split:return
 var veil:=.64
 if b.soft_field():
  veil=.20 if b.boss_guard<1. else .14
  if reprises>1:veil*=.62
 draw_rect(Rect2(-1100,-1100,3200,2800),Color(.012,.022,.049,veil*smoothstep(68.,88.,f)*(1.-smoothstep(158.,184.,f))))
func trim():
 var fade=smoothstep(116.,121.,f)*(1.-smoothstep(163.,179.,f))
 if split and fade>0.:
  flare(Vector2(480,317),Vector2(275,71),Color("060b14"),.94*fade)
  ink.paint(front,1,Vector2(480.,309.),.5346,(f-119.)/60.,.126,fade)
 if f<173.:return
 for idx in 3:
  var c=Color("54dfcb") if blessing and idx==2 else COLORS[idx]
  var t=clampf((f-161.-idx*5.)/(49.-idx*5.),0.,1.)
  var trail=1.-smoothstep(209.,221.,f)
  var alpha=smoothstep(.0,.28,t)*trail
  if alpha<=.001:continue
  var a=start[idx]
  if idx==1:a+=Vector2(-4,-9)
  if idx==0:a+=Vector2(0,-6)
  var hit=goal
  var mid=a.lerp(hit,.5)+[Vector2(125,106),Vector2(-123,-73),Vector2(36,-99)][idx]
  if blessing:mid=a.lerp(hit,.5)+[Vector2(30,-100),Vector2(-205,-58),Vector2(-17,-88)][idx]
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
 if blessing:
  draw_blessing()
  return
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

func draw_blessing():
 if f<184.:return
 var age=f-210.
 var charge=smoothstep(-26.,0.,age)
 var after=1.-smoothstep(8.,60.,age)
 var white=1.-smoothstep(0.,14.,age)
 var col=Color("ffd782")
 var pale=Color("fff1b4")
 var amber=Color("ffa838")
 var pulse=charge*after
 if pulse>.01:
  flare(goal,Vector2(116.,110.)*charge,amber,pulse*.78)
  flare(goal,Vector2(208.,6.)*charge,pale,pulse*white)
  for j in 12:
   var v=Vector2.from_angle(j*TAU/12.+age*.012)
   var r=19.+6.*sin(.04*age)+white*6.
   var p=goal+v*r*charge
   var half=v.orthogonal()*2.5*charge
   front.draw_colored_polygon(PackedVector2Array([p+v*(j%2*8.+10.)*charge,p-half,p-v*3.*charge,p+half]),Color(col,pulse))
  front.draw_arc(goal,15.*charge,0,TAU,66,Color(pale,pulse),1.6,true)
  front.draw_circle(goal,10.*charge,Color("fff4b8",pulse),true,-1.,true)
 if age<0.:return
 var power=1.-smoothstep(.0,36.,age)
 var radius=40.+165.*(1.-exp(-age*.069))
 flare(goal,Vector2(156,105),pale,.54*power)
 for i in 3:
  if not b.story_allows(slots[i],"chain"):continue
  var foot=Vector2(b.units[slots[i]].feet)
  var a=foot-Vector2(0,42)
  var u=clampf(age/19.,0.,1.)
  var dir=[Vector2(70,-40),Vector2(112,24),Vector2(-127,14)][i]
  var past=1.-smoothstep(16.,39.,age)
  if age<38:
   for k in 3:
    var points=PackedVector2Array()
    for m in 35:
     var ratio=(m/34.)*u
     points.append(goal.lerp(a,ratio)+dir*sin(PI*ratio)*.60+Vector2(sin(ratio*TAU)*k*2.,0))
    front.draw_polyline(points,Color([amber,col,pale][k],past*[.25,.65,.93][k]),[12.,4.,1.6][k],true)
  var strength=smoothstep(.0,.32,u)
  var hit=strength*(1.-smoothstep(20.,52.,age))
  var stay=strength*(1.-smoothstep(113.,140.,age))
  if stay<.001:continue
  flare(a,Vector2(62.,79.),col,.36*hit)
  if b.units[slots[i]].get("protected_until",0.)>b.elapsed or b.units[slots[i]].get("grace_until",0.)>b.elapsed:continue
  for side in [-1,1]:
   var start_angle=0. if side==1 else PI
   var arc=PackedVector2Array()
   for k in 41:
    arc.append(a+Vector2.from_angle(start_angle+(.5-k/40.)*PI*.84)*Vector2(47,51)*(.87+.13*strength))
   front.draw_polyline(arc,Color(col,.18*stay),6.,true)
   front.draw_polyline(arc,Color(pale,.76*stay),1.2,true)
  for j in 22:
   var angle=j*TAU/22.+age*.012
   var loc=foot+Vector2(cos(angle)*44.,sin(angle)*18.-85.*fposmod(j*.618+age*.011,1.))
   jewel(loc,1.2+1.05*sin(j+.04*age),Color(pale,stay*.76))
 var glow=smoothstep(12.,28.,age)*(1.-smoothstep(108.,138.,age))
 if glow>0.:
  var font=Ink.SERIF
  var txt="천손가호   ·   아군 전체 보호"
  var cx=524.
  var cy=392.
  var w=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
  front.draw_colored_polygon(PackedVector2Array([Vector2(cx-w*.5-24,cy-15),Vector2(cx+w*.5+24,cy-15),Vector2(cx+w*.5+37,cy),Vector2(cx+w*.5+24,cy+15),Vector2(cx-w*.5-24,cy+15),Vector2(cx-w*.5-37,cy)]),Color("10212d",.92*glow))
  for s in [-1,1]:front.draw_line(Vector2(cx-w*.5-24,cy+s*15),Vector2(cx+w*.5+24,cy+s*15),Color(col,glow),1.,true)
  front.draw_string(font,Vector2(cx-w*.5,cy+6),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(pale,glow))

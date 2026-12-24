extends CanvasLayer
const Reveal=preload("res://scripts/dawn210/reveal12.gd")
const AXES=Vector2(1,1.76)
var app
var town
var screen
var player
var home
var old_center
var old_zoom
var old_manual
var old_ui
var time=0.
var cues=[]
var voices=[]
var prior={}
var restored=false
var labels=[]
var clips={}

const TITLE_START=4.76
const TITLE_SHOWN=8.37
const TITLE_END=9.48
var title_only=false
var wave_only=false
var save_retry=0.

func prepare(owner,village,replay=false):
 title_only=replay
 app=owner
 town=village
 screen=Reveal.new()
 for id in ["hall","twilight","go-jo-seon"]:
  clips[id]=load("res://scripts/dawn210/sfx/"+id+".wav")
 if title_only:return
 for i in 10:
  var id="plot-%02d"%(i+1)
  clips[id]=load("res://scripts/dawn210/sfx/"+id+".wav")

func _ready():
 layer=100
 screen.mouse_filter=Control.MOUSE_FILTER_STOP
 add_child(screen)
 player=town.world.player
 old_center=player.camera.get_screen_center_position()
 old_manual=player.manual_camera
 old_zoom=player.zoom_factor
 old_ui=app.ui.visible
 app.close_craft_menu()
 if is_instance_valid(app.building_menu):app.building_menu.close()
 app.ui.hide()
 for child in town.world.get_children():
  var farm=child.get_node_or_null("TemporaryCropVisual")
  if farm and is_instance_valid(farm.timer_art):
   labels.append([farm.timer_art,farm.timer_art.visible])
   farm.timer_art.hide()
 player.hold_tutorial_camera(old_center,false)
 screen.wave=true
 home=town.focus
 for p in town.seats:
  screen.points.append(p.at)
  screen.radius=maxf(screen.radius,((p.at-home)*AXES).length())
 var origin=town.world.building_sprite("chief")
 prior.chief=origin.modulate
 for key in town.actors:prior[key]=town.actors[key][0].modulate
 var rank=[]
 for i in screen.points.size():
  var d=((screen.points[i]-home)*AXES).length()
  screen.hits.append(1.8+2.63*pow(d/maxf(.001,screen.radius),1.13))
  if i>0:rank.append(i)
 rank.sort_custom(func(a,b):return screen.hits[a]<screen.hits[b])
 cues=[[.93,"hall",0,1.]]
 for k in rank.size():
  var i=rank[k]
  var count=rank.filter(func(j):return absf(screen.hits[i]-screen.hits[j])<.22).size()
  cues.append([screen.hits[i]-.166,"plot-%02d"%(k%10+1),i,1./sqrt(count)])
 cues.append([4.77,"twilight",-1,1.])
 cues.append([5.,"go-jo-seon",-1,1.])
 if wave_only:cues.resize(cues.size()-2)
 if title_only:
  town.settle()
  time=TITLE_START
  cues=cues.slice(cues.size()-2)
 town.land.show()
 render()

func _input(_event):
 if wave_only and time>.28 and ((_event is InputEventScreenTouch or _event is InputEventMouseButton) and _event.pressed or _event.is_action_pressed("ui_cancel")):
  restore()
  queue_free()
 get_viewport().set_input_as_handled()

func _process(dt):
 if restored:return
 if app.screen!="play" or not is_instance_valid(town.world):
  restore()
  queue_free()
  return
 for voice in voices:
  if is_instance_valid(voice):voice.stream_paused=not app.application_active
 if not app.application_active:return
 time+=dt
 if wave_only and time>=4.75 and time<9.48:time=9.48
 render()
 if not title_only and time>=TITLE_SHOWN and time>=save_retry and not town.m.busy and town.m.state.get("dawn210_title_due",false):
  save_retry=time+1.
  var next=town.m.state.duplicate(true)
  next.erase("dawn210_title_due")
  town.m.commit(next)
 if time>=(TITLE_END if title_only else 11.):
  restore()
  queue_free()

func render():
 var size=get_viewport().get_visible_rect().size
 var frame=size*.5
 var inset=app.safe
 screen.fit(size,Rect2(inset,size-inset*2))
 screen.size=screen.viewport_size
 var pull=smoothstep(0.,1.53,time)*(1.-smoothstep(9.45,11.,time))
 var center=old_center.lerp(home-Vector2(0,34),pull)
 var dt=time-1.8
 if dt>=0 and dt<.36:center+=Vector2(3.2*sin(dt*74.),-11.5*sin(dt*52.))*exp(-dt*13.)
 var z=1.125+.076*smoothstep(0.,1.8,time)-.107*smoothstep(1.8,2.66,time)+.045*smoothstep(5.,10.8,time)
 if not title_only:player.zoom_at(frame,lerpf(old_zoom,z*clampf(size.x/size.y/1.58,.67,1.),pull),center)
 var tf=town.world.get_global_transform_with_canvas()
 screen.tf=screen.get_global_transform().affine_inverse()*tf
 screen.focus=screen.tf*home
 screen.at=minf(time,4.74) if wave_only else time
 screen.tick()
 town.world.terrain_art.self_modulate=town.base_color.lerp(Color.WHITE if town.world.clay_enabled else Color(.56,.81,.95),smoothstep(1.28,4.36,time))
 animate_buildings()
 while cues.size() and time>=cues[0][0]:
  var cue=cues.pop_front()
  if cue[2]>=town.seats.size():continue
  var v=AudioStreamPlayer2D.new()
  v.bus=&"SFX"
  v.stream=clips[cue[1]]
  v.volume_db=linear_to_db(cue[3])
  v.max_distance=100000
  v.panning_strength=.65
  town.world.add_child(v)
  v.global_position=tf.affine_inverse()*frame if cue[2]<0 else screen.points[cue[2]]
  voices.append(v)
  v.finished.connect(v.queue_free)
  v.play()

func animate_buildings():
 if title_only:return
 town.world.get_node("VillageLayout").modulate.a=1.-smoothstep(1.26,3.53,time)
 town.land.modulate.a=smoothstep(1.21,3.24,time)
 for i in mini(town.seats.size(),screen.hits.size()):
  var key=town.seats[i].id
  var t=time-screen.hits[i]
  if t<-.16:
   if key=="granary":continue
   var old=town.world.building_sprite(key)
   if old and prior.has(key):
    old.modulate=prior[key].lerp(Color(1.6,1.46,1.13),smoothstep(-.28,-.105,t))
    old.modulate.a=1.-.62*smoothstep(-.21,-.13,t)
   continue
  var node=town.show_plot(i)
  if i==0:
   town.rails.modulate.a=smoothstep(-.06,.27,t)
   town.world.building_sprite("chief").modulate=prior.chief
  weight(node,node.global_position,t,i==0)

func stop_voices():
 for voice in voices:
  if is_instance_valid(voice):voice.stop();voice.queue_free()
 voices.clear()

func restore():
 if restored:return
 restored=true
 stop_voices()
 if not is_inside_tree() or not is_instance_valid(app) or not is_instance_valid(town):return
 for item in labels:
  if is_instance_valid(item[0]):item[0].visible=item[1]
 if is_instance_valid(app.ui):app.ui.visible=old_ui
 if is_instance_valid(player) and player.is_inside_tree() and is_instance_valid(player.get_viewport()):
  if not title_only:player.zoom_at(player.get_viewport().get_visible_rect().size*.5,old_zoom,old_center)
  player.manual_camera=old_manual
 if is_instance_valid(town) and town.is_inside_tree():
  town.settle()
  town.opening=null

func weight(b,at,t,large=false):
 var up=1.-pow(clampf((t+.16)/.16,0.,1.),2.1)
 var settle=sin(PI*clampf(t/.18,0.,1.))*exp(-maxf(t,0.)*4.)
 b.global_position=at-Vector2(0.,(48. if large else 33.)*up)
 b.scale*=Vector2(1.-.045*up+.031*settle,1.+.045*up-.095*settle)
 b.modulate=Color(1.,1.,1.).lerp(Color(1.64,1.47,1.14),1.-smoothstep(-.08,.23,t))
 b.modulate.a=smoothstep(-.192,-.098,t)

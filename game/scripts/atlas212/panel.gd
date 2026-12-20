extends "res://scripts/atlas212/theme.gd"
const March=preload("res://scripts/atlas212/expedition.gd")
const TOWN=preload("res://scripts/atlas212/settlement.png")
const ART=preload("res://scripts/atlas212/map.png")
const NAMES=["본마을","강 건너 마을","산들 마을"]
var app
var orders
var page:=""
var target:=0
var ticket:=0
var shown:=false
var pointers:={}
var dirty_key:=[]
var throttle:=0.
var anchor:Vector2
var progress:=0.
var outward:=false
var captured:=false
var training_count:=1

func _ready():
 orders=March.new(app.model)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 orders.skip(Time.get_unix_time_from_system())
 z_index=55
 layout()

func layout():
 var space=Vector2(app.w,app.h)-2.*app.safe
 scale=Vector2.ONE*minf(space.x/1280.,space.y/720.)
 position=(Vector2(app.w,app.h)-Vector2(1280,720)*scale)*.5

func enabled():
 return orders.rules.approved and orders.unlocked()

func training_selected():
 return app.building_menu.visible and app.model.lookup_building(app.building_menu.selected_key).get("kind","")=="training"

func selecting():
 return page=="pick"

func blocking():
 return page!="" or orders.phase()=="fight" and app.world_map_open

func back():
 if app.map_transition_active:return true
 if page!="":
  open_page("")
  return true
 if app.world_map_open and orders.phase()=="fight":
  orders.skip(Time.get_unix_time_from_system())
  return true
 return false

func open_page(next):
 page=next
 buttons.clear()
 if is_instance_valid(app.world_map):app.world_map.clear_input()
 app.gestures.clear()
 queue_redraw()

func travel(direction):
 layout()
 outward=direction
 var map=app.world_map
 if outward:
  map.zoom=1.
  map.center=Vector2.ZERO
  map.size=Vector2(app.w,app.h)
 anchor=app.world.get_global_transform_with_canvas()*app.model.building_position("chief")
 progress=0.
 buttons.clear()
 app.map_tween=create_tween()
 app.map_tween.tween_method(blend,0.,1.,.78)
 app.map_tween.tween_callback(finish)

func blend(v):
 progress=v
 if v>=.5 and app.world_map_open!=outward:app.switch_map_scene()
 queue_redraw()

func finish():
 app.map_transition_active=false
 pointers.clear()
 captured=false
 pressed=""
 app.world.player.presentation_paused=app.modal or not app.application_active
 app.world_map.clear_input()
 app.gestures.clear()
 queue_redraw()

func town(n,p,z,home):
 var factor=z*.66
 n.draw_set_transform(p,0,Vector2.ONE*factor)
 var size=TOWN.get_size()*310./TOWN.get_width()
 n.draw_texture_rect(TOWN,Rect2(-size*Vector2(.5,.62),Vector2(size.x if home else -size.x,size.y)),false)
 banner_glyph(n,Vector2(-10,-115),home)
 n.draw_set_transform(Vector2.ZERO)

func transition():
 var map=app.world_map
 var t=progress if outward else 1.-progress
 var s=smoothstep(.05,.78,t)
 var z=lerpf(3.64,map.zoom,s)
 var dest=anchor.lerp(map.pin(0),s)
 var opacity=smoothstep(.0,.49,t)*(1.-smoothstep(.68,1.,t))
 var full=Rect2(to_local(Vector2.ZERO),Vector2(app.w,app.h)/scale)
 var extent=map.span()*z
 var corner=dest-map.location(0)*extent
 draw_rect(full,Color(.32,.47,.34,opacity))
 draw_texture_rect(map.LAND,Rect2(to_local(corner),extent/scale),false,Color(1,1,1,opacity))
 for i in 3:
  var point=to_local(corner+map.location(i)*extent)
  var size=TOWN.get_size()*310./TOWN.get_width()*.66*z/scale
  draw_texture_rect(TOWN,Rect2(point-size*Vector2(.5,.62),Vector2(size.x if i==0 else -size.x,size.y)),false,Color(1,1,1,opacity))

func inspect(i):
 target=i
 ticket=int(orders.record().get("serial",0))
 open_page("confirm" if orders.phase()=="idle" and orders.standby()>=10 else "form")

func pick(at):
 for i in [1,2]:
  var p=app.world_map.pin(i)
  if p.distance_to(at)<=85*app.world_map.zoom or Rect2(p+Vector2(-76,28*app.world_map.zoom),Vector2(152,40)).has_point(at):
   inspect(i)
   return

func _process(dt):
 if app.screen!="play" or not app.application_active:return
 throttle-=dt
 if throttle>0:return
 var now=Time.get_unix_time_from_system()
 var map=app.world_map_open
 var active=orders.phase() in ["out","back","fight"]
 throttle=.033 if active and map else .25
 if active or orders.record().has("training"):orders.advance(now)
 var ok=(not app.building_menu.visible or training_selected()) and not is_instance_valid(app.craft_menu) and not app.modal and not app.village_entry_active() and not app.tutorial.active() and not app.choosing_plot and app.relocating_key=="" and app.task=="" and not app.build_side.visible
 if not ok and page!="":open_page("")
 var key=[ok,map,app.building_menu.visible,app.w,app.h,app.safe,orders.phase(),orders.standby(),app.model.state.get("river_neighbor",0),app.model.state.get("grain",0),app.model.state.get("wood",0),app.model.state.get("stone",0),enabled()]
 if key!=dirty_key:
  dirty_key=key
  shown=ok
  layout()
  queue_redraw()
 if ok and not app.map_transition_active:app.map_toggle.visible=not map and not enabled()
 if (active and map) or (page=="train" and orders.record().has("training")):queue_redraw()

func _input(e):
 if app.screen!="play" or app.modal or not app.application_active:
  pointers.clear()
  pressed=""
  captured=false
  return
 var mouse=e is InputEventMouseButton
 var touch=e is InputEventScreenTouch
 if not (touch or mouse or e is InputEventScreenDrag or e is InputEventMouseMotion):return
 if app.map_transition_active:
  get_viewport().set_input_as_handled()
  return
 if not shown or app.build_side.visible or is_instance_valid(app.craft_menu) or (app.building_menu.visible and not training_selected()):
  pointers.clear()
  pressed=""
  captured=false
  return
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:
  if blocking():get_viewport().set_input_as_handled()
  return
 var p=to_local(e.position)
 var consume=blocking() and not selecting()
 if touch or mouse:
  var id=e.index if touch else -1
  if e.pressed:
   pointers[id]=true
   if pointers.size()>1:
    pressed=""
    drag=true
    queue_redraw()
   else:
    drag=false
    for k in buttons:
     if buttons[k].has_point(p):
      pressed=k
      captured=true
      queue_redraw()
      break
  else:
   var fire=pressed if pointers.has(id) and not drag and buttons.get(pressed,Rect2()).has_point(p) else ""
   pointers.erase(id)
   consume=consume or captured
   if pointers.is_empty():
    pressed=""
    captured=false
    queue_redraw()
    if fire!="":act(fire)
 elif pressed!="" and not buttons.get(pressed,Rect2()).has_point(p):
  pressed=""
  drag=true
  queue_redraw()
 if captured or consume:get_viewport().set_input_as_handled()

func act(k):
 var map=app.world_map
 var now=Time.get_unix_time_from_system()
 match k:
  "fold","fold_cancel":open_page("")
  "zoom_out","zoom_home_button":app.toggle_world_map()
  "train_button":
   if app.building_menu.visible:app.building_menu.close()
   training_count=1
   open_page("train")
  "more":training_count=mini(training_count+1,int(orders.rules.batch[mini(4,orders.level())-1]))
  "less":training_count=maxi(1,training_count-1)
  "free","paid":
   if not orders.recruit(now,10 if k=="free" else training_count,k=="paid"):app.toast("양성 조건과 곡식을 확인해 주세요.")
   else:open_page("form" if app.world_map_open and k=="free" else "")
  "form":open_page("form")
  "pick":open_page("pick")
  "send":
   if orders.send(now,target,map.location(0),map.location(target),ticket):open_page("")
   else:app.toast("출정에 필요한 병력과 보유 자원을 확인해 주세요.")
  "begin":
   if orders.begin(now):
    map.zoom=1.
    map.center=(map.location(int(orders.record().target))-Vector2.ONE*.5)*map.span()
    map.clamp_camera()
    map.queue_redraw()
    open_page("")
  "skip":orders.skip(now)
  "return":orders.recall(now)
  "retry":orders.acknowledge()
  "join":
   open_page("")
   app.story_prompt("neighbor","이웃 마을","이웃과 합류해 강나루까지 길을 열까요?",[
    {"text":"취소","action":app.close_modal},{"text":"합류","action":map.join_neighbor.bind(int(orders.record().target)),"primary":true}],false,true,false,Vector2(510,270))
 queue_redraw()

func _draw():
 buttons.clear()
 if app.map_transition_active:
  transition()
  return
 if not shown or app.modal or app.screen!="play":return
 var foot=to_local(Vector2(app.w,app.h)-app.safe).y-92
 var map=app.world_map_open
 var now=Time.get_unix_time_from_system()
 var d=orders.record()
 var state=orders.phase()
 var rect=Rect2(to_local(Vector2.ZERO),Vector2(app.w,app.h)/scale)
 if map and state=="fight" and now<d.start:
  var dim=ART.get_size()
  dim*=maxf(rect.size.x/dim.x,rect.size.y/dim.y)*(1.+.04*smoothstep(0,1.7,d.start-now))
  draw_texture_rect(ART,Rect2(rect.get_center()-dim*.5,dim),false)
  button("skip","건너뛰기",1060,630,181,54,false)
  return
 if map and state in ["out","back","ready","won","fight"]:party(d,now)
 if page in ["train","confirm","form"]:
  draw_rect(rect,Color(0,.04,.08,.34))
  if page=="train":drill(d,now)
  elif page=="confirm":confirmation()
  else:
   sheet("한결 부대","첫 출정",150)
   img(HAN,985,336,104)
   img(SPEAR,1140,336,104)
   row(429,"대장  한결","보병 %d / 10"%mini(10,orders.standby()))
   if state!="idle":row(507,"출정 현황","부대 활동 중",GOLD)
   elif orders.standby()>=10:button("pick","목적지 선택",929,496,295)
   else:button("train_button","훈련소",929,496,295)
  return
 if selecting():
  info("출정할 붉은 깃발 마을을 선택하세요")
  button("fold","취소",1080,foot,159,56,false)
  return
 if map:
  if state=="fight":return
  button("zoom_home_button","본마을",1060,foot,190,59,false)
  if not enabled() or app.world_map.known():return
  match state:
   "idle":
    button("train_button","훈련소",127,foot,186,59)
    button("form","부대 편성",516,foot,248,59)
   "ready":button("begin","교전 시작",510,foot,260,59)
   "won":button("return","귀환  ·  %d명 생존"%d.left,490,foot,300,59)
   "failed":button("retry","패배  ·  귀환 확인",490,foot,300,59)
   "complete":button("join","이웃 합류 논의",490,foot,300,59)
 elif enabled():
  button("train_button","훈련소",156,480,182,54)
  if not app.building_menu.visible:button("zoom_out","월드맵",946,480,181,54,false)

func info(s):
 box(432,108,416,49,INK,LINE)
 tx(s,640,140,19,PAPER,1,1)

func drill(d,now):
 sheet("보병 양성","훈련소",133)
 img(HALL,1070,311,118)
 row(399,"대기 병력","%d명"%orders.standby(),JADE)
 if orders.level()<1:tx("마을에 훈련소를 먼저 건설하세요.",930,485,18,GOLD)
 elif d.has("training"):row(475,"%d명 양성 중"%d.training.n,"%d초"%ceili(d.training.end-now))
 elif not d.get("free_used",false):button("free","첫 보병 10명 무료 양성",927,480,298)
 elif orders.rules.approved:
  var stock=int(app.model.state.get("grain",0))-training_count*orders.rules.grain_per_unit
  tx("양성 후 곡식 %d   ·   출정 필요 %d"%[stock,orders.rules.cost.grain],1076,487,16,RED if stock<orders.rules.cost.grain else JADE,1,1)
  button("less","−",930,420,57,48,false)
  button("more","+",1165,420,57,48,false)
  tx("%d명  ·  %d초"%[training_count,training_count*orders.rules.train_seconds[mini(4,orders.level())-1]],1076,452,19,PAPER,1,1)
  button("paid","곡식 %d  ·  양성"%[training_count*orders.rules.grain_per_unit],930,500,292)
 else:row(480,"첫 양성","완료",GOLD)

func confirmation():
 var map=app.world_map
 var q=orders.quote(map.location(0),map.location(target))
 sheet(NAMES[target],"출정 확인",98,650)
 row(246,"대장  한결","보병 10명")
 row(284,"행군 · 귀환","%d초 · %d초"%[q.out,q.back],BLUE)
 line(930,309,1220,309)
 row(345,"출정 비용","출발 후 잔량",GOLD)
 var enough=true
 for i in 3:
  var k=March.RESOURCES[i]
  var after=int(app.model.state[k])-q.cost[k]
  var y=389+i*48
  img(ICON[i],947,y-8,35)
  tx(["곡식","목재","석재"][i]+"   −%d"%q.cost[k],976,y,20)
  tx(str(int(after)),1218,y,20,JADE if after>=0 else RED,1,2)
  if after<0:enough=false
 if enough and orders.rules.approved:button("send","출정",1060,554,164)
 else:tx("자원 부족" if not enough else "출정 준비 중",1076,591,19,RED)
 button("fold_cancel","취소",929,554,115,56,false)

func party(d,now):
 var map=app.world_map
 var state=d.phase
 var f=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
 var start=to_local(map.size*.5+((Vector2(d.home[0],d.home[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 var goal=to_local(map.size*.5+((Vector2(d.goal[0],d.goal[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 var p=start.lerp(goal,1.-f if state=="back" else f)
 var direction=start.direction_to(goal)
 if state in ["out","back"]:
  draw_dashed_line(start,goal,Color("fadc8ebf"),3.,10.)
  var sign_dir=1 if state=="out" else -1
  for j in 6:
   var a=fposmod(now*1.7+j*.17,1.)
   draw_circle(p-direction*sign_dir*a*52.+Vector2(0,sin(j*4.)*8),4+a*7,Color(.94,.77,.5,.55*(1-a)))
  info("%s  ·  %d명  ·  %d초"%["행군 중" if state=="out" else "귀환 중",d.left,ceili(d.arrive-now)])
  img(HAN,p.x,p.y-27,62)
  return
 var battle=state=="fight"
 var outcome=March.fight(d,now) if battle else d
 var pulse=sin((now-d.start)/d.tick*PI) if battle else 0.
 info("%s   ·   아군 %d명   /   상대 %d명"%[{"fight":"교전 중","won":"승리","ready":"교전 대기"}[state],outcome.left,outcome.right])
 for team in [-1,1]:
  var count=outcome.left if team==-1 else outcome.right
  if count<=0:continue
  var loc=goal+Vector2(team*(78.-pulse*34.),-38)
  draw_circle(loc,35,Color("114d7b") if team==-1 else Color("913b20"))
  img(HAN if team==-1 else SPEAR,loc.x,loc.y,63)
  for j in mini(count,3):
   img(SPEAR,loc.x+team*(j+1)*22,loc.y+23+sin(j*5.)*13,37)

 if battle:
  var t=fposmod((now-d.start)/d.tick,1.)
  var hit=goal+Vector2(0,-39)
  for j in 8:
   var u=Vector2.from_angle(j*PI*.25+outcome.turn)
   draw_line(hit+u*32.*t,hit+u*(17.+26.*t),Color(1,.84,.45,1.-t),3.*(1.-t)+.2,true)

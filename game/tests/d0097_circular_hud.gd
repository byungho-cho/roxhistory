extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
var failures:=0
var checks:=0
var hits:Array=[]
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:failures+=1;push_error(label)
 print("D0097_TOUCH ","PASS " if ok else "FAIL ",label)
func touch(at:Vector2,release:=Vector2.INF,canceled:=false):
 for down in [true,false]:
  var e:=InputEventScreenTouch.new();e.index=3;e.pressed=down;e.position=at if down or release==Vector2.INF else release;e.canceled=canceled and not down;root.push_input(e,true)
func world(button,at):return button.get_global_transform_with_canvas()*at
func run():
 for zoom in [.5,.75,1.0,1.33]:
  var panel=Control.new();panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(panel)
  var rows=[]
  for i in 3:
   var h=HUD.new();panel.add_child(h);h.reset(["hangyeol","uram","saebom"][i]);h.scale=Vector2.ONE*zoom;h.position=Vector2(500,105+i*166*zoom);h.sync(3.,100,100,true,true,0.);h.requested.connect(func(action):hits.append({"row":i,"action":action}));rows.append(h)
  await process_frame
  for i in 3:
   var h=rows[i]
   for spec in [[h.portrait_button,46.5,"skill"],[h.badge_button,35.25,"skill"],[h.chain_button,53.025,"chain"]]:
    var button=spec[0];var center=button.circle_center;var radius:float=spec[1]
    for direction in [Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
     hits.clear();touch(world(button,center+direction*(radius-.3)))
     check(hits==[{"row":i,"action":spec[2]}],"row %d %s center/edge at %.2f scale"%[i,spec[2],zoom])
    hits.clear();touch(world(button,button.size if spec[2]=="skill" else Vector2.ZERO))
    check(hits.is_empty(),"square corner is not a touch target")
   var first=world(h.portrait_button,h.portrait_button.circle_center)
   var second=world(h.chain_button,h.chain_button.circle_center)
   var direction=(second-first).normalized()
   var gap=(first+direction*46.5*zoom+second-direction*53.025*zoom)*.5
   hits.clear();touch(gap);check(hits.is_empty(),"gap between skill circles does nothing")
   hits.clear();touch(world(h.badge,h.badge.size*.5));check(hits==[{"row":i,"action":"skill"}],"normal icon and portrait both use the same normal skill")
   hits.clear();touch(first,second);check(hits.is_empty(),"drag between different skill circles does not cast")
   hits.clear();touch(first,Vector2.INF,true);check(hits.is_empty(),"canceled touch does not cast")
   h.sync(1.,100,100,true,true,0.);hits.clear();touch(first);touch(second);touch(world(h.badge_button,h.badge_button.circle_center));check(hits.is_empty(),"disabled input never falls through")
   h.sync(2.,100,100,true,true,0.);check(not h.portrait_button.disabled and not h.badge_button.disabled and h.chain_button.disabled and h.badge.visible and h.chain_button.visible,"2SP only normal skill ready; both icons remain visible")
   h.sync(3.,100,100,true,true,0.);check(not h.portrait_button.disabled and not h.chain_button.disabled,"3SP keeps normal and ultimate ready")
  for i in 3:
   for j in range(i,3):
    for first in [rows[i].portrait_button,rows[i].badge_button,rows[i].chain_button]:
     for second in [rows[j].portrait_button,rows[j].badge_button,rows[j].chain_button]:
      if first==second:continue
      var a=world(first,first.circle_center);var b=world(second,second.circle_center)
      check(a.distance_to(b)>(first.circle_radius+second.circle_radius)*zoom,"all visible character and skill circles have separated touch regions")
  hits.clear()
  for repeat in 5:touch(world(rows[1].portrait_button,rows[1].portrait_button.circle_center))
  check(hits.size()==5 and hits.all(func(hit):return hit.row==1 and hit.action=="skill"),"rapid taps cast only the touched hero and action once per tap")
  hits.clear()
  touch((world(rows[0].portrait_button,rows[0].portrait_button.circle_center)+world(rows[1].portrait_button,rows[1].portrait_button.circle_center))*.5)
  check(hits.is_empty(),"vertical gap between characters does nothing")
  for sp in [0.,1.,2.,3.]:
   rows[0].sync(sp,100,100,true,true,0.)
   check(rows[0].orbs[0].texture==(HUD.ORB_FULL if sp>=1. else HUD.ORB_EMPTY),"single lower orb follows charge")
   check(rows[0].normal_off.visible==(sp<2.) and rows[0].ultimate_off.visible==(sp<3.) and rows[0].badge_art.modulate.a==1. and rows[0].chain_art.modulate.a==1.,"dedicated OFF images replace attenuation without layered backgrounds")
  rows[0].chain_allowed=false;rows[0].sync(3.,100,100,true,true,0.)
  check(not rows[0].chain_button.visible and rows[0].chain_button.disabled,"stage-locked ultimate remains unavailable")
  panel.queue_free();await process_frame
 print("D0097_TOUCH checks ",checks," failures ",failures)
 quit(int(failures>0))

extends Control
# Visual value only. Bootstrap still owns the real byte counter, status and restart.
const Style = preload("res://scripts/village_ui.gd")
var bar:ProgressBar
var visual:=0.
var still:=false
var lit:=0.
var finish:=false
var was_loading:=false
var reading:=false
var last_ratio:=0.

func attach(track:ProgressBar,quiet:bool)->void:
 bar=track
 still=quiet
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=bar.size
 position=bar.position
 bar.add_theme_stylebox_override("fill",StyleBoxEmpty.new())
 bar.value_changed.connect(update_value)
 bar.get_parent().move_child(self,bar.get_index()+1)
 bar.get_child(0).reparent(self,false)
 bar.get_parent().visibility_changed.connect(sync_visibility)
 sync_visibility()

func sync_visibility()->void:
 visible=bar.is_visible_in_tree() or (finish and bar.get_parent().is_visible_in_tree())
 if not bar.get_parent().is_visible_in_tree():
  was_loading=false
  finish=false
  set_process(false)

func phase(download:bool,ready:bool)->void:
 if not is_inside_tree():return
 var panel:=bar.get_parent()
 if not panel.is_visible_in_tree():return
 if download:
  if not was_loading:
   visual=bar.ratio
   last_ratio=visual
   var mixer=get_tree().get_first_node_in_group(&"popup_mixer")
   if mixer:mixer.cue("prompt_yes")
  finish=false
  was_loading=true
  position=bar.position
  size=bar.size
  get_child(0).show()
  show()
  set_process(not still)
 elif ready and was_loading:
  was_loading=false
  finish=true
  lit=0.
  position=Vector2(30,130)
  size=Vector2(440,50)
  get_child(0).hide()
  show()
  set_process(not still)
  var sound=get_tree().get_first_node_in_group(&"popup_mixer")
  if sound:sound.cue("prompt_done")
 elif not ready:
  was_loading=false
  finish=false
  hide()
  set_process(false)
 queue_redraw()

func update_value(_value:float)->void:
 if finish or not was_loading:return
 if still or bar.ratio<last_ratio or bar.ratio>=1.:visual=bar.ratio
 last_ratio=bar.ratio
 queue_redraw()

func _process(dt:float)->void:
 if finish:
  lit=minf(lit+dt/1.05,1.)
  if lit>=1.:set_process(false)
 else:
  var v:=bar.ratio
  if absf(visual-v)<.0001:return
  visual=lerpf(visual,v,1.-exp(-dt*24.))
 queue_redraw()

func _draw()->void:
 if finish:
  if still or lit>=1.:return
  var cx:=lerpf(-25.,size.x+25.,1.-pow(1.-lit,1.6))
  var glow:=sin(lit*PI)
  for i in 18:
   var dx:=float(i)*3.5
   var l:=clampf(cx-dx,0.,size.x)
   var r:=clampf(cx+dx,0.,size.x)
   for h in [3.,45.]:
    draw_line(Vector2(l,h),Vector2(r,h),Color(1.,.82,.41,glow*.079),1.7,true)
    draw_line(Vector2(l,h),Vector2(r,h),Color(1.,.72,.25,glow*.016),10.,true)
  if cx>0 and cx<size.x:
   for h in [3.,45.]:
    var point:=Vector2(cx,h)
    var radius:=6.*glow
    draw_line(point-Vector2.UP*radius,point+Vector2.UP*radius,Color(1.,.92,.68,glow),1.25,true)
    draw_circle(point,2.,Color(1.,.95,.72,glow),true,-1,true)
  return
 var w:=(size.x-4.)*visual
 if w<1.:return
 var r:=Rect2(2,2,w,size.y-4.)
 draw_style_box(Style.plate(Color("e3a044"),Color("ffda80"),mini(5,int(w/2.))),r)
 if w>9.:
  for i in range(1,14):
   draw_line(Vector2(6,2+i),Vector2(w-2,2+i),Color(1.,.92,.56,.69*(1.-float(i)/14.)),1.)
  draw_line(Vector2(w,5),Vector2(w,size.y-5),Color("ffefb7"),2.,true)

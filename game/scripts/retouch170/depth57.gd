extends Node
const FAR=1<<17
var rear=SubViewport.new()
var rc=Camera3D.new()
var sprite=Sprite2D.new()
var pv
var pr
var ult
var fire
var maincam
const MAIN_TOTEM=1<<18
var subject=SubViewport.new()
var lens=Camera3D.new()
var foreground=Sprite2D.new()
var front=Node2D.new()
var refpt
func order(o,z):
 o.z_as_relative=false
 o.z_index=z
func setup(p):
 pr=p
 pv=p.lab.get_parent()
 fire=p.fire
 ult=p.ultimate_fx
 maincam=p.lab.camera
 pv.add_child(rear)
 rear.world_3d=p.lab.render_viewport.find_world_3d()
 rear.transparent_bg=true
 rear.msaa_3d=Viewport.MSAA_2X
 rear.render_target_update_mode=SubViewport.UPDATE_DISABLED
 rear.add_child(rc)
 rc.projection=Camera3D.PROJECTION_ORTHOGONAL
 rc.keep_aspect=maincam.keep_aspect
 rc.cull_mask=FAR
 rc.current=true
 maincam.cull_mask=maincam.cull_mask & ~FAR
 pv.add_child(sprite)
 sprite.texture=rear.get_texture()
 sprite.centered=false
 sprite.hide()
 order(sprite,22)
 order(pr,470)
 order(ult,34)
 order(pr.lab.effects.under,6)
 order(fire.floorfx,6)
 order(fire,30)
 order(ult.vortex,25)
 for ball in pr.balls:
  order(ball,475)
  order(ball.bloom,32)
 for b in ult.blooms:order(b,32)
 ult.add_child(front)
 order(front,469)
 front.draw.connect(near_arcs)
 pv.add_child(subject)
 subject.world_3d=p.lab.render_viewport.find_world_3d()
 subject.transparent_bg=true
 subject.msaa_3d=Viewport.MSAA_2X
 subject.render_target_update_mode=SubViewport.UPDATE_DISABLED
 subject.add_child(lens)
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.keep_aspect=maincam.keep_aspect
 lens.cull_mask=MAIN_TOTEM
 lens.current=true
 maincam.cull_mask=maincam.cull_mask & ~MAIN_TOTEM
 pv.add_child(foreground)
 foreground.texture=subject.get_texture()
 foreground.centered=false
 foreground.hide()
 order(foreground,480)
 for root in [pr.props[3],ult.props[0]]:
  root.get_child(0).layers=MAIN_TOTEM
func tick():
 var active=pr.action in [pr.SKILL,pr.ULTIMATE]
 sprite.visible=active
 front.visible=pr.action==pr.ULTIMATE
 foreground.visible=active and (pr.props[3].visible if pr.action==pr.SKILL else ult.props[0].visible)
 if not active:return
 var vp=pr.lab.render_viewport
 if foreground.visible:
  if subject.size!=vp.size:subject.size=vp.size
  lens.size=maincam.size
  lens.global_transform=maincam.global_transform
  foreground.transform=pv.display.transform
  foreground.material=pv.display.material
  subject.render_target_update_mode=SubViewport.UPDATE_ONCE
 if rear.size!=vp.size:rear.size=vp.size
 rc.size=maincam.size
 rc.global_transform=maincam.global_transform
 sprite.transform=pv.display.transform
 sprite.material=pv.display.material
 sprite.visible=pr.action==pr.SKILL or ult.age>=2.30
 if sprite.visible:rear.render_target_update_mode=SubViewport.UPDATE_ONCE
 var axis=maincam.global_transform.basis.z
 axis.y=0.
 axis=axis.normalized()
 if pr.action==pr.SKILL:
  for j in 12:
   var prop=pr.props[j] if j<4 else fire.pillars[j-4]
   var jet=fire.jets[j] if j<4 else fire.jets2[j-4]
   if j==3:
    order(jet,481)
    jet.modulate.a=.62
    continue
   var d=axis.dot(prop.global_position-pr.center)
   var close=d>.24 and j!=3
   prop.get_child(0).layers=1 if close else FAR
   order(jet,int(pv.position.y+(pv.display.position.y+(fire.pts[j] if j<4 else fire.sites[j-4]).y*pv.display.scale.y)*pv.scale.y*pv.visual_correction()) if close else 28)
   jet.modulate.a=.74 if close else .96
 else:
  for rock in ult.rocks:
   if rock.visible:rock.layers=1 if axis.dot(rock.global_position-ult.center)>.14 else FAR
  front.queue_redraw()
func near_arcs():
 var t=ult.age
 if t<.66 or t>1.88:return
 var fade=smoothstep(.66,.74,t)*(1.-smoothstep(1.68,1.88,t))
 var c=ult.px(ult.center)+Vector2(0,-18)
 for j in 6:
  var u=fposmod((t-.66)*1.65+j*.165,1.)
  var r=35.+u*300.
  var a=t*12.+j*1.1
  var prev
  for k in 26:
   var ang=a+1.7*k/25.
   var p=c+Vector2(cos(ang),sin(ang)*.4)*r
   var w=smoothstep(5.,36.,p.y-c.y)*fade*pow(1.-u,1.25)*smoothstep(.66,.95,t)*k/25.
   if k>0 and w>.002:
    front.draw_line(prev,p,Color(1.,.43,.04,.42*w),5.,true)
    front.draw_line(prev,p,Color(1.,.87,.37,.67*w),1.8,true)
   prev=p


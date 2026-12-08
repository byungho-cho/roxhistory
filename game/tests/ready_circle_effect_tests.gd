extends SceneTree
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("READY_FX ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frame():
 await process_frame;await RenderingServer.frame_post_draw
func run():
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_size=Vector2i.ZERO
 var hud=preload("res://scripts/duel_skill_hud.gd").new();root.add_child(hud);hud.position=Vector2(220,210)
 hud.sync(3.,100,100,true,true,0.);await frame();await frame()
 var before=root.get_texture().get_image()
 hud.sync(3.,100,100,true,true,.31);await frame();await frame()
 var after=root.get_texture().get_image();var changed=0
 for y in range(135,345):
  for x in range(125,365):
   if before.get_pixel(x,y)!=after.get_pixel(x,y):changed+=1
 check(changed>30,"electricity travels around the circular boundaries")
 var center=Vector2i(hud.position+Vector2(79.6,59.))
 check(before.get_pixelv(center)==after.get_pixelv(center),"electricity leaves portrait centre unchanged")
 hud.sync(1.,100,100,true,true,.1)
 check(not hud.normal_border_arc.visible and not hud.badge_border_arc.visible and not hud.linked_outer_glow.visible,"effects stop below actual skill readiness")
 hud.sync(3.,100,100,true,false,.1)
 check(not hud.normal_border_arc.visible and not hud.badge_border_arc.visible and not hud.linked_outer_glow.visible,"locked input does not show cast-ready electricity")
 hud.sync(3.,0,100,false,true,.1)
 check(not hud.normal_border_arc.visible and not hud.badge_border_arc.visible and not hud.linked_outer_glow.visible,"dead actor does not show ready electricity")
 hud.queue_free();await process_frame
 print("READY_FX RESULT ",checks," checks ",failures," failures");quit(int(failures>0))

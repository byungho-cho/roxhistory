extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
var failures:=0
func _initialize():run.call_deferred()
func check(ok,label):
 print("CIRCLE447 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1;push_error(label)
func frame():
 await process_frame
 await RenderingServer.frame_post_draw
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.content_scale_size=Vector2i.ZERO
 var output=OS.get_environment("ROX_QA_RENDER_DIR")
 if output.is_empty():output="user://qa-circular-hud"
 DirAccess.make_dir_recursive_absolute(output)
 var panel=Control.new();panel.theme=DemoArt.theme();root.add_child(panel)
 var bg=ColorRect.new();bg.color=Color("9c8357");bg.size=Vector2(1280,720);panel.add_child(bg)
 for i in 4:
  var h=HUD.new();panel.add_child(h);h.scale=Vector2.ONE*1.25;h.position=Vector2(75+310*i,190);h.sync(float(i),100,100,true,true,.25)
  var label=Label.new();panel.add_child(label);label.text=["0SP · 대기","1SP · 구슬 충전","2SP · 일반 스킬 준비","3SP · 두 스킬 준비"][i];label.position=Vector2(25+310*i,100);label.add_theme_font_size_override("font_size",22)
 await frame()
 root.get_texture().get_image().save_png(output+"/charge-states.png")
 var viewport=SubViewport.new();viewport.size=Vector2i(512,512);viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
 var h=HUD.new();viewport.add_child(h);h.position=Vector2(140,130);h.scale=Vector2.ONE*2.;h.sync(3.,100,100,true,true,0.)
 await frame();await frame()
 var before=viewport.get_texture().get_image()
 for point in [Vector2i(82,78),Vector2i(205,78),Vector2i(82,200),Vector2i(82,227),Vector2i(172,227),Vector2i(82,318),Vector2i(172,318)]:
  check(before.get_pixelv(point).a<.01,"old square corner is transparent "+str(point))
 before.save_png(output+"/ready-before.png")
 h.sync(3.,100,100,true,true,.6)
 await frame();await frame()
 var after=viewport.get_texture().get_image()
 after.save_png(output+"/ready-after.png")
 check(before.get_pixel(144,140)==after.get_pixel(144,140),"readiness glow does not flash icon centre")
 var changed=0
 for y in range(74,207):
  for x in range(78,211):
   if before.get_pixel(x,y)!=after.get_pixel(x,y):changed+=1
 check(changed>30,"active ultimate rim animates")
 h.sync(1.,100,100,true,true,.1);await frame()
 check(not h.normal_rim_halo.visible and not h.ultimate_rim_halo.visible,"unready skill rims stop glowing")
 h.sync(2.,100,100,true,true,.1);await frame()
 check(h.normal_rim_halo.visible and not h.ultimate_rim_halo.visible,"2SP glows only normal skill indicator")
 h.sync(3.,100,100,true,true,.1);await frame()
 check(h.normal_rim_halo.visible and h.ultimate_rim_halo.visible,"3SP keeps both skill rims glowing")
 print("CIRCLE447 failures ",failures)
 quit(int(failures>0))

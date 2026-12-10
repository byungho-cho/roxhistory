extends SceneTree
const HUD=preload('res://scripts/duel_skill_hud.gd')
const OUT='D:/workspace/roxhistory/build/qa-victory484'
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('ULT484 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func frame():await process_frame;await RenderingServer.frame_post_draw
func image()->Image:
	await frame();return root.get_texture().get_image()
func ready(hud):
	hud.sync(1.,100,100,true,true,0.,true)
	hud.sync(3.,100,100,true,true,0.,true)
	hud.sync(3.,100,100,true,true,.32,true)
	hud.sync(3.,100,100,true,true,.055,true)
	hud.sync(3.,100,100,true,true,.10,true)
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(90.).timeout.connect(func():quit(99))
	root.size=Vector2i(1280,720);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var background:=ColorRect.new();background.color=Color('4b3e26');background.size=Vector2(root.size);root.add_child(background)
	var old=load(OUT+'/original-duel_skill_hud.gd').new();root.add_child(old);old.position=Vector2(420,180)
	old.sync(1.,100,100,true,true,0.,true);old.sync(2.,100,100,true,true,0.,true);old.sync(2.,100,100,true,true,.2,true)
	var original_normal:=await image();old.queue_free();await frame()
	var current=HUD.new();root.add_child(current);current.position=Vector2(420,180)
	current.sync(1.,100,100,true,true,0.,true);current.sync(2.,100,100,true,true,0.,true);current.sync(2.,100,100,true,true,.2,true)
	var new_normal:=await image();ck(original_normal.get_data()==new_normal.get_data(),'ordinary ready HUD pixels unchanged')
	current.queue_free();await frame()
	old=load(OUT+'/original-duel_skill_hud.gd').new();root.add_child(old);old.position=Vector2(420,180);ready(old)
	var old_ready:=await image();old.queue_free();await frame()
	for id in ['hangyeol','uram','saebom','gahui','bau']:
		var h=HUD.new();root.add_child(h);h.position=Vector2(420,180);h.reset(id)
		h.sync(1.,100,100,true,true,0.,true);h.sync(3.,100,100,true,true,0.,true);h.sync(3.,100,100,true,true,.32,true)
		ck(not h.ultimate_inner.visible,id+' no premature energy while badge falls')
		h.sync(3.,100,100,true,true,.055,true);h.sync(3.,100,100,true,true,.1,true)
		ck(h.ultimate_inner.is_visible_in_tree(),id+' enlarged badge energy is actually visible')
		ck(h.ultimate_inner.get_parent()==h.ultimate_badge.disc,id+' energy follows moving badge')
		ck(h.ultimate_badge.gradient.get_index()<h.ultimate_inner.get_index() and h.ultimate_inner.get_index()<h.ultimate_badge.icon.get_index(),id+' energy between background and unobscured icon')
		ck(is_equal_approx(float(h.ultimate_inner.material.get_shader_parameter('burst_age')),.1),id+' burst begins at enlargement')
		ck(h.ultimate_inner.material.get_shader_parameter('energy_color')==HUD.VFX_COLORS[id][1],id+' own character colour')
		ck(h.linked_outer_glow.is_visible_in_tree() and h.linked_outer_glow.get_parent()==h.ultimate_badge.disc,id+' perimeter light follows badge')
		var burst:=await image();burst.save_png(OUT+'/ultimate-'+id+'-burst.png')
		if id=='hangyeol':
			ck(burst.get_data()!=old_ready.get_data(),'restored energy changes the previously missing ready image')
			var at:Vector2=h.ultimate_badge.icon.get_global_rect().get_center()
			h.ultimate_inner.hide();var without_energy:Image=await image();h.ultimate_inner.show()
			ck(h.ultimate_badge.icon.modulate==Color.WHITE and h.ultimate_badge.icon.material==null and h.ultimate_badge.icon.get_index()>h.ultimate_inner.get_index(),'original untinted icon renders above energy')
		h.sync(3.,100,100,true,true,.8,true)
		var wait:=await image();ck(wait.get_data()!=burst.get_data(),id+' ready rim/afterglow keeps moving')
		ck(h.chain_entries==1 and float(h.ultimate_inner.material.get_shader_parameter('burst_age'))>.8,id+' no repeated activation burst during same ready state')
		var time:float=h.ultimate_badge.ready_age;var clock:float=h.chain_age
		h.sync(3.,100,100,true,true,2.,true,{'paused':true})
		ck(h.ultimate_badge.ready_age==time and h.chain_age==clock,id+' paused effect clock freezes')
		h.notify_skill_started('chain')
		ck(not h.ultimate_inner.visible and not h.linked_outer_glow.visible,id+' casting immediately disables active readiness VFX')
		h.sync(0.,100,100,true,false,.07,false)
		ck(not h.ultimate_inner.visible and h.frame.visible and is_equal_approx(h.ultimate_badge.disc.scale.x,.5),id+' portrait and small ultimate return after spending SP')
		ck(h.ultimate_badge.cast_count==1,id+' one confirmed cast only')
		h.sync(3.,100,100,true,true,0.,true);h.sync(3.,100,100,true,true,.6,true)
		ck(h.chain_entries==2 and h.ultimate_inner.visible,id+' next full charge gets its own readiness cycle')
		h.sync(3.,0,100,false,false,.01,false)
		ck(not h.ultimate_inner.visible and not h.ultimate_badge.visible,id+' dead unit has no activation VFX')
		h.queue_free();await frame()
	print('ULT484 RESULT ',checks,' checks ',failures,' failures');quit(int(failures>0))

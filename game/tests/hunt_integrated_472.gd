extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
const Lanes=preload("res://scripts/hunt_opening_lanes.gd")
const Loading=preload("res://scripts/hunt_loading_overlay.gd")
var checks:=0
var failures:=0
var actions:Array=[]
var output:="D:/workspace/roxhistory/build/qa-integrated472"
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("INTEGRATED472 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func touch(b,drag:=false):
	var e:=InputEventScreenTouch.new();e.index=0;e.position=b.circle_center;e.pressed=true;b._gui_input(e)
	if drag:
		var d:=InputEventScreenDrag.new();d.index=0;d.position=b.circle_center+Vector2(100,0);b._gui_input(d)
	e=InputEventScreenTouch.new();e.index=0;e.position=b.circle_center;b._gui_input(e)
func shot(label:String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+label+".png")
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	create_timer(90.).timeout.connect(func():quit(99))
	DirAccess.make_dir_recursive_absolute(output)
	root.size=Vector2i(1280,966);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var bg:=ColorRect.new();bg.color=Color("5e5945");bg.size=Vector2(1280,966);root.add_child(bg)
	var panel:=Control.new();root.add_child(panel)
	var cards:Array=[]
	for id in ["hangyeol","uram","saebom","gahui","bau"]:
		var h=HUD.new();panel.add_child(h);h.reset(id);h.enable_portrait_damage_feedback()
		h.position=Vector2(50+cards.size()*247,180)
		cards.append(h);h.requested.connect(func(action):actions.append([id,action]))
		h.sync(1.,100,100,true,true,0.)
		var before:=actions.size()
		for b in [h.portrait_button,h.chain_button,h.badge_button]:touch(b)
		ck(actions.size()==before,id+" charging cannot cast")
		h.sync(2.,100,100,true,true,.1)
		touch(h.portrait_button);touch(h.chain_button)
		ck(actions.size()==before,id+" 2SP portrait and upper circle cannot substitute 2SP")
		touch(h.badge_button)
		ck(actions.size()==before+1 and actions[-1]==[id,"skill"],id+" lower circle emits 2SP once")
		ck(h.badge_border_arc.visible and not h.normal_border_arc.visible and not h.linked_outer_glow.visible,id+" 2SP light lower only")
		h.sync(3.,100,100,true,true,.1)
		before=actions.size();touch(h.portrait_button);touch(h.chain_button);touch(h.badge_button)
		ck(actions.slice(before)==[[id,"chain"],[id,"chain"],[id,"skill"]],id+" all buttons retain actor and exact roles")
		before=actions.size()
		for b in [h.portrait_button,h.chain_button,h.badge_button]:touch(b,true)
		ck(actions.size()==before,id+" drag across and back never casts")
		# 00120 replaces the upper ring with a falling badge and one portrait glow.
		ck(h.ultimate_badge.visible and h.ultimate_badge.was_ready and h.linked_outer_glow.visible and not h.normal_border_arc.visible,id+" 3SP badge and portrait glow synchronized")
		for tick in 7:h.sync(3.,100,100,true,true,.1)
		ck(not h.frame.visible and is_equal_approx(h.ultimate_badge.disc.scale.x,144./66.),id+" landed badge covers portrait")
		h.sync(3.,100,100,true,false,0.,false,{"paused":true})
		for b in [h.portrait_button,h.chain_button,h.badge_button]:touch(b)
		ck(actions.size()==before,id+" pause blocks all inputs")
		h.sync(3.,0,100,false,false,0.)
		ck(not h.normal_border_arc.visible and not h.badge_border_arc.visible and not h.linked_outer_glow.visible,id+" KO clears all ready light")
		ck(h.badge.size==Vector2(99,99) and h.chain_frame.size==Vector2(60,60) and h.portrait_button.size==Vector2(144,144),id+" Figma diameters 99 60 144")
		ck(h.chain_art.size==Vector2(60,60) and h.badge_art.size==Vector2(99,99),id+" approved whole PNG FIT without extra shrink")
		h.reset(id);h.sync(1.,100,100,true,true,0.)
	await shot("five-off")
	for h in cards:h.sync(1.65,100,100,true,true,.4)
	await shot("five-aperture")
	for h in cards:h.sync(3.,100,100,true,true,.1)
	await shot("five-ready")
	for h in cards:h.sync(3.,75,100,true,true,.1)
	await shot("five-hit")
	for h in cards:h.sync(3.,0,100,false,false,.1)
	await shot("five-ko")
	# Circle membership sweep in actual reference geometry, including empty gaps.
	var h=cards[0];var overlaps:=0
	for y in range(0,184,2):
		for x in range(0,249,2):
			var count:=0
			for b in [h.portrait_button,h.chain_button,h.badge_button]:
				if b._has_point(Vector2(x,y)-b.position):count+=1
			if count>1:overlaps+=1
	ck(overlaps==0,"independent circle hit areas never overlap")
	var circles:=[Vector3(176,87,72),Vector3(HUD.ULTIMATE_CENTER.x,HUD.ULTIMATE_CENTER.y,30),Vector3(HUD.NORMAL_CENTER.x,HUD.NORMAL_CENTER.y,49.5)]
	for pair in [[0,1],[0,2],[1,2]]:
		var a:Vector3=circles[pair[0]];var b:Vector3=circles[pair[1]]
		ck(absf(Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))-a.z-b.z-8.)<.02,"visual circle gap is 8 reference pixels "+str(pair))
	ck(HUD.CIRCLE_ART_SHADER.contains("COLOR.a*.25") and not HUD.CIRCLE_ART_SHADER.contains("vec3(gray)"),"closed icon keeps original colour at exactly 25 percent opacity")
	h.reset("hangyeol");h.sync(1.,100,100,true,true,0.)
	h.sync(1.5,100,100,true,true,.1)
	ck(h.normal_aperture.visible and not h.ultimate_aperture.visible and h.ultimate_badge.visible and h.ultimate_badge.disc.scale.x<1.,"2SP aperture and charging 3SP badge")
	h.sync(3.,100,100,true,true,.1)
	ck(not h.normal_aperture.visible and not h.ultimate_aperture.visible and h.normal_pulse.visible and h.ultimate_pulse.visible,"completion removes white rims and triggers a single existing pop")
	h.sync(3.,100,100,true,true,.6)
	ck(not h.normal_pulse.visible and not h.ultimate_pulse.visible,"one-shot pop ends without repeated bursts")
	for dims in [Vector2(1280,720),Vector2(1280,966)]:
		for count in [1,2,3]:
			var row=cards.slice(0,count)
			for card in row:card.show();card.reset(card.character);card.sync(3.,100,100,true,true,0.)
			HUD.layout_bottom(row,Rect2(24,24,912,492))
			var bounds:=Rect2()
			for card in row:
				var box:=Rect2(card.position,Vector2(248,183)*card.scale)
				bounds=box if bounds.size==Vector2.ZERO else bounds.merge(box)
			ck(bounds.end.is_equal_approx(Vector2(936,516)),str(dims)+" "+str(count)+" right bottom 48 reference px")
			ck(row.all(func(card):return card.scale==Vector2.ONE*.5),"responsive scale unchanged")
	# Real readiness edges are silent on entry, resume and unmute.
	for card in cards:card.hide()
	h=cards[0];h.reset("hangyeol");h.sync(3.,100,100,true,true,0.,true,{"sound_enabled":true})
	await process_frame
	ck(panel.get_node_or_null("HUDReadyAudio")==null,"initial ready state is silent")
	h.sync(1.,100,100,true,true,0.,true,{"sound_enabled":true})
	h.sync(2.,100,100,true,true,.1,true,{"sound_enabled":true})
	h.sync(3.,100,100,true,true,.1,true,{"sound_enabled":true})
	await process_frame
	var audio=panel.get_node("HUDReadyAudio")
	ck(audio.played==[3],"same update readiness cues collapse to ultimate priority")
	h.sync(1.,100,100,true,true,0.)
	h.sync(2.,100,100,true,true,.1,true,{"sound_enabled":true});await process_frame
	h.sync(3.,100,100,true,true,.1,true,{"sound_enabled":true});await process_frame
	ck(audio.played==[3,2,3],"separate updates play each actual ready cue")
	h.sync(1.,100,100,true,false,0.,false,{"paused":true})
	h.sync(3.,100,100,true,false,0.,false,{"paused":true})
	h.sync(3.,100,100,true,true,0.,true,{"sound_enabled":true});await process_frame
	ck(audio.played==[3,2,3],"resume cannot replay ready cue")
	panel.free()
	for counts in [Vector2i(1,1),Vector2i(2,2),Vector2i(3,3),Vector2i(3,1),Vector2i(2,1),Vector2i(3,2)]:
		var a:=PackedVector2Array();var e:=PackedVector2Array()
		for i in counts.x:a.append(Vector2(100,100+i*50))
		for i in counts.y:e.append(Vector2(700,100+i*50))
		var goals=Lanes.plan(Vector2(480,270),Vector2.RIGHT,a,e,60,50)
		ck(goals.allies.size()==counts.x and goals.enemies.size()==counts.y,str(counts)+" actor goals retain counts")
		var clear:=true
		for ally in goals.allies:
			for foe in goals.enemies:
				if ally.distance_to(foe)<59.99:clear=false
		ck(clear,str(counts)+" opposite feet never overlap and preserve reach")
		ck(is_equal_approx(goals.allies[0].y+goals.allies[-1].y,540.),str(counts)+" lanes symmetric about fixed world center")
	var loading=Loading.new();root.add_child(loading);await process_frame
	loading.sample(.26,.15,true);await shot("loading-before")
	var img=root.get_texture().get_image()
	var rect:=Rect2(loading.card.global_position+loading.bar.position*loading.ui_scale,loading.bar.size*loading.ui_scale)
	loading.sample(.26,.5,true);await shot("loading-after")
	var img2=root.get_texture().get_image();var changed:=0
	for y in range(int(rect.position.y),int(rect.end.y)):
		for x in range(int(rect.position.x),int(rect.end.x)):
			if img.get_pixel(x,y)!=img2.get_pixel(x,y):changed+=1
	ck(changed>50,"loading animation moves at actual bar coordinates while resource fraction is constant")
	ck(loading.card.get_theme_stylebox("panel") is StyleBoxEmpty,"loading has no box or border")
	ck(not loading.note.visible and not loading.status_label.visible,"loading shows only approved title icon and activity bar")
	print("INTEGRATED472 RESULT ",checks," checks ",failures," failures")
	quit(1 if failures else 0)

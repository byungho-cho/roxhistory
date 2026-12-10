extends SceneTree
const OUT='D:/workspace/roxhistory/build/qa-victory484'
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
class Held extends 'res://scripts/hunt_resource_preload.gd':
	var target='res://scripts/deer_hunt_screen.gd'
	var mode='hold'
	func _cached(path:String)->Resource:return null if path==target and mode!='ready' else super._cached(path)
	func _request(path:String)->Error:return OK if path==target and mode!='ready' else super._request(path)
	func _status(path:String)->int:
		if path!=target or mode=='ready':return super._status(path)
		return ResourceLoader.THREAD_LOAD_IN_PROGRESS if mode=='hold' else ResourceLoader.THREAD_LOAD_FAILED
	func _collect(path:String)->Resource:return null if path==target and mode!='ready' else super._collect(path)
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('LOAD484 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func frames(n:int):
	for i in n:await process_frame;await RenderingServer.frame_post_draw
func wait_entry():
	var until=Time.get_ticks_msec()+20000
	while app.hunt_preparing and Time.get_ticks_msec()<until:
		app.application_active=true;await frames(1)
func select_screen():
	app.show_screen('hunt_select');await frames(2)
	var s=app.stage.get_node('HuntStageSelection');s.finish_entry(true);s._process(.8);await create_timer(.3).timeout
	return s
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(90.).timeout.connect(func():quit(99))
	root.size=Vector2i(1280,720);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
	app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state[C.INTRO_SEEN_KEY]=true
	await app.enter_game();var selector=await select_screen()
	# Complete real resource preparation once, then control readiness of only the screen script.
	app.prepare_selected_hunt();await wait_entry();ck(app.screen=='hunt','real baseline preparation succeeds')
	selector=await select_screen()
	selector.choose(C.route_id(1));await frames(2)
	ck(app.hunt_loading==null and not app.hunt_preparing,'stone selection only updates/prefetches without a loading overlay')
	var fake=Held.new();fake.target=app.HUNT_SCREEN_PATH;app.hunt_preloader=fake
	app.prepare_selected_hunt();await frames(1)
	ck(app.hunt_preparing and is_instance_valid(app.hunt_preparation_input),'immediate transparent input block while pending')
	ck(app.hunt_loading==null,'no overlay on first pending frame')
	app.go_back();await wait_entry()
	ck(app.screen=='hunt_select' and app.hunt_loading==null and selector.enemy_info.visible,'early cancel keeps panel visible')
	fake=Held.new();fake.target=app.HUNT_SCREEN_PATH;app.hunt_preloader=fake
	app.prepare_selected_hunt();await create_timer(.4).timeout
	var overlay=app.hunt_loading
	ck(is_instance_valid(overlay) and not selector.enemy_info.visible,'real sustained wait hides info and shows loader')
	if is_instance_valid(overlay):
		ck(overlay.shade.color==Color(0,0,0,.3) and overlay.shade.get_index()<overlay.card.get_index(),'uniform black 30% dim below loading UI')
		ck(overlay.mouse_filter==Control.MOUSE_FILTER_STOP,'visible loader blocks input')
		var before=overlay.age
		await frames(2);root.get_texture().get_image().save_png(OUT+'/loading-a.png')
		await create_timer(.3).timeout;await frames(2);root.get_texture().get_image().save_png(OUT+'/loading-b.png')
		ck(overlay==app.hunt_loading and overlay.age>before,'same loader instance keeps moving during blocked resource')
	app.go_back();await wait_entry()
	ck(app.screen=='hunt_select' and app.hunt_loading==null and app.hunt_preparation_input==null and selector.enemy_info.visible,'Back restores info and releases both input layers')
	fake=Held.new();fake.target=app.HUNT_SCREEN_PATH;app.hunt_preloader=fake
	app.prepare_selected_hunt();await create_timer(.3).timeout;fake.mode='fail';fake.finish_pending();await wait_entry()
	ck(app.screen=='hunt_select' and selector.enemy_info.visible and app.hunt_loading==null,'failed request restores panel without entering battle')
	app.hunt_preloader=load('res://scripts/hunt_resource_preload.gd').new()
	app.prepare_selected_hunt();var flashed=false
	while app.hunt_preparing:
		flashed=flashed or is_instance_valid(app.hunt_loading);await frames(1)
	ck(app.screen=='hunt' and not flashed,'warm entry has no loading flash')
	ck(app.hunt_preparation_input==null and app.hunt_loading==null,'successful entry clears blockers')
	app.queue_free();await frames(3)
	print('LOAD484 RESULT ',checks,' checks ',failures,' failures');quit(int(failures>0))

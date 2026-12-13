extends SceneTree
const Loader=preload("res://scripts/hunt_resource_preload.gd")
const Overlay=preload("res://scripts/hunt_loading_overlay.gd")
class Fake extends "res://scripts/hunt_resource_preload.gd":
	var done:=false
	func _cached(_path:String)->Resource:return null
	func _exists(_path:String)->bool:return true
	func _request(_path:String)->Error:return OK
	func _status(_path:String)->int:return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS
	func _collect(_path:String)->Resource:return Resource.new()
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("LOADING468 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func frame():
	await process_frame;await RenderingServer.frame_post_draw
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	root.size=Vector2i(1280,720);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var fake=Fake.new();var script="res://scripts/deer_hunt_screen.gd";var image="res://image.png"
	fake.set_paths(PackedStringArray([script,image]));ck(fake.progress()==0.,"not-yet-loaded work starts at zero")
	fake.observed_progress[script]=.5;fake.held[image]=Resource.new()
	ck(fake.progress()>.49 and fake.progress()<.55,"heavy screen dependency progress is not counted like one tiny icon")
	fake.observed_progress[script]=1.;ck(fake.progress()<1.,"pending work cannot report fully complete")
	fake.done=true;fake.pump();ck(fake.progress()==1.,"completed resources report 100 percent")
	fake.set_paths(PackedStringArray());ck(fake.held.is_empty() and fake.progress()==0.,"clearing the cache releases held resources and progress")
	var ui=Overlay.new();root.add_child(ui);await frame()
	ck(ui.card.get_global_rect().get_center().distance_to(Vector2(640,360))<1.,"loading card is centred")
	ck(ui.mouse_filter==Control.MOUSE_FILTER_STOP and ui.paint.mouse_filter==Control.MOUSE_FILTER_IGNORE,"only the modal root intercepts world taps")
	ui.sample(.35,.25,true);await frame();var before=root.get_texture().get_image()
	var count=ui.get_child_count()+ui.card.get_child_count()
	ui.sample(.35,.4,true);await frame();var after=root.get_texture().get_image();var changed:=0;var bar_changed:=0
	for y in range(270,450,2):
		for x in range(405,875,2):
			if before.get_pixel(x,y)!=after.get_pixel(x,y):changed+=1
	var track:Rect2=ui.paint.get_global_transform_with_canvas()*ui.bar
	for y in range(ceili(track.position.y),floori(track.end.y)):
		for x in range(ceili(track.position.x),floori(track.end.x)):
			if before.get_pixel(x,y)!=after.get_pixel(x,y):bar_changed+=1
	ck(bar_changed>30,"activity band keeps moving at fixed engine status, independently of the spinner")
	ck(changed>20,"same loading progress still has a moving orbit, hourglass and sheen")
	ck(not ui.completed and ui.status_label.text=="불러오는 중","held engine progress stays indeterminate instead of claiming a percentage")
	ck(ui.status_label.size.x==138. and "%" not in ui.status_label.text,"no misleading percentage, with stable status layout")
	ck(ui.get_child_count()+ui.card.get_child_count()==count,"animation creates no per-frame UI nodes")
	ui.sample(.10,.2,true);ck(not ui.completed,"partial or fluctuating engine progress cannot complete loading")
	ui.sample(.99,.1,true);ck(not ui.completed,"even 99 percent remains in progress")
	var age=ui.age;var rotation=ui.icon.rotation
	ui.sample(.8,2.,false);ck(ui.age==age and ui.icon.rotation==rotation,"inactive application freezes the visual clock")
	ui.sample(1.,.1,true);ck(ui.completed and ui.status_label.text=="준비 완료","completion appears only when real resources are ready")
	for size in [Vector2i(1280,966),Vector2i(640,360)]:
		root.size=size;await frame()
		var rect=ui.card.get_global_rect()
		ck(Rect2(Vector2.ZERO,Vector2(size)).encloses(rect),"card remains within viewport "+str(size))
	root.size=Vector2i(1280,720);await frame()
	root.get_texture().get_image().save_png("E:/RoxHistory/Renders/Hunt-Loading-468/loading-card.png")
	ui.queue_free();await process_frame
	print("LOADING468 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))

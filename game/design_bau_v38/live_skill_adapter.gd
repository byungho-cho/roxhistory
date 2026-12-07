extends Node
## Optional live-game adapter. It owns only VFX + approved audio, not combat balance, camera, dim or actor animation.
signal visual_contact(index:int)
signal finished
const VFX=preload("res://design_bau_v38/runway_native_vfx.gd")
var fx
var audio:=AudioStreamPlayer.new()
var age:=-1.
var ground_center:=Vector3.ZERO
var cast_origin:=Vector3.ZERO
func configure(world_parent:Node,camera:Camera3D,ground_layer:Node2D,pixel_scale:float=1.):
	assert(fx==null,"Configure the adapter once")
	fx=VFX.new();add_child(fx);fx.configure(world_parent,camera,ground_layer,pixel_scale)
	fx.impact_due.connect(func(i):visual_contact.emit(i))
	add_child(audio);audio.stream=preload("res://design_bau_v38/Bau-General-Runway-Approved.wav")
	set_process(false)
func set_units(world_positions:Array):
	assert(fx!=null)
	fx.set_units(world_positions)
func begin(center:Vector3,origin:Vector3):
	assert(fx!=null)
	cancel();ground_center=center;cast_origin=origin;age=0.
	fx.sample(0.,ground_center,cast_origin);audio.play();set_process(true)
func _process(delta:float):
	if age<0.:return
	age+=delta;fx.sample(age,ground_center,cast_origin)
	if age>=3.:
		cancel();finished.emit()
func cancel():
	age=-1.;set_process(false);audio.stop()
	if fx!=null:fx.sample(-1.,ground_center,cast_origin)
func _exit_tree():
	audio.stop();audio.stream=null
	if fx!=null:fx.dispose()

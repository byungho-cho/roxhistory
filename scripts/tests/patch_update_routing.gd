extends SceneTree
class Probe extends "res://patch_test/bootstrap.gd":
	var pck_checks:=0
	func _init():super(false)
	func begin_pck_check()->bool:
		pck_checks+=1
		return true
	func render_phase()->void:pass
var checks:=0
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func run():
	var p:=Probe.new()
	p.request=HTTPRequest.new()
	root.add_child(p.request)
	var base:=str(ProjectSettings.get_setting("roxhistory/distribution/full_apk_version"))
	check(p.channel_base==base,"full Android package matches patch base")
	check(p.channel_root.ends_with("/android-patches-"+base+"/"),"dedicated channel")
	check(not p.has_method("start_apk_download"),"no APK installer")
	check(p.begin_manifest_check(p.channel_root+"latest.json"),"check started")
	check(p.pck_checks==1,"direct game patch check")
	check(p.cached.is_empty(),"fresh profile")
	p.request.free()
	p.free()
	print("ROUTING ",checks," failures ",failures)
	quit(int(failures>0))


class_name BuildingWorkAudio
extends Node
## One work cue per newly started job. Resuming an old job stays silent.
var app:Node
var observed:Dictionary={}
var sounding:=""
func _init(owner_app:Node)->void:app=owner_app
func job_snapshot()->Dictionary:
 var jobs:Dictionary={}
 for job in app.model.construction_jobs():jobs["build:"+str(job.uid)]=job
 if app.model.state.has("chief_upgrade"):jobs["chief"]=app.model.state.chief_upgrade
 for key in OwnedBuildingUpgrades.keys(app.model):
  var job:Dictionary=app.model.lookup_building(key).get("data",{}).get("upgrade",{})
  if not job.is_empty():jobs[key]=job
 return jobs
func _process(_delta:float)->void:
 if app.model.state.is_empty():observed.clear();return
 var now:=Time.get_unix_time_from_system()
 var eligible:bool=app.screen=="play" and not app.modal and not app.world_map_open and app.application_active and app.task.is_empty()
 var current:=job_snapshot()
 var candidate:=""
 var nearest:=560.0
 for key in current:
  var job:Dictionary=current[key]
  if float(job.finishes_at)<=now:continue
  var age:=maxf(0,now-float(job.started_at))
  var identity:="%s:%s:%s"%[key,job.started_at,job.to]
  if not observed.has(identity):
   # Resuming an old job does not replay its historical first phrase.
   if eligible and age<.6 and is_instance_valid(app.world):
    var cam:Camera2D=app.world.player.camera
    var location:Vector2=DemoConfig.point(job.position) if key.begins_with("build:") else app.model.building_position(key)
    var distance:=((location-cam.get_screen_center_position())*cam.zoom).length()
    if distance<nearest:
     nearest=distance
     candidate=identity
  observed[identity]=true
 var live:Dictionary={}
 for key in current:
  var job:Dictionary=current[key]
  if float(job.finishes_at)<=now:continue
  var identity:="%s:%s:%s"%[key,job.started_at,job.to]
  if observed.has(identity):live[identity]=true
 observed=live
 if not sounding.is_empty() and not live.has(sounding):
  app.audio.stop_build()
  sounding=""
 if eligible and not candidate.is_empty():
  app.audio.cue("build")
  sounding=candidate

class_name BuildingRules
extends RefCounted

const KINDS := ["chief", "hut", "outpost", "hearth", "training", "shrine", "farm", "stone_store", "wood_store"]
const FACILITY_KINDS := ["hearth", "training", "shrine", "farm", "stone_store", "wood_store"]
const REQUIRED_HQ := {"chief":0,"hut":1,"hearth":2,"training":2,"shrine":4,"outpost":3,"farm":1,"stone_store":1,"wood_store":1}
const DEVELOPMENT_DURATION := 5.0
const INSTANT_DIAMOND_COST := 10
const INSTANT_DURATION := 3.0
# Storage buildings use the approved common clocks; saved clocks remain unchanged.
const STORAGE_TIMING_CONFIRMED:=true
# 00241/02 by target level: wood, stone, seconds, minimum chief, completed capacity.
const COSTS := {
	"chief":[[20,20,10,0,0],[50,50,180,1,0],[100,100,600,2,0],[400,350,3600,3,0],[750,650,7200,4,0],[3000,2600,14400,5,0],[8000,7000,18000,6,0],[20000,17500,21600,7,0],[38000,33000,25200,8,0],[50000,43500,28800,9,0],[90000,78000,32400,10,0],[160000,140000,36000,11,0],[270000,235000,39600,12,0],[400000,350000,43200,13,0]],
	"hut":[[20,10,10,1,0],[30,20,60,2,0],[50,30,300,3,0],[100,50,600,4,0],[150,80,900,5,0],[600,310,1200,6,0],[1600,840,1800,7,0],[4000,2100,2400,8,0],[7600,3960,3000,9,0],[10000,5220,3600,10,0],[18000,9360,4500,11,0],[32000,16800,5400,12,0],[54000,28200,7200,13,0],[80000,42000,9000,14,0]],
	"outpost":[[10,10,10,3,0],[30,30,180,3,0],[50,50,600,3,0],[100,100,1800,4,0],[150,130,2100,5,0],[600,520,2400,6,0],[1600,1400,2700,7,0],[4000,3500,3600,8,0],[7600,6600,4500,9,0],[10000,8700,5400,10,0],[18000,15600,7200,11,0],[32000,28000,9000,12,0],[54000,47000,10800,13,0],[80000,70000,12600,14,0]],
	"training":[[10,10,10,2,0],[20,20,180,2,0],[30,30,300,3,0],[50,50,900,4,0],[100,100,1800,5,0],[390,390,2700,6,0],[1040,1050,3600,7,0],[2600,2630,5400,8,0],[4940,4950,7200,9,0],[6500,6530,9000,10,0],[11700,11700,10800,11,0],[20800,21000,14400,12,0],[35100,35250,18000,13,0],[52000,52500,21600,14,0]],
	"shrine":[[10,20,2400,4,0],[2000,3500,3600,7,0],[10000,16000,7200,9,0],[15000,22000,9000,10,0],[50000,80000,14400,12,0]],
	"hearth":[[10,10,10,2,0],[30,30,180,2,0],[50,50,600,3,0],[100,100,1800,4,0],[150,130,2100,5,0],[600,520,2400,6,0],[1600,1400,2700,7,0],[4000,3500,3600,8,0],[7600,6600,4500,9,0],[10000,8700,5400,10,0],[18000,15600,7200,11,0],[32000,28000,9000,12,0],[54000,47000,10800,13,0],[80000,70000,12600,14,0]],
	"farm":[[10,5,10,1,200],[20,10,180,2,400],[30,20,300,3,600],[50,30,900,4,800],[80,70,1800,5,1200],[300,260,2700,6,2000],[800,700,3600,7,4000],[2000,1750,5400,8,8000],[3800,3300,7200,9,12000],[5000,4350,9000,10,20000],[9000,7800,10800,11,32000],[16000,14000,14400,12,50000],[27000,23500,18000,13,80000],[40000,35000,21600,14,120000]],
	"stone_store":[[20,20,10,1,525],[30,30,180,2,550],[50,50,600,3,600],[100,100,1800,4,800],[190,160,2400,5,3100],[750,650,2700,6,8400],[2000,1750,3600,7,21000],[5000,4380,5400,8,40000],[9500,8250,7200,9,52000],[12500,10880,9000,10,94000],[22500,19500,10800,11,158000],[40000,35000,14400,12,260000],[67500,58750,18000,13,385000],[100000,87500,21600,14,480000]],
	"wood_store":[[20,20,10,1,525],[30,30,180,2,550],[50,50,600,3,600],[100,100,1800,4,900],[190,160,2400,5,3600],[750,650,2700,6,9600],[2000,1750,3600,7,24000],[5000,4380,5400,8,46000],[9500,8250,7200,9,60000],[12500,10880,9000,10,108000],[22500,19500,10800,11,180000],[40000,35000,14400,12,300000],[67500,58750,18000,13,440000],[100000,87500,21600,14,540000]]
}
static func max_level(kind:String)->int:
	return COSTS.get(canonical(kind),[]).size()

static func minimum_chief(kind:String,target:int)->int:
	return COSTS[canonical(kind)][target-1][3]

static func storage(kind:String,level:int)->int:
	if level<=0:return 0 if kind=="farm" else 500
	return COSTS[kind][level-1][4]

# Well below the exact JSON integer limit, but leaves ample room above test stock.
const MAX_RESOURCE := 9000000000000
const MAX_ENTRIES := 256

static func canonical(kind:String)->String:
	return "hut" if kind=="home" else kind

static func cost(kind:String,target:int)->Dictionary:
	kind=canonical(kind)
	if not COSTS.has(kind) or target<1 or target>COSTS[kind].size():return {}
	var amounts:Array=COSTS[kind][target-1]
	return {"wood":int(amounts[0]),"stone":int(amounts[1])}

static func cancellation_refund(paid: Dictionary) -> Dictionary:
	return {"wood":floori(float(paid.wood)*9.0/10.0),"stone":floori(float(paid.stone)*9.0/10.0)}

static func duration(target:int,kind := "")->float:
	kind=canonical(kind) if kind!="" else "hut"
	if target<1 or target>max_level(kind):return 0.0
	return float(COSTS[kind][target-1][2])

static func valid_number(value:Variant,minimum:float=0.0,maximum:float=MAX_RESOURCE,integer:bool=false)->bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=minimum and value<=maximum and (not integer or value==int(value))

static func valid_position(value:Variant)->bool:
	if not value is Array or value.size()!=2:return false
	for coordinate in value:
		if not valid_number(coordinate,-MAX_RESOURCE,MAX_RESOURCE):return false
	return VillageBounds.valid_saved_position(DemoConfig.point(value))

static func valid_cost(value:Variant)->bool:
	if not value is Dictionary:return false
	return valid_number(value.get("wood"),0,MAX_RESOURCE,true) and valid_number(value.get("stone"),0,MAX_RESOURCE,true)

static func valid_clock(job:Variant)->bool:
	if not job is Dictionary:return false
	if not valid_number(job.get("started_at")) or not valid_number(job.get("finishes_at")):return false
	if job.has("diamonds_paid") and not valid_number(job.diamonds_paid,1,MAX_RESOURCE,true):return false
	if job.has("clock_duration") and not valid_number(job.clock_duration,0.000001):return false
	return job.finishes_at>job.started_at and valid_cost(job.get("cost"))

static func new_job(kind:String,from_level:int,now:float,fast:bool=false)->Dictionary:
	var full_duration:=DEVELOPMENT_DURATION if fast else duration(from_level+1,kind)
	return {"kind":canonical(kind),"from":from_level,"to":from_level+1,"started_at":now,
		"finishes_at":now+full_duration,"clock_duration":full_duration,"cost":cost(kind,from_level+1)}

static func rescale_clock(job:Dictionary,now:float,old_speed:float,new_speed:float)->void:
	# Only unelapsed work is rescaled. Completed work never becomes pending again,
	# and a backwards system-clock jump never grants progress.
	if float(job.finishes_at)<=now:return
	var anchor:=maxf(now,float(job.started_at))
	job.clock_duration=float(job.get("clock_duration",float(job.finishes_at)-float(job.started_at)))*old_speed/new_speed
	job.finishes_at=anchor+(float(job.finishes_at)-anchor)*old_speed/new_speed

static func progress(job:Dictionary,now:float=-1.0)->float:
	if job.is_empty():return 0.0
	if now<0:now=Time.get_unix_time_from_system()
	var full_duration:=float(job.get("clock_duration",float(job.finishes_at)-float(job.started_at)))
	return clampf(1.0-maxf(0.0,float(job.finishes_at)-now)/maxf(0.000001,full_duration),0.0,1.0)

static func set_clock_mode(job:Dictionary,now:float,fast:bool)->void:
	if job.has("diamonds_paid"): return
	if float(job.finishes_at)<=now:return
	var remaining:=maxf(0.0,float(job.finishes_at)-maxf(now,float(job.started_at)))
	var old_duration:=float(job.get("clock_duration",float(job.finishes_at)-float(job.started_at)))
	var duration:float=DEVELOPMENT_DURATION if fast else BuildingRules.duration(int(job.get("to",1)),str(job.get("kind","")))
	var next_remaining:=duration*clampf(remaining/maxf(.001,old_duration),0,1)
	job.clock_duration=duration
	job.started_at=now-(duration-next_remaining)
	job.finishes_at=now+next_remaining

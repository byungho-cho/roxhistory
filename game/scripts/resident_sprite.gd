extends Sprite2D
## Shared directional animation textures keep the costs independent of the number of residents.
const APPROVED_FRAME := Vector2(80, 100)
const APPROVED_FLOOR := Vector2(40, 89)
const CARRY_RENDER_SCALE := 1.5
const APPROVED_SIZE_ADJUSTMENT := 1.1
# Each entry is the first sample, sample count, and clip length at 30 source frames per second.
const APPROVED_ROWS := {
	"idle": Vector3i(0, 24, 122), "stretch": Vector3i(24, 24, 129),
	"listen": Vector3i(48, 24, 120), "speak": Vector3i(72, 31, 155),
	"cheer": Vector3i(103, 24, 79), "walk": Vector3i(0, 96, 96),
	"wood": Vector3i(159, 24, 73), "grain": Vector3i(183, 24, 76),
	"stone": Vector3i(0, 24, 30), "carry_wood": Vector3i(0, 64, 96),
	"carry_stone": Vector3i(64, 64, 96), "carry_grain": Vector3i(128, 64, 96),
}
const APPROVED_MAN := preload("res://assets/characters/residents/res053-man-hq.res")
const APPROVED_WOMAN := preload("res://assets/characters/residents/res053-woman-hq.res")
const STONE_MAN := preload("res://assets/characters/residents/res053-man-stone-hq.res")
const STONE_WOMAN := preload("res://assets/characters/residents/res053-woman-stone-hq.res")
const CARRY_MAN := preload("res://assets/characters/residents/res053-man-carry-hq.res")
const CARRY_WOMAN := preload("res://assets/characters/residents/res053-woman-carry-hq.res")
const WALK_MAN := preload("res://assets/characters/residents/res053-man-walk96-hq.res")
const WALK_WOMAN := preload("res://assets/characters/residents/res053-woman-walk96-hq.res")
const DISPLAY_SIZE_MULTIPLIER := 1.5
const GRAIN_HARVEST_SECONDS := 1.2
const CONTACTS := {"wood": [35.0 / 30.0, 65.0 / 30.0], "stone": [25.0 / 30.0]}
var last_tile := -1
var frames: PackedVector4Array
var anchors: PackedVector2Array
var direction_index:=0
var variant:="sturdy_male"
var shown_state := "idle"
var approved_walk_cycle := 0.0

func _ready()->void:
	centered=false
	region_enabled=true
	region_filter_clip_enabled=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_pose_approved("idle", 0.0)

static func display_scale(female: bool) -> float:
	return (.46 / 1.5) * 4.0 * (1.08 if female else 1.16) * DISPLAY_SIZE_MULTIPLIER

static func gesture_duration(gesture: String) -> float:
	var track: Vector3i = APPROVED_ROWS[gesture]
	return track.z / 30.0

static func work_contact_crossed(action: String, before: float, after: float) -> bool:
	var span := gesture_duration(action)
	for contact: float in CONTACTS[action]:
		if floori((after - contact) / span) > floori((before - contact) / span):
			return true
	return false

func advance_walk(distance: float) -> void:
	# The approved walk covers roughly 4.1 m (man) or 4.3 m (woman) over this cycle.
	var cycle_distance := (211.0 if variant == "female" else 218.0) * DISPLAY_SIZE_MULTIPLIER * APPROVED_SIZE_ADJUSTMENT
	approved_walk_cycle = fposmod(approved_walk_cycle + distance / cycle_distance, 1.0)

func pose(facing: Vector2, walking: bool, action: String, action_time: float, idle_time: float, cargo: Dictionary, gesture: String, gesture_time: float) -> void:
	if facing.length_squared()>.01:
		direction_index=posmod(roundi(atan2(facing.x,facing.y)/(TAU/4.0)),4)
	var state := "idle" if gesture.is_empty() else gesture
	var fraction := 0.0
	if not cargo.is_empty() or walking:
		state = "walk" if cargo.is_empty() else "carry_" + str(cargo.kind)
		fraction = approved_walk_cycle
	elif action in ["wood", "stone"]:
		state = action
		fraction = fposmod(action_time, gesture_duration(state)) / gesture_duration(state)
	elif action == "grain":
		state = action
		fraction = clampf(action_time / GRAIN_HARVEST_SECONDS, 0.0, .9999)
	elif state == "idle":
		fraction = fposmod(idle_time, gesture_duration(state)) / gesture_duration(state)
	else:
		fraction = clampf(gesture_time / gesture_duration(state), 0.0, .9999)
	_pose_approved(state, fraction)

func _pose_approved(state: String, fraction: float) -> void:
	fraction = clampf(fraction, 0.0, .999999)
	var track: Vector3i = APPROVED_ROWS[state]
	var tile := (track.x + floori(fraction * track.y)) * 4 + direction_index
	var female := variant == "female"
	var atlas := APPROVED_WOMAN if female else APPROVED_MAN
	var render_scale := 1.0
	if state == "stone":
		atlas = STONE_WOMAN if female else STONE_MAN
	elif state.begins_with("carry_"):
		atlas = CARRY_WOMAN if female else CARRY_MAN
		render_scale = CARRY_RENDER_SCALE
	elif state == "walk":
		atlas = WALK_WOMAN if female else WALK_MAN
	if texture == atlas and tile == last_tile:
		return
	last_tile = tile
	if texture != atlas:
		texture = atlas
		frames = atlas.get_meta("rects")
		anchors = atlas.get_meta("offsets")
	var frame := frames[tile]
	var unit := display_scale(female) * APPROVED_SIZE_ADJUSTMENT * .5
	scale = Vector2.ONE * unit
	position = (anchors[tile] - APPROVED_FLOOR * render_scale * 2.) * unit
	region_rect = Rect2(frame.x, frame.y, frame.z, frame.w)
	shown_state = state
	regional_clothing(state)

var village_material:ShaderMaterial
var region_index:=-1
var work_id:=-1
func regional_clothing(state:String)->void:
	var area:=VillageBounds.village_origin
	if area!=0 and area!=2:
		if village_material!=null:material=null
		return
	if village_material==null:
		village_material=ShaderMaterial.new()
		village_material.shader=preload("res://scripts/cloth312.gdshader")
	if region_index!=area:
		village_material.set_shader_parameter("coast",area==2)
		region_index=area
	var task:=2 if state in ["carry_grain","carry_stone"] else (1 if state in ["stone","wood"] else 0)
	if task!=work_id:
		village_material.set_shader_parameter("task",task)
		work_id=task
	village_material.set_shader_parameter("floor_y",-position.y/scale.y)
	if material!=village_material:material=village_material

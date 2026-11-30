extends Node3D
## RES-060 visual rig. The existing combat skeleton still drives contact queries.

const MODEL := preload("res://assets/characters/res060/uram-combat.glb")
const SHIELD_ACTION_MODEL := preload("res://assets/characters/res060/uram-shield-actions.glb")
const BASH_IMPACT := 24.0 / 30.0
const TAUNT_IMPACT := 47.0 / 30.0
const PARRY_IMPACT := 38.0 / 30.0
const CLIPS := {
	"idle": "01_Approach",
	"walk": "06_Approach",
	"run": "07_Approach",
	"stop": "08_Approach",
	"req045_shield_guard": "09_EquipGuard",
	"club_attack": "10_SingleBash",
	"req047_club_slam": "11_GroundPress",
	"parry": "12_Intercept",
	"req045_shield_counter": "12_Intercept",
	"hit_reaction": "13_Hit",
	"heavy_hit": "14_HeavyHit",
	"knockdown": "15_Knockdown",
	"stand": "16_Stand",
	"req045_death": "17_Death",
}

var standard_rig: Node3D
var action_rig: Node3D
var current_rig: Node3D
var animation: AnimationPlayer
var skeleton: Skeleton3D
var travel: Node3D
var shield: Node3D
var active_clip := ""
var attachment: BoneAttachment3D
var front_guard := true

func _ready() -> void:
	standard_rig = MODEL.instantiate() as Node3D
	add_child(standard_rig)
	_use_rig(standard_rig)

func _use_rig(equipped: Node3D) -> void:
	if current_rig == equipped:
		return
	if current_rig != null:
		current_rig.hide()
	current_rig = equipped
	current_rig.show()
	animation = equipped.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = equipped.find_child("Skeleton3D", true, false) as Skeleton3D
	travel = equipped.find_child("ReviewTravel", true, false) as Node3D
	shield = equipped.find_child("Uram_Large_Shield", true, false) as Node3D
	attachment = null
	var parent := shield.get_parent()
	while parent != equipped:
		if parent is BoneAttachment3D:
			attachment = parent
			break
		parent = parent.get_parent()
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func _rig_for_clip(clip: String) -> Node3D:
	if not clip in ["10_SingleBash", "11_GroundPress", "12_Intercept"]:
		return standard_rig
	if action_rig == null:
		# The handoff mounts these three clips to the hand, while the movement
		# and common poses use the separate forearm socket from their own GLB.
		action_rig = SHIELD_ACTION_MODEL.instantiate() as Node3D
		add_child(action_rig)
		action_rig.hide()
	return action_rig

func authored_length(clip: String) -> float:
	var animator := _rig_for_clip(clip).find_child("AnimationPlayer", true, false) as AnimationPlayer
	return animator.get_animation(clip).length

func sample(legacy_clip: String, seconds: float) -> void:
	var clip: String = CLIPS.get(legacy_clip, CLIPS.idle)
	if legacy_clip == "idle" and front_guard:
		sample_authored(CLIPS.req045_shield_guard, authored_length(CLIPS.req045_shield_guard))
		return
	if legacy_clip in ["walk", "run"]:
		seconds = fposmod(seconds, authored_length(clip))
	sample_authored(clip, seconds)

func sample_authored(clip: String, time: float) -> void:
	if clip != active_clip:
		_use_rig(_rig_for_clip(clip))
		active_clip = clip
		skeleton.reset_bone_poses()
		animation.play(clip, 0.0)
		animation.advance(0.0)
	animation.seek(clampf(time, 0.0, animation.get_animation(clip).length), true)
	# The footage moves ReviewTravel for its staging. World positions already
	# come from the battle, including displacement through hits and dodges.
	travel.position = Vector3(0.0, travel.position.y, 0.0)
	var driver := get_parent() as Node3D
	position = driver.basis.inverse() * -driver.position
	skeleton.force_update_all_bone_transforms()
	if attachment != null:
		attachment.on_skeleton_update()

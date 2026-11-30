extends Node3D
## RES-060 visual rig. The existing combat skeleton still drives contact queries.

const MODEL := preload("res://assets/characters/res060/uram-combat.glb")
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

var animation: AnimationPlayer
var skeleton: Skeleton3D
var travel: Node3D
var shield: Node3D
var active_clip := ""
var front_guard := true

func _ready() -> void:
	var equipped := MODEL.instantiate() as Node3D
	add_child(equipped)
	animation = equipped.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = equipped.find_child("Skeleton3D", true, false) as Skeleton3D
	travel = equipped.find_child("ReviewTravel", true, false) as Node3D
	shield = equipped.find_child("Uram_Large_Shield", true, false) as Node3D
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func sample(legacy_clip: String, seconds: float, duration: float, contact := -1.0) -> void:
	var clip: String = CLIPS.get(legacy_clip, CLIPS.idle)
	var phase := clampf(seconds / maxf(.001, duration), 0.0, 1.0)
	if legacy_clip == "idle" and front_guard:
		clip = CLIPS.req045_shield_guard
		phase = 1.0
	if clip != active_clip:
		active_clip = clip
		skeleton.reset_bone_poses()
		animation.play(clip, 0.0)
		animation.advance(0.0)
	var span := animation.get_animation(clip).length
	var time := phase * span
	if contact > 0.0 and contact < duration:
		var authored_contact := strike_contact(clip)
		if authored_contact > 0.0:
			time = remap(seconds, 0.0, contact, 0.0, authored_contact) if seconds <= contact else remap(seconds, contact, duration, authored_contact, span)
	animation.seek(clampf(time, 0.0, span), true)
	# The footage moves ReviewTravel for its staging. World positions already
	# come from the battle, including displacement through hits and dodges.
	travel.position = Vector3(0.0, travel.position.y, 0.0)
	var driver := get_parent() as Node3D
	position = driver.basis.inverse() * -driver.position
	skeleton.force_update_all_bone_transforms()
	var attachment := shield.get_parent() as BoneAttachment3D
	if attachment != null:
		attachment.on_skeleton_update()

func strike_contact(clip: String) -> float:
	match clip:
		"10_SingleBash": return 24.0 / 30.0
		"11_GroundPress": return 47.0 / 30.0
		"12_Intercept": return 38.0 / 30.0
	return 0.0

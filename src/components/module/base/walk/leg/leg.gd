##a two segment leg that can place its foot and step between positions
@tool class_name Leg extends Node3D

#TODO make the legs have collisions somehow, not too important tho

@export_custom(PROPERTY_HINT_NONE, "suffix:m") var thigh_length: float = 0.3: ##length of the upper bone
	set(v):
		if thigh_length == v: return
		thigh_length = v
		if is_node_ready(): build_rig()
@export_custom(PROPERTY_HINT_NONE, "suffix:m") var shin_length: float = 0.6: ##length of the lower bone
	set(v):
		if shin_length == v: return
		shin_length = v
		if is_node_ready(): build_rig()
@export_tool_button("Build bones", "Skeleton3D") var build_action: Callable = build_rig ##editor button that rebuilds the rig

@onready var skeleton: Skeleton3D = $Skeleton3D ##holds the leg bones
@onready var thigh_attachment: BoneAttachment3D = $Skeleton3D/hip ##carries the thigh mesh on the hip bone
@onready var shin_attachment: BoneAttachment3D = $Skeleton3D/knee ##carries the shin mesh on the knee bone
@onready var ik: TwoBoneIK3D = $Skeleton3D/TwoBoneIK3D ##solves the knee bend
@onready var target: Node3D = $Target ##node the foot reaches for
@onready var pole: Node3D = $Pole ##node the knee bends toward

var reach: float: ##farthest the foot can be from the hip
	get(): return thigh_length + shin_length
var foot: Vector3 ##current foot position in world space
var stepping: bool: ##whether the foot is in the air between positions
	get(): return _t < 1.0

var _a: Vector3 ##where the current step started
var _b: Vector3 ##where the current step ends
var _l: Vector3 ##offset of the foot at the top of the step
var _t: float = 1.0 ##step progress from 0 to 1, where 1 is planted
var _d: float ##seconds the current step takes

#NOTE I have to do this because apparently you cant make bones in the editor, unless you're using blender!
##rebuilds the bones, wires up the IK, and cancels any step
func build_rig() -> void:
	_t = 1.0 #plant the leg
	skeleton.clear_bones() #reset the skeleton
	for s: String in ["hip", "knee", "foot"] as Array[String]: skeleton.add_bone(s) #add bones in the given order, from the legs origin to its tip
	#bones are indexed in the order added, so each one is parented to the one before it
	skeleton.set_bone_parent(1, 0)
	skeleton.set_bone_parent(2, 1)
	#each bone hangs straight down from its parent by that segment's length
	skeleton.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0.0, -thigh_length, 0.0)))
	skeleton.set_bone_rest(2, Transform3D(Basis.IDENTITY, Vector3(0.0, -shin_length, 0.0)))
	skeleton.reset_bone_poses() #reset bones
	thigh_attachment.bone_name = "hip" #name the bones
	shin_attachment.bone_name = "knee"
	ik.set_setting_count(1) #add a new setting, and update them in the same order as in the inspector
	ik.set_target_node(0, ik.get_path_to(target))
	ik.set_pole_node(0, ik.get_path_to(pole))
	ik.set_root_bone_name(0, "hip")
	ik.set_middle_bone_name(0, "knee")
	#this prevents the bone from rotating on the wrong axises, making it feel natrual
	ik.set_pole_direction(0, SkeletonModifier3D.SECONDARY_DIRECTION_PLUS_X)
	ik.set_end_bone_name(0, "foot")

##takes a fraction of the leg's reach and returns the world position that far out from the hip
##along the leg's local x, where the foot rests when idle
func rest_point(splay: float) -> Vector3: return to_global(Vector3(reach * splay, 0.0, 0.0))

##takes a world position and puts the foot there immediately, ending any step
func plant(point: Vector3) -> void:
	foot = point
	_t = 1.0

##starts a step from the current foot position to point, taking duration seconds and arcing by lift.
##a duration of 0 or less plants the foot at point instead
func step_to(point: Vector3, duration: float, lift: Vector3) -> void:
	if duration <= 0.0:
		plant(point)
		return
	_a = foot
	_b = point
	_d = duration
	_l = lift
	_t = 0.0

##advances any step, and moves the IK target to the foot if it exists
func tick(delta: float) -> void:
	if stepping:
		_t = minf(_t + delta / _d, 1.0) #increments the time by the percentage to complete the step, prevent it from going past 1
		foot = (_a.lerp(_b, _t) #horizontal travel that moves from start to end at the ratio it should be at this specific time
			+ _l * sin(_t * PI)) #vertical travel that lifts the leg across a sine curve of lift height; * PI maps 0-1 to the first half of the curve
	if is_instance_valid(target): target.global_position = foot

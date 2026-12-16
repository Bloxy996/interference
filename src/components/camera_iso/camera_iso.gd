##an isometric camera with rotational and zoom smooting
class_name IsoCamera extends Node3D

#TODO: add scope thingy

@export var target: Node3D ##the node to follow
@export_range(0.0, 1.0, 0.001) var ratio: float = 0.1 ##how much distance or rotation is closed in 1 second for yaw, pitch, and zoom (camera size)
@export_group("Rotation")
@export_custom(PROPERTY_HINT_NONE, "suffix:deg") var initial_pitch: float = -45.0 ##the pitch to begin at
@export_custom(PROPERTY_HINT_NONE, "suffix:deg/s") var rotational_speed: float = 2.0 ##the speed to rotate the camera at
@export_group("Zoom")
@export_custom(PROPERTY_HINT_NONE, "suffix:m") var zoom_range: Vector2 = Vector2(8.0, 30.0) ##the minimum (x) and maximum (y) sizes the camera can be at
@export_custom(PROPERTY_HINT_NONE, "suffix:m/s") var zoom_speed: float = 0.5 ##the speed the camera's size changes at
@export_group("Offset")
@export_custom(PROPERTY_HINT_NONE, "suffix:m") var offset_max: float = 2.0 ##maximum distance the camera can offset from its base
@export_range(0.0, 1.0, 0.001) var offset_gain: float = 0.3 ##the percentage of distance to the target offset the camera goes towards
@export_range(0.0, 1.0, 0.001) var offset_ratio: float = 0.05 ##how much distance is closed in 1 second moving towards the offset

@onready var arm: SpringArm3D = $SpringArm3D ##spring arm of the camera, note that changing the camera's distance to the base doesnt do much sinze orthogonal camera's ignore perspective
@onready var cam: Camera3D = $SpringArm3D/Camera3D ##the camera to view the world

@onready var _trx: float = initial_pitch ##the target pitch rotation for the arm
@onready var _try: float = rotation.y ##the target yaw rotation for the base
@onready var _tcs: float = cam.size ##the target camera size for zooming

var _top: Vector3 ##the target offset position the arm goes to

func _init() -> void: top_level = true #so rotations dont get messed up with the object its following

func _process(delta: float) -> void:
	var w: float = Util.exp_lerp_weight(ratio, delta) #converts the ratio into a weight for lerping
	position = position.lerp(target.global_position, w)
	rotation.y = lerp_angle(rotation.y, _try, w) #lerp yaw and pitch
	arm.rotation.x = lerp_angle(arm.rotation.x, _trx, w)
	if _top.is_finite(): arm.position = arm.position.lerp( #lerp the arm to the offset if it's valid
		(to_local(_top) * offset_gain).limit_length(offset_max), #offset with gain and max applied
		Util.exp_lerp_weight(offset_ratio, delta)) #offset ratio converted into weight
	cam.size = lerpf(cam.size, _tcs, w) #lerp zoom

##sets the amount that the yaw is changing by (-1 is left and +1 is right)
func yaw_by(amt: float) -> void: _try += amt * deg_to_rad(rotational_speed)

##sets the amount that the zoom is changing by (-1 to zoom in and +1 to zoom out)
func zoom_by(amt: float) -> void: _tcs = clampf(_tcs + amt * zoom_speed, zoom_range.x, zoom_range.y)

##sets the offset that the camera's arm goes to
func set_offset(world_pos: Vector3) -> void: _top = world_pos

##converts a position on the viewport to a 3D global position on the camera's base's plane of existence
func screen_to_ground(screen_pos: Vector2) -> Vector3:
	#the plane is a infite flat surface at the camera base's altitude, an instesection is found from a raycast and this plane
	var hit: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(
		cam.project_ray_origin(screen_pos), #where the line starts on the viewport in 3D space from the pixel coordinates
		cam.project_ray_normal(screen_pos)) #direction the line travels, should be the same for all pixels
	return hit if hit != null else Vector3.INF #if it's not valid, make it infinte

##converts a position on the viewport to a 3D global position via a raycast from the camera into the world
func screen_to_world(screen_pos: Vector2, exclude: Array[RID] = []) -> Vector3:
	var from: Vector3 = cam.project_ray_origin(screen_pos)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + cam.project_ray_normal(screen_pos) * cam.far) #same ray as the plane version, just long enough to reach the world
	query.exclude = exclude #prevents the ray from hitting things it should not hit
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else screen_to_ground(screen_pos) #returns the hit, but if none, use the plane version

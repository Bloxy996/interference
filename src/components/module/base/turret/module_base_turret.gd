##rotates children nodes towards a target position
class_name TurretBaseModule extends BaseModule

@export_custom(PROPERTY_HINT_NONE, "suffix:deg/s") var speed: float = 360.0 ##how fast yaw and pitch rotate

@onready var yaw: Node3D = $yaw ##rotates pitch pivot on its yaw
@onready var pitch: Node3D = $yaw/pitch ##pitches the turret's module

#TODO rewrite target as a direction to aim at
var _target: Vector3 = Vector3.INF ##world position to aim at, infinite means no target

func _init() -> void: child_entered_tree.connect(_mount, CONNECT_DEFERRED) #children are mounted onto the turret

##sets the world position the turret aims at
func to(pos: Vector3) -> void: _target = pos

func _physics_process(delta: float) -> void:
	if _target.is_finite(): #infinte means no target is set
		var turn: float = deg_to_rad(speed) * delta #amount to turn per frame
		var dir: Vector3 = to_local(_target) - yaw.position #direction from the pivot, in the turret's own space so body tilt is accounted for
		#atan2(x, y) is the angle you'd rotate to (x, y) from the +x axis (negative because forward is -z)
		yaw.rotation.y = rotate_toward(yaw.rotation.y, atan2(-dir.x, -dir.z), turn)
		#pitch is relative to the yaw node, so only flat distance to the target and height matter
		pitch.rotation.x = rotate_toward(pitch.rotation.x, atan2(dir.y, Vector2(dir.x, dir.z).length()), turn)

##puts a node onto the pitch pivot so it rotates with the turret
func _mount(node: Node3D) -> void:
	if node != yaw: 
		node.reparent(pitch)
		node.global_position = pitch.global_position

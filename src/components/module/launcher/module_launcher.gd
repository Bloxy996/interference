##spawns projectiles and fires them out at a set speed
class_name LauncherModule extends Module

#TODO delete projectiles after a certain time, handled here

@export var projectile: PackedScene ##the RigidBody3D being fired
@export_custom(PROPERTY_HINT_NONE, "suffix:m") var launch_position: Vector3 ##position relative to the module to create the projectile at
@export_custom(PROPERTY_HINT_NONE, "suffix:m/s^2") var launch_speed: float ##acceleration to apply to the projectile when created
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var delay: float ##delay inbetween projectiles being launched
@export_group("Heat", "heat_")
@export var heat_increment: float = 0.005 ##how much the module's heat increases when a projectile is launched
@export var heat_threshold: float = 0.9 ##maximum value of the module's heat for it to fire projectiles

var _time: float = 0.0 ##tracks the time between `launch()` running in seconds

func _process(delta: float) -> void:
	if _time > 0.0: _time -= delta #decrements time so its like a timer

func launch() -> void:
	_heat += heat_increment
	if can_launch(): #if the module can launch a projectile,
		_time = delay #restart the timer
		var inst: RigidBody3D = projectile.instantiate() #create the projectile and add it to the root
		get_tree().root.add_child(inst)
		inst.global_position = to_global(launch_position) #math the launch position and rotation of the launcher
		inst.global_rotation = global_rotation
		var lf: Vector3 = -inst.global_transform.basis.z * inst.mass * launch_speed #convert launch speed into an acceleration away from the launcher
		inst.apply_central_force(lf) #launch the projectile, and also push the bot the module is on backwards too for recoil
		_root.apply_force(-lf, _root.to_local(inst.global_position))

##true if a projectile can be launched
func can_launch() -> bool: return _time <= 0.0 and _heat < heat_threshold

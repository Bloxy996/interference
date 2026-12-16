#TODO: big docs explaining what each class does will be written up here for each
##general utility functions to use
class_name Util extends Object

#NOTE: this math was pulled from another project, INERTIA
##returns a weight to pass into lerp, with the ratio representing how much of the gap is closed in 1 second
static func exp_lerp_weight(ratio: float, delta: float) -> float: 
	var tps: float = ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60.0)
	return 1.0 - pow(1.0 - ratio, delta * tps)

##family of modules that move or rotate other modules
@abstract class_name BaseModule extends Module

##move the module in a direction
func move(dir: Vector3) -> void: to(global_position + dir)

##move the module to a position
func to(pos: Vector3) -> void: move(pos - global_position)

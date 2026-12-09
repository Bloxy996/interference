##module that allows 4DOF movement across any surface
class_name WalkBase extends RigidBody3D

#TODO should probaly be put in util.physics or something / always oppisote of gravity vector from project settings
const WORLD_UP: Vector3 = Vector3.UP ##the up vector of the game world

@export_custom(PROPERTY_HINT_NONE, "suffix:m/s") var speed: float = 100.0 ##the speed to move at
@export_group("Stabalizer")
@export var stabilize_strength: float = 10.0 ##amount to rotate the body to stabalize
@export var stabilize_damping: float = 2.0 ##damping to slow down stabalization

var _normal: Vector3 ##the vector pointing out of the floor the body is currently on; is the closest to the body's up
var _colliding: bool ##if the body is touching a collision shape

func _process(_delta: float) -> void:
	surface_move(Input.get_vector("left", "right", "forward", "back")) #NOTE for testing

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var local_up: Vector3 = global_transform.basis.y
	if state.get_contact_count() > 0: #if in contact,
		_normal = state.get_contact_local_normal(0) #get's the first normal
		var best_align: float = local_up.dot(_normal) #gets the best alignment from that normal to the up
		for i: int in range(0, state.get_contact_count()): #iterates through each normal
			if i > 0: #skip the first one since we already did it
				var current_normal: Vector3 = state.get_contact_local_normal(i)
				var current_align: float = local_up.dot(current_normal) #gets the alignment to the local up (if it's larger, it's closer)
				if current_align > best_align: #if larger than the best ones, set the best ones to the current one
					best_align = current_align
					_normal = current_normal
	else: _normal = WORLD_UP #if not in contact, it becomes the world up
	_colliding = state.get_contact_count() > 0 #is colliding if in contact with something
	if _colliding: apply_torque( #stablization only happens when on a surface
		(local_up.cross(_normal) * stabilize_strength - #proportioal gain torwards the normal of the surface
		state.angular_velocity.slide(local_up) * stabilize_damping) #damping that is calculated only in relation to the local up's angular velocity
		 * state.step * mass) #multiply by delta and mass to convert acceleration -> torque

##move the body using a direction across a surface
func surface_move(direction: Vector2) -> void: 
	if _colliding: apply_central_force( #movement only when on a surface... because it's surface movement
		(global_transform.basis.x * direction.x + global_transform.basis.z * direction.y) #get the direction of movement local to the body
		.slide(_normal).normalized() * mass * speed) #project that movement onto the surface the body is on

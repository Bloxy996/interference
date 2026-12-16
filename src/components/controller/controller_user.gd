##allows the player to control a set of parts
class_name UserController extends Controller

@export_group("Input")
@export_subgroup("Isometric Camera", "iso_cam_")
@export var iso_cam_left: StringName = &"cam_left" ##input to rotate the isometric camera left
@export var iso_cam_right: StringName = &"cam_right" ##input to rotate the isometric camera right
@export var iso_cam_zoom_in: StringName = &"cam_in" ##input to zoom the isometric camera in
@export var iso_cam_zoom_out: StringName = &"cam_out" ##input to zoom the isometric camera out
@export_subgroup("Movement Base", "move_base_")
@export var move_base_left: StringName = &"left" ##input to move the walking base left
@export var move_base_right: StringName = &"right" ##input to move the walking base right
@export var move_base_forward: StringName = &"forward" ##input to move the walking base forward
@export var move_base_back: StringName = &"back" ##input to move the walking base back

@export_group("Parts")
@export var iso_cam: IsoCamera ##the camera thats part of the player's bot
@export var move_base: BaseModule ##the walking base of the player's bot
@export var turret_base: TurretBaseModule ##the turret base to rotate the weapons to the mouse position

func _physics_process(_delta: float) -> void:
	#these all just use the input to control the isometric camera
	iso_cam.yaw_by(Input.get_axis(iso_cam_right, iso_cam_left))
	iso_cam.zoom_by(Input.get_axis(iso_cam_zoom_in, iso_cam_zoom_out))
	iso_cam.set_offset(iso_cam.screen_to_ground(iso_cam.get_viewport().get_mouse_position()))
	#rotate the movement input to the direction of the camera
	#NOTE: this does not work for 90deg and steeper surfaces
	var input: Vector2 = Input.get_vector(move_base_left, move_base_right, move_base_forward, move_base_back)
	var basis: Basis = iso_cam.global_basis
	move_base.move(basis.x * input.x + basis.z * input.y)
	#rotates the turret to the mouse's position, and prevents the position from being on the user's bot
	turret_base.to(iso_cam.screen_to_world(iso_cam.get_viewport().get_mouse_position(), [move_base.get_rid()]))

##allows the player to control a set of parts
class_name UserController extends Controller

@export_group("Input")
@export_subgroup("Isometric Camera", "iso_cam_")
@export var iso_cam_left: StringName = &"cam_left" ##input to rotate the isometric camera left
@export var iso_cam_right: StringName = &"cam_right" ##input to rotate the isometric camera right
@export var iso_cam_zoom_in: StringName = &"cam_in" ##input to zoom the isometric camera in
@export var iso_cam_zoom_out: StringName = &"cam_out" ##input to zoom the isometric camera out
@export_subgroup("Walking Base", "walk_base_")
@export var walk_base_left: StringName = &"left" ##input to move the walking base left
@export var walk_base_right: StringName = &"right" ##input to move the walking base right
@export var walk_base_forward: StringName = &"forward" ##input to move the walking base forward
@export var walk_base_back: StringName = &"back" ##input to move the walking base back

@export_group("Parts")
@export var iso_cam: IsoCamera ##the camera thats part of the player's bot
@export var walk_base: WalkBase ##the walking base of the player's bot

func _process(_delta: float) -> void:
	#these all just use the input to control the isometric camera and walking base
	iso_cam.yaw_by(Input.get_axis(iso_cam_right, iso_cam_left))
	iso_cam.zoom_by(Input.get_axis(iso_cam_zoom_in, iso_cam_zoom_out))
	iso_cam.set_offset(iso_cam.screen_to_ground(iso_cam.get_viewport().get_mouse_position()))
	walk_base.surface_move(Input.get_vector(walk_base_left, walk_base_right, walk_base_forward, walk_base_back).rotated(-iso_cam.get_yaw()))

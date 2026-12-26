##allows the player to control a set of parts
class_name UserController extends Controller

#TODO add balistics calc implementation I made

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
@export_subgroup("Launcher")
@export var fire_projectile: StringName=  &"fire" ##input to fire projectiles from the users launcher

@export_group("Parts")
@export var iso_cam: IsoCamera ##the camera that's part of the player's setup
@export var input_hud: InputHUD
@export_group("Tags")
@export var move_tag: StringName = &"move_base" ##tag for the module that moves the bot
@export var aim_tag: StringName = &"turret_base" ##tag for the module that aims the firing module
@export var fire_tag: StringName = &"launcher" ##tag for the user's weapon

func _physics_process(_delta: float) -> void:
	var mouse: Vector2 = get_viewport().get_mouse_position()
	#yaw, zoom, and offset for the camera
	iso_cam.yaw_by(Input.get_axis(iso_cam_right, iso_cam_left))
	iso_cam.zoom_by(Input.get_axis(iso_cam_zoom_in, iso_cam_zoom_out))
	iso_cam.set_offset(iso_cam.screen_to_ground(mouse))
	#move the movement base relative to the direction of the camera
	var input: Vector2 = Input.get_vector(move_base_left, move_base_right, move_base_forward, move_base_back)
	var basis: Basis = iso_cam.global_basis #NOTE does not work for 90deg and steeper surfaces
	var move_dir: Vector3 = basis.x * input.x + basis.z * input.y
	#position to aim the turret torwards, to the position of the mouse, excluding the bots collision
	var aim_pos: Vector3 = iso_cam.screen_to_world(mouse, Module.find_root(self).get_family_rids())
	#apply and run all of the stuff onto the modules
	each(BaseModule, [move_tag], func(m: BaseModule) -> void: m.move( #project the direction onto the surface the bot is on so movement on vertical planes still works
		(m as WalkBaseModule).to_surface(move_dir, basis.x) if m is WalkBaseModule else move_dir))
	each(BaseModule, [aim_tag], func(m: BaseModule) -> void: m.to(aim_pos))
	if Input.is_action_pressed(fire_projectile):
		each(LauncherModule, [fire_tag], func(m: LauncherModule) -> void: m.launch())
	_update_hints()

##updates the input hints on the InputHUD to what the player is avaliable to do
func _update_hints() -> void:
	input_hud.begin() #begin a new list of hints
	if first(BaseModule, [move_tag]): input_hud.hint([move_base_forward, move_base_left, move_base_back, move_base_right], "move") #add movement
	var launcher: LauncherModule = first(LauncherModule, [fire_tag]) as LauncherModule
	if launcher: input_hud.hint([fire_projectile], "fire", launcher.can_launch()) #add shooting, disables when the launcher cannot shoot
	input_hud.hint([iso_cam_left, iso_cam_right], "rotate camera") #add camera controls
	input_hud.hint([iso_cam_zoom_in, iso_cam_zoom_out], "zoom camera")
	input_hud.end() #finish the list

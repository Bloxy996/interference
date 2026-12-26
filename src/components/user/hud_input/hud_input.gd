##displays inputs a user can take
class_name InputHUD extends VBoxContainer

@export var icon_size: Vector2 = Vector2(32, 32) ##the size the input icons are
@export_range(0.0, 1.0, 0.01) var disabled_alpha: float = 0.4 ##alpha color value for disabled input rows (1.0 - fully visible, 0.0 - fully transparent)

var _used: int = 0 ##rows written on the current frame, for reusing HBoxContainers

func begin() -> void: _used = 0 ##resets the rows written

##adds a new row using the input icon, text, and transparency if enabled or not
func hint(actions: Array[StringName], text: String, enabled: bool = true) -> void:
	if _used == get_child_count(): _add_row() #a new row is added if there are not enough
	var row: HBoxContainer = get_child(_used) as HBoxContainer #gets the current row
	_used += 1 #increments so the next call to hint gets the next row
	row.visible = true #shows the row and changes its transparency based on if the input is enabled or not
	row.modulate.a = 1.0 if enabled else 0.4
	#get the icon and label for the row
	var icons: HBoxContainer = row.get_child(0) as HBoxContainer
	var label: Label = row.get_child(1) as Label
	var shown: int = 0 #action icons shown for the current row, for reusing Texture2Ds
	for action: StringName in actions: #for each action,
		#gets the icon for the first key bound to the action
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		if events.is_empty(): continue
		var icon: Texture2D = InputIcons.get_icon(events[0], InputIcons.Style.OUTLINE)
		if shown == icons.get_child_count(): icons.add_child(_new_icon()) #add a new icon if there arent enough existing ones in the row
		#get the TextureRect for the current icon and set it for the current icon, then increment shown so the next iteration gets the next rect
		var rect: TextureRect = icons.get_child(shown) as TextureRect
		rect.texture = icon
		rect.visible = true
		shown += 1
	for i: int in range(shown, icons.get_child_count()): (icons.get_child(i) as TextureRect).visible = false #icons that were not used for the row are hiden
	label.text = text #update the label text

##hides any rows that were not used
func end() -> void:
	for i: int in range(_used, get_child_count()): (get_child(i) as Control).visible = false

##creates a row for a new input and adds it to the container
func _add_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(HBoxContainer.new()) #child 0 holds the icons
	row.add_child(Label.new()) #child 1 is the label for the input
	add_child(row)

##creates an icon for a specific mouse button or key and returns it
func _new_icon() -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.custom_minimum_size = icon_size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return rect

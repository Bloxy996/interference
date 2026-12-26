##a part that can be mounted on another module's body, and become its own body when detached
@abstract class_name Module extends RigidBody3D

#TODO next I want to handle connections cleanly (mounting ports, possibly?)

@export var tags: Array[StringName] ##identification used for `Controller`s
@export var heat_cooldown: float = 0.1 ##how much the heat goes down per second

var _host: Module ##the module this one is mounted onto
var _root: Module ##top module above this one, the only simulated body in its family

var _mounted: Array[Module] ##modules currently mounted on this one
var _proxies: Dictionary[CollisionShape3D, CollisionShape3D] ##shape on the module -> shape on the root for actual collsions

var _heat: float = 0.0: ##how hot the module is; at 1.0, the module is unusable
	set(v): _heat = clampf(v, 0.0, 1.0) #keeps it within 0-1

func _init() -> void: 
	freeze_mode = FREEZE_MODE_KINEMATIC #all modules begin not being able to move

func _enter_tree() -> void:
	if not get_tree().physics_frame.is_connected(_decrement_heat): get_tree().physics_frame.connect(_decrement_heat) #decrements heat per physics frame
	var host: Module = _find_host() #find the parent module
	freeze = host != null #nothing above it means it's the root module
	if host: mount.call_deferred(host) #mount onto the parent module

func _exit_tree() -> void: _release() #make the parent module forget this one when it leaves

##puts a module onto a host module
func mount(host: Module) -> void:
	if _host: return #a mounted module cant be mounted again because it is already mounted...
	_host = host #give it a new host
	_root = find_root(self) #gets the root
	host._mounted.append(self) #let the host know that this module is mounted onto it
	host._add_mass(mass) #add this module's mass onto the host
	add_collision_exception_with(_root) #so the carried module can't shove its own root
	#NOTE this assumes that Shape3Ds are not switched out OR CollisionShape3Ds are added/removed durring runtime w/o remounting
	for child: Node in get_children():
		if child is CollisionShape3D: #get all the collision shapes
			var source: CollisionShape3D = child
			var proxy: CollisionShape3D = CollisionShape3D.new() #make a collision shape that's just an exact replica
			proxy.shape = source.shape
			_root.add_child(proxy) #give the replica to the root
			proxy.global_transform = (child as CollisionShape3D).global_transform
			_proxies[source] = proxy #record the proxy
	if not _proxies.is_empty() and not get_tree().physics_frame.is_connected(_sync_proxies):
		get_tree().physics_frame.connect(_sync_proxies) #connects the sync function when there are proxies to sync on every frame

##takes a module off of a host and reparents it to level (if null, reparents to the scene root)
func detach(level: Node = null) -> void:
	if not _host: return #if there is no host, this doesnt need to run since there's nothing much to change
	var root: Module = find_root(self) #save the root here because it's going to dissapear soon
	var offset: Vector3 = global_position - root.global_position #record the offset from the root because that'll also disspaear soon
	reparent(level if level else get_tree().current_scene) #reparent to level or scene root, enter/exit tree will handle resetting stuff
	#match the linear and angular velocities the module was last at (some angular of the root is converted into linear on offset vector, think of throwing a ball)
	linear_velocity = root.linear_velocity + root.angular_velocity.cross(offset)
	angular_velocity = root.angular_velocity

##removes a module, dehatching any modules connected to it
func destroy() -> void:
	for module: Module in _mounted.duplicate(): module.detach()
	queue_free()

##releases a module from its host, clearing anything the host knew about it
func _release() -> void:
	if is_instance_valid(_host): #if there is a host, unmount, remove mass
		_host._mounted.erase(self)
		_host._add_mass(-mass)
	if is_instance_valid(_root): remove_collision_exception_with(_root) #remove collision exceptions from the root
	#remove proxy shapes since they're a part of the root, not this module
	for proxy: CollisionShape3D in _proxies.values():
		if is_instance_valid(proxy): proxy.queue_free()
	_proxies.clear()
	#clear the host and root since it has none now
	_host = null
	_root = null

##updates the proxy collision shapes to the transforms of their respective sources
func _sync_proxies() -> void:
	var rttrans: Transform3D = _root.global_transform.affine_inverse() #transform of the root (inverse so it can be directly used for calculations)
	for source: CollisionShape3D in _proxies: #for each source
		var reltrans: Transform3D = rttrans * source.global_transform #the transform relative to the root
		var proxy: CollisionShape3D = _proxies[source] #the proxy of the source
		if not proxy.transform.is_equal_approx(reltrans): proxy.transform = reltrans #if their relative transformations to the root are different, upate the proxys one

##returns the nearest parent that is a Module
func _find_host() -> Module:
	var node: Node = get_parent()
	while node:
		if node is Module: return node
		node = node.get_parent()
	return null

##returns the Module parent that doesnt have a host; this one is unfrozen
static func find_root(begin: Node) -> Module:
	var root: Module = null
	var node: Node = begin.get_parent()
	while node:
		if node is Module: root = node
		node = node.get_parent()
	return root

##changes the mass by delta as well as the hosts mass
func _add_mass(delta: float) -> void:
	mass += delta
	if _host: _host._add_mass(delta)

##all the modules mounted onto this one (recursive)
func get_family() -> Array[Module]:
	var modules: Array[Module] = [self]
	for m: Module in _mounted: modules.append_array(m.get_family())
	return modules

##RIDs of this module and everything mounted on it
func get_family_rids() -> Array[RID]:
	var rids: Array[RID] = [] #temp array made so that the returned type is actually `Array[RID]`
	rids.assign(get_family().map(func(module: Module) -> RID: return module.get_rid()))
	return rids

##decreases the heat of the module by its cooldown per second; run this once per physics frame
func _decrement_heat() -> void:
	if _heat > 0.0: _heat -= heat_cooldown * get_physics_process_delta_time()

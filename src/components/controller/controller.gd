##a node that runs functions on parts based on defined behaviors
@abstract class_name Controller extends Node

#TODO make this a module, I dont really want to have a seperate `bot` container holding all of the modules for a nonspatial node to stay connected to all the modules
#NOTE in future revisions consider a different approach to input/behavior, but for this project its alright

##runs a callable on all of a bot's modules that have the required tags and are of a specific type
func each(type: Variant, tags: Array[StringName], callable: Callable) -> void:
	for m: Module in Module.find_root(self).get_family():
		if matches(m, type, tags): callable.call(m)

##the first module on the bot of the given type that has the required tags
func first(type: Variant, tags: Array[StringName] = []) -> Module:
	for m: Module in Module.find_root(self).get_family():
		if matches(m, type, tags): return m
	return null

##true if the module is of the given type and has all the given tags
static func matches(module: Module, type: Variant, tags: Array[StringName]) -> bool:
	if not is_instance_of(module, type): return false
	for tag: StringName in tags:
		if not module.tags.has(tag): return false
	return true

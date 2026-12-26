##module that moves the bot in any direction across any surface
class_name WalkBaseModule extends BaseModule

#TODO more lin/rot damp when on surface vs air

const PROBE_COUNT: int = 48 ##rays used to find surfaces; more gives a smoother normal but costs more
const PROBE_REACH: float = 2.2 ##multiplier of lift for probe length; larger feels surfaces from farther away
const NORMAL_RATIO: float = 0.28 ##fraction of the gap to the surface normal closed per tick; larger is snappier, smaller is smoother
const SPRING: float = 25.0 ##suspension frequency in radians per second; larger is stiffer
const DAMPING: float = 35.0 ##suspension damping per second; larger bobs less
const LEASH: float = 1.5 ##multiplier of leg reach at which a foot steps without waiting; larger lets feet trail farther
const SWING: float = 1.6 ##multiplier of step length over speed for step time; larger swings more slowly
const SWING_RANGE: Vector2 = Vector2(0.05, 0.3) ##step time range in seconds (x = min (larger slows the fastest steps), y = max (larger allows lazier steps))
const STEP_LIFT: float = 0.5 ##multiplier of the lag distance for step height; larger lifts feet higher
const AHEAD_BIAS: float = 100.0 ##extra weight for surfaces being moved into; larger starts climbing sooner

@export_custom(PROPERTY_HINT_NONE, "suffix:m/s") var speed: float = 10.0 ##top speed across the surface
@export_custom(PROPERTY_HINT_NONE, "suffix:m/s²") var accel: float = 40.0 ##limit on how fast the body changes velocity
@export_range(0.05, 3.0, 0.01, "or_greater", "suffix:m") var lift: float = 0.7 ##distance the body holds itself from the surface
@export_group("Stabalizer")
@export_custom(PROPERTY_HINT_NONE, "suffix:1/s²") var stabilize_strength: float = 150.0 ##how hard the body turns to match the surface
@export_group("Inverse Kinematics")
#NOTE only 4 works right now, but hopefully I'll be able to make it handle more in the future
@export var legs: Array[Leg] ##legs stepped by this module; 0 and 1 are opposite corners, and so are 2 and 3
@export_range(0.0, 1.0) var splay: float = 0.6 ##multiplier of leg reach for how far out feet rest
@export_range(0.0, 1.0) var stride: float = 0.6 ##multiplier of leg reach for how far a foot travels per step

var _n: Vector3 = Vector3.UP ##surface normal the body treats as up
var _g: bool ##whether a surface is close enough to hold on to
var _m: Vector3 ##direction along the surface that move() last asked for
var _q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new() ##query reused by every ray

func _init() -> void:
	super()
	#NOTE feels like a cheat but oh well; friction made it drag and wedge in corners
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.0

func _physics_process(delta: float) -> void:
	_q.collision_mask = collision_mask #update collision mask and exclude modules in the family from being detected
	_q.exclude = get_family_rids()
	#casts from one point to another, returning the hit data
	var r: Callable = func(from: Vector3, _to: Vector3) -> Dictionary:
		_q.from = from
		_q.to = _to
		return get_world_3d().direct_space_state.intersect_ray(_q)

	#feel for surfaces all around, then average their normals, weighted so that
	#the ones that matter most pull hardest. l is the probe length in meters
	var l: float = lift * PROBE_REACH
	var s: Vector3 = Vector3.ZERO #weighted sum of surface normals
	var h: float = l #distance to the nearest surface that counts
	#spread points evenly over a fibonacci sphere around the bot. think of pointing up, then slowly
	# rotating pitch down while rotating on yaw and placing points around until there is a sphere of them
	for i: int in PROBE_COUNT:
		#step the height y evenly from 1 down to -1. equal slices of height have equal area on a sphere
		# and +0.5 centers the point in its little slice
		var y: float = 1.0 - (i + 0.5) * 2.0 / PROBE_COUNT
		#on a unit sphere x^2 + y^2 + z^2 = 1 a circle at height y has radius sqrt(1-y^2).
		# x and z (translated to (x, y) in w) are axises for its plane, and rotating by 
		# golden angle prevents points from ever lining up
		var w: Vector2 = Vector2.from_angle(i * 2.39996) * sqrt(1.0 - y * y) #TODO make golden angle calculated constant in util
		#do a raycast from the bots origin to the sphere point at length l
		var c: Dictionary = r.call(global_position, global_position + Vector3(w.x, y, w.y) * l)
		if c.is_empty(): continue #dont do anything for this point if it hit nothing
		var cpos: Vector3 = c.position #make the ray's hit position a typed vector3
		var x: float = global_position.distance_to(cpos) #calculate the distance to the hit
		var q: float = 1.0 - x / l #nearness (1 = module's origin, 0 = at the tip of the raycast probe)
		var nm: Vector3 = c.normal #the normal as a typed vector3 (prevents unsafe argument0 warnings)
		var k: float = (q * q * #squaring q makes closer ones matter more than farther ones (this was to force the bot to really want to rotate onto nearby surfaces)
			(1.0 + nm.dot(_n)) * #results in two for the current floor, 1 for a relative 90deg wall, and 0 for a 180deg oppisote surface
			(1.0 + AHEAD_BIAS * maxf(-nm.dot(_m), 0.0))) #how head on the bot is approaching the normal; max makes it ignore surfaces it's going away from
		s += nm * k #throw this number into the weighted sum
		if k > 0.0: h = minf(h, x) #if counted into the sum, make the distance from earlier, x, h if it's smaller
	_g = s != Vector3.ZERO #there's a surface if there's a hit!
	if _g: #and if there's a surface,
		var p: Vector3 = _n #last normal before changing it
		#moves the current normal torwards the surface normal calculated earlier by the ratio
		_n = _n.lerp(s.normalized(), Util.exp_lerp_weight(NORMAL_RATIO, delta)).normalized()
		#rotates the current velocity along the normal (from old p to new _n). this is so momentum is carried around corners
		linear_velocity = Quaternion(p, _n) * linear_velocity
		#NOTE this is an objectivley better way to do springs than raw strength/damping (if I used critical damping it would probaly be even better)
		apply_central_force(mass * #turns acceleration into a force and applies it for the suspension
			(_n * #directs the force away from the surface the bot is on
			(SPRING * SPRING * (lift - h) #height error (+ means its under the lift goal and - means its too high) which is then turned into acceleration (spring is squared so units match)
			 - DAMPING * linear_velocity.dot(_n) #damping reduces the acceleration by the speed that the bot is moving away from the surface (- is approaching)
			) - get_gravity())) #cancels gravity since the - makes the force apply against it
	else: _n = Vector3.UP #no surface, so turn upright TODO turn all `Vector3.UP` back into WORLD_UP so its configurable
	if not freeze: #if active, use another spring to keep the bot upright
		apply_torque(get_inverse_inertia_tensor().inverse() * #converts acceleration into torque-- inertia is used instead of mass because it's rotation
			(global_basis.y.cross(_n) * stabilize_strength #crossing the body's up with the ground normal gives an axis to rotate on (0 when aligned, and 1 at 90deg off)
			 - angular_velocity * 2.0 * sqrt(stabilize_strength))) #damp by angular velocity, used the spring's strength to calculate critical damping instead of another constant
	for i: int in legs.size(): #handles stepping for each of the legs
		var j: Leg = legs[i] #gets the leg to use
		if not is_instance_valid(j): continue #if not a valid leg, dont use it
		var f: float = j.reach * stride #how far a foot may trail its ideal spot before stepping, in meters
		var rp: Vector3 = j.rest_point(splay) #the leg's rest point (out on the legs local +x axis)
		var u: Vector3 = rp - _n * lift #where the foot would ideally be right now
		#legs 0,1 and 2,3 are the diagonal pairs. a leg waits while the other pair is in the air
		var o: int = 2 if i < 2 else 0 #first leg of the other diagonal
		if not _g: j.plant(u) #if the bot is in the air, just follow the body
		elif (not j.stepping #if the foot is planted,
				and (j.foot.distance_to(j.global_position) > j.reach * LEASH #the distance the foot is from the leg's origin is too far (emergency situations)
				or j.foot.distance_to(u) > f #OR, the foot is too far away from the ideal spot
				#NOTE array must be in order [back left, front right, back right, front left] or shifted for this to work
				and not legs.slice(o, o + 2).any( #and neither leg of the other pair is moving (alternate diagonal walk)
					func(g: Leg) -> bool: return is_instance_valid(g) and g.stepping))):
			#the time it takes to step, calculated via distance to target over speed, so going faster makes the legs move faster.
			# 0.001 only prevents dividing by zero when standing still, and SWING_RANGE clamps the time to prevent any extremes
			var t: float = clampf(f * SWING / maxf(linear_velocity.length(), 0.001), SWING_RANGE.x, SWING_RANGE.y)
			var a: Vector3 = rp + linear_velocity * t + _m * f #aim point; how far the body travels durring the step + a bit more in the input direction so the leg steps ahead of rest so it looks belivable
			var b: Vector3 = _n * l #offset for searching down along the normal
			var e: Vector3 = a - _n * lift #fallback foothold if every ray misses
			#NOTE added `as Array[Vector3]` for type saftey, it looks a bit weird I know
			#fires 3 rays in this priority order: check for a wall in the way, ground below the aim point, and a ledge coming from underneath.
			# think of a right triangle coming off of the foot that points towards the desired direction and downwards from the surface normal.
			# this was implemented really just to allow walking over ledges, but also walking up onto walls too, as it simulates a leg reaching out then drawing back in.
			for v: Array[Vector3] in [[global_position, a] as Array[Vector3], [a, a - b] as Array[Vector3], [a - b, global_position - b] as Array[Vector3]]:
				var c: Dictionary = r.call(v[0], v[1]) #cast the ray
				if not c.is_empty(): #if there's a hit, update the foothold to that position and dont do the other checks
					e = c.position
					break
			j.step_to( #step the leg to the foothold
				j.global_position.move_toward(e, j.reach * LEASH), #starts at the hip and goes torwards the foothold by the reach times the leash
				t, #the time it takes is the... duration
				_n * f * STEP_LIFT) #where the foot should lift to is up the normal, by the error amount, and with an added multiplier
		j.tick(delta) #tick advances the inverse kinematics on the leg each frame

##takes a flat direction and a right vector, and returns the matching direction
##on the current surface. on a ceiling, returns dir unchanged if right has no length
func to_surface(dir: Vector3, right: Vector3) -> Vector3:
	#the quaternion is the shortest rotation from world up to _n, applied to the input.
	#near a ceiling that rotation's axis is nearly undefined and swings wildly, so instead
	#turn a half circle around the camera's right axis, which keeps the controls steady
	return (Quaternion(Vector3.UP, _n) * dir) if _n.y >= -0.9 else (dir if right.is_zero_approx() else Quaternion(right.normalized(), PI) * dir)

#NOTE if _m is 0, the module will "brake," slowing it down since 0 is still a desired direction
##takes a world space direction and pushes the body that way along its surface if on a surface
func move(dir: Vector3) -> void:
	_m = dir.slide(_n).normalized() #slide removes the part of dir pointing into or out of the surface
	if _g: apply_central_force(mass * #if on a surface, move the body (mass converts acceleration into force)
		((_m * speed - linear_velocity.slide(_n)) #desired velocity on the movement direction, and subtracting the current velocity results in the desired change
		 / get_physics_process_delta_time() #convert into acceleration needed for 1 tick
		).limit_length(accel)) #prevent the acceleration from going past the module's limit

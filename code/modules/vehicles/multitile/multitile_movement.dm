/*
	Original movement code was done by Atebite, however due to problems vehicle handling problems I had to simplify it a bit.
	It had actual momentum, rolling thanks to momentum and so on. We had to cut out any rolling, cause it made vehicle controls
	pretty inconvenient even without lags. The reason why it wasn't removed entirely is because I want vehicles to keep the ability
	to achieve top speed, to be able to move actually FAST in long-range travel on big maps, but not have sonic speed during engagements.
	- Jeser

	original description:
		Vehicles have momentum, which makes the movement code a bit complex.
		To avoid race conditions between user inputs and timers for rolling movement,
		the movement logic is split into 3 parts:

		- Pre-movement, which determines what movement inputs will be considered
		- Movement, which executes the movement input chosen by the pre-movement proc
		- Post-movement, which determines if the movement cycle should automatically be repeated

		If the vehicle isn't moving (<= 1 momentum, either direction), the user input is buffered and immediately
		chosen and executed. This means that users can move single tiles without having the vehicle begin rolling.

		When the vehicle gains more than 1 momentum, rolling kicks in via a timer that calls the movement procs immediately
		when the movement delay ends. User inputs are still buffered, but the input itself won't cause any movement to occur.
		If no user input was buffered before this next movement, the vehicle is moved according to its momentum. If there IS
		buffered user input, the movement code will use the buffered input. Inputs can only be buffered 1ds ahead of the next move.

		Any questions? Ask Atebite
*/

/obj/vehicle/multitile/Moved(atom/oldloc, direction, Forced = FALSE)
	. = ..()
	var/was_in_dropship = istype(get_area(oldloc), /area/shuttle/multiz)
	var/is_in_dropship = istype(get_area(src), /area/shuttle/multiz)
	if(was_in_dropship == is_in_dropship)
		return
	update_viewers_dropship_roof()

/obj/vehicle/multitile/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	update_viewers_dropship_roof()

/obj/vehicle/multitile/proc/update_viewers_dropship_roof()
	for(var/mob/viewer as anything in get_passengers())
		if(viewer.client?.get_eye() == src)
			viewer.update_dropship_roof(src)

// Called when someone tries to move the vehicle
/obj/vehicle/multitile/relaymove(mob/user, direction)
	if(user != seats[VEHICLE_DRIVER])
		return

	// Won't even consider moves when the vehicle is broken
	if(health <= 0)
		return FALSE

	return pre_movement(direction)

// This determines what type of movement to execute
/obj/vehicle/multitile/proc/pre_movement(direction)
	if(world.time < next_move)
		return FALSE

	var/success = FALSE

	if(dir == turn(direction, 180) || dir == direction)
		var/old_dir = dir
		success = try_move(direction)
		// Keep dir when driving backwards
		setDir(old_dir)
	// Rotation/turning
	else
		success = try_rotate(turning_angle(dir, direction))
		if(move_on_turn)
			try_move(direction)

	return success

// Attempts to execute the given movement input
/obj/vehicle/multitile/proc/try_move(direction, force=FALSE)
	var/turf/new_loc = get_step(src, direction)
	var/obj/structure/stairs/multiz/ramp
	for(var/obj/structure/stairs/multiz/stairs in bounds(src))
		if(stairs.not_ramp)
			if(!istype(SSticker.mode, /datum/game_mode/bug_hunt))
				continue
			// The front of a 3x3 APC reaches the other floor one step before its center.
			if(stairs.loc != loc && stairs.loc != new_loc)
				continue
		ramp = stairs
		break

	if(ramp && new_loc)
		new_loc = get_ramp_turf(new_loc, ramp)
	if(!new_loc || !can_move(direction, new_loc, ramp))
		return FALSE

	if(!force)
		var/should_move = update_momentum(direction)
		update_next_move()

		if(!should_move)
			return FALSE

	var/turf/old_turf = get_turf(src)
	forceMove(new_loc)

	var/turf/current_loc = get_turf(src)
	for(var/obj/item/hardpoint/H in hardpoints)
		H.on_move(old_turf, current_loc, direction)

	if(movement_sound && world.time > move_next_sound_play)
		playsound(src, movement_sound, vol = 20, sound_range = 30)
		move_next_sound_play = world.time + 10

	last_move_dir = direction

	if(force && (health <= 0)) // Broken and forced movement (currently only xenos)
		interior.drop_human_bodies(old_turf)

	return TRUE

// Rotates the vehicle by deg degrees if possible
/obj/vehicle/multitile/proc/try_rotate(deg)
	if(!can_rotate(deg))
		return FALSE

	move_momentum = move_momentum * move_turn_momentum_loss_factor
	if(abs(move_momentum) < 0.5)
		if(move_momentum < 0)
			move_momentum = -0.5
		else
			move_momentum = 0.5
	update_next_move()

	rotate_hardpoints(deg)
	rotate_entrances(deg)
	rotate_bounds(deg)
	setDir(turn(dir, deg), TRUE)

	last_move_dir = dir

	if(movement_sound && world.time > move_next_sound_play)
		playsound(src, movement_sound, vol = 20, sound_range = 30)
		move_next_sound_play = world.time + 10

	update_icon()

	return TRUE

/obj/vehicle/multitile/setDir(newdir, real_rotate = FALSE)
	if(!real_rotate)
		return
	. = ..()

// Increases/decreases the vehicle's momentum according to whether or not the user is steppin' on the gas or not
/obj/vehicle/multitile/proc/update_momentum(direction)
	// If we've stood still for long enough we go back to 0 momentum
	if(world.time > next_move + move_delay*move_momentum_build_factor)
		move_momentum = 0

	if(direction == dir)
		move_momentum = min(move_momentum + 1, move_max_momentum)
	else
		move_momentum = max(move_momentum - 1, -move_max_momentum)

	// Attempt to move in the opposite direction to our momentum
	if(direction == dir && move_momentum < 0 || direction != dir && move_momentum > 0)
		// Brakes or something
		move_momentum = 0
		return FALSE

	return TRUE

/obj/vehicle/multitile/proc/update_next_move()
	// 1/((m/M)*b) where m is momentum, M is max momentum and b is the build factor
	var/anti_build_factor = 1/((max(abs(move_momentum), 1)/move_max_momentum) * move_momentum_build_factor)

	next_move = world.time + move_delay * move_momentum_build_factor * anti_build_factor * misc_multipliers["move"]
	l_move_time = world.time


// This just checks if the vehicle can physically move in the given direction
/obj/vehicle/multitile/proc/can_move(direction, turf/new_loc, obj/structure/stairs/multiz/ramp)
	var/can_move = TRUE

	var/bound_x_tiles = bound_x / world.icon_size
	var/bound_y_tiles = bound_y / world.icon_size
	var/turf/min_turf = locate(x + bound_x_tiles, y + bound_y_tiles, z)

	var/bound_width_tiles = bound_width / world.icon_size
	var/bound_height_tiles = bound_height / world.icon_size
	var/list/old_turfs = CORNER_BLOCK(min_turf, bound_width_tiles, bound_height_tiles)
	if(ramp)
		for(var/index in 1 to length(old_turfs))
			old_turfs[index] = get_ramp_turf(old_turfs[index], ramp)

	min_turf = locate(new_loc.x + bound_x_tiles, new_loc.y + bound_y_tiles, new_loc.z)

	for(var/turf/T as anything in CORNER_BLOCK(min_turf, bound_width_tiles, bound_height_tiles))
		if(ramp)
			T = get_ramp_turf(T, ramp)
		// only check the turfs we're moving to
		if(T && (T in old_turfs))
			continue

		if(!T || !T.Enter(src, ramp ? get_step(T, REVERSE_DIR(direction)) : loc))
			can_move = FALSE

	// Crashed with something that stopped us
	if(!can_move)
		move_momentum = floor(move_momentum/2)
		update_next_move()
		interior_crash_effect()

	return can_move

/obj/vehicle/multitile/proc/get_ramp_turf(turf/target, obj/structure/stairs/multiz/ramp)
	var/turf/projected_turf = locate(target.x, target.y, ramp.z)
	var/ramp_direction = ramp.direction == UP ? ramp.dir : REVERSE_DIR(ramp.dir)
	if(!(get_dir(ramp, projected_turf) & ramp_direction))
		return projected_turf
	if(ramp.direction == UP)
		return SSmapping.get_turf_above(projected_turf)
	return SSmapping.get_turf_below(projected_turf)

/obj/vehicle/multitile/proc/can_rotate(deg)
	if(bound_width == bound_height)
		return TRUE
	//VHCLTODO: Add non-square checks here
	return FALSE

/obj/vehicle/multitile/proc/rotate_entrances(deg)
	entrances = rotate_origins(deg, entrances)

/obj/vehicle/multitile/proc/rotate_hardpoints(deg, update_icons = TRUE, list/specific_hardpoints = null)
	if(specific_hardpoints)
		for(var/obj/item/hardpoint/H in specific_hardpoints)
			H.rotate(deg)
		return

	for(var/obj/item/hardpoint/H in hardpoints)
		H.rotate(deg)

	if(update_icons)
		update_icon()

// Rotates a list of relative coordinates around the center of the vehicle
/obj/vehicle/multitile/proc/rotate_origins(deg, list/origins, list/specific_indexes)
	//apply entry coord rotations
	for(var/origin in origins)
		//Don't rotate restricted origin points, unless we're doing a restricted only rotation
		if(specific_indexes)
			var/restricted = TRUE
			for(var/specific_index in specific_indexes)
				if(specific_index == origin)
					restricted = FALSE
					break
			if(restricted)
				continue

		var/origin_coord = origins[origin]
		/*
		   The root of the vehicle isn't always in the true center of the vehicle,
		   so simply rotating around the root doesn't work.
		   Instead, we do a bit of a detour that ultimately makes our life much simpler.

		   The idea is to find the true center of the vehicle, given in coordinates with the lower left
		   corner of the vehicle as the origin. Then we find the coordinates of the origin in the same
		   coordinate system and rotate the origin around the true center.
		*/

		// Note that these coordinates aren't world coordinates.
		// They're coordinates in the coordinate system with the minimum (lower left) corner of the vehicle as its origin

		// Find the root of the vehicle relative to the lower left corner of the vehicle
		var/list/root_coords = list(-bound_x / world.icon_size, -bound_y / world.icon_size)
		// Find the true center of the vehicle relative to the lower left corner of the vehicle
		var/list/center_coords = list(bound_width / (2*world.icon_size), bound_height / (2*world.icon_size))
		// Find the coordinates of the origin relative to the lower left corner of the vehicle
		var/list/origin_coords_abs = list(origin_coord[1] + root_coords[1], origin_coord[2] + root_coords[2])

		// Apply an offset of 0.5 so the origin coordinates are given as the center of the origin tile
		// instead of the lower left vertex of the origin tile. This makes the rotation play nice.
		origin_coords_abs[1] = origin_coords_abs[1] + 0.5
		origin_coords_abs[2] = origin_coords_abs[2] + 0.5

		// Rotate the origin around the center
		var/list/new_origin = RotateAroundAxis(origin_coords_abs, center_coords, deg)

		// And make the origin relative to the root again
		new_origin[1] = round(new_origin[1] - root_coords[1] - 0.5, 1)
		new_origin[2] = round(new_origin[2] - root_coords[2] - 0.5, 1)

		origins[origin] = new_origin
	return origins

/obj/vehicle/multitile/proc/rotate_bounds(deg)
	//If the vehicle isn't a perfect square, rotate the bounds around
	if(bound_width != bound_height && (dir != turn(dir, (deg + 180)) && dir != turn(dir, deg)))
		var/bound_swapped = bound_width
		var/pixel_swapped = bound_x
		bound_width = bound_height
		bound_height = bound_swapped
		bound_x = bound_y
		bound_y = pixel_swapped

/obj/vehicle/multitile/proc/interior_crash_effect()
	if(!interior)
		return

	// Not enough momentum for anything serious
	if(abs(move_momentum) <= 1)
		return

	var/fling_distance = ceil(move_momentum/move_max_momentum) * 2
	var/turf/target = interior.get_middle_turf()

	for (var/x in 0 to fling_distance-1)
		// NOTE: We fling east/west because all interiors are front-facing east
		target = get_step(target, move_momentum > 0 ? EAST : WEST)
		if (!target)
			break

	var/list/bounds = interior.get_bound_turfs()
	for(var/turf/T as anything in block(bounds[1], bounds[2]))
		for(var/atom/movable/A in T)
			if(A.anchored)
				continue

			if(isliving(A))
				var/mob/living/M = A

				shake_camera(M, 2, ceil(move_momentum/move_max_momentum) * 1)
				if(!M.buckled)
					M.apply_effect(1, STUN)
					M.apply_effect(2, WEAKEN)

			// YOU'RE LIKE A CAR CRASH IN SLOW MOTION!
			// IT'S LIKE I'M WATCHIN' YA FLY THROUGH A WINDSHIELD!
			INVOKE_ASYNC(A, TYPE_PROC_REF(/atom/movable, throw_atom), target, fling_distance, SPEED_VERY_FAST, src, TRUE)

/obj/vehicle/multitile/proc/at_munition_interior_explosion_effect(explosion_strength = 75, explosion_falloff = 50, shrapnel = TRUE, shrapnel_count = 48, datum/cause_data/cause_data)
	if(!interior)
		return

	var/turf/centre = interior.get_middle_turf()

	var/turf/target = get_random_turf_in_range(centre, 2, 0)

	if(shrapnel)
		create_shrapnel(target, shrapnel_count, , ,/datum/ammo/bullet/shrapnel, cause_data)
		cell_explosion(target, explosion_strength, explosion_falloff, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, cause_data)
		return
	else
		cell_explosion(target, explosion_strength, explosion_falloff, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, cause_data)

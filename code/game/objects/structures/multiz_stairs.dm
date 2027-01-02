/obj/structure/stairs/multiz
	var/direction
	layer = OBJ_LAYER // Cannot be obstructed by weeds
	var/list/blockers = list()
	var/not_ramp = TRUE

/obj/structure/stairs/multiz/Initialize(mapload, stair_direction)
	. = ..()
	if(stair_direction)
		setDir(stair_direction)
	// COMSIG_MOVABLE_TURF_ENTERED to handle ChangeTurf
	RegisterSignal(src, COMSIG_MOVABLE_TURF_ENTERED, PROC_REF(register_with_turf))
	var/turf/stair_turf = get_turf(src)
	// Fixes NM insert stairs as they may be loaded after their turf has initialized
	if(!mapload || (stair_turf?.flags_atom & INITIALIZED))
		register_with_turf()
	if(not_ramp)
		for(var/turf/blocked_turf in range(1, src))
			blockers += WEAKREF(new /obj/effect/build_blocker(blocked_turf, src))
			blockers += WEAKREF(new /obj/structure/blocker/anti_cade(blocked_turf))
	else
		for(var/atom/movable/occupant as anything in stair_turf)
			on_stairs_moved(stair_turf, occupant)
	return INITIALIZE_HINT_LATELOAD

/obj/structure/stairs/multiz/Destroy()
	QDEL_LIST(blockers)
	return ..()

/// Handler for callback of COMSIG_MOVABLE_TURF_ENTERED (turf changed)
/obj/structure/stairs/multiz/proc/register_with_turf()
	SIGNAL_HANDLER
	RegisterSignal(loc, COMSIG_TURF_ENTERED, PROC_REF(on_stairs_moved))

/obj/structure/stairs/multiz/proc/on_stairs_moved(turf/source, atom/movable/enterer)
	SIGNAL_HANDLER
	if(!ismob(enterer) && !istype(enterer, /obj/vehicle/powerloader))
		return
	RegisterSignal(enterer, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(on_premove), override = !not_ramp || GLOB.master_mode == GAMEMODE_GROUND_ASSAULT)
	RegisterSignal(enterer, COMSIG_MOVABLE_MOVED, PROC_REF(on_leave), override = !not_ramp || GLOB.master_mode == GAMEMODE_GROUND_ASSAULT)

/obj/structure/stairs/multiz/proc/on_leave(atom/movable/mover, atom/oldloc, newDir)
	SIGNAL_HANDLER
	if(mover.loc == loc)
		return
	UnregisterSignal(mover, list(COMSIG_MOVABLE_PRE_MOVE, COMSIG_MOVABLE_MOVED))

/obj/structure/stairs/multiz/proc/on_premove(atom/movable/mover, atom/new_location)
	SIGNAL_HANDLER
	var/mob/rider = mover
	if(!not_ramp && istype(rider) && rider.buckled)
		return

	if((direction == UP && get_dir(src, new_location) != dir) || (direction == DOWN && get_dir(src, new_location) != REVERSE_DIR(dir)))
		return

	var/turf/target_turf = get_step(src, direction == UP ? dir : REVERSE_DIR(dir))
	var/turf/actual_turf
	if(direction == UP)
		actual_turf = SSmapping.get_turf_above(target_turf)
	else
		actual_turf = SSmapping.get_turf_below(target_turf)
	if(!not_ramp && (!actual_turf || actual_turf.density || istype(actual_turf, /turf/open_space)))
		to_chat(mover, SPAN_WARNING("Something is blocking the way."))
		return COMPONENT_CANCEL_MOVE
	if(!actual_turf)
		return COMPONENT_CANCEL_MOVE
	if(actual_turf.check_blocked())
		to_chat(mover, SPAN_WARNING("Something is blocking the way."))
		return COMPONENT_CANCEL_MOVE
	if(!not_ramp)
		var/travel_direction = direction == UP ? dir : REVERSE_DIR(dir)
		for(var/obj/obstacle in actual_turf)
			if(!obstacle.can_block_movement || !obstacle.BlockedPassDirs(mover, travel_direction))
				continue
			mover.Collide(obstacle, travel_direction)
			return COMPONENT_CANCEL_MOVE
	if(direction == DOWN)
		mover.plane = ABOVE_BLACKNESS_PLANE
		addtimer(VARSET_CALLBACK(mover, plane, GAME_PLANE), 0.5 SECONDS)
	if(istype(rider))
		rider.trainteleport(actual_turf)
	else
		mover.forceMove(actual_turf)
	if(!(mover.flags_atom & DIRLOCK))
		mover.setDir(direction == UP ? dir : REVERSE_DIR(dir))

	return COMPONENT_CANCEL_MOVE

/obj/structure/stairs/multiz/up
	direction = UP

	var/datum/staircase/staircase

/obj/structure/stairs/multiz/up/Destroy()
	QDEL_NULL(staircase)
	return ..()

/obj/structure/stairs/multiz/up/LateInitialize()
	. = ..()

	if(staircase)
		return

	var/stairs = list(src)

	for(var/direction in list(turn(dir, 90), turn(dir, -90)))
		var/adjacent_turf = get_step(src, direction)
		while(adjacent_turf)
			var/obj/structure/stairs/multiz/up/up_ladder = locate() in adjacent_turf
			if(!up_ladder || up_ladder.staircase || up_ladder.dir != dir)
				break

			stairs += up_ladder
			adjacent_turf = get_step(adjacent_turf, direction)
	staircase = new(stairs, dir)

/datum/staircase

	/// Stairs that share this view.
	var/list/connected_stairs

	/// The direction that this staircase is going in
	var/dir

	/// A mapping of turf -> list of client images shown when stepped on
	var/alist/from_turf_to_images = alist()

	/// Mobs that we are currently displaying images to
	var/in_range_mob = list()
	var/list/in_range_vehicles = list()
	var/is_ramp

/datum/staircase/New(list/obj/structure/stairs/multiz/up/stairs, dir)
	connected_stairs = stairs
	src.dir = dir
	var/obj/structure/stairs/multiz/up/first_stair = stairs[1]
	is_ramp = !first_stair.not_ramp && GLOB.master_mode == GAMEMODE_GROUND_ASSAULT

	var/alist/destination_turf_images = alist()
	var/alist/source_vectors = alist()
	var/alist/destination_vectors = alist()
	var/alist/stair_vectors = alist()
	for(var/obj/structure/stairs/multiz/up/stair as anything in stairs)
		stair.staircase = src
		// we don't need to track which stair it is, just the position

		var/turf/under_the_stairs = get_step(stair, stair.dir)
		for(var/turf/from_turf in view(under_the_stairs))
			if((dir == NORTH && from_turf.y > stair.y) || (dir == EAST && from_turf.x > stair.x) || (dir == SOUTH && from_turf.y < stair.y) || (dir == WEST && from_turf.x < stair.x))
				continue
			LAZYADD(stair_vectors[from_turf], vector(under_the_stairs.x - from_turf.x, under_the_stairs.y - from_turf.y))
			source_vectors[from_turf] = vector(from_turf.x, from_turf.y) // offset by half a tile so it checks the center

		for(var/turf/target_turf in view(SSmapping.get_turf_above(under_the_stairs)))
			var/turf/projected_turf = SSmapping.get_turf_below(target_turf)
			if(!projected_turf)
				continue
			if((dir == NORTH && projected_turf.y <= stair.y) || (dir == EAST && projected_turf.x <= stair.x) || (dir == SOUTH && projected_turf.y >= stair.y) || (dir == WEST && projected_turf.x >= stair.x))
				continue
			// Don't skip transparent turfs here; vis_contents_holder has VIS_HIDE and will not be copied
			// So we'll just get the turf itself (for catwalks, etc) and anything on it, like lights or flying objects
			destination_turf_images[target_turf] = create_vis_contents_screen(stair.loc, target_turf, projected_turf)
			destination_vectors[target_turf] = vector(projected_turf.x, projected_turf.y)

	for(var/from_turf, from_vector in source_vectors)
		for(var/to_turf, to_vector in destination_vectors)
			if(from_vector ~= to_vector) // this would overlap the source and look weird
				continue
			var/vector/turf_to_target = (to_vector - from_vector)
			var/distance_to_target = turf_to_target.size
			// WARNING, HERE BE GEOMETRY
			for(var/vector/turf_to_stair in stair_vectors[from_turf])
				// this gives the signed area of the parallelogram formed by both vectors
				// as the z axis of the 3d cross product (because both are 2d vectors)
				// todo: test if doing the determinant in softcode is faster
				var/vector/cross_product = turf_to_stair.Cross(turf_to_target)
				// the target has to be within half a tile of the line from the source to the stair (line of sight)
				// we use the area divided by the base of the parallelogram to get the height
				// the base is the distance to the target, and the height is the distance of
				// the target to the line
				if((abs(cross_product.z) / distance_to_target) >= 0.5)
					continue // try some different stairs
				// this can use a lazylist macro because the value inside the alist is a lazylist
				// from_turf_to_images itself is NOT a lazylist, it's a normal alist
				LAZYADD(from_turf_to_images[from_turf], destination_turf_images[to_turf])
				break // we found stairs that work, go on to the next turf
		if(length(from_turf_to_images[from_turf]))
			RegisterSignal(from_turf, COMSIG_TURF_ENTERED, PROC_REF(handle_entered), override=TRUE)
			RegisterSignal(from_turf, COMSIG_PRE_TURF_CHANGE, PROC_REF(handle_pre_turf_change), override=TRUE)
			if(is_ramp)
				RegisterSignal(from_turf, COMSIG_TURF_VEHICLE_SEATED, PROC_REF(handle_seated), override=TRUE)
			if(is_ramp || istype(get_area(first_stair), /area/shuttle/serica))
				for(var/atom/movable/occupant as anything in from_turf)
					if(occupant.loc == from_turf)
						handle_entered(from_turf, occupant)

/datum/staircase/Destroy()
	for(var/obj/structure/stairs/multiz/up/stair as anything in connected_stairs)
		if(stair.staircase == src)
			stair.staircase = null
	connected_stairs = null
	for(var/mob/mobius in in_range_mob)
		for(var/index, image in from_turf_to_images)
			mobius.client?.images -= image
	in_range_mob = null
	for(var/obj/vehicle/multitile/vehicle as anything in in_range_vehicles)
		update_view(vehicle)
	in_range_vehicles = null
	from_turf_to_images = null
	return ..()

/// Handler for COMSIG_PRE_TURF_CHANGE to set post_change_callbacks
/datum/staircase/proc/handle_pre_turf_change(turf/source, path, list/new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	post_change_callbacks += CALLBACK(src, PROC_REF(re_register_from_turf_signals), source)

/// Re-registers the COMSIG_TURF_ENTERED and COMSIG_PRE_TURF_CHANGE for handle_pre_turf_change
/datum/staircase/proc/re_register_from_turf_signals(turf/new_turf)
	SHOULD_NOT_SLEEP(TRUE)
	RegisterSignal(new_turf, COMSIG_TURF_ENTERED, PROC_REF(handle_entered))
	RegisterSignal(new_turf, COMSIG_PRE_TURF_CHANGE, PROC_REF(handle_pre_turf_change))
	if(is_ramp)
		RegisterSignal(new_turf, COMSIG_TURF_VEHICLE_SEATED, PROC_REF(handle_seated))

/// Handles COMSIG_TURF_ENTERED for mobs that enters a from_turf to register handle_movement and handle_deleted
/datum/staircase/proc/handle_entered(turf/originator, atom/what_did_it)
	SIGNAL_HANDLER

	var/mob/mover = what_did_it
	if(!istype(mover))
		if(is_ramp && istype(what_did_it, /obj/vehicle/multitile))
			handle_seated(originator, what_did_it)
		return

	if(mover in in_range_mob)
		return

	RegisterSignal(mover, COMSIG_MOVABLE_MOVED, PROC_REF(handle_movement))
	RegisterSignal(mover, COMSIG_PARENT_QDELETING, PROC_REF(handle_deleted))
	handle_movement(mover, originator)

	in_range_mob += mover

/// Handles COMSIG_MOVABLE_MOVED for mobs that were in a from_turf
/datum/staircase/proc/handle_movement(mob/mover, old_loc, direction)
	SIGNAL_HANDLER

	var/turf/where_from = get_turf(old_loc)
	if(length(from_turf_to_images[where_from]))
		for(var/image in from_turf_to_images[where_from])
			mover.client?.images -= image

	var/turf/where_to = get_turf(mover)
	if(length(from_turf_to_images[where_to]))
		for(var/image in from_turf_to_images[where_to])
			mover.client?.images += image

		return

	in_range_mob -= mover
	UnregisterSignal(mover, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))

/// Handles COMSIG_PARENT_QDELETING for mobs that were in a from_turf
/datum/staircase/proc/handle_deleted(atom/updater)
	SIGNAL_HANDLER

	in_range_mob -= updater

/datum/staircase/proc/handle_seated(turf/source, obj/vehicle/multitile/vehicle)
	SIGNAL_HANDLER
	if(!(vehicle in in_range_vehicles))
		RegisterSignal(vehicle, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING), PROC_REF(update_view))
	update_view(vehicle)

/datum/staircase/proc/update_view(obj/vehicle/multitile/vehicle)
	SIGNAL_HANDLER
	var/list/previous = in_range_vehicles[vehicle]
	var/list/current = QDELETED(src) || QDELETED(vehicle) ? null : from_turf_to_images[get_turf(vehicle)]
	for(var/seat in vehicle.seats)
		var/mob/crew = vehicle.seats[seat]
		if(crew?.client?.get_eye() != vehicle)
			continue
		if(previous)
			crew.client.images -= previous
		if(current)
			crew.client.images += current
			RegisterSignal(crew.client, COMSIG_CLIENT_EYE_CHANGED, PROC_REF(leave_vehicle_view), override = TRUE)
		else
			UnregisterSignal(crew.client, COMSIG_CLIENT_EYE_CHANGED)
	if(current)
		in_range_vehicles[vehicle] = current
	else
		in_range_vehicles -= vehicle
		UnregisterSignal(vehicle, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))

/datum/staircase/proc/leave_vehicle_view(client/viewer, atom/new_eye)
	SIGNAL_HANDLER
	var/atom/old_eye = viewer.get_eye()
	if(old_eye == new_eye)
		return
	viewer.images -= in_range_vehicles[old_eye]
	UnregisterSignal(viewer, COMSIG_CLIENT_EYE_CHANGED)

/proc/create_vis_contents_screen(atom/appear_where, turf/clone_what, turf/projected_turf)
	var/image/clone = image('icons/turf/floors/floors.dmi', appear_where, "transparent")
	// Trick byond into thinking we're rendering something on the stairs but they're actually over there
	clone.pixel_x = (projected_turf.x - appear_where.x) * world.icon_size
	clone.pixel_y = (projected_turf.y - appear_where.y) * world.icon_size
	clone.vis_contents += clone_what
	clone.vis_contents += GLOB.above_blackness_backdrop
	//clone.override must be false

	// Make sure we aren't blocked by the blackness plane, we're drawing over obscured turfs after all
	clone.plane = ABOVE_BLACKNESS_PLANE

	return clone

GLOBAL_DATUM_INIT(above_blackness_backdrop, /atom/movable/above_blackness_backdrop, new)

/atom/movable/above_blackness_backdrop
	name = "above_blackness_backdrop"
	anchored = TRUE
	icon = 'icons/turf/floors/floors.dmi'
	icon_state = "grey"
	plane = ABOVE_BLACKNESS_BACKDROP_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/structure/stairs/multiz/down
	direction = DOWN

/obj/structure/stairs/multiz/up/dropship_ramp
	icon = 'icons/turf/omaha/ramp.dmi'
	icon_state = "ramp-1"
	layer = LADDER_LAYER
	dir = NORTH
	direction = UP
	not_ramp = FALSE

/obj/structure/stairs/multiz/down/dropship_ramp
	icon = 'icons/turf/omaha/ramp.dmi'
	icon_state = "ramp-11"
	layer = LADDER_LAYER
	dir = NORTH
	direction = DOWN
	not_ramp = FALSE

/obj/structure/stairs/multiz/up/dropship_ramp/transition
	invisibility = INVISIBILITY_ABSTRACT

/obj/structure/stairs/multiz/up/dropship_ramp/transition/LateInitialize()
	return

/obj/structure/stairs/multiz/down/dropship_ramp/transition
	invisibility = INVISIBILITY_ABSTRACT

/obj/structure/stairs/multiz/up/dropship_ramp/omaha
	icon = 'icons/turf/omaha/ramp.dmi'

/obj/structure/stairs/multiz/down/dropship_ramp/omaha
	icon = 'icons/turf/omaha/ramp.dmi'

/obj/structure/stairs/multiz/up/dropship_ramp/midway
	icon = 'icons/turf/midway/ramp.dmi'

/obj/structure/stairs/multiz/down/dropship_ramp/midway
	icon = 'icons/turf/midway/ramp.dmi'

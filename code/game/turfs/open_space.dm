GLOBAL_DATUM_INIT(openspace_backdrop_one_for_all, /atom/movable/openspace_backdrop, new)

/atom/movable/openspace_backdrop
	name = "openspace_backdrop"
	anchored = TRUE
	icon = 'icons/turf/floors/floors.dmi'
	icon_state = "grey"
	plane = OPENSPACE_BACKDROP_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/turf/open_space
	is_weedable = NOT_WEEDABLE
	name = "open space"
	icon_state = "transparent"
	baseturfs = /turf/open_space
	plane = OPEN_SPACE_PLANE_START
	is_weedable = NOT_WEEDABLE

/turf/open_space/Initialize(mapload, ...)
	pass_flags = GLOB.pass_flags_cache[type]

	if (isnull(pass_flags))
		pass_flags = new()
		initialize_pass_flags(pass_flags)
		GLOB.pass_flags_cache[type] = pass_flags
	else
		initialize_pass_flags()

	ADD_TRAIT(src, TURF_Z_TRANSPARENT_TRAIT, TRAIT_SOURCE_INHERENT)

	#if defined(UNIT_TESTS) || defined(TESTING)
	// Assert when testing that this open_space is placed somewhere valid
	if(!istype(get_area(src), /area/misc/testroom))
		var/turf/below = get_turf_below()
		while(istype(below, /turf/open_space))
			below = SSmapping.get_turf_below(below)
		if(!below)
			stack_trace("[src] at [COORD(src)] falls through the world!")
	#endif

	// We don't call parent and this is important
	for(var/atom/movable/thing in src)
		Entered(thing)

	return INITIALIZE_HINT_LATELOAD

/turf/open_space/check_movement_entry(atom/movable/mover, atom/old_loc, entry_flags, list/blockers)
	if(!..())
		return FALSE
	if(!isliving(mover) || mover.can_traverse_open_space(src))
		return TRUE

	if(mover.move_intentionally)
		var/mob/living/climber = mover
		if(climber.a_intent != INTENT_HARM)
			climb_down(climber)
			return FALSE

	if(!HAS_TRAIT(mover, TRAIT_LAUNCHED) && check_blocked())
		to_chat(mover, SPAN_WARNING("It would be too dangerous to go that way."))
		return FALSE
	return TRUE


/turf/open_space/Entered(atom/movable/entered_movable, atom/old_loc)
	. = ..()
	check_fall(entered_movable)

/turf/open_space/on_throw_end(atom/movable/thrown_atom)
	check_fall(thrown_atom)

/turf/open_space/update_vis_contents()
	if(!istransparentturf(src))
		return
	if(SSatoms.initialized == INITIALIZATION_INSSATOMS)
		SSatoms.late_loaders |= src
		return

	vis_contents.Cut()
	for(var/obj/vis_contents_holder/holder in src)
		qdel(holder)

	var/turf/below = get_turf_below()
	var/depth = 0
	while(below)
		var/below_transparent = istransparentturf(below)
		new /obj/vis_contents_holder(src, below, depth, !below_transparent || !istype(below, /turf/open_space))
		if(!below_transparent)
			break
		below = SSmapping.get_turf_below(below)
		depth++

/turf/open_space/proc/get_turf_below()
	return SSmapping.get_turf_below(src)

/turf/open_space/proc/climb_down(mob/user)
	if(user.action_busy)
		return

	if(check_blocked())
		to_chat(user, SPAN_WARNING("It would be too dangerous to go that way."))
		return

	var/turf/below = get_turf_below()
	while(istype(below, /turf/open_space))
		below = SSmapping.get_turf_below(below)
	if(!below)
		to_chat(user, SPAN_WARNING("You can't go that way."))
		return

	user.visible_message(SPAN_WARNING("[user] starts climbing down."), SPAN_WARNING("You start climbing down."))

	var/climb_down_time = 1 SECONDS
	if(ishuman_strict(user))
		climb_down_time = 2.5 SECONDS
	else if(isxeno(user))
		var/mob/living/carbon/xenomorph/xeno_victim = user
		if(xeno_victim.mob_size >= MOB_SIZE_BIG)
			climb_down_time = 3 SECONDS
		else
			climb_down_time = 1 SECONDS

	var/list/grabbed_things = list()
	var/hands_full = FALSE
	for(var/obj/item/in_hand in list(user.l_hand, user.r_hand))
		hands_full = TRUE
		if(istype(in_hand, /obj/item/grab))
			var/obj/item/grab/grabbing = in_hand
			grabbed_things += grabbing.grabbed_thing
			grabbing.grabbed_thing.forceMove(user.loc)
		climb_down_time *= 1.2

	if(hands_full)
		to_chat(user, SPAN_INFO("Trying to climb with your hands full is slowing you down."))

	if(!do_after(user, climb_down_time, INTERRUPT_ALL, BUSY_ICON_CLIMBING))
		to_chat(user, SPAN_WARNING("You were interrupted!"))
		return

	user.visible_message(SPAN_WARNING("[user] climbs down."), SPAN_WARNING("You climb down."))

	user.forceMove(below)
	for(var/atom/movable/thing as anything in grabbed_things) // grabbed things aren't moved to the tile immediately to: make the animation better, preserve the grab
		thing.forceMove(below)
	below.on_climb_down(user)

/// A slide must end on solid ground with room for the falling mob.
/turf/proc/can_land_from_wall()
	return FALSE

/turf/open/can_land_from_wall()
	return !is_blocked_turf(src)

/turf/open/space/can_land_from_wall()
	return FALSE

/turf/open/slippery/can_land_from_wall()
	return FALSE

/// Follow a shaft to its floor or the next wall without committing the fall to this route.
/turf/open_space/proc/queue_wall_slide(list/height_by_space, height)
	var/turf/open_space/current = src
	var/turf/below = current.get_turf_below()
	while(istype(below, /turf/open_space))
		if(height_by_space[below] || is_blocked_turf(below))
			return
		current = below
		below = current.get_turf_below()
		height++

	if(isclosedturf(below) || below?.can_land_from_wall())
		height_by_space[current] = height

/// Search exposed wall tops in order of horizontal distance, retaining alternate routes past dead ends.
/turf/open_space/proc/slide_off_wall(mob/living/faller, height)
	var/list/height_by_space = list()
	height_by_space[src] = height
	var/turf/ledge
	var/ledge_height
	var/index = 1
	while(index <= length(height_by_space))
		var/turf/open_space/current = height_by_space[index++]
		var/turf/support = current.get_turf_below()
		if(!isclosedturf(support))
			support.finish_fall(faller, height_by_space[current])
			return
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(current, direction)
			if(!neighbor || height_by_space[neighbor] || LinkBlocked(faller, current, neighbor))
				continue
			if(!istype(neighbor, /turf/open_space))
				if(!ledge && neighbor.can_land_from_wall())
					ledge = neighbor
					ledge_height = height_by_space[current] - 1
				continue
			var/turf/open_space/edge = neighbor
			var/turf/below = edge.get_turf_below()
			if(!below || below != get_step(support, direction))
				continue
			edge.queue_wall_slide(height_by_space, height_by_space[current])

	// If the entire wall is enclosed, step onto a reachable ledge on top instead.
	if(ledge)
		ledge.finish_fall(faller, ledge_height)
		return

	// A sealed wall still supports the mob. Descend to its top before waiting for an exit.
	if(height > 1)
		finish_fall(faller, height - 1)
		return
	addtimer(CALLBACK(faller, TYPE_PROC_REF(/mob/living, retry_wall_slide), src), 1 SECONDS, TIMER_UNIQUE)

/// A temporary obstruction can clear without the mob entering another tile.
/mob/living/proc/retry_wall_slide(turf/open_space/origin)
	if(loc == origin && istype(origin) && stat != DEAD)
		origin.check_fall(src)

/turf/open_space/proc/check_fall(atom/movable/movable)
	SHOULD_CALL_PARENT(TRUE)
	if((movable.flags_atom & NO_ZFALL) || movable.can_traverse_open_space(src))
		return

	if(SSticker.current_state < GAME_STATE_PLAYING)
		return // Don't drop mapped in stuff

	if(movable.loc != src && length(movable.locs) > 1)
		return // Ignore multiloc things unless their primary loc is here

	var/height = 1
	var/turf/open_space/last_space = src
	var/turf/below = get_turf_below()
	while(istype(below, /turf/open_space))
		last_space = below
		below = last_space.get_turf_below()
		height++

	if(!below)
		return
	if(isliving(movable) && isclosedturf(below))
		last_space.slide_off_wall(movable, height)
		return
	below.finish_fall(movable, height)

/// Apply the impact once, after the full descent has been resolved.
/turf/proc/finish_fall(atom/movable/movable, height)
	if(!height)
		movable.forceMove(src)
		return
	SEND_SIGNAL(movable, COMSIG_MOVABLE_Z_FALL, src, height)
	movable.forceMove(src)
	movable.onZImpact(src, height)

/// Whether they can cross open space turf without falling
/atom/movable/proc/can_traverse_open_space(turf/open_space/space)
	return FALSE

/turf/open_space/dropship_ramp/check_movement_entry(atom/movable/mover, atom/old_loc, entry_flags, list/blockers)
	if(istype(mover, /obj/vehicle))
		return FALSE
	return ..()

/turf/open_space/dropship_ramp/check_fall(atom/movable/movable)
	var/mob/passenger = movable
	if(movable.anchored || (istype(passenger) && passenger.buckled))
		return
	return ..()

/// Returns a boolean whether the turf is closed and has no opening in any cardinal direction
/turf/proc/check_blocked()
	return FALSE

/turf/closed/check_blocked()
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(src, direction)
		if(istype(side, /turf/open))
			return FALSE
	return TRUE

/turf/open_space/check_blocked()
	var/turf/below = get_turf_below()
	if(!below)
		return TRUE
	return below.check_blocked()

/turf/solid_open_space
	name = "open space"
	icon_state = "transparent_solid"
	baseturfs = /turf/solid_open_space
	plane = OPEN_SPACE_PLANE_START
	is_weedable = NOT_WEEDABLE
	density = TRUE

/turf/solid_open_space/Initialize()
	ADD_TRAIT(src, TURF_Z_TRANSPARENT_TRAIT, TRAIT_SOURCE_INHERENT)
	icon_state = "transparent"
	return INITIALIZE_HINT_LATELOAD


/// A variant of open_space intended for say the shipmap to fake the below turf as the groundmap
/turf/open_space/ground_level
	/// A offset in x to adjust what it deemed the below turf (adjusting this after Initialize requires update_vis_contents)
	var/offset_x = 0
	/// A offset in y to adjust what it deemed the below turf (adjusting this after Initialize requires update_vis_contents)
	var/offset_y = 0
	/// A minimum Z to use when determing the lowest ground Z
	var/min_ground_z = 0
	/// A specific z to adjust what it deemed the below turf (updated automatically in update_vis_contents)
	var/target_z = 0
	/// A cache of open_space z to ground z representative of the height
	var/static/alist/z_mapping = alist()

/turf/open_space/ground_level/Initialize(mapload)
	offset_x = SShijack.crashed_offset_x
	offset_y = SShijack.crashed_offset_y
	min_ground_z = SShijack.crashed_ground_z_min
	return ..()

/turf/open_space/ground_level/get_turf_below()
	return locate(x + offset_x, y + offset_y, target_z)

/turf/open_space/ground_level/update_vis_contents()
	target_z = z_mapping[z]
	if(target_z)
		return ..()

	// target_z hasn't been determined yet for this z
	var/list/ground_zs = SSmapping.levels_by_trait(ZTRAIT_GROUND)
	if(z in ground_zs)
		CRASH("[src] at [x],[y],[z] is already on the ground level so should be handled using /turf/open_space instead!")

	if(!length(ground_zs))
		return ..() // There is no ground z level (probably unit testing)

	// Figure out how high up we are already
	// Assumption: Going ZTRAIT_DOWN keeps you within this ZTRAIT
	var/height = 0
	var/current_z = z
	var/offset = SSmapping.level_trait(current_z, ZTRAIT_DOWN)
	while(offset)
		height++
		current_z += offset
		offset = SSmapping.level_trait(current_z, ZTRAIT_DOWN)

	// Figure out lowest ground z
	// Assumption: Going ZTRAIT_DOWN keeps you within ZTRAIT_GROUND
	current_z = min_ground_z || ground_zs[1]
	offset = SSmapping.level_trait(current_z, ZTRAIT_DOWN)
	while(offset && current_z != min_ground_z)
		current_z += offset
		offset = SSmapping.level_trait(current_z, ZTRAIT_DOWN)

	// Now figure out target z
	offset = SSmapping.level_trait(current_z, ZTRAIT_UP)
	while(height > 0 && offset)
		height--
		current_z += offset
		offset = SSmapping.level_trait(current_z, ZTRAIT_UP)

	target_z = current_z
	z_mapping[z] = current_z
	return ..()

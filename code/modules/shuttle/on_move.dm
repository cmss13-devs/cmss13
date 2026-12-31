/*
All ShuttleMove procs go here
*/

/* ***********************************Base procs************************************/

/// Called on every turf in the shuttle region, returns a bitflag for allowed movements of that turf
/// returns the new move_mode (based on the old)
/turf/proc/fromShuttleMove(turf/newT, move_mode)
	if(!(move_mode & MOVE_AREA) || !isshuttleturf(src))
		return move_mode

	return move_mode | MOVE_TURF | MOVE_CONTENTS

/// Called from the new turf before anything has been moved
/// Only gets called if fromShuttleMove returns true first
/// returns the new move_mode (based on the old)
/turf/proc/toShuttleMove(turf/oldT, move_mode, obj/docking_port/mobile/shuttle)
	. = move_mode
	if(!(. & (MOVE_TURF|MOVE_CONTENTS)))
		return

// var/shuttle_dir = shuttle.dir
	for(var/i in contents)
		var/atom/movable/thing = i
		shuttleCrushThing(thing, shuttle)

/turf/proc/shuttleCrushThing(atom/movable/thing, obj/docking_port/mobile/shuttle)
	SEND_SIGNAL(thing, COMSIG_MOVABLE_SHUTTLE_CRUSH, shuttle)
	if(ismob(thing))
		if(isliving(thing))
			var/mob/living/living_thing = thing
			if(living_thing.buckled)
				living_thing.buckled.unbuckle()
			if(living_thing.pulledby)
				living_thing.pulledby.stop_pulling()
			living_thing.stop_pulling()
			living_thing.visible_message(SPAN_WARNING("[shuttle] slams into [living_thing]!"))
			living_thing.gib()

	else //non-living mobs shouldn't be affected by shuttles, which is why this is an else
		if(thing.anchored)
			// Ordered by most likely:
			if(istype(thing, /obj/structure/machinery/landinglight))
				return
			if(istype(thing, /obj/docking_port))
				return
			if(istype(thing, /obj/structure/machinery/camera))
				return
			if(istype(thing, /obj/structure/machinery/floodlight/landing/floor))
				return
			if(istype(thing, /obj/faux_turf))
				return

			// SSshuttle also removes these in remove_ripples, but its timing is weird
			if(!istype(thing, /obj/effect))
				log_debug("[shuttle] deleted an anchored [thing]")

		qdel(thing)


/// Called on the old turf to move the turf data
/turf/proc/onShuttleMove(turf/newT, list/movement_force, move_dir)
	if(newT == src) // In case of in place shuttle rotation shenanigans.
		return
	//Destination turf changes
	//Baseturfs is definitely a list or this proc wouldn't be called
	var/shuttle_boundary = baseturfs.Find(/turf/baseturf_skipover/shuttle)
	if(!shuttle_boundary)
		CRASH("A turf queued to move via shuttle somehow had no skipover in baseturfs. [src]([type]):[loc]")
	var/depth = length(baseturfs) - shuttle_boundary + 1
	newT.CopyOnTop(src, 1, depth, TRUE)
	return TRUE

/turf/open_space/onShuttleMove(turf/newT, list/movement_force, move_dir)
	var/same_type = newT.type == type
	. = ..()
	if(. && same_type)
		newT.update_vis_contents()

/// Called on the new turf after everything has been moved
/turf/proc/afterShuttleMove(turf/oldT, rotation)
	//Dealing with the turf we left behind
	oldT.TransferComponents(src)
// SSexplosions.wipe_turf(src)

	var/shuttle_boundary = baseturfs.Find(/turf/baseturf_skipover/shuttle)
	if(shuttle_boundary)
		oldT.ScrapeAway(length(baseturfs) - shuttle_boundary + 1)
		var/turf/turf_above = SSmapping.get_turf_above(oldT)
		if(turf_above)
			turf_above.update_vis_contents()

	if(rotation)
		shuttleRotate(rotation) //see shuttle_rotate.dm
	SEND_SIGNAL(src, COMSIG_TURF_AFTER_SHUTTLE_MOVE, oldT)

	return TRUE

/turf/proc/lateShuttleMove(turf/oldT)



//=====================================================================//

/// Called on every atom in shuttle turf contents before anything has been moved
/// returns the new move_mode (based on the old)
/// WARNING: Do not leave turf contents in beforeShuttleMove or dock() will runtime
/atom/movable/proc/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	return move_mode

/// Called on atoms to move the atom to the new location
/atom/movable/proc/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	if(newT == oldT) // In case of in place shuttle rotation shenanigans.
		return

	if(loc != oldT) // This is for multi tile objects
		return

	loc = newT

	return TRUE

/// Called on atoms after everything has been moved
/atom/movable/proc/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)

	var/turf/newT = get_turf(src)
	if (newT.z != oldT.z)
		onTransitZ(oldT.z, newT.z)

	if(light)
		update_light()
	if(rotation)
		shuttleRotate(rotation)

// update_parallax_contents()

	SEND_SIGNAL(src, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, oldT)

	return TRUE

/atom/movable/proc/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	if(!movement_force || anchored)
		return
	var/throw_force = movement_force["THROW"]
	if(!throw_force)
		return
	var/turf/target = get_edge_target_turf(src, move_dir)
	var/range = throw_force * 10
	range = CEILING(rand(range-(range*0.1), range+(range*0.1)), 10)/10
	INVOKE_ASYNC(src, TYPE_PROC_REF(/atom/movable, safe_throw_at), target, range, SPEED_AVERAGE)

//=====================================================================//

/// Called on areas before anything has been moved
/// returns the new move_mode (based on the old)
/area/proc/beforeShuttleMove(list/shuttle_areas)
	if(!shuttle_areas[src])
		return NONE
	return MOVE_AREA

/// Called on areas to move their turf between areas
/area/proc/onShuttleMove(turf/oldT, turf/newT, area/underlying_old_area)
	if(newT == oldT) // In case of in place shuttle rotation shenanigans.
		return TRUE

	contents -= oldT
	underlying_old_area.contents += oldT
	oldT.change_area(src, underlying_old_area) //lighting
	//The old turf has now been given back to the area that turf originaly belonged to

	var/area/old_dest_area = newT.loc
	//parallax_movedir = old_dest_area.parallax_movedir

	old_dest_area.contents -= newT
	contents += newT
	newT.change_area(old_dest_area, src) //lighting
	return TRUE

/// Called on areas after everything has been moved
/area/proc/afterShuttleMove(new_parallax_dir)
	//parallax_movedir = new_parallax_dir
	return TRUE

/area/proc/lateShuttleMove()
	return

/* ***********************************Turf move procs************************************/

/* ***********************************Area move procs************************************/

/* ***********************************Machinery move procs************************************/

/obj/structure/machinery/door/airlock/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	for(var/obj/structure/machinery/door/airlock/A in range(1, src))  // includes src
		INVOKE_ASYNC(A, TYPE_PROC_REF(/obj/structure/machinery/door, close))

/obj/structure/machinery/camera/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(. & MOVE_AREA)
		. |= MOVE_CONTENTS

/obj/structure/machinery/atmospherics/pipe/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	var/turf/T = loc
	hide(T.intact_tile)

/obj/structure/terminal/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	var/turf/T = src.loc
	if(level==1)
		hide(T.intact_tile)

/* ***********************************Mob move procs************************************/

/mob/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	if(!move_on_shuttle)
		return
	. = ..()

/mob/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	if(!move_on_shuttle)
		return
	. = ..()
	if(client && movement_force)
		var/shake_force = max(movement_force["THROW"], movement_force["KNOCKDOWN"])
		if(buckled)
			shake_force *= 0.25
		shake_camera(src, shake_force, 1)

/mob/living/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	QDEL_NULL(observed_atom)
	. = ..()

/mob/living/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	if(buckled)
		return

	. = ..()

	var/knockdown = movement_force["KNOCKDOWN"]
	if(knockdown)
		apply_effect(knockdown, WEAKEN)


/* ***********************************Structure move procs************************************/

/obj/structure/grille/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(. & MOVE_AREA)
		. |= MOVE_CONTENTS

/obj/structure/lattice/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(. & MOVE_AREA)
		. |= MOVE_CONTENTS

/obj/structure/disposalpipe/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	update()

/obj/structure/cable/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	var/turf/T = loc
	if(level==1)
		hide(T.intact_tile)

/obj/structure/shuttle/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(. & MOVE_AREA)
		. |= MOVE_CONTENTS

/obj/structure/bed/chair/vehicle/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	if(dir == EAST || dir == WEST) //8
		pixel_x = 0
		pixel_y = init_pixel_x + 8
		buckle_offset_y = pixel_y
		buckle_offset_x = pixel_x
		if(pixel_y == 8)
			higher_layer = TRUE
	else
		pixel_y = init_pixel_y
		if(dir == NORTH)
			pixel_x = init_pixel_x
		else
			pixel_x = init_pixel_x * -1
		buckle_offset_x = pixel_x
		buckle_offset_y = pixel_y
		higher_layer = FALSE
	if(buckled_mob)
		buckled_mob.pixel_y = pixel_y
		buckled_mob.pixel_x = pixel_x
	handle_rotation()

/obj/structure/bed/chair/dropship/pilot/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	if(buckled_mob)
		buckled_mob.pixel_y = pixel_y
		buckled_mob.pixel_x = pixel_x
	handle_rotation()

/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
//	.=..()
	var/old_dir = src.dir
	var/list/old_locs = src.locs
	var/turf/open/shuttle/dropship/step_turf
	var/turf/open/shuttle/dropship/init_loc
	var/real_dir

	if(linked_console)
		real_dir = linked_console.dir
	else
		if(linked_dropship)
			linked_console = linked_dropship.getControlConsole()
			real_dir = linked_console.dir
	if(!linked_to_turf)
		if(move_dir == NORTH)
			if(istype(src.loc, /turf/open/shuttle/dropship))
				init_loc = src.loc
				init_loc.linked_door = src
				linked_to_turf = TRUE
	if(id == "starboard_door" || "port_door")
		if(real_dir == NORTH)
			for(step_turf in range(1, loc))
				if(step_turf.linked_door)
					loc = get_step(step_turf, SOUTH)
					break
		else if(real_dir == EAST)
			for(step_turf in range(1, loc))
				if(step_turf.linked_door)
					loc = get_step(step_turf, WEST)
					break
		else
			for(step_turf in range(1, loc))
				if(step_turf.linked_door)
					loc = step_turf
					break
	if(id == "aft_door")
		if(real_dir == NORTH)
			for(step_turf in range(3, loc))
				if(step_turf.linked_door)
					loc = get_step(get_step(step_turf, WEST), WEST)
					break
		else if(real_dir == WEST)
			for(step_turf in range(3, loc))
				if(step_turf.linked_door)
					loc = get_step(get_step(step_turf, SOUTH), SOUTH)
					break
		else
			for(step_turf in range(3, loc))
				if(step_turf.linked_door == src)
					loc = step_turf
					break

	setDir(old_dir)
	for(var/turf/closed/shuttle/tr_walls in old_locs)
		tr_walls.set_opacity(1)
	handle_multidoor()

/*
/obj/structure/ladder/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if (!(resistance_flags & INDESTRUCTIBLE))
		disconnect()

/obj/structure/ladder/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	if (!(resistance_flags & INDESTRUCTIBLE))
		LateInitialize()

/obj/structure/ladder/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	if (resistance_flags & INDESTRUCTIBLE)
		// simply don't be moved
		return FALSE
	return ..()
*/

/* ***********************************Misc move procs************************************/

/atom/movable/lighting_object/onShuttleMove()
	return FALSE

/obj/structure/stairs/multiz/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(!.)
		return
	UnregisterSignal(oldT, COMSIG_TURF_ENTERED)
	if(oldT.type == newT.type)
		register_with_turf()

/obj/structure/stairs/multiz/up/onShuttleMove()
	. = ..()
	if(.)
		QDEL_NULL(staircase)

/obj/structure/stairs/multiz/up/afterShuttleMove()
	. = ..()
	LateInitialize()

/obj/docking_port/mobile/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(moving_dock == src)
		. |= MOVE_CONTENTS

/obj/docking_port/stationary/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	if(!moving_dock.can_move_docking_ports || old_dock == src)
		return FALSE
	if((id == DROPSHIP_LZ1 || id == DROPSHIP_LZ2) && istype(moving_dock, /obj/docking_port/mobile/marine_dropship/serica))
		return FALSE
	. = ..()

/obj/docking_port/stationary/public_mining_dock/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	id = "mining_public" //It will not move with the base, but will become enabled as a docking point.

/*
/obj/effect/abstract/proximity_checker/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	//timer so it only happens once
	addtimer(CALLBACK(monitor, /datum/proximity_monitor/proc/SetRange, monitor.current_range, TRUE), 0, TIMER_UNIQUE)
*/

/obj/effect/attach_point/fuel/afterShuttleMove(turf/oldT, list/movement_force, shuttle_dir, shuttle_preferred_direction, move_dir, rotation)
	. = ..()
	if(round_slot)
		return
	switch(dir)
		if(NORTH)
			if(adjusted_pixel)
				pixel_x = -32
			else
				pixel_x = 0
			pixel_y = 0
		if(SOUTH)
			if(adjusted_pixel)
				pixel_x = 0
			else
				pixel_x = -32
			pixel_y = -8
		if(EAST)
			if(adjusted_pixel)
				pixel_y = 8
			else
				pixel_y = -24
			pixel_x = -6
		if(WEST)
			if(adjusted_pixel)
				pixel_y = -24
			else
				pixel_y = 8
			pixel_x = -26
	if(installed_equipment)
		installed_equipment.setDir(dir)
		installed_equipment.pixel_y = pixel_y
		installed_equipment.pixel_x = pixel_x

/obj/docking_port/mobile/marine_dropship/multiz/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	if(is_reserved_level(src.z))
		for(var/area/our_areas in shuttle_areas)
			our_areas.set_base_lighting(our_areas.base_lighting_color, 255)
	else
		for(var/area/our_areas in shuttle_areas)
			our_areas.set_base_lighting(our_areas.base_lighting_color, 0)

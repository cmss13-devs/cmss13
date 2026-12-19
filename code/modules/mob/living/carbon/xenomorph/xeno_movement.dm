/mob/living/carbon/xenomorph/Move(NewLoc, direct)
	bodyblock_pushed = FALSE
	if(wall_cling_surface)
		if(IS_DIAGONAL_DIR(get_dir(src, NewLoc)))
			return FALSE
		if(NewLoc == wall_cling_tile)
			NewLoc = wall_cling_corner_destination()
			if(!NewLoc)
				return FALSE
			direct = get_dir(src, NewLoc)
		else if(isturf(NewLoc) && get_wall_cling_surface(NewLoc))
			return FALSE
		else if(NewLoc == get_step(src, REVERSE_DIR(wall_cling_direction)) && !next_wall_cling_surface(NewLoc))
			// Turn in place instead of stepping off
			for(var/side_dir in wall_cling_sides())
				var/atom/support = get_wall_cling_surface(get_step(src, side_dir), side_dir)
				if(support)
					set_wall_cling_surface(support, REVERSE_DIR(wall_cling_direction))
					return FALSE
		if(istype(NewLoc, /turf/open_space) && !can_traverse_open_space(NewLoc))
			return FALSE
	. = ..(NewLoc, direct)
	if(!.)
		bodyblock_pushed = FALSE
	else if(bodyblock_pushed && client?.moving)
		client.move_delay = bodyblock_movement_delay(client.move_delay)
		client.update_current_move_speed()
	var/mob/user = hauled_mob?.resolve()
	if(user)
		user.forceMove(loc)

/mob/living/carbon/xenomorph/proc/can_push_bodyblockers()
	if(!move_intentionally || !caste?.can_push_bodyblockers() || buckled || now_pushing || (status_flags & LEAPING))
		return FALSE
	return !HAS_TRAIT(src, TRAIT_LAUNCHED) && !HAS_TRAIT(src, TRAIT_CHARGING)

/mob/living/carbon/xenomorph/proc/is_bodyblock_target(atom/movable/target)
	if(!target.density)
		return FALSE
	if(ishuman(target))
		return !isyautja(target)
	if(!isxeno(target))
		return FALSE
	var/mob/living/carbon/xenomorph/xeno = target
	return xeno.caste && !xeno.caste.can_push_bodyblockers()

/// Find destinations to move multiple people stacked on the same tile
/mob/living/carbon/xenomorph/proc/plan_bodyblock_push(list/targets, list/directions, list/destinations, turf/origin, list/rejected)
	var/index = length(destinations) + 1
	var/mob/living/target = targets[index]
	if(QDELETED(target) || target.loc != origin || target.anchored || target.buckled || !(target.status_flags & CANPUSH))
		return FALSE
	for(var/push_direction in directions)
		var/turf/candidate = get_step(target, push_direction)
		if(!candidate || (candidate in destinations) || (candidate in rejected) || LinkBlocked(target, origin, candidate))
			continue
		destinations += candidate
		// Rejections only apply to the mob whose Move failed.
		if(index == length(targets) || plan_bodyblock_push(targets, directions, destinations, origin))
			return TRUE
		destinations.Cut(length(destinations))
	return FALSE

/mob/living/carbon/xenomorph/proc/push_bodyblock_targets(list/targets, direction)
	if(!length(targets))
		return FALSE
	var/mob/living/first_target = targets[1]
	if(QDELETED(first_target) || first_target.anchored || first_target.buckled)
		return FALSE
	if(length(targets) == 1 && can_help_swap(first_target) && !(first_target.pass_flags.flags_pass & PASS_MOB_THRU))
		// Collide performs both moves itself. Stop the original step to avoid moving twice.
		Collide(first_target)
		return FALSE

	var/list/directions = list(direction, turn(direction, 90), turn(direction, -90))
	if(length(targets) > length(directions))
		return FALSE
	var/turf/origin = first_target.loc
	var/atom/pusher_origin = loc
	var/list/destinations = list()
	for(var/index in 1 to length(targets))
		var/mob/living/target = targets[index]
		var/list/rejected
		while(TRUE)
			if(!plan_bodyblock_push(targets, directions, destinations, origin, rejected))
				return FALSE
			var/turf/candidate = destinations[index]
			// Recheck the remaining destinations after each move and its signals.
			destinations.Cut(index + 1)
			var/moved = target.Move(candidate, get_dir(origin, candidate))
			if(QDELETED(src) || loc != pusher_origin || QDELETED(target) || target.loc != origin && target.loc != candidate)
				return FALSE
			if(moved && target.loc == candidate)
				break
			if(target.loc != origin)
				return FALSE
			destinations.Cut(index)
			LAZYADD(rejected, candidate)
	bodyblock_pushed = TRUE
	return TRUE

/mob/living/carbon/xenomorph/proc/bodyblock_movement_delay(delay)
	if(bodyblock_pushed)
		return delay * 2
	return delay

/mob/living/carbon/xenomorph/Moved(atom/oldloc, direction, forced)
	if(wall_cling_surface)
		var/valid_move = !forced && isturf(oldloc) && isturf(loc) && oldloc.z == z && get_dist(oldloc, src) == 1
		valid_move = valid_move || (forced && loc == wall_cling_vertical_destination)
		var/atom/next_surface
		if(valid_move)
			next_surface = next_wall_cling_surface(loc)
		if(next_surface)
			var/facing = get_dir(oldloc, src)
			set_wall_cling_surface(next_surface, IS_DIAGONAL_DIR(facing) ? wall_cling_direction : facing)
		else if(forced && loc != wall_cling_vertical_destination && isturf(oldloc) && isturf(loc) && oldloc.z == z && oldloc != loc)
			wall_cling_interrupted()
		else
			if(!forced && wall_cling_original_transform)
				wall_cling_facing = get_dir(oldloc, src)
			stop_wall_cling(!forced && !is_mob_incapacitated())
	return ..()

/mob/living/carbon/xenomorph/forceMove(atom/destination)
	. = ..()
	var/mob/user = hauled_mob?.resolve()
	if(user)
		if(!isturf(destination))
			user.forceMove(src)
		else
			user.forceMove(loc)

/// Border windows only support a grip from the side occupied by the pane
/proc/get_wall_cling_surface(turf/surface_turf, direction_to_surface = NONE)
	if(istype(surface_turf, /turf/closed/wall) && surface_turf.density)
		return surface_turf
	for(var/obj/structure/window_frame/frame in surface_turf)
		if(frame.anchored && frame.density && !QDELETED(frame))
			return frame
	for(var/obj/structure/window/window in surface_turf)
		if(!window.anchored || !window.density || QDELETED(window))
			continue
		if(window.is_full_window() || (direction_to_surface && window.dir == REVERSE_DIR(direction_to_surface)))
			return window
	for(var/obj/structure/machinery/door/door in surface_turf)
		if(!door.anchored || !door.density || QDELETED(door))
			continue
		if(!(door.flags_atom & ON_BORDER) || (direction_to_surface && door.dir == REVERSE_DIR(direction_to_surface)))
			return door
	for(var/obj/structure/mineral_door/door in surface_turf)
		if(door.anchored && door.density && !QDELETED(door))
			return door
	return null

/// A two tile airlock can be gripped anywhere along its closed face.
/mob/living/carbon/xenomorph/proc/get_cling_tile(atom/surface)
	if(istype(surface, /obj/structure/machinery/door))
		var/obj/structure/machinery/door/door = surface
		if(door.width > 1)
			for(var/turf/tile as anything in door.locs)
				if(get_dist(src, tile) == 1 && (get_dir(src, tile) in GLOB.cardinals))
					return tile
	return get_turf(surface)

/// Prefer this direction of travel when there is support on both sides
/mob/living/carbon/xenomorph/proc/wall_cling_sides()
	var/side = turn(wall_cling_direction, 90)
	if(wall_cling_facing & REVERSE_DIR(side))
		side = REVERSE_DIR(side)
	return list(side, REVERSE_DIR(side))

/// Moving into a wall automatically clings to its other side
/mob/living/carbon/xenomorph/proc/wall_cling_corner_destination()
	var/turf/support = wall_cling_tile
	if(!get_wall_cling_surface(support))
		return null
	for(var/side_dir in wall_cling_sides())
		var/turf/corner = get_step(src, side_dir)
		var/turf/landing = get_step(support, side_dir)
		if(!corner || !landing || get_wall_cling_surface(corner) || get_wall_cling_surface(landing))
			continue
		if(LinkBlocked(src, loc, corner) || LinkBlocked(src, corner, landing))
			continue
		return landing
	return null

/// Derive the starting tile from the support wall
/mob/living/carbon/xenomorph/proc/next_wall_cling_surface(turf/destination)
	var/support_dir = get_dir(destination, wall_cling_tile)
	if(destination.z == wall_cling_tile.z && get_dist(destination, wall_cling_tile) == 1 && (support_dir in GLOB.cardinals))
		return get_wall_cling_surface(wall_cling_tile, support_dir)
	var/atom/straight = get_wall_cling_surface(get_step(destination, wall_cling_direction), wall_cling_direction)
	if(straight)
		return straight

	var/away = REVERSE_DIR(wall_cling_direction)
	var/turf/origin = get_step(wall_cling_tile, away)
	if(destination != get_step(origin, away))
		return null

	// Turn an inside corner only if the adjoining face continues along the whole step
	for(var/side in wall_cling_sides())
		if(!get_wall_cling_surface(get_step(origin, side), side))
			continue
		var/atom/support = get_wall_cling_surface(get_step(destination, side), side)
		if(support)
			return support
	return null

/// Check the current tile as crossing effects can run before the grip transfers or releases.
/mob/living/carbon/xenomorph/proc/is_wall_clinging_here(turf/destination = loc)
	if(!wall_cling_surface || !xeno_crawling || HAS_TRAIT(src, TRAIT_LAUNCHED) || !isturf(destination))
		return FALSE
	return !!next_wall_cling_surface(destination)

/// Only consume a manual release when the xeno can actually grip this surface.
/atom/proc/try_wall_cling_drop(atom/dropped, mob/user)
	if(dropped != user || !isxeno(user))
		return FALSE
	var/mob/living/carbon/xenomorph/xeno = user
	return xeno.start_wall_cling(src)

/mob/living/carbon/xenomorph/proc/start_wall_cling(atom/surface)
	if(!xeno_crawling || is_mob_incapacitated() || buckled || HAS_TRAIT(src, TRAIT_LAUNCHED) || !isturf(loc))
		return FALSE
	var/turf/surface_turf = get_cling_tile(surface)
	var/direction_to_surface = get_dir(src, surface_turf)
	if(!surface_turf || surface_turf.z != z || get_dist(src, surface_turf) != 1 || !(direction_to_surface in GLOB.cardinals))
		return FALSE
	if(get_wall_cling_surface(surface_turf, direction_to_surface) != surface)
		return FALSE
	if(wall_cling_surface)
		return TRUE
	wall_cling_pixel_x = pixel_x
	wall_cling_pixel_y = pixel_y
	set_wall_cling_surface(surface, dir)
	RegisterSignal(src, COMSIG_MOB_RESISTED, PROC_REF(voluntarily_release_wall_cling))
	RegisterSignal(src, list(COMSIG_LIVING_KNOCKBACK, SIGNAL_ADDTRAIT(TRAIT_LAUNCHED)), PROC_REF(wall_cling_interrupted))
	to_chat(src, SPAN_XENONOTICE("We cling to [surface]. Click it on Help intent to climb up or down. Resist, run, or move away to release."))
	return TRUE

/mob/living/carbon/xenomorph/proc/set_wall_cling_surface(atom/new_surface, facing)
	wall_cling_tile = get_cling_tile(new_surface)
	var/next_direction = get_dir(src, wall_cling_tile)
	if(next_direction != wall_cling_direction)
		wall_cling_direction = next_direction
		apply_wall_cling_pose(facing)
	update_wall_cling_shadow()
	if(wall_cling_surface == new_surface)
		return
	clear_wall_cling_surface()
	wall_cling_surface = new_surface
	RegisterSignal(new_surface, COMSIG_PARENT_QDELETING, PROC_REF(wall_cling_interrupted))
	if(ismovable(new_surface))
		RegisterSignal(new_surface, COMSIG_MOVABLE_MOVED, PROC_REF(wall_cling_interrupted))
	if(istype(new_surface, /obj/structure/machinery/door) || istype(new_surface, /obj/structure/mineral_door))
		RegisterSignal(new_surface, COMSIG_DOOR_OPEN, PROC_REF(wall_cling_door_opened))

/mob/living/carbon/xenomorph/proc/clear_wall_cling_surface()
	if(wall_cling_surface)
		UnregisterSignal(wall_cling_surface, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED, COMSIG_DOOR_OPEN))
		wall_cling_surface = null

/mob/living/carbon/xenomorph/proc/wall_cling_door_opened(obj/structure/door)
	SIGNAL_HANDLER
	if(door != wall_cling_surface)
		return
	stop_wall_cling()
	apply_wall_cling_interruption(XENO_DOOR_OPEN_STUN_DURATION)

/mob/living/carbon/xenomorph/proc/wall_cling_interrupted()
	SIGNAL_HANDLER
	if(!wall_cling_surface)
		return
	// A status effect adds its traits before it registers on the mob. Only defer in that case.
	var/applying_status = HAS_TRAIT(src, TRAIT_FLOORED) || HAS_TRAIT(src, TRAIT_INCAPACITATED)
	stop_wall_cling()
	if(applying_status)
		addtimer(CALLBACK(src, PROC_REF(apply_wall_cling_interruption)), 0)
		return
	apply_wall_cling_interruption()

/mob/living/carbon/xenomorph/proc/apply_wall_cling_interruption(duration = XENO_WALL_CLING_STUN_DURATION)
	if(stat == DEAD)
		return
	AdjustKnockDown(duration / GetKnockDownDuration(1))
	AdjustStun(duration / GetStunDuration(1))

/// Manually releasing a wall cling pounces people that are landed on
/mob/living/carbon/xenomorph/proc/voluntarily_release_wall_cling()
	SIGNAL_HANDLER
	stop_wall_cling(stat == CONSCIOUS && !is_mob_incapacitated())

/mob/living/carbon/xenomorph/proc/stop_wall_cling(voluntary = FALSE)
	if(!wall_cling_surface)
		return
	clear_wall_cling_surface()
	UnregisterSignal(src, list(COMSIG_MOB_RESISTED, COMSIG_LIVING_KNOCKBACK, SIGNAL_ADDTRAIT(TRAIT_LAUNCHED)))
	wall_cling_tile = null
	QDEL_NULL(wall_cling_shadow)
	wall_cling_direction = NONE
	wall_cling_vertical_destination = null
	pixel_x = wall_cling_pixel_x
	pixel_y = wall_cling_pixel_y
	if(wall_cling_original_transform)
		transform = wall_cling_original_transform
		wall_cling_original_transform = null
		setDir(wall_cling_facing)
		wall_cling_facing = NONE
	if(istype(loc, /turf/open_space))
		var/turf/open_space/space = loc
		voluntary_wall_drop = voluntary
		space.check_fall(src)
		voluntary_wall_drop = FALSE

/// A successful drop pounce keeps the landing slowdown but avoids the daze
/mob/living/carbon/xenomorph/proc/apply_fall_effects(height, stun_modifier)
	var/large = mob_size >= MOB_SIZE_BIG
	var/stepped_off = move_intentionally && a_intent == INTENT_HARM && !HAS_TRAIT(src, TRAIT_LAUNCHED)
	var/controlled_drop = !large && height == 1 && (voluntary_wall_drop || stepped_off)
	var/severity = height * stun_modifier
	if(!wall_cling_pounce && !controlled_drop)
		var/duration = severity * (large ? 1.5 : 0.5)
		KnockDown(duration)
		Stun(duration)
	if(!large)
		Superslow(severity)
	Slow(severity * (large ? 3.5 : 2))
	if(!wall_cling_pounce)
		Daze(severity * (large ? 2.5 : 1.5))

/mob/living/carbon/xenomorph/onZImpact(turf/impact_turf, height)
	var/mob/living/carbon/human/hauled_human = hauled_mob?.resolve()
	if(hauled_human && hauled_human.loc == impact_turf)
		hauled_human.animate_z_fall()
	var/mob/living/carbon/human/victim
	if(voluntary_wall_drop && loc == impact_turf)
		for(var/mob/living/carbon/human/candidate in impact_turf)
			if(istype(candidate.species, /datum/species/human) && candidate.stat != DEAD && !HAS_TRAIT(candidate, TRAIT_HAULED))
				victim = candidate
				break
	wall_cling_pounce = !!victim
	. = ..()
	wall_cling_pounce = FALSE
	if(victim && loc == impact_turf && victim.loc == impact_turf)
		new /obj/effect/overlay/temp/xeno_dash_smoke(impact_turf)
		play_pounce_sound(caste.drop_pounce_sound)
		visible_message(SPAN_DANGER("[src] pounces onto [victim] from above!"), SPAN_XENODANGER("We pounce onto [victim] from above!"))
		var/duration = caste.drop_pounce_stun_duration / GLOBAL_STATUS_MULTIPLIER
		victim.KnockDown(duration)
		victim.Stun(duration)
		Root(XENO_WALL_CLING_POUNCE_ROOT_DURATION / GLOBAL_STATUS_MULTIPLIER)

/mob/living/carbon/xenomorph/on_immobilized_trait_gain(datum/source)
	. = ..()
	if(HAS_TRAIT_FROM(src, TRAIT_IMMOBILIZED, XENO_THROW_TRAIT))
		wall_cling_interrupted()
		return
	stop_wall_cling()

/mob/living/carbon/xenomorph/can_traverse_open_space(turf/open_space/space)
	return is_wall_clinging_here(space)

/mob/living/carbon/xenomorph/proc/wall_climb_destination(direction)
	var/turf/current = loc
	var/turf/destination
	if(direction == UP)
		destination = SSmapping.get_turf_above(current)
		if(!istype(destination, /turf/open_space))
			return null
	else if(direction == DOWN)
		if(!istype(current, /turf/open_space))
			return null
		destination = SSmapping.get_turf_below(current)
	else
		return null
	if(!destination || destination.density || get_wall_cling_surface(destination) || !get_wall_cling_surface(get_step(destination, wall_cling_direction), wall_cling_direction))
		return null
	for(var/atom/movable/obstacle in destination)
		if(obstacle.density && ((obstacle.flags_atom & ON_BORDER) || obstacle.BlockedPassDirs(src, NORTH)))
			return null
	return destination

/mob/living/carbon/xenomorph/proc/can_climb_wall()
	if(action_busy || !wall_cling_surface || !xeno_crawling || is_mob_incapacitated() || buckled || pulledby || !(mobility_flags & MOBILITY_MOVE) || !isturf(loc))
		return FALSE
	return !client || world.time >= client.next_movement

/mob/living/carbon/xenomorph/proc/climb_attached_wall()
	if(!can_climb_wall())
		return FALSE
	var/can_go_up = wall_climb_destination(UP)
	var/can_go_down = wall_climb_destination(DOWN)
	if(!can_go_up && !can_go_down)
		to_chat(src, SPAN_XENOWARNING("We can't climb any higher or lower here."))
		return FALSE
	if(!can_go_up || !can_go_down)
		return climb_wall_level(can_go_up ? UP : DOWN)

	var/atom/surface = wall_cling_surface
	var/turf/start = loc
	var/choice = show_radial_menu(src, surface, /obj/structure/ladder::direction_selection, require_near = TRUE)
	if(QDELETED(src) || QDELETED(surface) || wall_cling_surface != surface || loc != start || a_intent != INTENT_HELP)
		return FALSE
	switch(lowertext(choice))
		if("up")
			return climb_wall_level(UP)
		if("down")
			return climb_wall_level(DOWN)
	return FALSE

/mob/living/carbon/xenomorph/proc/climb_wall_level(direction)
	SHOULD_CALL_PARENT(TRUE)
	if(!can_climb_wall())
		return FALSE
	var/turf/current = loc
	var/turf/destination = wall_climb_destination(direction)
	if(!destination)
		return FALSE
	var/atom/surface = wall_cling_surface
	if(!do_after(src, 1 SECONDS, INTERRUPT_ALL, BUSY_ICON_CLIMBING))
		return FALSE
	// The grip or landing can change while the climb is in progress
	if(!can_climb_wall() || loc != current || wall_cling_surface != surface || wall_climb_destination(direction) != destination)
		return FALSE
	if(SEND_SIGNAL(src, COMSIG_MOVABLE_PRE_MOVE, destination) & COMPONENT_CANCEL_MOVE)
		return FALSE
	if(!destination.Enter(src, current))
		return FALSE
	if(client)
		client.move_delay = move_delay
		if(recalculate_move_delay)
			client.recalculate_move_delay()
		client.next_movement = world.time + client.move_delay + next_move_slowdown
		next_move_slowdown = 0
	wall_cling_vertical_destination = destination
	var/moved = forceMove(destination)
	wall_cling_vertical_destination = null
	return moved

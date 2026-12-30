/// Grant to any living mob with AddComponent(/datum/component/wall_cling).
/datum/component/wall_cling
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	dupe_type = /datum/component/wall_cling

	var/mob/living/climber
	var/atom/surface
	/// The adjacent tile of the support, which can differ from a wide door's origin.
	var/turf/support_tile
	var/wall_direction = NONE
	var/facing = NONE
	var/turf/vertical_destination
	var/original_pixel_x
	var/original_pixel_y
	var/matrix/original_transform
	var/shadow_type = /obj/effect/overlay/wall_cling_shadow
	var/obj/effect/overlay/wall_cling_shadow/shadow
	/// Only set during the fall check for a deliberate release.
	var/voluntary_drop = FALSE
	/// An interrupting status may still be registering when the climber lands.
	var/defer_penalty = FALSE

/// Cached for movement, which has to redirect corner steps before Move checks the destination.
/mob/living/var/datum/component/wall_cling/wall_cling

/datum/component/wall_cling/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/wall_cling/RegisterWithParent()
	climber = parent
	climber.wall_cling = src

/datum/component/wall_cling/UnregisterFromParent()
	release()
	clear_fall_signals()
	climber.wall_cling = null
	climber = null

/mob/living/click_adjacent(atom/targeted_atom, obj/item/used_item, mods)
	if(wall_cling)
		if(a_intent == INTENT_GRAB && !used_item && !wall_cling.surface && wall_cling.start(targeted_atom))
			return TRUE
		if(a_intent == INTENT_HELP && wall_cling.is_support(targeted_atom))
			return wall_cling.climb()
	return ..()

/// Preserve ordinary drag interactions when the target cannot support a grip.
/atom/proc/try_wall_cling_drop(atom/dropped, mob/user)
	if(dropped != user || !isliving(user))
		return FALSE
	var/mob/living/climber = user
	return climber.wall_cling?.start(src)

/mob/living/proc/is_wall_clinging_here(turf/destination = loc)
	return wall_cling?.is_supported(destination)

/mob/living/can_traverse_open_space(turf/open_space/space)
	return is_wall_clinging_here(space) || ..()

/// Pose changes must happen before setDir publishes the direction to overlays.
/mob/living/setDir(newdir)
	if(!wall_cling?.surface)
		return ..()
	. = ..(wall_cling.sprite_direction(newdir))
	wall_cling?.refresh_shadow()

/datum/component/wall_cling/proc/is_support(atom/target)
	return surface && (target == surface || (istype(target, /obj/effect/alien/weeds) && target.loc == support_tile))

/datum/component/wall_cling/proc/can_grip()
	if(!(climber.mobility_flags & MOBILITY_MOVE))
		return FALSE
	return climber.stat == CONSCIOUS && !climber.is_mob_incapacitated() && !climber.buckled && !HAS_TRAIT(climber, TRAIT_LAUNCHED) && isturf(climber.loc)

/// A blocked diagonal step reports the tile across the corner. Grip the adjoining face on the clinger's side.
/datum/component/wall_cling/proc/get_impact_surface(atom/impact, atom/previous_surface)
	if(QDELETED(impact) || impact == previous_surface || !impact.density || ismob(impact))
		return null
	var/turf/tile = get_cling_tile(impact)
	if(!tile || tile.z != climber.z || get_dist(climber, tile) != 1)
		return null
	var/direction = get_dir(climber, tile)
	if(!IS_DIAGONAL_DIR(direction))
		return impact
	for(var/side in GLOB.cardinals)
		if(!(direction & side) || get_surface(tile, side) != impact)
			continue
		var/atom/support = get_surface(get_step(climber, side), side)
		if(support && support != previous_surface)
			return support
	return null

/datum/component/wall_cling/proc/start(atom/target)
	if(!can_grip())
		return FALSE
	var/turf/tile = get_cling_tile(target)
	var/direction = get_dir(climber, tile)
	if(!tile || tile.z != climber.z || get_dist(climber, tile) != 1 || !(direction in GLOB.cardinals))
		return FALSE
	var/atom/support = get_surface(tile, direction)
	if(!support || (support != target && !istype(target, /obj/effect/alien/weeds)))
		return FALSE
	if(surface)
		return TRUE

	original_pixel_x = climber.pixel_x
	original_pixel_y = climber.pixel_y
	set_surface(support, climber.dir)
	RegisterSignal(climber, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	// Forced entry into unsupported space can start a fall before the original move finishes.
	RegisterSignal(climber, COMSIG_MOVABLE_Z_FALL, PROC_REF(watch_landing))
	RegisterSignal(climber, COMSIG_MOB_RESISTED, PROC_REF(on_resist))
	RegisterSignal(climber, COMSIG_MOB_DEATH, PROC_REF(on_death))
	RegisterSignal(climber, SIGNAL_ADDTRAIT(TRAIT_IMMOBILIZED), PROC_REF(on_immobilized))
	RegisterSignal(climber, list(
		COMSIG_AMMO_KNOCKBACK_TARGET,
		SIGNAL_ADDTRAIT(TRAIT_LAUNCHED),
		SIGNAL_ADDTRAIT(TRAIT_FLOORED),
		SIGNAL_ADDTRAIT(TRAIT_INCAPACITATED),
	), PROC_REF(interrupt))
	notify_grip()
	return TRUE

/datum/component/wall_cling/proc/notify_grip()
	to_chat(climber, SPAN_NOTICE("You cling to [surface]. Click it on Help intent to climb up or down. Resist or move away to release."))

/datum/component/wall_cling/proc/set_surface(atom/new_surface, new_facing)
	if(surface != new_surface)
		clear_surface()
		surface = new_surface
		RegisterSignal(surface, COMSIG_PARENT_QDELETING, PROC_REF(interrupt))
		if(ismovable(surface))
			RegisterSignal(surface, COMSIG_MOVABLE_MOVED, PROC_REF(interrupt))
		if(istype(surface, /obj/structure/machinery/door) || istype(surface, /obj/structure/mineral_door))
			RegisterSignal(surface, COMSIG_DOOR_OPEN, PROC_REF(on_door_open))
	support_tile = get_cling_tile(new_surface)
	var/next_direction = get_dir(climber, support_tile)
	if(next_direction != wall_direction)
		wall_direction = next_direction
		apply_pose(new_facing)
	update_shadow()

/datum/component/wall_cling/proc/clear_surface()
	if(surface)
		UnregisterSignal(surface, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_MOVED, COMSIG_DOOR_OPEN))
		surface = null

/datum/component/wall_cling/proc/on_door_open(obj/structure/door)
	SIGNAL_HANDLER
	if(door != surface)
		return
	release()
	apply_penalty(WALL_CLING_DOOR_STUN_DURATION)

/datum/component/wall_cling/proc/on_resist()
	SIGNAL_HANDLER
	release(climber.stat == CONSCIOUS && !climber.is_mob_incapacitated())

/datum/component/wall_cling/proc/on_death()
	SIGNAL_HANDLER
	release()

/datum/component/wall_cling/proc/on_immobilized()
	SIGNAL_HANDLER
	if(is_forced_immobilization())
		interrupt()
		return
	release()

/datum/component/wall_cling/proc/is_forced_immobilization()
	return FALSE

/datum/component/wall_cling/proc/interrupt()
	SIGNAL_HANDLER
	if(!surface)
		return
	// Throws suppress falling until the throw ends. Only a confirmed landing incurs the penalty.
	var/throwing = (climber.flags_atom & NO_ZFALL) && HAS_TRAIT(climber, TRAIT_LAUNCHED)
	if(!throwing && !istype(climber.loc, /turf/open_space))
		release()
		return
	watch_landing()
	if(throwing)
		RegisterSignal(climber, COMSIG_MOVABLE_THROW_ENDED, PROC_REF(clear_fall_signals))
	release()
	if(!throwing)
		clear_fall_signals()

/datum/component/wall_cling/proc/watch_landing()
	SIGNAL_HANDLER
	defer_penalty = HAS_TRAIT(climber, TRAIT_FLOORED) || HAS_TRAIT(climber, TRAIT_INCAPACITATED)
	RegisterSignal(climber, COMSIG_LIVING_Z_IMPACT, PROC_REF(on_impact))

/datum/component/wall_cling/proc/clear_fall_signals()
	SIGNAL_HANDLER
	UnregisterSignal(climber, list(COMSIG_LIVING_Z_IMPACT, COMSIG_MOVABLE_THROW_ENDED))

/datum/component/wall_cling/proc/on_impact(mob/living/source, turf/landing, height)
	SIGNAL_HANDLER
	clear_fall_signals()
	if(height <= 0 || source.loc != landing)
		return
	if(defer_penalty)
		addtimer(CALLBACK(src, PROC_REF(apply_penalty), WALL_CLING_STUN_DURATION), 0)
		return
	apply_penalty(WALL_CLING_STUN_DURATION)

/datum/component/wall_cling/proc/apply_penalty(duration)
	if(QDELETED(climber) || climber.stat == DEAD)
		return
	climber.AdjustKnockDown(duration / climber.GetKnockDownDuration(1))
	climber.AdjustStun(duration / climber.GetStunDuration(1))

/datum/component/wall_cling/proc/release(voluntary = FALSE)
	if(!surface)
		return
	clear_surface()
	UnregisterSignal(climber, list(
		COMSIG_MOVABLE_MOVED,
		COMSIG_MOVABLE_Z_FALL,
		COMSIG_MOB_RESISTED,
		COMSIG_MOB_DEATH,
		COMSIG_AMMO_KNOCKBACK_TARGET,
		SIGNAL_ADDTRAIT(TRAIT_IMMOBILIZED),
		SIGNAL_ADDTRAIT(TRAIT_LAUNCHED),
		SIGNAL_ADDTRAIT(TRAIT_FLOORED),
		SIGNAL_ADDTRAIT(TRAIT_INCAPACITATED),
	))
	support_tile = null
	wall_direction = NONE
	vertical_destination = null
	QDEL_NULL(shadow)
	if(QDELETED(climber))
		return
	restore_pose()
	if(istype(climber.loc, /turf/open_space))
		var/turf/open_space/space = climber.loc
		voluntary_drop = voluntary
		space.check_fall(climber)
		voluntary_drop = FALSE

/// Return the tile to step onto, or null to cancel or turn in place.
/datum/component/wall_cling/proc/step_destination(atom/destination)
	if(IS_DIAGONAL_DIR(get_dir(climber, destination)))
		return null
	if(destination == support_tile)
		destination = corner_destination()
		if(!destination)
			return null
	else if(isturf(destination) && get_surface(destination))
		return null
	else if(destination == get_step(climber, REVERSE_DIR(wall_direction)) && !next_surface(destination))
		for(var/side_dir in sides())
			var/atom/support = get_surface(get_step(climber, side_dir), side_dir)
			if(support)
				set_surface(support, REVERSE_DIR(wall_direction))
				return null
	if(istype(destination, /turf/open_space) && !is_supported(destination))
		return null
	return destination

/datum/component/wall_cling/proc/on_moved(mob/living/source, atom/oldloc, direction, forced)
	SIGNAL_HANDLER
	var/same_level = isturf(oldloc) && isturf(source.loc) && oldloc.z == source.z
	var/valid_move = forced ? vertical_destination && source.loc == vertical_destination : same_level && get_dist(oldloc, source) == 1
	if(valid_move)
		var/atom/support = next_surface(source.loc)
		if(support)
			var/new_facing = get_dir(oldloc, source)
			set_surface(support, IS_DIAGONAL_DIR(new_facing) ? wall_direction : new_facing)
			return
	if(forced && !valid_move && same_level && oldloc != source.loc)
		interrupt()
		return
	if(!forced)
		facing = get_dir(oldloc, source)
	release(!forced && !source.is_mob_incapacitated())

/// Crossing effects can run before the grip transfers or releases.
/datum/component/wall_cling/proc/is_supported(turf/destination)
	if(!surface || HAS_TRAIT(climber, TRAIT_LAUNCHED) || !isturf(destination))
		return FALSE
	return !!next_surface(destination)

#define WALL_CLING_PRIORITY_MINERAL_DOOR 1
#define WALL_CLING_PRIORITY_DOOR 2
#define WALL_CLING_PRIORITY_WINDOW 3
#define WALL_CLING_PRIORITY_FRAME 4

/// Preserve support priority when several structures share a tile, regardless of placement order.
/datum/component/wall_cling/proc/get_surface(turf/surface_turf, direction_to_surface = NONE)
	if(istype(surface_turf, /turf/closed/wall) && surface_turf.density)
		return surface_turf
	var/obj/structure/support
	var/best_priority = NONE
	var/direction_to_climber = REVERSE_DIR(direction_to_surface)
	for(var/obj/structure/structure in surface_turf)
		if(!structure.anchored || !structure.density || QDELETED(structure))
			continue
		var/priority = structure.get_wall_cling_priority(direction_to_climber && structure.dir == direction_to_climber)
		if(priority > best_priority)
			support = structure
			best_priority = priority
	return support

/// Return NONE for unsupported structures and for border faces the climber cannot reach.
/obj/structure/proc/get_wall_cling_priority(faces_climber)
	return NONE

/obj/structure/window_frame/get_wall_cling_priority(faces_climber)
	return WALL_CLING_PRIORITY_FRAME

/obj/structure/window/get_wall_cling_priority(faces_climber)
	return (is_full_window() || faces_climber) ? WALL_CLING_PRIORITY_WINDOW : NONE

/obj/structure/machinery/door/get_wall_cling_priority(faces_climber)
	return (!(flags_atom & ON_BORDER) || faces_climber) ? WALL_CLING_PRIORITY_DOOR : NONE

/obj/structure/mineral_door/get_wall_cling_priority(faces_climber)
	return WALL_CLING_PRIORITY_MINERAL_DOOR

#undef WALL_CLING_PRIORITY_MINERAL_DOOR
#undef WALL_CLING_PRIORITY_DOOR
#undef WALL_CLING_PRIORITY_WINDOW
#undef WALL_CLING_PRIORITY_FRAME

/// A two tile airlock can be gripped anywhere along its closed face.
/datum/component/wall_cling/proc/get_cling_tile(atom/support)
	if(istype(support, /obj/structure/machinery/door))
		var/obj/structure/machinery/door/door = support
		if(door.width > 1)
			for(var/turf/tile as anything in door.locs)
				if(get_dist(climber, tile) == 1 && (get_dir(climber, tile) in GLOB.cardinals))
					return tile
	return get_turf(support)

/// Prefer this direction of travel when there is support on both sides
/datum/component/wall_cling/proc/sides()
	var/side = turn(wall_direction, 90)
	if(facing & REVERSE_DIR(side))
		side = REVERSE_DIR(side)
	return list(side, REVERSE_DIR(side))

/// Moving into a wall automatically clings to its other side
/datum/component/wall_cling/proc/corner_destination()
	var/turf/support = support_tile
	if(!get_surface(support))
		return null
	for(var/side_dir in sides())
		var/turf/corner = get_step(climber, side_dir)
		var/turf/landing = get_step(support, side_dir)
		if(!corner || !landing || get_surface(corner) || get_surface(landing))
			continue
		if(LinkBlocked(climber, climber.loc, corner) || LinkBlocked(climber, corner, landing))
			continue
		return landing
	return null

/// Derive the starting tile from the support wall
/datum/component/wall_cling/proc/next_surface(turf/destination)
	var/support_dir = get_dir(destination, support_tile)
	if(destination.z == support_tile.z && get_dist(destination, support_tile) == 1 && (support_dir in GLOB.cardinals))
		return get_surface(support_tile, support_dir)
	var/atom/straight = get_surface(get_step(destination, wall_direction), wall_direction)
	if(straight)
		return straight

	var/away = REVERSE_DIR(wall_direction)
	var/turf/origin = get_step(support_tile, away)
	if(destination != get_step(origin, away))
		return null

	// Turn an inside corner only if the adjoining face continues along the whole step
	for(var/side in sides())
		if(!get_surface(get_step(origin, side), side))
			continue
		var/atom/support = get_surface(get_step(destination, side), side)
		if(support)
			return support
	return null

/datum/component/wall_cling/proc/climb_destination(direction)
	var/turf/current = climber.loc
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
	if(!destination || destination.density || get_surface(destination) || !get_surface(get_step(destination, wall_direction), wall_direction))
		return null
	for(var/atom/movable/obstacle in destination)
		if(obstacle.density && obstacle.blocks_wall_climb(climber))
			return null
	return destination

/// Vertical climbs have no horizontal entry direction, so dense borders block by default.
/atom/movable/proc/blocks_wall_climb(mob/living/climber)
	return (flags_atom & ON_BORDER) || BlockedPassDirs(climber, NORTH)

/datum/component/wall_cling/proc/can_climb()
	if(!surface || !can_grip() || climber.action_busy || climber.pulledby)
		return FALSE
	return !climber.client || world.time >= climber.client.next_movement

/datum/component/wall_cling/proc/climb()
	if(!can_climb())
		return FALSE
	var/can_go_up = climb_destination(UP)
	var/can_go_down = climb_destination(DOWN)
	if(!can_go_up && !can_go_down)
		to_chat(climber, SPAN_WARNING("You can't climb any higher or lower here."))
		return FALSE
	if(!can_go_up || !can_go_down)
		return climb_level(can_go_up ? UP : DOWN)

	var/atom/original_surface = surface
	var/turf/start = climber.loc
	var/choice = show_radial_menu(climber, original_surface, /obj/structure/ladder::direction_selection, require_near = TRUE)
	if(QDELETED(src) || QDELETED(climber) || QDELETED(original_surface) || surface != original_surface || climber.loc != start || climber.a_intent != INTENT_HELP)
		return FALSE
	switch(lowertext(choice))
		if("up")
			return climb_level(UP)
		if("down")
			return climb_level(DOWN)
	return FALSE

/datum/component/wall_cling/proc/climb_level(direction)
	SHOULD_CALL_PARENT(TRUE)
	if(!can_climb())
		return FALSE
	var/turf/current = climber.loc
	var/turf/destination = climb_destination(direction)
	if(!destination)
		return FALSE
	var/atom/original_surface = surface
	if(!do_after(climber, 1 SECONDS, INTERRUPT_ALL, BUSY_ICON_CLIMBING))
		return FALSE
	// The grip or landing can change while the climb is in progress
	if(QDELETED(src) || !can_climb() || climber.loc != current || surface != original_surface || climb_destination(direction) != destination)
		return FALSE
	if(SEND_SIGNAL(climber, COMSIG_MOVABLE_PRE_MOVE, destination) & COMPONENT_CANCEL_MOVE)
		return FALSE
	if(!destination.Enter(climber, current))
		return FALSE
	if(climber.client)
		climber.client.move_delay = climber.move_delay
		if(climber.recalculate_move_delay)
			climber.client.recalculate_move_delay()
		climber.client.next_movement = world.time + climber.client.move_delay + climber.next_move_slowdown
		climber.next_move_slowdown = 0
	vertical_destination = destination
	var/moved = climber.forceMove(destination)
	vertical_destination = null
	return moved

/// Override for sprites that lack a suitable east/west pose.
/datum/component/wall_cling/proc/can_rotate_sprite()
	return TRUE

/datum/component/wall_cling/proc/apply_pose(new_facing)
	if(!can_rotate_sprite())
		facing = new_facing
		if(original_transform)
			restore_pose()
		climber.pixel_x = original_pixel_x + 8 * ((wall_direction == EAST) - (wall_direction == WEST))
		climber.pixel_y = original_pixel_y + 8 * ((wall_direction == NORTH) - (wall_direction == SOUTH))
		return

	if(!original_transform)
		original_transform = matrix(climber.transform)
	var/matrix/pose = matrix(original_transform)
	// Center along the wall
	var/overhang = world.icon_size - climber.icon_size
	climber.pixel_x = overhang * 0.5
	climber.pixel_y = overhang * 0.5
	switch(wall_direction)
		if(NORTH)
			pose.Scale(1, -1)
			climber.pixel_y = overhang
		if(SOUTH)
			climber.pixel_y = 0
		if(EAST)
			pose.Turn(-90)
			climber.pixel_x = overhang
		if(WEST)
			pose.Turn(90)
			climber.pixel_x = 0
	climber.transform = pose
	climber.setDir(new_facing)

/// Preserve the world facing while displaying the appropriate side of the sprite.
/datum/component/wall_cling/proc/sprite_direction(newdir)
	facing = newdir
	if(!original_transform)
		return newdir
	if(wall_direction == EAST || wall_direction == WEST)
		if(newdir & NORTH)
			return wall_direction
		if(newdir & SOUTH)
			return REVERSE_DIR(wall_direction)
		return climber.dir & (EAST|WEST) || wall_direction
	return newdir & (EAST|WEST) || climber.dir & (EAST|WEST) || EAST

/datum/component/wall_cling/proc/restore_pose()
	climber.pixel_x = original_pixel_x
	climber.pixel_y = original_pixel_y
	if(original_transform)
		climber.transform = original_transform
		original_transform = null
		climber.setDir(facing)

/datum/component/wall_cling/proc/refresh_shadow()
	if(!QDELETED(shadow))
		shadow.copy_pose(climber, wall_direction)

/datum/component/wall_cling/proc/update_shadow()
	var/turf/open_space/gap = climber.loc
	var/turf/below
	if(istype(gap))
		below = gap.get_turf_below()
	if(!istype(below, /turf/open) || istype(below, /turf/open/space) || istype(below, /turf/open/void))
		QDEL_NULL(shadow)
		return

	var/moved = QDELETED(shadow) || shadow.loc != below
	if(QDELETED(shadow))
		shadow = new shadow_type(below)
	else if(moved)
		shadow.forceMove(below)
	refresh_shadow()
	if(moved)
		shadow.show_movement()

/// Wall cling shadow overlay for mobs on the Z level above
/obj/effect/overlay/wall_cling_shadow
	name = "shadow"
	icon = null
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blocks_emissive = EMISSIVE_BLOCK_NONE
	layer = ABOVE_BLOOD_LAYER
	color = COLOR_BLACK
	alpha = 80
	var/mutable_appearance/carrier_shadow
	var/wall_direction

/// Each step restarts the opacity fade
/obj/effect/overlay/wall_cling_shadow/proc/show_movement()
	animate(src, alpha = initial(alpha), time = 0.2 SECONDS)
	animate(alpha = initial(alpha), time = 0.5 SECONDS)
	animate(alpha = 30, time = 3 SECONDS)

/mob/living/proc/get_wall_cling_shadow_icon()
	return icon

/mob/living/proc/get_wall_cling_shadow_state()
	return icon_state

/// Human shadow icon
/mob/living/carbon/human/get_wall_cling_shadow_icon()
	return 'icons/mob/humans/body_mask.dmi'

/mob/living/carbon/human/get_wall_cling_shadow_state()
	return (body_presentation || gender) == FEMALE ? FEMALE : MALE

/obj/effect/overlay/wall_cling_shadow/proc/copy_pose(mob/living/climber, direction)
	var/turned = wall_direction != direction
	wall_direction = direction
	var/shadow_icon = climber.get_wall_cling_shadow_icon()
	var/shadow_state = climber.get_wall_cling_shadow_state()
	if(turned || !carrier_shadow || carrier_shadow.icon != shadow_icon || carrier_shadow.icon_state != shadow_state)
		if(carrier_shadow)
			underlays -= carrier_shadow
		carrier_shadow = mutable_appearance(shadow_icon, shadow_state)
		carrier_shadow.transform = climber.transform
		carrier_shadow.pixel_x = climber.pixel_x
		carrier_shadow.pixel_y = climber.pixel_y
		underlays += carrier_shadow
	if(turned || dir != climber.dir)
		setDir(climber.dir)

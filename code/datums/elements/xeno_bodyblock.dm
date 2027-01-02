/datum/element/bodyblock
	element_flags = ELEMENT_DETACH

/datum/element/bodyblock/Attach(datum/target)
	. = ..()
	if(!isxeno(target))
		return ELEMENT_INCOMPATIBLE
	RegisterSignal(target, COMSIG_MOVABLE_TURF_ENTER, PROC_REF(on_turf_enter))

/datum/element/bodyblock/Detach(datum/target)
	UnregisterSignal(target, COMSIG_MOVABLE_TURF_ENTER)
	return ..()

/datum/element/bodyblock/proc/on_turf_enter(mob/living/carbon/xenomorph/pusher, turf/destination)
	SIGNAL_HANDLER
	if(pusher.can_push_bodyblockers() && (locate(/mob/living) in destination))
		return COMPONENT_TURF_DEFER_MOB_COLLISIONS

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
/mob/living/carbon/xenomorph/proc/plan_bodyblock_push(list/blockers, list/directions, list/destinations, turf/origin, list/rejected)
	var/index = length(destinations) + 1
	var/mob/living/target = blockers[index]
	if(QDELETED(target) || target.loc != origin || target.anchored || target.buckled || !(target.status_flags & CANPUSH))
		return FALSE
	for(var/push_direction in directions)
		var/turf/candidate = get_step(target, push_direction)
		if(!candidate || (candidate in destinations) || (candidate in rejected) || LinkBlocked(target, origin, candidate))
			continue
		destinations += candidate
		// Rejections only apply to the mob whose Move failed.
		if(index == length(blockers) || plan_bodyblock_push(blockers, directions, destinations, origin))
			return TRUE
		destinations.Cut(length(destinations))
	return FALSE

/mob/living/carbon/xenomorph/resolve_mob_collisions(list/blockers, direction)
	for(var/mob/living/blocker as anything in blockers)
		if(is_bodyblock_target(blocker))
			continue
		if(!isxeno_human(blocker))
			Collide(blocker)
		return FALSE

	var/mob/living/first_target = blockers[1]
	if(QDELETED(first_target) || first_target.anchored || first_target.buckled)
		return FALSE
	if(length(blockers) == 1 && can_help_swap(first_target) && !(first_target.pass_flags.flags_pass & PASS_MOB_THRU))
		// Collide performs both moves itself. Stop the original step to avoid moving twice.
		Collide(first_target)
		return FALSE

	var/list/directions = list(direction, turn(direction, 90), turn(direction, -90))
	if(length(blockers) > length(directions))
		return FALSE
	var/turf/origin = first_target.loc
	var/atom/pusher_origin = loc
	var/list/destinations = list()
	for(var/index in 1 to length(blockers))
		var/mob/living/target = blockers[index]
		var/list/rejected
		while(TRUE)
			if(!plan_bodyblock_push(blockers, directions, destinations, origin, rejected))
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

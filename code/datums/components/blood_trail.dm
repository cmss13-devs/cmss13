/// leaves bloody drag trails on movement for bleeding or crit carbons
/datum/component/blood_trail
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS

	/// color of the tracks left behind
	var/color

/datum/component/blood_trail/Initialize(bcolor)
	. = ..()
	if(!iscarbon(parent) || (GLOB.perf_flags & PERF_TOGGLE_NOBLOODPRINTS))
		return COMPONENT_INCOMPATIBLE

	src.color = bcolor

/datum/component/blood_trail/InheritComponent(datum/component/C, i_am_original, bcolor)
	. = ..()
	src.color = bcolor

/datum/component/blood_trail/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	RegisterSignal(parent, COMSIG_MOB_STATCHANGE, PROC_REF(stat_change))
	RegisterSignal(parent, COMSIG_LIVING_SET_BODY_POSITION, PROC_REF(on_body_position_change))

/datum/component/blood_trail/UnregisterFromParent()
	UnregisterSignal(parent, list(
		COMSIG_MOVABLE_MOVED,
		COMSIG_MOB_STATCHANGE,
		COMSIG_LIVING_SET_BODY_POSITION,
	))

/datum/component/blood_trail/proc/on_moved(mob/living/carbon/target, old_loc, direction)
	SIGNAL_HANDLER
	var/turf/target_turf = target.loc
	if(!isturf(target_turf) || HAS_TRAIT(target_turf, TRAIT_TURF_CLEANS))
		return

	if(HAS_TRAIT(target, TRAIT_HAULED) || HAS_TRAIT(target, TRAIT_CARRIED) || HAS_TRAIT_FROM(target, TRAIT_IMMOBILIZED, BUCKLED_TRAIT))
		return

	add_tracks(target, old_loc, direction)

/datum/component/blood_trail/proc/add_tracks(mob/living/carbon/target, old_loc, direction)
	if(GLOB.perf_flags & PERF_TOGGLE_NOBLOODPRINTS)
		qdel(src)
		return

	if(prob(15)) // dont want to leave a trail everytime
		return

	var/turf/T_in = target.loc
	var/turf/T_out = old_loc

	if(istype(T_in))
		var/obj/effect/decal/cleanable/blood/tracks/print = LAZYACCESS(T_in.cleanables, CLEANABLE_TRACKS)
		if(print)
			if(!LAZYACCESS(print.steps_in, "[direction]"))
				print.add_tracks(direction, color, FALSE)
		else
			print = new /obj/effect/decal/cleanable/blood/tracks/dragged(T_in)
			print.add_tracks(direction, color, FALSE)

	if(istype(T_out))
		var/obj/effect/decal/cleanable/blood/tracks/print = LAZYACCESS(T_out.cleanables, CLEANABLE_TRACKS)
		if(print)
			if(!LAZYACCESS(print.steps_out, "[direction]"))
				print.add_tracks(direction, color, TRUE)
		else
			print = new /obj/effect/decal/cleanable/blood/tracks/dragged(T_out)
			print.add_tracks(direction, color, TRUE)

/datum/component/blood_trail/proc/stat_change(mob/living/carbon/target, new_stat, old_stat)
	SIGNAL_HANDLER
	if(new_stat == CONSCIOUS || new_stat == DEAD)
		qdel(src)

/datum/component/blood_trail/proc/on_body_position_change(mob/living/carbon/target, new_value, old_value)
	SIGNAL_HANDLER
	if(new_value != LYING_DOWN)
		qdel(src)

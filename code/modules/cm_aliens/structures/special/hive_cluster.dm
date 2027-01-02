#define CLUSTER_REPAIR_TIME (4 SECONDS)
#define CLUSTER_WEEDS_REGROWTH_TIME (15 SECONDS)
/// This is what decides the # of people that require nesting to put the 'pylon protection' into effect.
#define MOBS_NESTED_NEAR 2

/obj/effect/alien/resin/special/cluster
	name = XENO_STRUCTURE_CLUSTER
	desc = "A large clump of gooey mass. It rhythmically pulses, as if its pumping something into the weeds below..."
	icon = 'icons/mob/xenos/structures48x48.dmi'
	icon_state = "hive_cluster_idle"

	pixel_x = -8
	pixel_y = -8

	health = 1200
	block_range = 0

	var/node_type = /obj/effect/alien/weeds/node/pylon/cluster
	var/obj/effect/alien/weeds/node/node

	var/damaged = FALSE
	var/plasma_stored = 0
	var/plasma_required_to_repair = 300
	COOLDOWN_DECLARE(time_for_auto_repair)

	protection_level = TURF_PROTECTION_NONE
	var/list/weakrefs_of_bursted = list()
	var/nearby_hosts = 0

/obj/effect/alien/resin/special/cluster/Initialize(mapload, hive_ref)
	. = ..()
	node = place_node()
	if(node)
		for(var/turf/covered_turf in RANGE_TURFS(node.node_range, src))
			LAZYADD(covered_turf.linked_pylons, src)

	RegisterSignal(SSdcs, COMSIG_GLOB_BOOST_XENOMORPH_WALLS, PROC_REF(start_boost))
	RegisterSignal(SSdcs, COMSIG_GLOB_STOP_BOOST_XENOMORPH_WALLS, PROC_REF(stop_boost))

/obj/effect/alien/resin/special/cluster/get_examine_text(mob/user)
	. = ..()
	if(isxeno(user) || isobserver(user))
		. += "[SPAN_NOTICE("Cluster require at least [SPAN_BOLDNOTICE("2 nested")] hosts nearby or [SPAN_BOLDNOTICE("2 bursted")] hosts for CAS protection.")]"
		. += "[SPAN_NOTICE("How many required hosts has bursted: [SPAN_BOLDNOTICE("[weakrefs_of_bursted.len]/2")].")]"
		. += "[SPAN_NOTICE("Cluster Anti-CAS protection? [SPAN_BOLDNOTICE("[(protection_level == TURF_PROTECTION_CAS) ? "YES" : "NO"]")].")]"

/obj/effect/alien/resin/special/cluster/proc/update_minimap_icon()
	SSminimaps.remove_marker(src)
	SSminimaps.add_marker(src, get_minimap_flag_for_faction(linked_hive?.hivenumber), image('icons/ui_icons/map_blips.dmi', null, "cluster"))

/obj/effect/alien/resin/special/cluster/set_hive_data(atom/focused_atom, hivenumber)
	. = ..()
	update_minimap_icon()

/obj/effect/alien/resin/special/cluster/Destroy()
	if(node)
		for(var/turf/covered_turf as anything in RANGE_TURFS(node.node_range, src))
			LAZYREMOVE(covered_turf.linked_pylons, src)
			if(protection_level >= TURF_PROTECTION_CAS)
				covered_turf.update_resin_drips()
	weakrefs_of_bursted = null
	QDEL_NULL(node)
	return ..()

/obj/effect/alien/resin/special/cluster/attack_alien(mob/living/carbon/xenomorph/M)
	if(isxeno_builder(M) && M.a_intent == INTENT_HELP && M.hivenumber == linked_hive.hivenumber)
		do_repair(M) //This handles the delay itself.
		return XENO_NO_DELAY_ACTION
	else
		return ..()

/obj/effect/alien/resin/special/cluster/process()
	. = ..()
	scan_for_nested_roof()

	if(boosted_structure)

		if(!COOLDOWN_FINISHED(src, time_for_auto_repair))
			return

		if(health <= maxhealth)
			automatic_repair()

		COOLDOWN_START(src, time_for_auto_repair, 20 SECONDS) // 20 seconds because it takes 15 seconds for weeds to grow back.

/// Counts nested including any previous bursts up to MOBS_NESTED_NEAR and returns whether that number is met
/obj/effect/alien/resin/special/cluster/proc/count_nested()
	var/existing_bursted = length(weakrefs_of_bursted)
	if(existing_bursted >= MOBS_NESTED_NEAR)
		return TRUE

	var/num_nested = 0
	for(var/turf/scanned_turf in RANGE_TURFS(node.node_range, src))
		for(var/mob/living/carbon/human/nested_mob in scanned_turf)
			if(!HAS_TRAIT(nested_mob, TRAIT_NESTED))
				continue
			if(nested_mob.spawned_corpse)
				continue
			var/datum/weakref/nested_weakref = WEAKREF(nested_mob)
			if(nested_weakref in weakrefs_of_bursted)
				continue
			num_nested++
			if(nested_mob.chestburst)
				weakrefs_of_bursted += nested_weakref

			if(existing_bursted + num_nested >= MOBS_NESTED_NEAR)
				return TRUE

	return FALSE

/obj/effect/alien/resin/special/cluster/proc/scan_for_nested_roof()
	if(!node)
		return
	var/new_protection = count_nested() ? TURF_PROTECTION_CAS : TURF_PROTECTION_NONE
	if(protection_level == new_protection)
		return
	protection_level = new_protection
	for(var/turf/covered_turf as anything in RANGE_TURFS(node.node_range, src))
		covered_turf.update_resin_drips()

/obj/effect/alien/resin/special/cluster/proc/start_boost(source, hive_purchaser)
	SIGNAL_HANDLER
	if(hive_purchaser != src.linked_hive.hivenumber)
		return
	else
		boosted_structure = TRUE

/obj/effect/alien/resin/special/cluster/proc/stop_boost(source, hive_purchaser)
	SIGNAL_HANDLER
	if(hive_purchaser != src.linked_hive.hivenumber)
		return
	else
		boosted_structure = FALSE

/obj/effect/alien/resin/special/cluster/proc/automatic_repair()
	damaged = FALSE
	health = initial(health)
	for(var/obj/effect/alien/weeds/W as anything in node.children)
		if(get_dist(node, W) >= node.node_range)
			continue
		if(istype(W, /obj/effect/alien/weeds/weedwall))
			continue
		addtimer(CALLBACK(W, TYPE_PROC_REF(/obj/effect/alien/weeds, weed_expand), node), CLUSTER_WEEDS_REGROWTH_TIME, TIMER_UNIQUE)

/obj/effect/alien/resin/special/cluster/proc/do_repair(mob/living/carbon/xenomorph/xeno)
	if(!istype(xeno))
		return
	if(!xeno.plasma_max)
		return
	var/can_repair = damaged || health < maxhealth
	if(!can_repair)
		to_chat(xeno, SPAN_XENONOTICE("\The [name] is in good condition, you don't need to repair it."))
		return

	to_chat(xeno, SPAN_XENONOTICE("We begin adding the plasma to \the [name] to repair it."))
	xeno_attack_delay(xeno)
	if(!do_after(xeno, CLUSTER_REPAIR_TIME, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, src) || !can_repair)
		return

	var/amount_to_use = min(xeno.plasma_stored, (plasma_required_to_repair - plasma_stored))
	plasma_stored += amount_to_use
	xeno.plasma_stored -= amount_to_use

	if(plasma_stored < plasma_required_to_repair)
		to_chat(xeno, SPAN_WARNING("\The [name] requires [plasma_required_to_repair - plasma_stored] more plasma to repair it."))
		return

	damaged = FALSE
	plasma_stored = 0
	health = initial(health)

	if(!node)
		return
	for(var/obj/effect/alien/weeds/W as anything in node.children)
		if(get_dist(node, W) >= node.node_range)
			continue
		if(istype(W, /obj/effect/alien/weeds/weedwall))
			continue
		addtimer(CALLBACK(W, TYPE_PROC_REF(/obj/effect/alien/weeds, weed_expand), node), CLUSTER_WEEDS_REGROWTH_TIME, TIMER_UNIQUE)

	to_chat(xeno, SPAN_XENONOTICE("We have successfully repaired \the [name]."))
	playsound(loc, "alien_resin_build", 25)

/obj/effect/alien/resin/special/cluster/proc/place_node()
	var/obj/effect/alien/weeds/node/pylon/cluster/W = new node_type(loc, null, null, linked_hive)
	W.resin_parent = src
	return W


#undef CLUSTER_REPAIR_TIME
#undef CLUSTER_WEEDS_REGROWTH_TIME
#undef MOBS_NESTED_NEAR

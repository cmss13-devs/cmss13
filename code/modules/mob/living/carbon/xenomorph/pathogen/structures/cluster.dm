/obj/effect/alien/weeds/node/pylon/cluster/pathogen
	spread_on_semiweedable = TRUE

/obj/effect/alien/weeds/node/pylon/cluster/pathogen/set_parent_damaged()
	if(!resin_parent)
		return

	var/obj/effect/alien/resin/special/cluster/pathogen/parent_cluster = resin_parent
	parent_cluster.damaged = TRUE

/datum/construction_template/xenomorph/pathogen_cluster
	name = PATHOGEN_STRUCTURE_CLUSTER
	description = "Remote section of the confluence, grows confluence blight, and morphs into a blight pylon when placed near a communications tower."
	build_type = /obj/effect/alien/resin/special/cluster/pathogen
	build_icon_state = "hive_cluster"
	pixel_y = -8
	pixel_x = -8
	plasma_required = 50 * PATHOGEN_STRUCTURE_PLASMA_MULTIPLIER
	block_range = 0

/datum/construction_template/xenomorph/pathogen_cluster/set_structure_image()
	build_icon = 'icons/mob/pathogen/pathogen_structures48x48.dmi'


/obj/effect/alien/resin/special/cluster/pathogen
	name = PATHOGEN_STRUCTURE_CLUSTER
	desc = "A large clump of mycelium. It rhythmically pulses, as if its pumping something into the blight below..."
	icon = 'icons/mob/pathogen/pathogen_structures48x48.dmi'
	icon_state = "hive_cluster_idle"

	pixel_x = -8
	pixel_y = -8

	health = 1200
	block_range = 0

	node_type = /obj/effect/alien/weeds/node/pylon/cluster/pathogen
	var/obj/structure/machinery/telecomms/relay/preset/tower/mapcomms/linked_to = null //comms relay we are linked to if we are providing popper slots
	var/cocoons = 0
	COOLDOWN_DECLARE(COOLDOWN_POPPER_COCOON_SPAWN_CLUSTER)

/obj/effect/alien/resin/special/cluster/pathogen/Initialize(mapload, hive_ref)
	. = ..()
	if(ROUND_TIME > XENO_COMM_ACQUISITION_TIME) //we get poppers from pylons instead
		return
	for(var/obj/structure/machinery/telecomms/relay/preset/tower/mapcomms/to_link in orange(5, src.loc))
		if(isnull(to_link.patho_cluster))
			linked_to = to_link
			var/datum/hive_status/pathogen/patho_hive = linked_hive
			patho_hive.max_poppers += 2

/obj/effect/alien/resin/special/cluster/pathogen/Destroy()
	if(!isnull(linked_to))
		remove_link()
	QDEL_NULL(linked_to)
	return ..()

/obj/effect/alien/resin/special/cluster/pathogen/proc/remove_link() //pylon time
	var/datum/hive_status/pathogen/patho_hive = linked_hive
	patho_hive.max_poppers -= 2
	linked_to = null

/obj/effect/alien/resin/special/cluster/pathogen/process()
	. = ..()
	if(!isnull(linked_to))
		cocoons = 0
		for(var/obj/effect/alien/resin/special/popper_cocoon/growing_cocoons in orange(5, src.loc))
			cocoons++

		if(cocoons < 2)
			if(!COOLDOWN_FINISHED(src, COOLDOWN_POPPER_COCOON_SPAWN_CLUSTER))
				return
			spawn_popper_cocoon()
			COOLDOWN_START(src, COOLDOWN_POPPER_COCOON_SPAWN_CLUSTER, 1 MINUTES)

/obj/effect/alien/resin/special/cluster/pathogen/proc/spawn_popper_cocoon()
	var/turf/spawn_turf
	for(var/turf/potential_turf in orange(5, src.loc))
		var/failed = FALSE
		for(var/x_offset in -1 to 1)
			for(var/y_offset in -1 to 1)
				var/turf/turf_to_check = locate(potential_turf.x + x_offset, potential_turf.y + y_offset, potential_turf.z)
				if(turf_to_check.density)
					failed = TRUE
					break
				if(!turf_to_check.is_weedable)
					failed = TRUE
					break
				var/area/target_area = get_area(turf_to_check)
				if(target_area.flags_area & AREA_NOBURROW)
					failed = TRUE
					break
				for(var/obj/structure/struct in turf_to_check)
					if(struct.density)
						failed = TRUE
						break
				for(var/obj/effect/alien/resin/special in turf_to_check)
					failed = TRUE
					break
		if(!failed)
			spawn_turf = potential_turf
			break

	if(!spawn_turf)
		log_debug("Unable to find a valid spawn position for a popper cocoon at a cluster.")

	new /obj/effect/alien/resin/special/popper_cocoon(spawn_turf)
	return TRUE

/obj/effect/alien/resin/special/cluster/pathogen/update_minimap_icon()
	SSminimaps.remove_marker(src)
	SSminimaps.add_marker(src, get_minimap_flag_for_faction(linked_hive?.hivenumber), image('icons/mob/pathogen/neo_blips.dmi', null, "patho_cluster"))


/obj/effect/alien/weeds/node/pylon
	hivenumber = XENO_HIVE_PATHOGEN

/obj/effect/alien/resin/special/pylon/pathogen
	name = PATHOGEN_STRUCTURE_PYLON
	desc = "A towering spike of mycelium. Its base pulsates with large tendrils."
	icon = 'icons/mob/pathogen/pathogen_structures64x64.dmi'
	forced_hive = TRUE
	hivenumber = XENO_HIVE_PATHOGEN
	lesser_drone_spawn_limit = 0

/obj/effect/alien/resin/special/pylon/endgame/pathogen
	name = PATHOGEN_STRUCTURE_PYLON
	desc = "A towering spike of mycelium. Its base pulsates with large tendrils."
	icon = 'icons/mob/pathogen/pathogen_structures64x64.dmi'
	forced_hive = TRUE
	hivenumber = XENO_HIVE_PATHOGEN
	var/cocoons = 0
	COOLDOWN_DECLARE(COOLDOWN_POPPER_COCOON_SPAWN_PYLON)
	lesser_drone_spawn_limit = 0

/obj/effect/alien/resin/special/pylon/endgame/pathogen/process()
	. = ..()
	cocoons = 0
	for(var/obj/effect/alien/resin/special/popper_cocoon/growing_cocoons in orange(5, src.loc))
		cocoons++

	if(cocoons < 3)
		if(!COOLDOWN_FINISHED(src, COOLDOWN_POPPER_COCOON_SPAWN_PYLON))
			return
		spawn_popper_cocoon()
		COOLDOWN_START(src, COOLDOWN_POPPER_COCOON_SPAWN_PYLON, 1 MINUTES)

/obj/effect/alien/resin/special/pylon/endgame/pathogen/proc/spawn_popper_cocoon()
	var/turf/spawn_turf
	for(var/turf/potential_turf in orange(5, src.loc))
		var/failed = FALSE
		for(var/x_offset in -1 to 1)
			for(var/y_offset in -1 to 1)
				var/turf/turf_to_check = locate(potential_turf.x + x_offset, potential_turf.y + y_offset, potential_turf.z)
				if(turf_to_check.density)
					failed = TRUE
					break
				if(!turf_to_check.is_weedable)
					failed = TRUE
					break
				var/area/target_area = get_area(turf_to_check)
				if(target_area.flags_area & AREA_NOBURROW)
					failed = TRUE
					break
				for(var/obj/structure/struct in turf_to_check)
					if(struct.density)
						failed = TRUE
						break
				for(var/obj/effect/alien/resin/special in turf_to_check)
					failed = TRUE
					break
		if(!failed)
			spawn_turf = potential_turf
			break

	if(!spawn_turf)
		log_debug("Unable to find a valid spawn position for a popper cocoon at a comms pylon.")

	new /obj/effect/alien/resin/special/popper_cocoon(spawn_turf)
	return TRUE

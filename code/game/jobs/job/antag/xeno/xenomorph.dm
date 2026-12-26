
/datum/job/antag/xenos
	title = JOB_XENOMORPH
	role_ban_alternative = "Alien"
	flags_startup_parameters = ROLE_ADD_TO_DEFAULT|ROLE_CUSTOM_SPAWN
	supervisors = "Queen"
	selection_class = "job_xeno"
	spawn_positions = -1
	total_positions = -1
	scaled = TRUE
	role_weight = 1

/datum/job/antag/xenos/proc/calculate_extra_spawn_positions(count)
	return max((floor(count * INITIAL_XENO_TO_MARINE_RATIO)), 0)

/datum/job/antag/xenos/proc/calculate_remainder_spawn_positions(count)
	return count % (1 / INITIAL_XENO_TO_MARINE_RATIO)

/datum/job/antag/xenos/set_spawn_positions(count)
	spawn_positions = max((floor(count * INITIAL_XENO_TO_MARINE_RATIO)), 1)
	total_positions = spawn_positions

/datum/job/antag/xenos/spawn_in_player(mob/new_player/new_player)
	. = ..()
	var/mob/living/carbon/human/character = .

	if(GLOB.pathogen_round)
		transform_to_xeno(character, XENO_HIVE_PATHOGEN)
	else
		transform_to_xeno(character, XENO_HIVE_NORMAL)

/datum/job/antag/xenos/proc/transform_to_xeno(mob/living/carbon/human/human_to_transform, hive_index)
	var/datum/mind/new_xeno = human_to_transform.mind
	new_xeno.setup_xeno_stats()
	var/datum/hive_status/hive = GLOB.hive_datum[hive_index]

	human_to_transform.first_xeno = TRUE
	human_to_transform.set_stat(UNCONSCIOUS)
	var/obj/effect/landmark/xeno_spawn/xeno_spawn = pick(GLOB.xeno_spawns)
	human_to_transform.forceMove(get_turf(xeno_spawn))

	if(istype(xeno_spawn) && xeno_spawn.species)
		human_to_transform.set_species(xeno_spawn.species)
	else
		var/list/survivor_types = SSmapping.configs[GROUND_MAP].get_relevant_survivor_types()
		arm_equipment(human_to_transform, pick(survivor_types), FALSE, FALSE)

	for(var/obj/item/device/radio/radio in human_to_transform.contents_recursive())
		radio.listening = FALSE

	human_to_transform.job = title
	human_to_transform.spawned_corpse = TRUE

	human_to_transform.apply_damage(50, BRUTE)

	//placing the nests on walls logic
	if(!istype(xeno_spawn) || !xeno_spawn.species)
		var/count = 0
		var/obj/structure/bed/nest/start_nest
		var/start_nest_type = /obj/structure/bed/nest
		if(hive_index == XENO_HIVE_PATHOGEN)
			start_nest_type = /obj/structure/bed/nest/pathogen
		var/list/turf/list_to_search = list(get_turf(human_to_transform))
		while(isnull(start_nest))
			count++
			var/list/turf/new_entries = list()
			for(var/turf/turf_to_search in list_to_search)
				new_entries |=  list(get_step(turf_to_search, NORTH), get_step(turf_to_search, SOUTH), get_step(turf_to_search, EAST), get_step(turf_to_search, WEST))
			var/list/turf/bad_entries = list()
			for(var/turf/open/found_open_turf in new_entries)
				for(var/obj/found_object in found_open_turf)
					if(istype(found_object, /obj/structure/window/framed) || found_object.density)
						bad_entries |= found_open_turf
			for(var/turf/closed/wall/wall_in_range in new_entries)
				var/list/turf/neighbor_turfs = list(get_step(wall_in_range, SOUTH), get_step(wall_in_range, EAST), get_step(wall_in_range, WEST))
				for(var/turf/open/ground_in_range in neighbor_turfs)
					var/area/in_range_area = get_area(ground_in_range)
					if(in_range_area.flags_area & AREA_NOBURROW)
						continue
					var/finish_proc = TRUE
					for(var/obj/found_object in ground_in_range)
						if(istype(found_object, /obj/structure/bed/nest/) || found_object.density)
							finish_proc = FALSE
							break
					if(finish_proc)
						human_to_transform.forceMove(ground_in_range)
						start_nest = new start_nest_type(human_to_transform.loc) //Create a new nest for the host
						start_nest.dir = get_dir(human_to_transform,wall_in_range)
						break
				bad_entries |= wall_in_range //no viable turfs found for this wall; we remove it
			new_entries -= bad_entries
			list_to_search = new_entries
			if(count > 20) // we don't got all day, we got a game to play baby!
				start_nest = new start_nest_type(human_to_transform.loc)
				start_nest.dir = NORTH
				break

		human_to_transform.statistic_exempt = TRUE
		human_to_transform.set_buckled(start_nest)
		human_to_transform.setDir(start_nest.dir)
		start_nest.buckled_mob = human_to_transform
		start_nest.afterbuckle(human_to_transform)

	var/obj/item/alien_embryo/embryo
	var/mob_path = /mob/living/carbon/xenomorph/larva
	if(hive_index == XENO_HIVE_PATHOGEN)
		embryo = new /obj/item/alien_embryo/bloodburster(human_to_transform) //Put the initial larva in a host
		mob_path = /mob/living/carbon/xenomorph/bloodburster
	else
		embryo = new /obj/item/alien_embryo(human_to_transform) //Put the initial larva in a host
	embryo.stage = 5 //Give the embryo a head-start (make the larva burst instantly)
	embryo.hivenumber = hive.hivenumber
	embryo.start_bursting(new mob_path(human_to_transform), human_to_transform)

/datum/job/antag/xenos/equip_job(mob/living/M)
	return

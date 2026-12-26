/*
Like with cm_initialize.dm, these procs exist to quickly populate classic CM game modes.
Specifically for processing, announcing completion, and so on. Simply plug in these procs
in to the appropriate slots, like the in the example game modes, and you're good to go.
This is meant for infestation type game modes for right now (marines vs. aliens, with a chance
of predators), but can be added to include variant game modes (like humans vs. humans).
*/

//If the queen is dead after a period of time, this will end the game.
/datum/game_mode/proc/check_queen_status()
	return

//===================================================\\

				//ANNOUNCE COMPLETION\\

//===================================================\\

/datum/game_mode/proc/declare_completion_announce_fallen_soldiers()
	set waitfor = 0
	sleep(2 SECONDS)
	GLOB.fallen_list += GLOB.fallen_list_cross
	if(length(GLOB.fallen_list))
		var/dat = "<br>"
		dat += SPAN_ROUNDBODY("In Flanders fields...<br>")
		dat += SPAN_CENTERBOLD("In memoriam of our fallen soldiers: <br>")
		for(var/i = 1 to length(GLOB.fallen_list))
			if(i != length(GLOB.fallen_list))
				dat += "[GLOB.fallen_list[i]], "
			else
				dat += "[GLOB.fallen_list[i]].<br>"
		to_world("[dat]")


/datum/game_mode/proc/declare_completion_announce_xenomorphs()
	set waitfor = 0
	sleep(2 SECONDS)
	if(LAZYLEN(xenomorphs) || LAZYLEN(dead_queens))
		var/dat = "<br>"
		dat += SPAN_ROUNDBODY("<br>The xenomorph Queen(s) were:")
		var/mob/living/carbon/xenomorph/xeno_mob
		for (var/msg in dead_queens)
			dat += msg
		for(var/datum/mind/xeno_mind in xenomorphs)
			if(!istype(xeno_mind))
				continue

			xeno_mob = xeno_mind.current
			if(!xeno_mob || !xeno_mob.loc)
				xeno_mob = xeno_mind.original
			if(xeno_mob && xeno_mob.loc && isqueen(xeno_mob) && xeno_mob.stat != DEAD) // Dead queens handled separately
				dat += "<br>[xeno_mob.full_designation] was [xeno_mob] [SPAN_BOLDNOTICE("(SURVIVED)")]"

		to_world("[dat]")

/datum/game_mode/proc/declare_completion_announce_predators()
	set waitfor = 0
	sleep(2 SECONDS)
	var/dat = ""
	if(length(yautja_hunters))
		dat += SPAN_ROUNDBODY("<br><br>The Yautja Hunting Party was:")
		for(var/entry in yautja_hunters)
			dat += "<br>[entry] was [yautja_hunters[entry]["Name"]] [SPAN_BOLDNOTICE("([yautja_hunters[entry]["Status"]])")]"
	if(length(yautja_youngbloods))
		dat += SPAN_ROUNDBODY("<br><br>The Yautja Young-Bloods were:")
		for(var/entry in yautja_youngbloods)
			dat += "<br>[entry] was [yautja_youngbloods[entry]["Name"]] [SPAN_BOLDNOTICE("([yautja_youngbloods[entry]["Status"]])")]"
	if(length(yautja_stranded))
		dat += SPAN_ROUNDBODY("<br><br>The Stranded Yautja were:")
		for(var/entry in yautja_stranded)
			dat += "<br>[entry] was [yautja_stranded[entry]["Name"]] [SPAN_BOLDNOTICE("([yautja_stranded[entry]["Status"]])")]"
	if(length(yautja_badbloods))
		dat += SPAN_ROUNDBODY("<br><br>The Yautja Bad-Bloods were:")
		for(var/entry in yautja_badbloods)
			dat += "<br>[entry] was [yautja_badbloods[entry]["Name"]] [SPAN_BOLDNOTICE("([yautja_badbloods[entry]["Status"]])")]"
	if(dat)
		to_world("[dat]")

/datum/game_mode/proc/declare_completion_announce_colony_joes()
	if(length(colony_joes))
		var/dat = "<br>"
		dat += SPAN_ROUNDBODY("<br>The Colony Working Joes were:")
		for(var/entry in colony_joes)
			dat += "<br>[entry] was [colony_joes[entry]["Name"]] [SPAN_BOLDNOTICE("([colony_joes[entry]["Status"]])")]"
		to_world("[dat]")


/datum/game_mode/proc/declare_completion_announce_medal_awards()
	set waitfor = 0
	sleep(2 SECONDS)
	if(length(GLOB.medal_awards))
		var/dat = "<br>"
		dat +=  SPAN_ROUNDBODY("<br>Medal and Ribbon Awards:")
		for(var/recipient in GLOB.medal_awards)
			var/datum/recipient_awards/recipient_award = GLOB.medal_awards[recipient]
			for(var/i in 1 to length(recipient_award.medal_names))
				dat += "<br><b>[recipient_award.recipient_rank] [recipient]</b> is awarded [recipient_award.posthumous[i] ? "posthumously " : ""]the <span class='boldnotice'>[recipient_award.medal_names[i]]</span>: \'<i>[recipient_award.medal_citations[i]]</i>\'."
		to_world(dat)
	if(length(GLOB.jelly_awards))
		var/dat = "<br>"
		dat +=  SPAN_ROUNDBODY("<br>Royal Jelly Awards:")
		for(var/recipient in GLOB.jelly_awards)
			var/datum/recipient_awards/recipient_award = GLOB.jelly_awards[recipient]
			for(var/i in 1 to length(recipient_award.medal_names))
				dat += "<br><b>[recipient]</b> is awarded [recipient_award.posthumous[i] ? "posthumously " : ""]a <span class='boldnotice'>[recipient_award.medal_names[i]]</span>: \'<i>[recipient_award.medal_citations[i]]</i>\'[recipient_award.giver_rank[i] ? " by [recipient_award.giver_rank[i]]" : ""][recipient_award.giver_name[i] ? " ([recipient_award.giver_name[i]])" : ""]."
		to_world(dat)

/datum/game_mode/proc/declare_fun_facts()
	set waitfor = 0
	sleep(2 SECONDS)
	to_chat_spaced(world, margin_bottom = 0, html = SPAN_ROLE_BODY("|______________________|"))
	to_world(SPAN_ROLE_HEADER("FUN FACTS"))
	var/list/fact_types = shuffle(subtypesof(/datum/random_fact))
	var/facts_so_far = 0
	for(var/fact_type as anything in fact_types)
		var/datum/random_fact/fact_human = new fact_type(check_human=TRUE, check_xeno=FALSE)
		if(fact_human.announce())
			facts_so_far++
		if(facts_so_far >= MAX_FACTION_FACTS_TO_ANNOUNCE)
			break
	facts_so_far = 0
	for(var/fact_type as anything in fact_types)
		var/datum/random_fact/fact_xeno = new fact_type(check_human=FALSE, check_xeno=TRUE)
		if(fact_xeno.announce())
			facts_so_far++
		if(facts_so_far >= MAX_FACTION_FACTS_TO_ANNOUNCE)
			break
	to_chat_spaced(world, margin_top = 0, html = SPAN_ROLE_BODY("|______________________|"))

//===================================================\\

					//HELPER PROCS\\

//===================================================\\

//Spawns a larva in an appropriate location
/datum/game_mode/proc/spawn_latejoin_larva()
	var/mob/living/carbon/xenomorph/new_xeno
	if(GLOB.pathogen_round)
		new_xeno = new /mob/living/carbon/xenomorph/bloodburster(get_turf(pick(GLOB.xeno_spawns)))
	else
		new_xeno = new /mob/living/carbon/xenomorph/larva(get_turf(pick(GLOB.xeno_spawns)))
	new_xeno.visible_message(SPAN_XENODANGER("A larva suddenly burrows out of the ground!"),
	SPAN_XENODANGER("You burrow out of the ground and awaken from your slumber. For the Hive!"))
	new_xeno << sound('sound/effects/xeno_newlarva.ogg')

// Open podlocks with the given ID if they aren't already opened.
// DO NOT USE THIS WITH ID's CORRESPONDING TO SHUTTLES OR THEY WILL BREAK!
/datum/game_mode/proc/open_podlocks(podlock_id)
	for(var/obj/structure/machinery/door/poddoor/M in GLOB.machines)
		if(M.id == podlock_id && M.density)
			M.open()

// Variables for the below function that we need to keep throught the round
GLOBAL_VAR_INIT(peak_humans, 1)
GLOBAL_VAR_INIT(peak_xenos, 1)

// 30 minutes in (we will add to that!)
GLOBAL_VAR_INIT(last_xeno_bioscan, 30 MINUTES)
// 30 minutes in (we will add to that!)
GLOBAL_VAR_INIT(last_human_bioscan, 30 MINUTES)
// 5 minutes in
GLOBAL_VAR_INIT(next_predator_bioscan, 5 MINUTES)
// 30 minutes in
GLOBAL_VAR_INIT(next_admin_bioscan, 30 MINUTES)

/// Asks the user (optional) to pick the primary LZ if both LZ1 and LZ2 exist and it hasn't been set yet
/// If only one, or no user, it will pick the first available
/datum/game_mode/proc/pick_a_lz(mob/user)
	if(active_lz)
		return

	var/lz1 = locate(/obj/structure/machinery/computer/shuttle/dropship/flight/lz1)
	var/lz2 = locate(/obj/structure/machinery/computer/shuttle/dropship/flight/lz2)

	if(lz1 && lz2 && user)
		var/lz_choices = list("LZ 1", "LZ 2")
		var/new_lz = tgui_input_list(user, "Select primary LZ", "LZ Select", lz_choices)
		if(!new_lz)
			return
		if(new_lz == "LZ 1")
			select_lz(lz1)
		else
			select_lz(lz2)
		return

	if(lz1 || lz2)
		select_lz(lz1 || lz2)
		return

	CRASH("No /obj/structure/machinery/computer/shuttle/dropship/flight/lz1 or lz2 found!")

/datum/game_mode/proc/select_lz(obj/structure/machinery/computer/shuttle/dropship/flight/console)
	if(active_lz)
		return
	active_lz = console
	// The announcement to all Humans.
	var/name = "[MAIN_AI_SYSTEM] Operation Staging Order"
	var/input = "Command Order Issued.\n\n[get_area(active_lz)] has been designated as the primary landing zone."
	marine_announcement(input, name)

/datum/game_mode/proc/announce_bioscans()
	//Depending on how either side is doing, we speed up the bioscans
	//Formula is - last bioscan time, plus 30 minutes multiplied by ratio of current pop divided by highest pop
	//So if you have peak 30 xenos, if you still have 30 xenos, humans will have to wait 30 minutes between bioscans
	//But if you fall down to 15 xenos, humans will get them every 15 minutes
	//But never more often than 5 minutes apart
	var/nextXenoBioscan = GLOB.last_xeno_bioscan + max(30 MINUTES * length(GLOB.alive_human_list) / GLOB.peak_humans, 5 MINUTES)
	var/nextHumanBioscan = GLOB.last_human_bioscan + max(30 MINUTES * length(GLOB.living_xeno_list) / GLOB.peak_xenos, 5 MINUTES)
	GLOB.bioscan_data.get_scan_data()
	if(world.time > GLOB.next_predator_bioscan)
		GLOB.bioscan_data.yautja_bioscan()//Also does ghosts
		GLOB.next_predator_bioscan += 5 MINUTES//5 minutes, straight

	if(world.time > nextXenoBioscan)
		GLOB.last_xeno_bioscan = world.time
		GLOB.bioscan_data.qm_bioscan()

	if(world.time > nextHumanBioscan)
		GLOB.last_human_bioscan = world.time
		GLOB.bioscan_data.ares_bioscan()

/// Counts xenos without checking if they're a hive that can delay the round or if they're in an area ignored by bioscan
/datum/game_mode/proc/count_xenos(list/z_levels = SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED, ZTRAIT_MARINE_MAIN_SHIP)))
	var/num_xenos = 0
	for(var/mob/living/carbon/xenomorph/current as anything in GLOB.living_xeno_list)
		var/turf/xeno_loc = get_turf(current)
		if(!xeno_loc)
			continue

		var/in_z_levels = (xeno_loc.z in z_levels)
		if(!in_z_levels && SSinterior.in_interior(xeno_loc))
			var/datum/interior/current_interior = SSinterior.get_interior_by_coords(xeno_loc.x, xeno_loc.y, xeno_loc.z)
			if(current_interior?.exterior?.loc)
				xeno_loc = current_interior.exterior.loc
				in_z_levels = (xeno_loc.z in z_levels) && !should_block_game_interaction(xeno_loc)

		if(in_z_levels && !istype(current.loc, /turf/open/space) && !istype(current.loc, /area/adminlevel/ert_station/fax_response_station))
			if(should_block_game_interaction(current))
				continue
			num_xenos++

	return num_xenos

/datum/game_mode/proc/count_humans_and_xenos_debug() // TODO: Remove this
	return count_humans_and_xenos(SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND)))

/datum/game_mode/proc/is_holding(atom/target)
	return FALSE

/// Counts living mobs in the form of list(humans,xenos) that aren't hosts, nested, or in an area that avoids bioscan (if non-human) and can delay the round
/datum/game_mode/proc/count_humans_and_xenos(list/z_levels = SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED, ZTRAIT_MARINE_MAIN_SHIP)))
	var/num_humans = 0
	var/num_xenos = 0

	for(var/mob/current as anything in GLOB.alive_mob_list)
		var/turf/person_loc = get_turf(current)
		if(!person_loc)
			continue

		var/in_z_levels = (person_loc.z in z_levels)
		if(!in_z_levels && SSinterior.in_interior(person_loc))
			var/datum/interior/current_interior = SSinterior.get_interior_by_coords(person_loc.x, person_loc.y, person_loc.z)
			if(current_interior?.exterior?.loc)
				person_loc = current_interior.exterior.loc
				in_z_levels = (person_loc.z in z_levels) && !should_block_game_interaction(person_loc)

		if(in_z_levels && !istype(person_loc.loc, /turf/open/space) && !istype(person_loc.loc, /area/adminlevel/ert_station/fax_response_station))
			if(should_block_game_interaction(current))
				continue

			if(ishuman(current) && !isyautja(current) && !(current.status_flags & XENO_HOST) && !iszombie(current))
				var/mob/living/carbon/human/current_human = current
				if(HAS_TRAIT(current_human, TRAIT_NESTED) || is_holding(current_human))
					continue
				if((current_human.species?.name == "Human" || current_human.is_important) && !current_human.hivenumber) //only real humans count, or those we have set to also be included
					num_humans++
			else
				var/area/area = get_area(current)
				if(isxeno(current))
					var/mob/living/carbon/xenomorph/xeno = current
					if(!xeno.counts_for_roundend)
						continue
					var/datum/hive_status/xeno_hive = GLOB.hive_datum[xeno.hivenumber]
					if(!xeno_hive || (xeno_hive.need_round_end_check && !xeno_hive.can_delay_round_end(xeno)))
						continue
					if (area.flags_area & AREA_AVOID_BIOSCAN)
						continue
					num_xenos++
				else if(iszombie(current))
					if (area.flags_area & AREA_AVOID_BIOSCAN)
						continue
					num_xenos++

	return list(num_humans,num_xenos)

/datum/game_mode/proc/count_marines_and_pmcs(list/z_levels = SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED, ZTRAIT_MARINE_MAIN_SHIP)))
	var/num_marines = 0
	var/num_pmcs = 0

	for(var/i in GLOB.alive_human_list)
		var/mob/M = i
		if(is_holding(M))
			continue
		if(M.z && (M.z in z_levels) && !istype(M.loc, /turf/open/space) && !istype(M.loc, /area/adminlevel/ert_station/fax_response_station))
			if(M.faction in FACTION_LIST_WY)
				num_pmcs++
			else if(M.faction == FACTION_MARINE)
				num_marines++

	return list(num_marines,num_pmcs)

/datum/game_mode/proc/count_marines(list/z_levels = SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED, ZTRAIT_MARINE_MAIN_SHIP)))
	var/num_marines = 0

	for(var/i in GLOB.alive_human_list)
		var/mob/M = i
		if(HAS_TRAIT(M, TRAIT_NESTED) || is_holding(M))
			continue
		if(M.z && (M.z in z_levels) && !istype(M.loc, /turf/open/space) && !istype(M.loc, /area/adminlevel/ert_station/fax_response_station))
			if(M.faction == FACTION_MARINE)
				num_marines++

	return num_marines

/datum/game_mode/proc/count_per_faction(list/z_levels = SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED, ZTRAIT_MARINE_MAIN_SHIP)))
	var/num_marines = 0
	var/num_WY = 0
	var/num_UPP = 0
	var/num_CLF = 0
	var/num_TWE = 0
	var/num_headcount = 0

	for(var/mob/living/carbon/human/current_human as anything in GLOB.alive_human_list)
		if(is_holding(current_human))
			continue
		if(!(current_human.z && (current_human.z in z_levels) && !istype(current_human.loc, /turf/open/space) && !istype(current_human.loc, /area/adminlevel/ert_station/fax_response_station)))
			continue
		if(current_human.faction in FACTION_LIST_WY)
			num_WY++
			num_headcount++
			continue
		if(current_human.faction == FACTION_UPP)
			num_UPP++
			num_headcount++
			continue
		if(current_human.faction == FACTION_CLF)
			num_CLF++
			num_headcount++
			continue
		if(current_human.faction in FACTION_LIST_TWE)
			num_TWE++
			num_headcount++
			continue
		if(current_human.faction == FACTION_MARINE)
			num_marines++
			num_headcount++
			continue
		num_headcount++
	return list("marine_headcount" = num_marines,"WY_headcount" = num_WY,"UPP_headcount" = num_UPP,"CLF_headcount" = num_CLF,"TWE_headcount" = num_TWE,"total_headcount" = num_headcount)

/*
#undef QUEEN_DEATH_COUNTDOWN
#undef MODE_INFESTATION_X_MAJOR
#undef MODE_INFESTATION_M_MAJOR
#undef MODE_INFESTATION_X_MINOR
#undef MODE_INFESTATION_M_MINOR
#undef MODE_INFESTATION_DRAW_DEATH
#undef MODE_BATTLEFIELD_W_MAJOR
#undef MODE_BATTLEFIELD_M_MAJOR
#undef MODE_BATTLEFIELD_W_MINOR
#undef MODE_BATTLEFIELD_M_MINOR
#undef MODE_BATTLEFIELD_DRAW_STALEMATE
#undef MODE_BATTLEFIELD_DRAW_DEATH
#undef MODE_GENERIC_DRAW_NUKE*/

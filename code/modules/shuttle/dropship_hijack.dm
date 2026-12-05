#define HIJACK_CRASH_SITE_OFFSET_X 0
#define HIJACK_CRASH_SITE_OFFSET_Y 0

/datum/dropship_hijack
	var/obj/docking_port/mobile/shuttle
	var/obj/docking_port/stationary/crash_site
	var/target_ship_section
	var/hijacked_bypass_aa = FALSE
	var/final_announcement = FALSE

/datum/dropship_hijack/almayer/proc/crash_landing()
	var/list/z_levels = SSmapping.levels_by_trait(ZTRAIT_MARINE_MAIN_SHIP)
	//break APCs
	for(var/obj/structure/machinery/power/apc/apc in GLOB.machines)
		if(!(apc.z in z_levels))
			continue
		if(prob(apc.crash_break_probability))
			apc.overload_lighting()
			apc.set_broken()

	var/centre_x = crash_site.x + (crash_site.width / 2)
	//determine outside of ship location
	var/y_travel = 1
	var/obj/outer_target = new()
	outer_target.x = centre_x
	outer_target.y = ALMAYER_DECK_BOUNDARY
	outer_target.z = crash_site.z
	if(crash_site.y < ALMAYER_DECK_BOUNDARY)
		outer_target.y = 1

	// find the outer point of the ship, the first turf that is not space
	while(outer_target.y > 1 && istype(get_turf(outer_target), /turf/open/space))
		outer_target.y += y_travel

	// draw a line of explosions to the landing site
	while(outer_target.y < crash_site.y)
		outer_target.y += (y_travel * 5)
		var/turf/sploded = locate(outer_target.x + rand(-3, 3), outer_target.y, crash_site.z)
		if(!sploded)
			continue

		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), sploded, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(flame_radius), create_cause_data("dropship crash"), 6, sploded, 10, 5, FLAMESHAPE_DEFAULT, null)
		if(crash_site.zdepth > 0)
			var/turf/turf_above = SSmapping.get_turf_above(sploded)
			if(turf_above)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), turf_above, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))

	qdel(outer_target)
	// landing site explosion code
	var/explonum = rand(10,15)
	for(var/j = 0; j < explonum; j++)
		var/turf/sploded = locate(crash_site.x + rand(-5, 15), crash_site.y + rand(-5, 25), crash_site.z)
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), sploded, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))
		if(crash_site.zdepth > 0)
			var/turf/turf_above = SSmapping.get_turf_above(sploded)
			if(turf_above)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), turf_above, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))

	// Break the ultra-reinforced windows.
	// Break the briefing windows.
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_HIJACK_IMPACTED)
	RegisterSignal(SSdcs, COMSIG_GLOB_HIJACK_LANDED, PROC_REF(finish_landing))

	// Sleep while the explosions do their job
	var/explosion_alive = TRUE
	while(explosion_alive)
		explosion_alive = FALSE
		for(var/datum/automata_cell/explosion/existing_cell as anything in GLOB.cellauto_cells)
			if(existing_cell.explosion_cause_data && existing_cell.explosion_cause_data.cause_name == "dropship crash")
				explosion_alive = TRUE
				break
		sleep(10)

/datum/dropship_hijack/almayer/proc/finish_landing()
	SShijack.announce_status_on_crash()
	SSticker.hijack_ocurred()

/datum/dropship_hijack/almayer/proc/fire()
	if(!shuttle || !crash_site)
		return FALSE
	shuttle.callTime = DROPSHIP_CRASH_TRANSIT_DURATION * GLOB.ship_alt
	GLOB.alt_ctrl_disabled = TRUE
	SSshuttle.moveShuttle(shuttle.id, crash_site.id, TRUE)
	return TRUE

/datum/dropship_hijack/almayer/proc/target_crash_site(ship_section)
	target_ship_section = ship_section
	var/turf/target = get_crashsite_turf(ship_section)
	if(!target)
		to_chat(usr, SPAN_WARNING("No area available."))
		return

	var/obj/docking_port/stationary/marine_dropship/crash_site/target_site = new()
	crash_site = target_site
	var/turf/offset_target = locate(target.x + HIJACK_CRASH_SITE_OFFSET_X, target.y + HIJACK_CRASH_SITE_OFFSET_Y, target.z)
	if(!offset_target)
		offset_target = target // Welp the offsetting failed so...
	target_site.forceMove(offset_target)

	target_site.name = "[shuttle] crash site"
	target_site.id = "crash_site_[shuttle.id]"

/datum/dropship_hijack/almayer/proc/check()
	check_AA()
	check_final_approach()

/datum/dropship_hijack/almayer/proc/check_AA()
	// we are in flight during a hijack without bypassing AA
	if(shuttle.mode != SHUTTLE_CALL || hijacked_bypass_aa)
		return

	// if our duration isn't far enough away
	if(shuttle.timeLeft(1) > (shuttle.callTime / 2))
		return

	// if the AA site matches target site
	if(target_ship_section == GLOB.almayer_aa_cannon.protecting_section)
		var/list/remaining_crash_sites = GLOB.almayer_ship_sections.Copy()
		remaining_crash_sites -= target_ship_section
		var/new_target_ship_section = pick(remaining_crash_sites)
		var/turf/target = get_crashsite_turf(new_target_ship_section)
		var/turf/offset_target = locate(target.x + HIJACK_CRASH_SITE_OFFSET_X, target.y + HIJACK_CRASH_SITE_OFFSET_Y, target.z)
		if(!offset_target)
			offset_target = target // Welp the offsetting failed so...
		crash_site.forceMove(offset_target)
		marine_announcement("A hostile aircraft on course for the [target_ship_section] has been successfully deterred.", "IX-50 MGAD System", logging = ARES_LOG_SECURITY)
		target_ship_section = new_target_ship_section
		// TODO mobs not alerted
		for(var/area/internal_area in shuttle.shuttle_areas)
			for(var/turf/internal_turf in internal_area)
				for(var/mob/M in internal_turf)
					to_chat(M, SPAN_DANGER("The ship jostles violently as explosions rock the ship!"))
					to_chat(M, SPAN_DANGER("You feel the ship turning sharply as it adjusts its course!"))
					shake_camera(M, 60, 2)
			playsound_area(internal_area, 'sound/effects/antiair_explosions.ogg')

	hijacked_bypass_aa = TRUE

/datum/dropship_hijack/almayer/proc/check_final_approach()
	// if our duration isn't far enough away
	if(shuttle.mode != SHUTTLE_CALL)
		return

	if(shuttle.timeLeft(1) > 10 SECONDS) // This time must be less than /obj/docking_port/mobile/marine_dropship/proc/stealth_hijack_check()
		return

	if(final_announcement)
		return

	shuttle.crashing = TRUE

	marine_announcement("DROPSHIP ON COLLISION COURSE. CRASH IMMINENT." , "EMERGENCY", 'sound/AI/dropship_emergency.ogg', logging = ARES_LOG_SECURITY)

	notify_ghosts(header = "Dropship Collision", message = "The dropship is about to impact [get_area_name(crash_site)]!", source = crash_site, extra_large = TRUE)
	SScmtv.spectate_event("Dropship Impact", crash_site, 40 SECONDS)
	final_announcement = TRUE

	playsound_area(get_area(crash_site), 'sound/effects/engine_landing.ogg', 100)
	playsound_area(get_area(crash_site), channel = SOUND_CHANNEL_AMBIENCE, status = SOUND_UPDATE)

	addtimer(CALLBACK(src, PROC_REF(do_dropship_incoming_sound)), 13 SECONDS)

	addtimer(CALLBACK(src, PROC_REF(disable_latejoin)), 3 MINUTES) // latejoin cryorines have 3 minutes to get the hell out

/datum/dropship_hijack/almayer/proc/do_dropship_incoming_sound()
	for(var/area/internal_area in shuttle.shuttle_areas)
		playsound_area(internal_area, 'sound/effects/dropship_incoming.ogg', vol = 75)
	playsound_z(SSmapping.levels_by_trait(ZTRAIT_MARINE_MAIN_SHIP), 'sound/effects/dropship_incoming.ogg', volume = 75)

	addtimer(CALLBACK(src, PROC_REF(do_dropship_collision_sound)), 7 SECONDS)

/datum/dropship_hijack/almayer/proc/do_dropship_collision_sound()
	playsound_z(SSmapping.levels_by_trait(ZTRAIT_MARINE_MAIN_SHIP), 'sound/effects/dropship_crash.ogg', volume = 75)

/datum/dropship_hijack/almayer/proc/disable_latejoin()
	GLOB.enter_allowed = FALSE

/datum/dropship_hijack/almayer/proc/get_crashsite_turf(ship_section)
	var/list/turfs = list()
	switch(ship_section)
		if("Upper deck Foreship")
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/cells)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/cic_hallway)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/cryo)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/evidence_storage)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/general_equipment)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/lobby)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/starboard_hallway)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/perma)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/processing)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/medical)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/chief_mp_office)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/visitation)
			turfs += get_area_turfs(/area/ship/almayer/shipboard/brig/visitation_waiting)
			turfs += get_area_turfs(/area/ship/almayer/command/cichallway)
			turfs += get_area_turfs(/area/ship/almayer/command/cic)
			turfs += get_area_turfs(/area/ship/sulaco/hallway/central_hall2)
			turfs += get_area_turfs(/area/ship/sulaco/hallway/central_hall)
			turfs += get_area_turfs(/area/ship/sulaco/bridge/quarters)
		if("Upper deck Midship")
			turfs += get_area_turfs(/area/ship/almayer/medical/morgue)
			turfs += get_area_turfs(/area/ship/almayer/medical/upper_medical)
			turfs += get_area_turfs(/area/ship/almayer/medical/medical_science)
			turfs += get_area_turfs(/area/ship/almayer/medical/hydroponics)
			turfs += get_area_turfs(/area/ship/sulaco/briefing)
			turfs += get_area_turfs(/area/ship/sulaco/cafeteria)
			turfs += get_area_turfs(/area/ship/sulaco/marine)
			turfs += get_area_turfs(/area/ship/sulaco/showers)
		if("Upper deck Aftship")
			turfs += get_area_turfs(/area/ship/almayer/engineering/upper_engineering)
			turfs += get_area_turfs(/area/ship/almayer/engineering/laundry)
			turfs += get_area_turfs(/area/ship/sulaco/cargo/office)
			turfs += get_area_turfs(/area/ship/sulaco/hallway/central_hall3)
			turfs += get_area_turfs(/area/ship/sulaco/engineering/storage)
			turfs += get_area_turfs(/area/ship/sulaco/engineering)
		if("Lower deck Foreship")
			turfs += get_area_turfs(/area/ship/almayer/hallways/hangar)
			turfs += get_area_turfs(/area/ship/almayer/hallways/lower/vehiclehangar)
			turfs += get_area_turfs(/area/ship/sulaco/hallway/lower_main_hall)
			turfs += get_area_turfs(/area/ship/sulaco/morgue)
			turfs += get_area_turfs(/area/ship/sulaco/medbay/chemistry)
			turfs += get_area_turfs(/area/ship/sulaco/liaison)
		if("Lower deck Midship")
			turfs += get_area_turfs(/area/ship/almayer/medical/chemistry)
			turfs += get_area_turfs(/area/ship/almayer/medical/lower_medical_lobby)
			turfs += get_area_turfs(/area/ship/almayer/medical/lockerroom)
			turfs += get_area_turfs(/area/ship/almayer/medical/lower_medical_medbay)
			turfs += get_area_turfs(/area/ship/almayer/medical/operating_room_one)
			turfs += get_area_turfs(/area/ship/almayer/medical/operating_room_two)
			turfs += get_area_turfs(/area/ship/almayer/medical/operating_room_three)
			turfs += get_area_turfs(/area/ship/almayer/medical/operating_room_four)
			turfs += get_area_turfs(/area/ship/almayer/living/briefing)
			turfs += get_area_turfs(/area/ship/almayer/squads/req)
			turfs += get_area_turfs(/area/ship/sulaco/hallway/lower_main_hall)
			turfs += get_area_turfs(/area/ship/sulaco/hangar)
		if("Lower deck Aftship")
			turfs += get_area_turfs(/area/ship/almayer/living/cryo_cells)
			turfs += get_area_turfs(/area/ship/almayer/engineering/lower/workshop)
			turfs += get_area_turfs(/area/ship/sulaco/hangar/atmos)
			turfs += get_area_turfs(/area/ship/sulaco/hangar/range)
		else
			CRASH("Crash site [ship_section] unknown.")
	return pick(turfs)

#undef HIJACK_CRASH_SITE_OFFSET_X
#undef HIJACK_CRASH_SITE_OFFSET_Y

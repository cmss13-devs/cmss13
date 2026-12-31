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
	var/serica = istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault)
	var/impact_z = crash_site.z
	if(serica && shuttle?.multiz_ship)
		var/turf/upper_deck = SSmapping.get_turf_above(get_turf(crash_site))
		impact_z = upper_deck.z
	outer_target.z = impact_z
	if(serica)
		outer_target.x = crash_site.x
		outer_target.y = crash_site.y - (crash_site.dheight_upper || crash_site.dheight)
	else if(crash_site.y < ALMAYER_DECK_BOUNDARY)
		outer_target.y = 1

	// find the outer point of the ship, the first turf that is not space
	while(outer_target.y > 1 && (!serica || outer_target.y < crash_site.y) && istype(get_turf(outer_target), /turf/open/space))
		outer_target.y += y_travel

	// draw a line of explosions to the landing site
	while(outer_target.y < crash_site.y)
		outer_target.y += (y_travel * 5)
		var/turf/sploded = locate(outer_target.x + rand(-3, 3), outer_target.y, impact_z)
		if(!sploded)
			continue

		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), sploded, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(flame_radius), create_cause_data("dropship crash"), 6, sploded, 10, 5, FLAMESHAPE_DEFAULT, null)
		if(shuttle?.multiz_ship && !serica)
			var/turf/turf_above = SSmapping.get_turf_above(sploded)
			if(turf_above)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), turf_above, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(flame_radius), create_cause_data("dropship crash"), 6, turf_above, 10, 5, FLAMESHAPE_DEFAULT, null)

	qdel(outer_target)
	// landing site explosion code
	var/explonum = rand(10,15)
	for(var/j = 0; j < explonum; j++)
		var/turf/sploded
		if(serica)
			sploded = locate(crash_site.x + rand(-3, 3), crash_site.y + rand(-7, 7), impact_z)
		else
			sploded = locate(crash_site.x + rand(-5, 15), crash_site.y + rand(-5, 25), crash_site.z)
		if(!sploded)
			continue

		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), sploded, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))
		if(shuttle?.multiz_ship && !serica)
			var/turf/turf_above = SSmapping.get_turf_above(sploded)
			if(turf_above)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), turf_above, 250, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("dropship crash"))

	// Break the ultra-reinforced windows.
	// Break the briefing windows.
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_HIJACK_IMPACTED, shuttle, crash_site)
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
	SIGNAL_HANDLER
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
		to_chat(usr, SPAN_WARNING("That area is not available."))
		return
	if(shuttle.multiz_ship)
		target = SSmapping.get_turf_below(target)
		if(!target)
			to_chat(usr, SPAN_WARNING("That area is not available."))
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
		var/list/remaining_crash_sites = hijack_sections() - target_ship_section
		var/new_target_ship_section = pick(remaining_crash_sites)
		var/turf/target = get_crashsite_turf(new_target_ship_section)
		if(target && shuttle.multiz_ship && istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault))
			target = SSmapping.get_turf_below(target)
		if(!target)
			hijacked_bypass_aa = TRUE
			return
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

	var/turf/target_turf = get_turf(crash_site)
	if(shuttle.multiz_ship)
		target_turf = SSmapping.get_turf_above(target_turf)

	var/mutable_appearance/appearance = mutable_appearance(crash_site.icon, crash_site.icon_state)
	notify_ghosts(header="Dropship Collision", message="The dropship is about to impact [get_area_name(target_turf)]!", source=target_turf, alert_overlay=appearance, extra_large=TRUE)
	SScmtv.spectate_event("Dropship Impact", target_turf, 40 SECONDS)
	final_announcement = TRUE

	playsound_area(target_turf.loc, 'sound/effects/engine_landing.ogg', 100)
	playsound_area(target_turf.loc, channel = SOUND_CHANNEL_AMBIENCE, status = SOUND_UPDATE)
	if(shuttle.multiz_ship)
		var/area/lower_area = get_area(crash_site)
		playsound_area(lower_area, 'sound/effects/engine_landing.ogg', 100)
		playsound_area(lower_area, channel = SOUND_CHANNEL_AMBIENCE, status = SOUND_UPDATE)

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
	if(istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault))
		var/obj/docking_port/mobile/marine_dropship/serica/carrier = SSshuttle.getShuttle(DROPSHIP_SERICA)
		return carrier.boarding_site(shuttle, ship_section)

	var/list/turfs = list()
	switch(ship_section)
		if("Upper deck Foreship")
			turfs += get_area_turfs(/area/almayer/shipboard/brig/cells)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/cic_hallway)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/cryo)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/evidence_storage)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/general_equipment)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/lobby)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/starboard_hallway)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/perma)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/processing)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/medical)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/chief_mp_office)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/visitation)
			turfs += get_area_turfs(/area/almayer/shipboard/brig/visitation_waiting)
			turfs += get_area_turfs(/area/almayer/command/cichallway)
			turfs += get_area_turfs(/area/almayer/command/cic)
		if("Upper deck Midship")
			turfs += get_area_turfs(/area/almayer/medical/morgue)
			turfs += get_area_turfs(/area/almayer/medical/upper_medical)
			turfs += get_area_turfs(/area/almayer/medical/medical_science)
			turfs += get_area_turfs(/area/almayer/medical/hydroponics)
		if("Upper deck Aftship")
			turfs += get_area_turfs(/area/almayer/engineering/upper_engineering)
			turfs += get_area_turfs(/area/almayer/engineering/laundry)
		if("Lower deck Foreship")
			turfs += get_area_turfs(/area/almayer/hallways/hangar)
			turfs += get_area_turfs(/area/almayer/hallways/lower/vehiclehangar)
		if("Lower deck Midship")
			turfs += get_area_turfs(/area/almayer/medical/chemistry)
			turfs += get_area_turfs(/area/almayer/medical/lower_medical_lobby)
			turfs += get_area_turfs(/area/almayer/medical/lockerroom)
			turfs += get_area_turfs(/area/almayer/medical/lower_medical_medbay)
			turfs += get_area_turfs(/area/almayer/medical/operating_room_one)
			turfs += get_area_turfs(/area/almayer/medical/operating_room_two)
			turfs += get_area_turfs(/area/almayer/medical/operating_room_three)
			turfs += get_area_turfs(/area/almayer/medical/operating_room_four)
			turfs += get_area_turfs(/area/almayer/living/briefing)
			turfs += get_area_turfs(/area/almayer/squads/req)
		if("Lower deck Aftship")
			turfs += get_area_turfs(/area/almayer/living/cryo_cells)
			turfs += get_area_turfs(/area/almayer/engineering/lower/workshop)
		else
			CRASH("Crash site [ship_section] unknown.")
	return pick(turfs)

/proc/hijack_sections()
	if(istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault))
		return list("Deck 2", "Deck 3")
	return GLOB.almayer_ship_sections

/obj/docking_port/mobile/marine_dropship/serica/proc/boarding_site(obj/docking_port/mobile/marine_dropship/dropship, deck)
	if(serica_deploying() || !is_mainship_level(z) || dropship == src)
		return

	var/list/sites = list()
	for(var/obj/effect/landmark/mainship_crashsite/marker in GLOB.landmarks_list)
		if(marker.name == deck && is_mainship_level(marker.z))
			sites += get_turf(marker)

	while(length(sites))
		var/turf/site = pick_n_take(sites)
		var/inboard = site.x > x ? WEST : EAST
		var/turf/doorstep = get_ranged_target_turf(site, inboard, 6)
		if(!is_crash_exit(doorstep) || !is_crash_exit(get_step(doorstep, REVERSE_DIR(inboard))))
			continue
		var/list/box = dropship.return_coords(site.x, site.y, NORTH)
		if(!length(SSshuttle.get_dock_overlap(box[1], box[2], box[3], box[4], site.z)))
			return site

#undef HIJACK_CRASH_SITE_OFFSET_X
#undef HIJACK_CRASH_SITE_OFFSET_Y

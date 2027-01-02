/datum/game_mode/colonialmarines/ground_assault
	name = GAMEMODE_GROUND_ASSAULT
	config_tag = GAMEMODE_GROUND_ASSAULT
	votable = FALSE
	use_fixed_lzs = FALSE

	var/obj/docking_port/stationary/primary_pad
	var/deployment_timer

/proc/serica_deploying()
	var/datum/game_mode/colonialmarines/ground_assault/mode = SSticker.mode
	return istype(mode) && (!mode.use_fixed_lzs || SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)

// has landed, not necessarily still landed
/proc/serica_landed()
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		return !!SSshuttle.landed_serica
	return serica_deploying() && SSobjectives.first_drop_complete

/proc/is_distress_signal()
	var/datum/game_mode/colonialmarines/ground_assault/mode = SSticker.mode
	return mode?.config_tag == GAMEMODE_DISTRESS_SIGNAL || (istype(mode) && mode.use_fixed_lzs)

/datum/game_mode/colonialmarines/ground_assault/pre_setup()
	use_fixed_lzs = !!SSmapping.configs[GROUND_MAP].environment_traits[ZTRAIT_IN_SPACE]
	if(SSmapping.configs[GROUND_MAP].map_name == MAP_ICE_COLONY)
		for(var/area/ice_colony/exterior/surface/zone in GLOB.all_areas)
			if(istype(zone, /area/ice_colony/exterior/surface/landing_pad_external) || istype(zone, /area/ice_colony/exterior/surface/container_yard))
				zone.linked_lz = DROPSHIP_LZ1
	if(SSmapping.configs[GROUND_MAP].map_name in list(MAP_ICE_COLONY, MAP_CORSAT, MAP_PRISON_STATION))
		for(var/lz_id in list(DROPSHIP_LZ1, DROPSHIP_LZ2))
			var/area/pad_area = get_area(SSshuttle.getDock(lz_id))
			pad_area.linked_lz = lz_id
	return ..()

/datum/game_mode/colonialmarines/ground_assault/post_setup()
	if(!use_fixed_lzs)
		deployment_timer = addtimer(CALLBACK(src, PROC_REF(commit_deployment), FALSE), max(1, 5 MINUTES - ROUND_TIME), TIMER_STOPPABLE)

	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.getShuttle(DROPSHIP_SERICA)
	for(var/obj/structure/machinery/power/power_generator/reactor/reactor in SShijack.get_engine_room())
		if(reactor.is_ship_reactor)
			ship.reactors += reactor
	if(length(ship.reactors))
		SShijack.maximum_overload_generators = length(ship.reactors)

	for(var/area/zone as anything in GLOB.all_areas)
		if(zone.flags_area & AREA_UNWEEDABLE)
			continue
		if(zone.is_landing_zone || zone.linked_lz)
			zone.is_resin_allowed = TRUE
		if(zone.is_resin_allowed)
			zone.unoviable_timer = FALSE

	return ..()

/datum/game_mode/colonialmarines/ground_assault/clear_proximity_resin()
	return ..(protect_hives = TRUE)

/datum/game_mode/colonialmarines/ground_assault/proc/commit_deployment(orbit)
	if(!deployment_timer || round_finished)
		return
	deltimer(deployment_timer)
	deployment_timer = null
	use_fixed_lzs = orbit
	if(orbit)
		marine_announcement("The [MAIN_SHIP_NAME] will maintain its current orbital position. All ground forces, prepare for dropship deployment.", MAIN_AI_SYSTEM, 'sound/AI/commandreport.ogg')
		xeno_announcement("My children, the tallhosts' metal hive will remain in the sky. They will descend in smaller birds.", "everything", QUEEN_MOTHER_ANNOUNCE)
	else
		marine_announcement("The [MAIN_SHIP_NAME] will land on the colony. Command personnel, designate a landing site at the landing computer in CIC.", MAIN_AI_SYSTEM, 'sound/AI/commandreport.ogg')
		xeno_announcement("The tallhosts intend to bring their great metal hive down upon our world. See to it that it never returns to the stars.", "everything", QUEEN_MOTHER_ANNOUNCE)

/datum/game_mode/colonialmarines/ground_assault/primary_lz_name()
	if(!primary_pad)
		primary_pad = SSshuttle.getDock(active_lz.linked_lz)
	return primary_pad?.name || ..()

/datum/game_mode/colonialmarines/ground_assault/pick_a_lz(mob/user)
	if(use_fixed_lzs)
		return ..()
	if(user)
		to_chat(user, SPAN_NOTICE(deployment_timer ? "Issue deployment orders via the landing computer in CIC." : "Designate a landing site via the landing computer in CIC."))

/datum/game_mode/colonialmarines/ground_assault/map_announcement()
	if(SSmapping.configs[GROUND_MAP].environment_traits[ZTRAIT_IN_SPACE])
		xeno_announcement("My children, the tallhosts will come to this station in smaller ships. Their metal hive will remain close by..", "everything", QUEEN_MOTHER_ANNOUNCE)
		return ..(MAIN_AI_SYSTEM, "Station docking facilities are incompatible with the [MAIN_SHIP_NAME]. Maintaining orbital position. Command personnel, designate a primary landing zone for dropship deployment in CIC.")
	if(!deployment_timer)
		return ..(MAIN_AI_SYSTEM)
	..(MAIN_AI_SYSTEM, "Command personnel, authorize planetary landing or issue orbital holding orders via the landing computer in CIC. In the absence of further instructions, ARES will initiate ground assault preparations after five minutes.")

/datum/game_mode/colonialmarines/ground_assault/get_affected_zlevels()
	if(SShijack.crashed)
		return SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED))
	return ..()

/datum/game_mode/colonialmarines/ground_assault/check_win()
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		if(SShijack.crashed)
			return ..()
		return
	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.landed_serica
	if(!ship || GLOB.bomb_set || ship.liftoff_time)
		return ..()
	if(SSticker.current_state != GAME_STATE_PLAYING || round_finished || ROUND_TIME < 10 MINUTES)
		return

	var/datum/hive_status/main_hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	var/living_humans = 0
	var/marines_alive = FALSE
	for(var/mob/living/carbon/human/human as anything in GLOB.alive_human_list)
		var/turf/position = SSinterior.get_exterior_turf(human)
		if(!position || !(is_ground_level(position.z) || is_reserved_level(position.z)))
			continue
		living_humans++
		if(human.faction == FACTION_MARINE && !HAS_TRAIT(human, TRAIT_NESTED))
			marines_alive = TRUE
			if(main_hive.see_humans_on_tacmap)
				break
	if(!marines_alive)
		round_finished = MODE_INFESTATION_X_MAJOR
		return
	. = ..()
	if(!round_finished)
		main_hive.check_tacmap_reveal(living_humans)

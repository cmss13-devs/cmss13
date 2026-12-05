// === MOBILES

/// Generic Lifeboat definition
/obj/docking_port/mobile/crashable/lifeboat
	name = "lifeboat"
	area_type = /area/shuttle/lifeboat
	ignitionTime = 10 SECONDS
	width = 27
	height = 7
	var/available = TRUE // can be used for evac? false if queenlocked or if in transit already
	var/status = LIFEBOAT_INACTIVE // -1 queen locked, 0 locked til evac, 1 working
	var/forced_launch = FALSE //this is for lag protection, so the lifeboat launches BEFORE the SD timer runs out
	var/list/doors = list()
	var/survivors = 0

	fires_on_crash = TRUE

/obj/docking_port/mobile/crashable/lifeboat/proc/check_for_survivors()
	for(var/mob/living/carbon/human/survived_human as anything in GLOB.alive_human_list) //check for lifeboats survivors
		var/area/area = get_area(survived_human)
		if(!survived_human)
			continue
		if(survived_human.stat != DEAD && (area in shuttle_areas))
			var/turf/turf = get_turf(survived_human)
			if(!turf || is_mainship_level(turf.z))
				continue
			survivors++
			to_chat(survived_human, "<br><br>[SPAN_CENTERBOLD("<big>You have successfully left the [MAIN_SHIP_NAME]. You may now ghost and observe the rest of the round.</big>")]<br>")

/// Port Aft Lifeboat (bottom-right, doors on its left side)
/obj/docking_port/mobile/crashable/lifeboat/port
	name = "port-aft lifeboat"
	id = MOBILE_SHUTTLE_LIFEBOAT_PORT
	preferred_direction = WEST
	port_direction = WEST

/// Starboard Aft Lifeboat (top-right, doors its right side)
/obj/docking_port/mobile/crashable/lifeboat/starboard
	name = "starboard-aft lifeboat"
	id = MOBILE_SHUTTLE_LIFEBOAT_STARBOARD
	preferred_direction = EAST
	port_direction = EAST

/obj/docking_port/mobile/crashable/lifeboat/rostock
	name = "rostock lifeboat"
	id = MOBILE_SHUTTLE_LIFEBOAT_ROSTOCK
	preferred_direction = EAST
	port_direction = EAST

/obj/docking_port/mobile/crashable/lifeboat/sulaco/west
	name = "sulaco lifeboat"
	id = MOBILE_SHUTTLE_LIFEBOAT_SULACO_WEST
	preferred_direction = NORTH
	port_direction = NORTH

/obj/docking_port/mobile/crashable/lifeboat/sulaco/center
	name = "sulaco lifeboat"
	id = MOBILE_SHUTTLE_LIFEBOAT_SULACO_CENTER
	preferred_direction = NORTH
	port_direction = NORTH

/obj/docking_port/mobile/crashable/lifeboat/sulaco/east
	name = "sulaco lifeboat"
	id = MOBILE_SHUTTLE_LIFEBOAT_SULACO_EAST
	preferred_direction = NORTH
	port_direction = NORTH

/obj/docking_port/mobile/crashable/lifeboat/evac_launch(force = FALSE)
	if(force)
		forced_launch = TRUE
		addtimer(CALLBACK(src, PROC_REF(check)), max(0, SShijack.sd_detonation_time - 5 SECONDS - REALTIMEOFDAY), TIMER_CLIENT_TIME)
	if(mode != SHUTTLE_IDLE)
		return

	if(status == LIFEBOAT_LOCKED && !force)
		return
	if(force)
		status = LIFEBOAT_ACTIVE

	. = ..()

	available = FALSE
	set_mode(SHUTTLE_IGNITING)
	on_ignition()
	setTimer(ignitionTime)
	alarm_sound_loop.stop()
	playing_launch_announcement_alarm = FALSE

/obj/docking_port/mobile/crashable/lifeboat/timeLeft(divisor)
	. = ..()
	if(forced_launch && mode == SHUTTLE_IGNITING)
		return min(., round(max(0, SShijack.sd_detonation_time - 5 SECONDS - REALTIMEOFDAY) / (divisor > 0 ? divisor : 10), 1))
	return .

/obj/docking_port/mobile/crashable/lifeboat/crash_check()
	. = ..()

	if(SShijack.crashed)
		return TRUE

	if(SShijack.sd_detonated)
		return FALSE

	if(SShijack.hijack_status >= HIJACK_OBJECTIVES_FTL_CRASH)
		return FALSE

	if(prob(abs((SShijack.current_progress - SShijack.required_progress) / SShijack.required_progress) * 100))
		return TRUE

/obj/docking_port/mobile/crashable/lifeboat/open_doors()
	. = ..()

	for(var/obj/structure/machinery/door/airlock/multi_tile/door in doors)
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, unlock_and_open))

// === STATIONARIES

/// Generic lifeboat dock
/obj/docking_port/stationary/lifeboat_dock
	name   = "Lifeboat docking port"
	width  = 27
	height = 7

/obj/docking_port/stationary/lifeboat_dock/on_dock_ignition(departing_shuttle)
	. = ..()
	var/obj/docking_port/mobile/crashable/lifeboat/lifeboat = departing_shuttle
	if(istype(lifeboat))
		for(var/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat/door in lifeboat.doors)
			INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, close_and_lock))

	for(var/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat/blastdoor/blastdoor as anything in GLOB.lifeboat_doors)
		if(blastdoor.linked_dock == id)
			addtimer(CALLBACK(blastdoor, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, close_and_lock)), 10)
			addtimer(CALLBACK(blastdoor, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat/blastdoor, bolt_explosion)), 75)

/obj/docking_port/stationary/lifeboat_dock/on_departure(obj/docking_port/mobile/departing_shuttle)
	. = ..()
	for(var/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat/blastdoor/blastdoor as anything in GLOB.lifeboat_doors)
		if(blastdoor.linked_dock == id)
			blastdoor.vacate_premises()

/obj/docking_port/stationary/lifeboat_dock/proc/open_dock()
	var/obj/docking_port/mobile/crashable/lifeboat/docked_shuttle = get_docked()
	if(docked_shuttle)
		for(var/obj/structure/machinery/door/airlock/multi_tile/door in docked_shuttle.doors)
			INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, unlock_and_open))

	for(var/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat/blastdoor/blastdoor as anything in GLOB.lifeboat_doors)
		if(blastdoor.linked_dock == id)
			addtimer(CALLBACK(blastdoor, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, unlock_and_open)), 10)

/obj/docking_port/stationary/lifeboat_dock/proc/close_dock()
	var/obj/docking_port/mobile/crashable/lifeboat/docked_shuttle = get_docked()
	if(docked_shuttle.status == LIFEBOAT_LOCKED)
		return
	if(docked_shuttle)
		for(var/obj/structure/machinery/door/airlock/multi_tile/door in docked_shuttle.doors)
			INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, close_and_lock))

	for(var/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat/blastdoor/blastdoor as anything in GLOB.lifeboat_doors)
		if(blastdoor.linked_dock == id)
			addtimer(CALLBACK(blastdoor, TYPE_PROC_REF(/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/lifeboat, close_and_lock)), 10)


/// Port Aft Lifeboat default dock
/obj/docking_port/stationary/lifeboat_dock/port
	name = "Almayer Port Lifeboat Docking Port"
	dir = NORTH
	id = "almayer-lifeboat1"
	roundstart_template = /datum/map_template/shuttle/lifeboat_port

/// Port Aft Lifeboat default dock
/obj/docking_port/stationary/lifeboat_dock/starboard
	name = "Almayer Starboard Lifeboat Docking Port"
	dir = NORTH
	id = "almayer-lifeboat2"
	roundstart_template = /datum/map_template/shuttle/lifeboat_starboard

/// UPP Lifeboat default dock
/obj/docking_port/stationary/lifeboat_dock/upp
	name = "Rostock Lifeboat Docking Port"
	dir = NORTH
	id = "rostock-lifeboat1"
	roundstart_template = /datum/map_template/shuttle/lifeboat_rostock

/obj/docking_port/stationary/lifeboat_dock/sulaco
	name = "Sulaco Lifeboat Docking Port"
	id = "lifeboat-sulaco"
	width  = 5
	height = 12

/// Sulaco Lifeboat dock 1
/obj/docking_port/stationary/lifeboat_dock/sulaco/west
	name = "Sulaco Lifeboat West Docking Port"
	dir = NORTH
	id = "lifeboat-sulaco1"
	roundstart_template = /datum/map_template/shuttle/lifeboat_sulaco_west

/// Sulaco Lifeboat dock 2
/obj/docking_port/stationary/lifeboat_dock/sulaco/center
	name = "Sulaco Lifeboat Center Docking Port"
	dir = NORTH
	id = "lifeboat-sulaco2"
	roundstart_template = /datum/map_template/shuttle/lifeboat_sulaco_center

/// Sulaco Lifeboat dock 3
/obj/docking_port/stationary/lifeboat_dock/sulaco/east
	name = "Sulaco Lifeboat East Docking Port"
	dir = NORTH
	id = "lifeboat-sulaco3"
	roundstart_template = /datum/map_template/shuttle/lifeboat_sulaco_east

/obj/docking_port/stationary/lifeboat_dock/Initialize(mapload)
	. = ..()
	GLOB.lifeboat_almayer_docks += src

/obj/docking_port/stationary/lifeboat_dock/Destroy(force)
	if (force)
		GLOB.lifeboat_almayer_docks -= src
	return ..()

// === SHUTTLE TEMPLATES FOR SPAWNING THEM

/// Port-door lifeboat, bow east
/datum/map_template/shuttle/lifeboat_port
	name = "Port door lifeboat"
	shuttle_id = MOBILE_SHUTTLE_LIFEBOAT_PORT

/// Starboard-door lifeboat, bow east
/datum/map_template/shuttle/lifeboat_starboard
	name = "Starboard door lifeboat"
	shuttle_id = MOBILE_SHUTTLE_LIFEBOAT_STARBOARD

/datum/map_template/shuttle/lifeboat_rostock
	name = "Starboard door lifeboat"
	shuttle_id = MOBILE_SHUTTLE_LIFEBOAT_ROSTOCK

/// Western Sulaco lifeboat
/datum/map_template/shuttle/lifeboat_sulaco_west
	name = "West door lifeboat"
	shuttle_id = MOBILE_SHUTTLE_LIFEBOAT_SULACO_WEST

/// Center Sulaco lifeboat
/datum/map_template/shuttle/lifeboat_sulaco_center
	name = "Center door lifeboat"
	shuttle_id = MOBILE_SHUTTLE_LIFEBOAT_SULACO_CENTER

/// Eastern Sulaco lifeboat
/datum/map_template/shuttle/lifeboat_sulaco_east
	name = "East door lifeboat"
	shuttle_id = MOBILE_SHUTTLE_LIFEBOAT_SULACO_EAST

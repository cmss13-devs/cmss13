/*
	ERT Shuttles
*/

// Base ERT Shuttle
/obj/docking_port/mobile/emergency_response
	name = "ERT Shuttle"
	ignitionTime = DROPSHIP_WARMUP_TIME
	prearrivalTime = DROPSHIP_WARMUP_TIME
	area_type = /area/shuttle/ert
	width = 7
	height = 13
	callTime = ERT_SHUTTLE_TRANSIT_DURATION
	rechargeTime = ERT_SHUTTLE_DEFAULT_RECHARGE // 90s cooldown to recharge
	var/list/doors = list()
	var/list/external_doors = list()
	var/datum/emergency_call/distress_beacon
	var/list/local_landmarks = list()

/obj/docking_port/mobile/emergency_response/Initialize(mapload)
	. = ..(mapload)
	for(var/place in shuttle_areas)
		for(var/obj/structure/machinery/door/air in place)
			doors += list(air)
			external_doors += list(air)
			air.breakable = FALSE
			air.explo_proof = TRUE
			air.unacidable = TRUE
	RegisterSignal(src, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_dir_change))

/obj/docking_port/mobile/emergency_response/enterTransit()
	control_doors("force-lock-launch", force = TRUE, external_only = TRUE)
	UnregisterSignal(src, COMSIG_ATOM_DIR_CHANGE)
	..()

/obj/docking_port/mobile/emergency_response/canDock(obj/docking_port/stationary/dock)
	. = ..()
	if(. != SHUTTLE_CAN_DOCK || !istype(dock, /obj/docking_port/stationary/emergency_response/serica))
		return

	if(SSshuttle.lockdown || SShijack.in_ftl || SShijack.crashed)
		return SHUTTLE_DOCK_DISABLED
	if(serica_deploying())
		var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.landed_serica
		if(dock.shared_pad || !ship || ship.mode != SHUTTLE_IDLE || ship.liftoff_time)
			return SHUTTLE_DOCK_DISABLED
	else if(dock.shared_pad)
		var/obj/docking_port/mobile/marine_dropship/transport = SSshuttle.get_template_shuttle(dock.shared_pad.roundstart_template.shuttle_id)
		if(!transport?.is_hijacked)
			return SHUTTLE_DOCK_DISABLED

/obj/docking_port/mobile/emergency_response/register()
	. = ..()

	for(var/turf/current_turf as anything in return_turfs())
		for(var/obj/effect/landmark/landmark in current_turf.GetAllContents())
			LAZYADD(local_landmarks[landmark.type], landmark)

/obj/docking_port/mobile/emergency_response/initiate_docking(obj/docking_port/stationary/new_dock, movement_direction, force)
	. = ..()
	if(. != DOCKING_SUCCESS)
		return

	if(MODE_HAS_FLAG(MODE_SURVIVE))
		if(!is_ground_level(z))
			return
	else
		if(!is_aboard_mainship(new_dock))
			return

	if(!distress_beacon || !distress_beacon.home_base)
		return

	var/obj/structure/machinery/computer/shuttle/ert/console = getControlConsole()
	console.must_launch_home = TRUE

/obj/docking_port/mobile/emergency_response/proc/control_doors(action, force = FALSE, external_only = FALSE)
	var/list/door_list = doors
	if(external_only)
		door_list = external_doors

	for(var/obj/structure/machinery/door/airlock/door in door_list)
		var/is_external = door.borders_space()
		// do not allow the user to normally control external doors
		if(!force && is_external)
			continue
		switch(action)
			if("open")
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock, open))
			if("close")
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock, close))
			if("force-lock")
				INVOKE_ASYNC(src, PROC_REF(lockdown_door), door)
			if("lock")
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock, lock))
			if("unlock")
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock, unlock), force)
			if("force-lock-launch")
				INVOKE_ASYNC(src, PROC_REF(lockdown_door_launch), door)

/obj/docking_port/mobile/emergency_response/proc/lockdown_door_launch(obj/structure/machinery/door/airlock/air)
	for(var/mob/living/blocking_mob in air.loc) // Bump all mobs outta the way for outside airlocks of shuttles
		to_chat(blocking_mob, SPAN_HIGHDANGER("You get thrown back as the dropship doors slam shut!"))
		blocking_mob.KnockDown(4)
		for(var/turf/target_turf in orange(1, air)) // Forcemove to a non shuttle turf
			if(!istype(target_turf, /turf/open/shuttle) && !istype(target_turf, /turf/closed/shuttle))
				blocking_mob.forceMove(target_turf)
				break
	lockdown_door(air)

/obj/docking_port/mobile/emergency_response/proc/lockdown_door(obj/structure/machinery/door/airlock/air)
	var/old_safe = air.safe
	air.safe = FALSE
	air.unlock(TRUE)
	air.close(TRUE)
	air.lock(TRUE)
	air.safe = old_safe

/obj/docking_port/mobile/emergency_response/proc/on_dir_change(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	for(var/obj/structure/machinery/door/shuttle_door in doors)
		shuttle_door.handle_multidoor(old_dir, new_dir)

// ERT Shuttle 1
/obj/docking_port/mobile/emergency_response/ert1
	name = "Response Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT1
	preferred_direction = SOUTH
	port_direction = NORTH

// ERT Shuttle 2
/obj/docking_port/mobile/emergency_response/ert2
	name = "PMC Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT2
	preferred_direction = SOUTH
	port_direction = NORTH

// ERT Shuttle 3
/obj/docking_port/mobile/emergency_response/ert3
	name = "UPP Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT3
	preferred_direction = SOUTH
	port_direction = NORTH

// ERT Shuttle 4

/obj/docking_port/mobile/emergency_response/ert4
	name = "TWE Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT4
	preferred_direction = SOUTH
	port_direction = NORTH

// ERT Shuttle 5

/obj/docking_port/mobile/emergency_response/ert5
	name = "Military Caste Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT5
	preferred_direction = SOUTH
	port_direction = NORTH

/obj/docking_port/mobile/emergency_response/hunter
	name = "Hunter Shuttle"
	id = MOBILE_SHUTTLE_ID_HUNTER
	preferred_direction = SOUTH
	port_direction = NORTH
	area_type = /area/shuttle/hunter
	landing_sound = 'sound/effects/engine_hunter_landing.ogg'
	ignition_sound = 'sound/effects/engine_hunter_startup.ogg'

/obj/docking_port/mobile/emergency_response/hunter/Initialize(mapload)
	var/tag = "[pick(GLOB.nato_phonetic_alphabet)]-[rand(1, 99)]"
	name = "Hunter Shuttle [tag]"
	id = "hunter-shuttle-[tag]"
	. = ..()
	external_doors = list()
	for(var/place in shuttle_areas)
		for(var/obj/structure/machinery/door/airlock/air in place)
			if(air.id != "hunter_external")
				continue
			air.breakable = FALSE
			air.explo_proof = TRUE
			air.unacidable = TRUE
			external_doors += list(air)

/obj/docking_port/mobile/emergency_response/small
	name = "Rescue Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT_SMALL
	preferred_direction = SOUTH
	port_direction = NORTH
	width = 6
	height = 9
	var/port_door
	var/starboard_door

/obj/docking_port/mobile/emergency_response/small/Initialize(mapload)
	. = ..()
	external_doors = list()
	for(var/place in shuttle_areas)
		for(var/obj/structure/machinery/door/air in place)
			if(air.id == "starboard_door")
				starboard_door = air
				external_doors += list(air)
				air.breakable = FALSE
				air.explo_proof = TRUE
				air.unacidable = TRUE
			else if(air.id == "port_door")
				port_door = air
				external_doors += list(air)
				air.breakable = FALSE
				air.explo_proof = TRUE
				air.unacidable = TRUE
	if(!port_door)
		WARNING("No port door found for [src]")
	if(!starboard_door)
		WARNING("No starboard door found for [src]")


/obj/docking_port/mobile/emergency_response/big
	name = "Boarding Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT_BIG
	preferred_direction = SOUTH
	port_direction = NORTH
	width = 17
	height = 29
	dwidth = 8
	var/port_door
	var/starboard_door

/obj/docking_port/mobile/emergency_response/big/Initialize(mapload)
	. = ..()
	external_doors = list()
	for(var/place in shuttle_areas)
		for(var/obj/structure/machinery/door/air in place)
			if(air.id == "starboard_door")
				air.breakable = FALSE
				air.explo_proof = TRUE
				air.unacidable = TRUE
				external_doors += list(air)
				starboard_door = air
			else if(air.id == "port_door")
				air.breakable = FALSE
				air.explo_proof = TRUE
				air.unacidable = TRUE
				external_doors += list(air)
				port_door = air
	if(!port_door)
		WARNING("No port door found for [src]")
	if(!starboard_door)
		WARNING("No starboard door found for [src]")

// ERT Alamo
/obj/docking_port/mobile/emergency_response/ert_alamo
	name = "Alamo Response Shuttle"
	id = MOBILE_SHUTTLE_ID_ERT_ALAMO
	preferred_direction = SOUTH
	width = 11
	height = 21
	dwidth = 5
	dheight = 10

/obj/docking_port/mobile/emergency_response/ert_alamo/Initialize(mapload)
	. = ..()
	for(var/obj/structure/machinery/door/air as anything in external_doors)
		if(air.name == "cockpit")
			external_doors -= air

/obj/docking_port/mobile/emergency_response/ert_alamo/initiate_docking(obj/docking_port/stationary/new_dock, movement_direction, force)
	. = ..()
	if(. != DOCKING_SUCCESS)
		return

	if(!is_ground_level(z))
		return

	if(!distress_beacon || !distress_beacon.home_base)
		return

	var/obj/structure/machinery/computer/shuttle/ert/console = getControlConsole()
	console.must_launch_home = TRUE

// Generic ERT Dock
/obj/docking_port/stationary/emergency_response
	width  = 7
	height = 13
	var/is_external = FALSE
	var/lockdown_on_land = FALSE

/obj/docking_port/stationary/emergency_response/on_arrival(obj/docking_port/mobile/arriving_shuttle)
	. = ..()
	if(!is_external && istype(arriving_shuttle, /obj/docking_port/mobile/emergency_response))
		var/obj/docking_port/mobile/emergency_response/ert = arriving_shuttle
		ert.control_doors("unlock", force=TRUE)

	if(lockdown_on_land)
		var/obj/structure/machinery/computer/shuttle/ert/console = arriving_shuttle.getControlConsole()
		console.disable()
		console.mission_accomplished = TRUE
		lockdown_on_land = FALSE

/obj/docking_port/stationary/emergency_response/port1
	name = "Almayer starboard landing pad"
	dir = NORTH
	id = "almayer-ert1"


/obj/docking_port/stationary/emergency_response/port2
	name = "Almayer port landing pad"
	dir = NORTH
	id = "almayer-ert2"

/obj/docking_port/stationary/emergency_response/port3
	name = "Almayer stern landing pad"
	dir = NORTH
	id = "almayer-ert3"

/obj/docking_port/stationary/emergency_response/serica
	name = "Serica response bay"
	id = SERICA_RESPONSE_BAY
	var/hangar_id

/obj/docking_port/stationary/emergency_response/serica/omaha
	name = "Omaha landing pad"
	id = "serica-ert-omaha"
	hangar_id = ALMAYER_DROPSHIP_LZ1

/obj/docking_port/stationary/emergency_response/serica/midway
	name = "Midway landing pad"
	id = "serica-ert-midway"
	hangar_id = ALMAYER_DROPSHIP_LZ2

/obj/docking_port/stationary/emergency_response/port1_upp
	name = "Rostock starboard landing pad"
	dir = NORTH
	id = "rostock-ert1"

/obj/docking_port/stationary/emergency_response/port2_upp
	name = "Rostock port landing pad"
	dir = NORTH
	id = "rostock-ert2"

/obj/docking_port/stationary/emergency_response/yautja
	name = "DO NOT USE"
	dir = NORTH

/obj/docking_port/stationary/emergency_response/yautja/port1
	name = "Hunter Ship landing pad A"
	id = "hunter-ert1"
	roundstart_template = /datum/map_template/shuttle/hunter

/obj/docking_port/stationary/emergency_response/yautja/port2
	name = "Hunter Ship landing pad B"
	id = "hunter-ert2"

/obj/docking_port/stationary/emergency_response/yautja/temporary
	name = "Temporary Landing Zone"

/obj/docking_port/stationary/emergency_response/yautja/temporary/Initialize(mapload)
	var/tag = "[pick(GLOB.nato_phonetic_alphabet)]-[rand(1, 99)]"
	name = "Temporary Landing Zone [tag]"
	id = "hunter-temp-[tag]"
	. = ..()
	for(var/obj/docking_port/mobile/emergency_response/hunter/shuttle in SSshuttle.mobile)
		var/obj/structure/machinery/computer/shuttle/ert/hunter/console = shuttle.getControlConsole()
		console.resync_landing_zones()

/obj/docking_port/stationary/emergency_response/external
	is_external = TRUE
	var/airlock_id
	var/airlock_area
	var/external_airlocks = list()

/obj/docking_port/stationary/emergency_response/external/Initialize(mapload)
	. = ..()
	for(var/area/target_area in world)
		if(istype(target_area, airlock_area))
			for(var/obj/structure/machinery/door/door in target_area)
				if(door.id == airlock_id)
					external_airlocks += list(door)
	if(!length(external_airlocks))
		WARNING("No external airlocks for [src]")

/obj/docking_port/stationary/emergency_response/external/on_arrival(obj/docking_port/mobile/arriving_shuttle)
	..()
	for(var/door in external_airlocks)
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door, open))

/obj/docking_port/stationary/emergency_response/external/on_departure(obj/docking_port/mobile/departing_shuttle)
	..()
	for(var/door in external_airlocks)
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door, close))

/obj/docking_port/stationary/emergency_response/external/port4
	name = "Almayer port external airlock"
	dir = EAST
	id = "almayer-ert4"
	width  = 6
	height = 9
	airlock_id = "s_engi_ext"
	airlock_area = /area/almayer/engineering/upper_engineering/notunnel

/obj/docking_port/stationary/emergency_response/external/port5
	name = "Almayer starboard external airlock"
	dir = EAST
	id = "almayer-ert5"
	width  = 6
	height = 9
	airlock_id = "n_engi_ext"
	airlock_area = /area/almayer/engineering/upper_engineering/notunnel

/obj/docking_port/stationary/emergency_response/external/hangar_port
	name = "Almayer hanger port external airlock"
	dir = EAST
	id = "almayer-ert-hangar-port"
	width   = 17
	height  = 43
	dheight = 21
	dwidth  = 0
	airlock_id = "s_umbilical"
	airlock_area = /area/almayer/hallways/lower/port_umbilical

/obj/docking_port/stationary/emergency_response/external/hangar_starboard
	name = "Almayer hanger starboard external airlock"
	dir = EAST
	id = "almayer-ert-hangar-starboard"
	width   = 6
	height  = 25
	dheight = 12
	dwidth  = 0
	airlock_id = "n_umbilical"
	airlock_area = /area/almayer/hallways/lower/starboard_umbilical

/obj/docking_port/stationary/emergency_response/external/hangar_port_upp
	name = "Rostock hanger port external airlock"
	dir = EAST
	id = "rostock-ert-hangar-port"
	width  = 17
	height = 29
	airlock_id = "rostock_umbilical"
	airlock_area = /area/rostock/lower_deck/starboard_umbilical

// These are docking ports not on the almayer
/obj/docking_port/stationary/emergency_response/idle_port1
	name = "Response Station Landing Pad 1"
	dir = NORTH
	id = ADMIN_LANDING_PAD_1
	roundstart_template = /datum/map_template/shuttle/response_ert

/obj/docking_port/stationary/emergency_response/idle_port2
	name = "Response Station Landing Pad 2"
	dir = NORTH
	id = ADMIN_LANDING_PAD_2
	roundstart_template = /datum/map_template/shuttle/pmc_ert

/obj/docking_port/stationary/emergency_response/idle_port3
	name = "Response Station Landing Pad 3"
	dir = NORTH
	id = ADMIN_LANDING_PAD_3
	roundstart_template = /datum/map_template/shuttle/upp_ert

/obj/docking_port/stationary/emergency_response/idle_port4
	name = "Response Station Landing Pad 4"
	dir = EAST
	id = ADMIN_LANDING_PAD_4
	width  = 6
	height = 9
	roundstart_template = /datum/map_template/shuttle/small_ert

/obj/docking_port/stationary/emergency_response/idle_port5
	name = "Response Station Landing Pad 5"
	dir = EAST
	id = ADMIN_LANDING_PAD_5
	width   = 17
	height  = 43
	dheight = 21
	dwidth  = 0
	roundstart_template = /datum/map_template/shuttle/big_ert

/obj/docking_port/stationary/emergency_response/idle_port6
	name = "Response Station Landing Pad 6"
	dir = NORTH
	id = ADMIN_LANDING_PAD_5
	roundstart_template = /datum/map_template/shuttle/twe_ert

/obj/docking_port/stationary/emergency_response/idle_port7
	name = "Response Station Landing Pad 7"
	dir = NORTH
	id = ADMIN_LANDING_PAD_5
	width  = 17
	height = 29
	roundstart_template = /datum/map_template/shuttle/mcaste_ert

/obj/docking_port/stationary/emergency_response/chinook_port
	name = "Chinook Station Landing Pad 1"
	dir = NORTH
	id = ADMIN_LANDING_PAD_6
	roundstart_template = /datum/map_template/shuttle/response_ert

/datum/map_template/shuttle/response_ert
	name = "Response Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT1

/datum/map_template/shuttle/pmc_ert
	name = "PMC Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT2

/datum/map_template/shuttle/upp_ert
	name = "UPP Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT3

/datum/map_template/shuttle/twe_ert
	name = "TWE Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT4

/datum/map_template/shuttle/mcaste_ert
	name = "Military Caste Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT5

/datum/map_template/shuttle/small_ert
	name = "Rescue Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT_SMALL

/datum/map_template/shuttle/big_ert
	name = "Boarding Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT_BIG

/datum/map_template/shuttle/ert_alamo
	name = "Alamo Response Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_ERT_ALAMO

// FTL umbilical_cord stuff

/datum/map_template/shuttle/port_umbilical_cord
	name = "Port Umbilical Cord"
	shuttle_id = /obj/docking_port/mobile/port_umbilical_cord::id

/datum/map_template/shuttle/starboard_umbilical_cord
	name = "Starboard Umbilical Cord"
	shuttle_id = /obj/docking_port/mobile/starboard_umbilical_cord::id

/obj/docking_port/mobile/port_umbilical_cord
	name = "Port Umbilical Cord"
	id = "port_umbilical_cord"
	preferred_direction = WEST

/obj/docking_port/mobile/starboard_umbilical_cord
	name = "Starboard Umbilical Cord"
	id = "starboard_umbilical_cord"
	preferred_direction = WEST

/obj/effect/landmark/ert_spawns/umbilical

/obj/structure/machinery/door_control/automatic/umbilical
	id = "hangar_umbilical_ert"
	open_delay = 15 SECONDS

/obj/structure/machinery/defenses/sentry/premade/umbilical
	fire_delay = 2
	sentry_range = 14
	omni_directional = TRUE
	ammo = new /obj/item/ammo_magazine/sentry/premade
	faction_group = FACTION_LIST_HUMANOID

/obj/structure/machinery/defenses/sentry/premade/umbilical/New(loc, ...)
	faction_group -= FACTION_LIST_YAUTJA
	return ..()

/obj/structure/machinery/defenses/sentry/premade/umbilical/set_range()
	var/range = sentry_range - 1
	var/dbl_range = range * 2

	if(omni_directional)
		range_bounds = SQUARE(x, y, dbl_range)
		return
	switch(dir)
		if(EAST)
			range_bounds = SQUARE(x+range, y, dbl_range)
		if(WEST)
			range_bounds = SQUARE(x-range, y, dbl_range)
		if(NORTH)
			range_bounds = SQUARE(x, y+range, dbl_range)
		if(SOUTH)
			range_bounds = SQUARE(x, y-range, dbl_range)

/datum/map_template/shuttle/hunter
	name = "Hunter Shuttle"
	shuttle_id = MOBILE_SHUTTLE_ID_HUNTER

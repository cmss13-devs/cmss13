/obj/docking_port/mobile/marine_dropship
	width = 11
	height = 21

	dwidth = 5
	dheight = 10

	preferred_direction = SOUTH
	callTime = DROPSHIP_TRANSIT_DURATION
	rechargeTime = SHUTTLE_RECHARGE
	ignitionTime = DROPSHIP_WARMUP_TIME
	prearrivalTime = DROPSHIP_WARMUP_TIME
	var/datum/door_controller/aggregate/door_control

	// Door control has been overridden
	var/door_override = FALSE

	// Is in gun-run mode
	var/in_flyby = FALSE

	/// firemission shadow appearance. set the icon to null to disable it
	var/cas_shadow_icon = 'icons/effects/dropship_hover.dmi'
	var/cas_shadow_icon_state = "dropship_shadow"
	/// direction the nose points in the icon
	var/cas_shadow_nose_direction = NORTH
	var/cas_shadow_scale = 0.75
	/// max opacity
	var/cas_shadow_alpha = 70

	// Is hijacked by opfor
	var/is_hijacked = FALSE
	/// Allows xenos to hijack during AO withdrawal
	var/withdrawal_launch_override = FALSE
	var/datum/dropship_hijack/almayer/hijack
	/// Any allied queen present on launch otherwise null
	var/datum/weakref/boarded_allied_queen = null
	// CAS gear
	var/list/obj/structure/dropship_equipment/equipments = list()

	var/allow_remote_control = TRUE
	// dropship automated target
	var/automated_hangar_id
	var/automated_lz_id
	var/automated_delay
	var/automated_timer
	var/datum/cas_signal/paradrop_signal
	var/obj/structure/machinery/computer/paradrop_console
	var/paradrop_door_timer
	var/forward_base_lz
	var/obj/structure/machinery/computer/shuttle/dropship/flight/forward_base_console
	var/faction = FACTION_MARINE

/obj/docking_port/mobile/marine_dropship/Initialize(mapload)
	. = ..()
	door_control = new()
	for(var/area/place as anything in shuttle_areas)
		for(var/obj/structure/machinery/door/air in place)
			switch(air.id)
				if("starboard_door")
					door_control.add_door(air, "starboard")
				if("port_door")
					door_control.add_door(air, "port")
				if("aft_door")
					door_control.add_door(air, "aft")

			if(istype(air, /obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear))
				var/obj/structure/machinery/door/airlock/multi_tile/almayer/dropshiprear/hatch = air
				hatch.linked_dropship = src
			else if(istype(air, /obj/structure/machinery/door/airlock/hatch/side_hatch))
				var/obj/structure/machinery/door/airlock/hatch/side_hatch/side_door = air
				side_door.linked_dropship = src

	RegisterSignal(src, COMSIG_DROPSHIP_ADD_EQUIPMENT, PROC_REF(add_equipment))
	RegisterSignal(src, COMSIG_DROPSHIP_REMOVE_EQUIPMENT, PROC_REF(remove_equipment))
	RegisterSignal(src, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_dir_change))

/obj/docking_port/mobile/marine_dropship/multiz/Initialize(mapload)
	. = ..()

	var/list/obj_shuttle_contents = list()
	for(var/area/place as anything in shuttle_areas)
		for(var/obj/thing in place)
			obj_shuttle_contents += thing

	var/obj/structure/machinery/door_control/shuttle_ramp/ramp_button = locate() in obj_shuttle_contents
	if(ramp_button?.id == "aft_ramp")
		door_control.add_ramp(ramp_button, "aft")
		ramp_button.link_dropship(src, obj_shuttle_contents)

	for(var/obj/structure/machinery/door_control/side_hatch/hatch_button in obj_shuttle_contents)
		hatch_button.link_dropship(src, obj_shuttle_contents)

	for(var/obj/deployer/shuttle/dropship/deployerino in obj_shuttle_contents)
		deployerino.linked_dropship = src

	var/obj/structure/machinery/computer/cameras/dropship/midway/gunnery/console = locate() in obj_shuttle_contents
	if(console)
		console.linked_dropship = src

/// cache each asset/configuration/direction combination
/obj/docking_port/mobile/marine_dropship/proc/get_cas_shadow_icon(direction)
	if(!cas_shadow_icon || cas_shadow_scale <= 0 || !(direction in GLOB.cardinals) || !(cas_shadow_nose_direction in GLOB.cardinals))
		return
	var/static/list/shadow_icons = list()
	var/cache_key = "[cas_shadow_icon]:[cas_shadow_icon_state]:[cas_shadow_nose_direction]:[cas_shadow_scale]:[direction]"
	if(shadow_icons[cache_key])
		return shadow_icons[cache_key]
	if(!(cas_shadow_icon_state in icon_states(cas_shadow_icon)))
		return
	var/icon/silhouette = icon(cas_shadow_icon, cas_shadow_icon_state)
	var/frame_width = max(1, round(silhouette.Width() * cas_shadow_scale))
	var/frame_height = max(1, round(silhouette.Height() * cas_shadow_scale))
	silhouette.Scale(frame_width, frame_height)

	var/square_size = max(frame_width, frame_height)
	var/pad_left = round((square_size - frame_width) / 2)
	var/pad_bottom = round((square_size - frame_height) / 2)
	silhouette.Crop(1 - pad_left, 1 - pad_bottom, square_size - pad_left, square_size - pad_bottom)
	var/rotation = (dir2angle(direction) - dir2angle(cas_shadow_nose_direction) + 360) % 360
	silhouette.Turn(rotation)
	var/crop_left = pad_left
	var/crop_bottom = pad_bottom
	var/rotated_width = frame_width
	var/rotated_height = frame_height
	switch(rotation)
		if(90)
			crop_left = pad_bottom
			crop_bottom = square_size - pad_left - frame_width
			rotated_width = frame_height
			rotated_height = frame_width
		if(180)
			crop_left = square_size - pad_left - frame_width
			crop_bottom = square_size - pad_bottom - frame_height
		if(270)
			crop_left = square_size - pad_bottom - frame_height
			crop_bottom = pad_left
			rotated_width = frame_height
			rotated_height = frame_width
	silhouette.Crop(crop_left + 1, crop_bottom + 1, crop_left + rotated_width, crop_bottom + rotated_height)
	shadow_icons[cache_key] = silhouette
	return silhouette

/obj/docking_port/mobile/marine_dropship/Destroy(force)
	QDEL_NULL(door_control)
	paradrop_signal = null
	paradrop_console = null
	forward_base_console = null
	return ..()

/obj/docking_port/mobile/marine_dropship/proc/send_for_flyby()
	in_flyby = TRUE
	var/obj/docking_port/stationary/docked_at = get_docked()
	SSshuttle.moveShuttle(src.id, docked_at.id, TRUE)

/obj/docking_port/mobile/marine_dropship/proc/lock_paradrop_target(datum/cas_signal/target_signal, obj/structure/machinery/computer/source_console, obj/structure/dropship_equipment/paradrop_system/paradrop_system)
	paradrop_signal = target_signal
	paradrop_console = source_console
	paradrop_system?.on_signal_lock()
	paradrop_door_timer = addtimer(CALLBACK(src, PROC_REF(open_paradrop_doors)), 2 SECONDS, TIMER_STOPPABLE)
	RegisterSignal(paradrop_signal, COMSIG_PARENT_QDELETING, PROC_REF(clear_paradrop_target))
	RegisterSignal(src, COMSIG_SHUTTLE_SETMODE, PROC_REF(clear_paradrop_target))

/obj/docking_port/mobile/marine_dropship/proc/open_paradrop_doors()
	paradrop_door_timer = null
	if(!paradrop_signal || mode != SHUTTLE_CALL)
		return
	door_control.control_doors("force-unlock", "all", TRUE)

/obj/docking_port/mobile/marine_dropship/proc/clear_paradrop_target()
	SIGNAL_HANDLER
	if(!paradrop_signal)
		return
	deltimer(paradrop_door_timer)
	paradrop_door_timer = null
	if(multiz_ship)
		for(var/direction in door_control.door_controllers)
			var/datum/door_controller/single/controller = door_control.door_controllers[direction]
			controller.control_doors(controller.is_ramp ? "force-lock-launch" : "force-lock", TRUE)
	else
		door_control.control_doors("force-lock", "all", TRUE)
	paradrop_console?.visible_message(SPAN_WARNING("[paradrop_console] displays an alert as it loses the paradrop target."))
	for(var/obj/structure/dropship_equipment/paradrop_system/paradrop_system in equipments)
		paradrop_system.visible_message(SPAN_WARNING("[paradrop_system] displays an alert as it loses the paradrop target."))
		paradrop_system.on_signal_lost()
	UnregisterSignal(paradrop_signal, COMSIG_PARENT_QDELETING)
	UnregisterSignal(src, COMSIG_SHUTTLE_SETMODE)
	paradrop_signal = null
	paradrop_console = null

/// Installed transport firemission capability.
/obj/docking_port/mobile/marine_dropship/proc/has_transport_firemission_computer()
	var/obj/structure/dropship_equipment/adv_comp/avionic/computer = locate() in equipments
	return !!computer?.ship_base

/// Warning messages when a firemission can't be done
/obj/docking_port/mobile/marine_dropship/proc/get_transport_firemission_error(datum/cas_fire_mission/mission, required_time)
	if(mode != SHUTTLE_CALL)
		return "Transport firemissions require the dropship to be in flight."
	if(!has_transport_firemission_computer())
		return "An Avionics computer must be installed."
	if(!timer || timeLeft(1) <= required_time)
		return "Not enough transport flight time remains to complete the Fire Mission."
	if(!mission?.can_fire_during_transport())
		return "Transport firemissions may only fire the GAU and Laser Cannon. Disable all other weapon shots."
	return null

/obj/docking_port/mobile/marine_dropship/proc/add_equipment(obj/docking_port/mobile/marine_dropship/dropship, obj/structure/dropship_equipment/equipment)
	SIGNAL_HANDLER
	equipments += equipment

/obj/docking_port/mobile/marine_dropship/proc/remove_equipment(obj/docking_port/mobile/marine_dropship/dropship, obj/structure/dropship_equipment/equipment)
	SIGNAL_HANDLER
	equipments -= equipment

/obj/docking_port/mobile/marine_dropship/proc/get_door_data()
	return door_control.get_data()

/obj/docking_port/mobile/marine_dropship/proc/control_doors(action, direction, force, asynchronous = TRUE)
	// its been locked down by the queen
	if(door_override)
		return
	door_control.control_doors(action, direction, force, asynchronous)

/obj/docking_port/mobile/marine_dropship/proc/is_door_locked(direction)
	return door_control.is_door_locked(direction)

/obj/docking_port/mobile/marine_dropship/proc/awaiting_serica_deployment()
	return serica_deploying() && !SSobjectives.first_drop_complete

/obj/docking_port/mobile/marine_dropship/request(obj/docking_port/stationary/S, force)
	if(awaiting_serica_deployment())
		return TRUE
	return ..()

/obj/docking_port/mobile/marine_dropship/canMove()
	if(SShijack.withdrawal_end_time && is_mainship_level(z) && !withdrawal_launch_override)
		return FALSE
	if(istype(SSticker.mode, /datum/game_mode/colonialmarines/forward_base) && is_ground_level(z) && !forward_base_lz)
		var/datum/hive_status/main_hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
		if(main_hive.see_humans_on_tacmap)
			return FALSE
	return ..()

/obj/docking_port/mobile/marine_dropship/proc/start_forward_base_holding(obj/structure/machinery/computer/shuttle/dropship/flight/primary)
	var/obj/docking_port/stationary/launch_dock = get_docked()
	if(!launch_dock || !is_ground_level(z) || is_hijacked || forward_base_lz || !(mode in list(SHUTTLE_IDLE, SHUTTLE_RECHARGING)) || SSshuttle.lockdown)
		return FALSE
	forward_base_lz = launch_dock.id
	forward_base_console = primary
	automated_hangar_id = null
	automated_lz_id = null
	automated_delay = null
	destination = null
	set_mode(SHUTTLE_IGNITING)
	on_ignition()
	setTimer(ignitionTime)
	return TRUE

/obj/docking_port/mobile/marine_dropship/proc/return_from_forward_base_holding()
	if(!forward_base_lz)
		return FALSE
	var/obj/docking_port/stationary/return_dock = SSshuttle.getDock(forward_base_lz)
	if(!return_dock)
		return FALSE
	if(!is_reserved_level(z))
		forward_base_lz = null
		forward_base_console = null
		set_idle()
		return TRUE
	if(!check_dock(return_dock, TRUE) || SSshuttle.moveShuttle(id, forward_base_lz, TRUE) != DOCKING_SUCCESS)
		return FALSE
	forward_base_lz = null
	forward_base_console = null
	return TRUE

/obj/docking_port/mobile/marine_dropship/enterTransit()
	. = ..()
	withdrawal_launch_override = FALSE
	if(SSticker?.mode && !(SSticker.mode.flags_round_type & MODE_DS_LANDED) && !in_flyby && is_ground_level(destination?.z)) //Launching on first drop.
		SSticker.mode.ds_first_drop(src)
	boarded_allied_queen = null
	var/mob/boarded_queen = find_allied_queen()
	if(boarded_queen)
		boarded_allied_queen = WEAKREF(boarded_queen)

/obj/docking_port/mobile/marine_dropship/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(moving_dock == src)
		control_doors("force-lock-launch", "all", force=TRUE, asynchronous = FALSE)

/obj/docking_port/mobile/marine_dropship/proc/on_dir_change(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	for(var/place in shuttle_areas)
		for(var/obj/structure/machinery/door/air in place)
			air.handle_multidoor(old_dir, new_dir)

/obj/docking_port/mobile/marine_dropship/alamo
	name = "Alamo"
	id = DROPSHIP_ALAMO
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well

/obj/docking_port/mobile/marine_dropship/alamo/get_transit_path_type()
	return /turf/open/space/transit/dropship/alamo

/obj/docking_port/mobile/marine_dropship/multiz
	multiz_ship = TRUE
	var/shuttle_shadow

/obj/docking_port/mobile/marine_dropship/multiz/omaha
	name = "Omaha"
	id = DROPSHIP_OMAHA
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well

	width = 17
	height = 24
	dwidth = 8
	dheight = 12
	shuttle_shadow = /obj/effect/abstract/ripple/shadow/dropship_shadow/omaha
	cas_shadow_icon_state = "mohawk_shadow"

/obj/docking_port/mobile/marine_dropship/multiz/omaha/get_transit_path_type()
	return /turf/open/space/transit/dropship/omaha

/obj/docking_port/mobile/marine_dropship/normandy
	name = "Normandy"
	id = DROPSHIP_NORMANDY
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well

/obj/docking_port/mobile/marine_dropship/normandy/get_transit_path_type()
	return /turf/open/space/transit/dropship/normandy

/obj/docking_port/mobile/marine_dropship/multiz/midway
	name = "Midway"
	id = DROPSHIP_MIDWAY
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well

	width = 17
	height = 24
	dwidth = 8
	dheight = 12
	shuttle_shadow = /obj/effect/abstract/ripple/shadow/dropship_shadow/midway
	cas_shadow_icon_state = "mohawk_shadow"

/obj/docking_port/mobile/marine_dropship/multiz/midway/get_transit_path_type()
	return /turf/open/space/transit/dropship/midway

/obj/docking_port/mobile/marine_dropship/saipan
	name = "Saipan"
	id = DROPSHIP_SAIPAN
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well

/obj/docking_port/mobile/marine_dropship/saipan/get_transit_path_type()
	return /turf/open/space/transit/dropship/saipan

/obj/docking_port/mobile/marine_dropship/alamo/typhoon
	name = "Typhoon"
	height = 18
	dheight = 9

/obj/docking_port/mobile/marine_dropship/morana
	name = "Morana"
	id = DROPSHIP_MORANA
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well
	faction = FACTION_UPP

/obj/docking_port/mobile/marine_dropship/morana/get_transit_path_type()
	return /turf/open/space/transit/dropship/morana

/obj/docking_port/mobile/marine_dropship/devana
	name = "Devana"
	id = DROPSHIP_DEVANA
	preferred_direction = SOUTH // If you are changing this, please update the dir of the path below as well
	faction = FACTION_UPP

/obj/docking_port/mobile/marine_dropship/devana/get_transit_path_type()
	return /turf/open/space/transit/dropship/devana


/obj/docking_port/mobile/marine_dropship/check()
	. = ..()

	if(mode == SHUTTLE_CRASHED)
		return

	if(allow_remote_control)
		automated_check()

	if(hijack)
		hijack.check()
	else
		sneak_hijack_check()

/// Searches the shuttle_areas for a non-dead, non-USCM-allied, non-USCM-iff tagged queen and returns her (or null)
/obj/docking_port/mobile/marine_dropship/proc/find_hijack_queen()
	var/mob/existing_allied_queen = boarded_allied_queen?.resolve()
	for(var/area/checked_area in shuttle_areas)
		for(var/mob/living/carbon/xenomorph/queen/checked_queen in checked_area)
			if(checked_queen.stat == DEAD)
				continue
			if(checked_queen.hive?.need_round_end_check && !checked_queen.hive.can_delay_round_end())
				continue // Not a hive that can hijack
			if(checked_queen.hive?.faction_is_ally(FACTION_MARINE, TRUE))
				continue // Technically included in above for corrupted but really don't want an ally to hijack
			if(FACTION_MARINE in checked_queen.iff_tag?.faction_groups)
				continue
			if(checked_queen == existing_allied_queen)
				continue // She was allied when boarding
			return checked_queen
	return null

/// Searches the shuttle_areas for a non-dead, USCM-allied or USCM-iff tagged queen and returns her (or null)
/obj/docking_port/mobile/marine_dropship/proc/find_allied_queen()
	for(var/area/checked_area in shuttle_areas)
		for(var/mob/living/carbon/xenomorph/queen/checked_queen in checked_area)
			if(checked_queen.stat == DEAD)
				continue
			if(checked_queen.hive?.faction_is_ally(FACTION_MARINE, TRUE))
				return checked_queen
			if(FACTION_MARINE in checked_queen.iff_tag?.faction_groups)
				return checked_queen
	return null

/// Triggers a sneak hijack if not already hijacked, less than 20s left on call, and a hostile queen is aboard
/obj/docking_port/mobile/marine_dropship/proc/sneak_hijack_check()
	if(is_hijacked || SShijack.ground_claimed)
		return FALSE

	if(SSticker.mode?.is_in_endgame)
		return FALSE

	if(GLOB.master_mode != GAMEMODE_DISTRESS_SIGNAL)
		if(!istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault) || serica_deploying() || SShijack.hijack_status != HIJACK_OBJECTIVES_NOT_STARTED)
			return FALSE

	if(mode != SHUTTLE_CALL)
		return FALSE

	if(timeLeft(1) > 20 SECONDS) // This time must be more than /datum/dropship_hijack/almayer/proc/check_final_approach() time
		return FALSE

	if(!is_mainship_level(destination?.z))
		return FALSE

	// Not already hijacked, look for a queen
	var/mob/living/carbon/xenomorph/queen/queen = find_hijack_queen()
	if(!queen)
		return FALSE

	// Theres a queen that snuck on!
	// Replicate most of /obj/structure/machinery/computer/shuttle/dropship/flight/proc/hijack...
	hijack = new()
	hijack.shuttle = src
	var/section = pick(hijack_sections() - GLOB.almayer_aa_cannon?.protecting_section)
	hijack.target_crash_site(section)
	if(!hijack.crash_site)
		hijack.target_crash_site(pick(hijack_sections() - section))
		if(!hijack.crash_site)
			QDEL_NULL(hijack)
			return FALSE
	SShijack.on_call_shuttle()

	crashing = TRUE
	is_hijacked = TRUE

	// /datum/dropship_hijack/almayer/proc/fire() stuff
	destination = hijack.crash_site
	GLOB.alt_ctrl_disabled = TRUE

	SShijack.hijack_general_quarters()
	var/ares_message = "Unidentified lifesigns detected onboard. Hijack likely. Shutting down autopilot."
	marine_announcement(ares_message, "Dropship Alert", logging=ARES_LOG_SECURITY)
	log_ares_flight("Unknown", ares_message)
	playsound(src, 'sound/misc/queen_alarm.ogg')

	xeno_message(SPAN_XENOANNOUNCE("The metal bird is arriving at the metal hive in the sky!"), 3, queen.hivenumber)
	xeno_message(SPAN_XENOANNOUNCE("The hive swells with power! You will now steadily gain pooled larva over time."), 2, queen.hivenumber)
	var/datum/hive_status/hive = queen.hive
	hive.bless_on_hijack()
	hive.abandon_on_hijack()

	// Notify the yautja too so they stop the hunt
	elder_overseer_message("The serpent Queen has snuck on a landing shuttle.")

	// Also some /obj/structure/machinery/computer/shuttle/dropship/flight/attack_alien() stuff
	if(!MODE_HAS_MODIFIER(/datum/gamemode_modifier/lz_weeding))
		MODE_SET_MODIFIER(/datum/gamemode_modifier/lz_weeding, TRUE)

	var/obj/structure/machinery/computer/shuttle/dropship/flight/console = getControlConsole()
	if(console)
		console.balloon_alert_to_viewers("autopilot disabled!")
		console.dropship_control_lost = TRUE
		console.update_icon()

	return TRUE

/obj/docking_port/mobile/marine_dropship/proc/automated_check()
	var/obj/structure/machinery/computer/shuttle/dropship/flight/root_console = getControlConsole()
	if(!root_console || root_console.dropship_control_lost || !canMove() || SShijack.in_ftl || SShijack.hijack_status >= HIJACK_OBJECTIVES_GROUND_CRASH)
		automated_hangar_id = null
		automated_lz_id = null
		automated_delay = null
		return

	if(automated_hangar_id && automated_lz_id && automated_delay && !automated_timer && mode == SHUTTLE_IDLE)
		var/obj/docking_port/stationary/marine_dropship/docked_at = get_docked()
		if(faction == FACTION_MARINE)
			ai_silent_announcement("The [name] will automatically depart from [docked_at.name] in [automated_delay * 0.1] seconds.")

		automated_timer = addtimer(CALLBACK(src, PROC_REF(automated_fly)), automated_delay, TIMER_STOPPABLE)

/obj/docking_port/mobile/marine_dropship/proc/automated_fly()
	automated_timer = null
	if(!automated_hangar_id || !automated_lz_id || !automated_delay)
		return
	var/obj/structure/machinery/computer/shuttle/dropship/flight/root_console = getControlConsole()
	if(root_console.dropship_control_lost || !canMove())
		return
	if(mode != SHUTTLE_IDLE)
		return
	var/obj/docking_port/stationary/marine_dropship/docked_at = get_docked()
	var/target_id = (docked_at?.id == automated_hangar_id) ? automated_lz_id : automated_hangar_id
	SSshuttle.moveShuttle(id, target_id, TRUE)
	if(faction == FACTION_MARINE)
		ai_silent_announcement("Dropship '[name]' departing from [docked_at.name].")

/obj/docking_port/stationary/marine_dropship
	dir = NORTH
	width = 11
	height = 21
	dwidth = 5
	dheight = 10

	var/auto_open = FALSE
	var/xeno_announce = FALSE
	var/faction = FACTION_MARINE

/obj/docking_port/stationary/marine_dropship/Destroy()
	. = ..()
	for(var/obj/structure/machinery/computer/shuttle/dropship/flight/flight_console in GLOB.machines)
		flight_console.compatible_landing_zones -= src

/obj/docking_port/stationary/marine_dropship/on_arrival(obj/docking_port/mobile/arriving_shuttle)
	. = ..()
	var/obj/docking_port/mobile/shuttle = arriving_shuttle
	var/obj/docking_port/mobile/marine_dropship/marine_dropship
	if(istype(shuttle, /obj/docking_port/mobile/marine_dropship))
		marine_dropship = shuttle

	if(auto_open)
		if(marine_dropship)
			marine_dropship.in_flyby = FALSE
			marine_dropship.control_doors("unlock", "all", force=FALSE)
			var/obj/structure/machinery/computer/shuttle/dropship/flight/console = marine_dropship.getControlConsole()
			console?.update_equipment()
		else if(istype(shuttle, /obj/docking_port/mobile/emergency_response))
			var/obj/docking_port/mobile/emergency_response/ert_shuttle = shuttle
			ert_shuttle.control_doors("unlock", force=FALSE)
	if(is_ground_level(z) && !SSobjectives.first_drop_complete)
		SSticker.mode.ds_first_landed(src)
		SSticker.mode.flags_round_type |= MODE_DS_LANDED

	if(xeno_announce)
		xeno_announcement(SPAN_XENOANNOUNCE("The dropship has landed."), "everything")
		xeno_announce = FALSE

	if(!marine_dropship)
		return

	for(var/obj/structure/dropship_equipment/eq as anything in marine_dropship.equipments)
		eq.on_arrival()

	if(marine_dropship.is_hijacked || !is_mainship_level(z))
		return

	for(var/area/checked_area in marine_dropship.shuttle_areas)
		for(var/mob/living/carbon/xenomorph/checked_xeno in checked_area)
			if(checked_xeno.stat == DEAD || (FACTION_MARINE in checked_xeno.iff_tag?.faction_groups))
				continue
			var/name = "Unidentified Lifesigns"
			var/input = "Unidentified lifesigns detected onboard. Recommendation: lockdown of exterior access ports, including ducting and ventilation."
			shipwide_ai_announcement(input, name, 'sound/AI/unidentified_lifesigns.ogg', ares_logging = ARES_LOG_SECURITY)
			set_security_level(SEC_LEVEL_RED)
			return

/obj/docking_port/stationary/marine_dropship/on_departure(obj/docking_port/mobile/departing_shuttle)
	. = ..()

	if(!istype(departing_shuttle, /obj/docking_port/mobile/marine_dropship))
		return

	var/obj/docking_port/mobile/marine_dropship/dropship = departing_shuttle
	for(var/obj/structure/dropship_equipment/eq as anything in dropship.equipments)
		eq.on_launch()

/obj/docking_port/stationary/marine_dropship/lz1
	name = "LZ1 Landing Zone"
	id = DROPSHIP_LZ1
	auto_open = TRUE

/obj/docking_port/stationary/marine_dropship/lz2
	name = "LZ2 Landing Zone"
	id = DROPSHIP_LZ2
	auto_open = TRUE

/obj/docking_port/stationary/marine_dropship/multiz
	width_upper = 17
	height_upper = 24
	dwidth_upper = 8
	dheight_upper = 12

/obj/docking_port/stationary/marine_dropship/multiz/lz1
	name = "LZ1 Landing Zone"
	id = DROPSHIP_LZ1
	auto_open = TRUE

/obj/docking_port/stationary/marine_dropship/multiz/lz2
	name = "LZ2 Landing Zone"
	id = DROPSHIP_LZ2
	auto_open = TRUE

/obj/docking_port/stationary/marine_dropship/multiz/almayer_hangar_1
	name = "Almayer Hangar bay 1"
	id = ALMAYER_DROPSHIP_LZ1
	auto_open = TRUE
	roundstart_template = /datum/map_template/shuttle/alamo

/obj/docking_port/stationary/marine_dropship/multiz/almayer_hangar_1/omaha
	name = "Almayer Hangar bay 1"
	roundstart_template = /datum/map_template/shuttle/omaha

/obj/docking_port/stationary/marine_dropship/multiz/almayer_hangar_2
	name = "Almayer Hangar bay 2"
	id = ALMAYER_DROPSHIP_LZ2
	auto_open = TRUE
	roundstart_template = /datum/map_template/shuttle/normandy

/obj/docking_port/stationary/marine_dropship/multiz/almayer_hangar_2/midway
	name = "Almayer Hangar bay 2"
	roundstart_template = /datum/map_template/shuttle/midway

/obj/docking_port/stationary/marine_dropship/upp/hangar_1
	name = "Rostock Hangar bay 1"
	id = UPP_DROPSHIP_LZ1
	faction = "UPP"
	auto_open = TRUE
	roundstart_template = /datum/map_template/shuttle/morana

/obj/docking_port/stationary/marine_dropship/upp/hangar_2
	name = "Rostock Hangar bay 2"
	id = UPP_DROPSHIP_LZ2
	auto_open = TRUE
	roundstart_template = /datum/map_template/shuttle/devana

/obj/docking_port/stationary/marine_dropship/yautja_hangar_1
	name = "Yautja Hangar A"
	id = YAUTJA_HANGAR_A
	auto_open = TRUE
	faction = FACTION_YAUTJA

/obj/docking_port/stationary/marine_dropship/crash_site
	auto_open = TRUE

/obj/docking_port/stationary/marine_dropship/crash_site/on_prearrival(obj/docking_port/mobile/arriving_shuttle)
	. = ..()
	if(istype(arriving_shuttle, /obj/docking_port/mobile/marine_dropship))
		var/obj/docking_port/mobile/marine_dropship/ds = arriving_shuttle
		dheight = ds.dheight
		dwidth = ds.dwidth
		height = ds.height
		width = ds.width
		dheight_upper = ds.dheight_upper
		dwidth_upper = ds.dwidth_upper
		height_upper = ds.height_upper
		width_upper = ds.width_upper
		ds.hijack.crash_landing()

/obj/docking_port/stationary/marine_dropship/crash_site/on_arrival(obj/docking_port/mobile/arriving_shuttle)
	if(istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault))
		var/obj/docking_port/mobile/marine_dropship/serica/carrier = SSshuttle.getShuttle(DROPSHIP_SERICA)
		carrier.secure_crash_hatches(arriving_shuttle)
		carrier.hijack_wreck = arriving_shuttle
		carrier.shuttle_areas += arriving_shuttle.shuttle_areas
	. = ..()
	arriving_shuttle.set_mode(SHUTTLE_CRASHED)
	for(var/mob/living/carbon/affected_mob in (GLOB.alive_human_list + GLOB.living_xeno_list)) //knock down mobs
		if(!is_mainship_level(affected_mob.z))
			continue
		if(affected_mob && HAS_TRAIT_FROM(affected_mob, TRAIT_UNDENSE, WALL_HIDING_TRAIT))
			to_chat(affected_mob, SPAN_WARNING("You brace yourself against the impact!"))
			continue
		if(affected_mob.buckled)
			to_chat(affected_mob, SPAN_WARNING("You are jolted against [affected_mob.buckled]!"))
			// shake_camera(affected_mob, 3, 1)
		else
			to_chat(affected_mob, SPAN_WARNING("The floor jolts under your feet!"))
			// shake_camera(affected_mob, 10, 1)
			affected_mob.apply_effect(3, WEAKEN)

	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_GROUNDSIDE_FORSAKEN_HANDLING)
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_HIJACK_LANDED, arriving_shuttle)

/obj/docking_port/mobile/marine_dropship/serica/proc/is_crash_exit(turf/tile)
	if(!is_in_shuttle_bounds(tile) || tile.density || istype(tile.loc, /area/shuttle/serica/hull) || istype(tile, /turf/open/space) || istype(tile, /turf/open_space))
		return FALSE
	for(var/obj/fixture in tile)
		if(fixture.density && fixture.anchored && !istype(fixture, /obj/structure/machinery/door))
			return FALSE
	return TRUE

/obj/docking_port/mobile/marine_dropship/serica/proc/secure_crash_hatches(obj/docking_port/mobile/marine_dropship/wreck)
	wreck.door_override = TRUE
	var/inboard = wreck.x > x ? "port" : "starboard"
	for(var/side in wreck.door_control.door_controllers)
		var/datum/door_controller/single/controller = wreck.door_control.door_controllers[side]
		for(var/obj/structure/machinery/door/airlock/hatch/side_hatch/hatch in controller.doors)
			if(side == inboard)
				hatch.unlock(TRUE)
				hatch.open(TRUE)
				controller.status = SHUTTLE_DOOR_UNLOCKED
			else
				controller.lockdown_door(hatch)
				hatch.crash_locked = TRUE
				controller.status = SHUTTLE_DOOR_LOCKED

/obj/docking_port/stationary/marine_dropship/upp
	faction = FACTION_UPP

/datum/map_template/shuttle/alamo
	name = "Alamo"
	shuttle_id = DROPSHIP_ALAMO

/datum/map_template/shuttle/omaha
	name = "Omaha"
	shuttle_id = DROPSHIP_OMAHA

/datum/map_template/shuttle_roof/omaha
	name = "Omaha Roof"
	roof_id = "omaha"

/datum/map_template/shuttle/normandy
	name = "Normandy"
	shuttle_id = DROPSHIP_NORMANDY

/datum/map_template/shuttle/midway
	name = "Midway"
	shuttle_id = DROPSHIP_MIDWAY

/datum/map_template/shuttle_roof/midway
	name = "Midway Roof"
	roof_id = "midway"

/datum/map_template/shuttle/saipan
	name = "Saipan"
	shuttle_id = DROPSHIP_SAIPAN

/datum/map_template/shuttle/alamo/typhoon
	name = "Typhoon"
	shuttle_id = "dropship_typhoon"

/datum/map_template/shuttle/morana
	name = "Morana"
	shuttle_id = DROPSHIP_MORANA

/datum/map_template/shuttle/devana
	name = "Devana"
	shuttle_id = DROPSHIP_DEVANA

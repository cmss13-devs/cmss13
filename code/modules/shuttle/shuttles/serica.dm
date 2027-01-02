/obj/docking_port/mobile/marine_dropship/serica
	name = "USS Serica"
	id = DROPSHIP_SERICA
	area_type = /area/shuttle/serica
	width = 45
	height = 67
	dwidth = 22
	dheight = 33
	can_move_docking_ports = TRUE
	allow_remote_control = FALSE
	rechargeTime = 0
	prearrivalTime = 18 SECONDS
	ambience_idle = AMBIENCE_ALMAYER
	ambience_flight = AMBIENCE_ALMAYER
	landing_sound = 'sound/vehicles/Dropships/single_alarm_brr_dropship_1.ogg'
	var/zdepth = 3
	var/list/disabled_lzs
	var/list/landing_gear = list()
	var/obj/docking_port/mobile/marine_dropship/hijack_wreck

/obj/docking_port/mobile/marine_dropship/serica/Initialize(mapload)
	. = ..()
	register()
	for(var/turf/tile as anything in return_ordered_turfs(x, y, z, dir))
		if(istype(tile.loc, area_type))
			shuttle_areas[tile.loc] = TRUE
	shuttle_areas[GLOB.areas_by_type[/area/supply/station/uscm]] = TRUE
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(prepare_landing)))
	for(var/obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/gear in GLOB.areas_by_type[/area/shuttle/serica/hull])
		landing_gear += gear
		gear.alpha = 0
		gear.set_light(0)
		gear.mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/docking_port/mobile/marine_dropship/serica/Destroy(force)
	if(force)
		if(SSshuttle.landed_serica == src)
			SSshuttle.landed_serica = null
		reset_landing_site()
		QDEL_LIST(approach_effects)
		if(descent_lights)
			apply_descent_lighting(1)
		if(hyperspace_tiles)
			INVOKE_ASYNC(src, PROC_REF(stop_hyperspace))
	return ..()

/obj/docking_port/mobile/marine_dropship/serica/is_in_shuttle_bounds(atom/target)
	return !!shuttle_areas[get_area(target)]

// otherwise the serica has to wait for the serica to land
/obj/docking_port/mobile/marine_dropship/serica/awaiting_serica_deployment()
	return FALSE

/obj/docking_port/mobile/marine_dropship/proc/is_serica_hijack()
	return is_hijacked && istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault)

/obj/docking_port/mobile/marine_dropship/multiz/get_docked()
	var/obj/docking_port/stationary/dock = ..()
	// yes there are two docking ports here and yes we need both
	if(dock?.disabled)
		for(var/obj/docking_port/stationary/berth in dock.loc)
			if(ispath(berth.area_type, /area/shuttle/serica))
				return berth
	return dock

/obj/docking_port/mobile/marine_dropship/serica/return_ordered_turfs(_x, _y, _z, _dir, upper_level)
	. = ..()
	var/turf/center = locate(_x, _y, _z)
	for(var/deck in 1 to zdepth)
		center = SSmapping.get_turf_above(center)
		. += ..(center.x, center.y, center.z, _dir)
		if(hijack_wreck && deck == hijack_wreck.z - z)
			. |= hijack_wreck.return_ordered_turfs(_x + hijack_wreck.x - x, _y + hijack_wreck.y - y, center.z, hijack_wreck.dir)

/obj/docking_port/mobile/marine_dropship/serica/proc/prepare_landing()
	for(var/obj/docking_port/stationary/emergency_response/serica/pad in SSshuttle.stationary)
		if(!pad.hangar_id)
			continue
		var/obj/docking_port/stationary/hangar = SSshuttle.getDock(pad.hangar_id)
		hangar.shared_pad = pad
		pad.shared_pad = hangar
	initialize_ramps()
	if(serica_deploying())
		schedule_descent()
		prepare_landing_sites()

/obj/docking_port/mobile/marine_dropship/serica/proc/crash_land()
	var/turf/target = random_landing_site()
	if(!target || launch(target, forced = TRUE))
		SShijack.initiate_ftl_crash()

/obj/docking_port/mobile/marine_dropship/serica/proc/launch(turf/target, forced = FALSE)
	if(!forced)
		if(!serica_deploying())
			return "The Serica will remain in orbit for this operation."
		if(SSobjectives.first_drop_complete)
			return "The Serica has already deployed."
		if(!is_mainship_level(z) || mode != SHUTTLE_IDLE)
			return "The landing sequence has already begun."
		if(launch_delay())
			return "Descent is not yet authorized."
		if(SSshuttle.lockdown || !canMove())
			return "Flight operations are suspended."

	var/list/affected_lzs = list()
	var/error = get_site_error(target, affected_lzs)
	if(error)
		return error
	var/obj/docking_port/stationary/marine_dropship/serica/site = new(target)
	request(site)
	if(destination != site)
		qdel(site, TRUE)
		return "Descent request rejected. Try again."
	set_blast_doors(TRUE)
	landing_site = target
	disabled_lzs = affected_lzs
	for(var/obj/docking_port/stationary/port as anything in disabled_lzs)
		port.disabled = TRUE
	if(forced)
		marine_announcement("Fuel supply lost. Unable to maintain orbit. Entry into atmosphere imminent.", HIJACK_ANNOUNCE, sound('sound/mecha/internaldmgalarm.ogg'))
		SShijack.play_sfx_for_shipside_xenos('sound/mecha/internaldmgalarm.ogg')
		return
	marine_announcement("Descent initiated over [get_area(target)]. All hands, secure equipment and buckle in.", MAIN_AI_SYSTEM, 'sound/effects/double_klaxon.ogg')

/obj/docking_port/mobile/marine_dropship/serica/canDock(obj/docking_port/stationary/dock)
	if(!istype(dock, /obj/docking_port/stationary/marine_dropship/serica))
		return SHUTTLE_NOT_A_DOCKING_PORT
	if(!serica_deploying())
		return SHUTTLE_DOCK_DISABLED
	return ..()

/obj/docking_port/mobile/marine_dropship/serica/check_transit_zone()
	return TRANSIT_READY

/obj/docking_port/mobile/marine_dropship/serica/check()
	if(mode == SHUTTLE_IDLE)
		if(charge_end_time || liftoff_time)
			check_evacuation()
		return
	if(destination && timeLeft(1) <= 0 && abort_if_protected())
		return
	return ..()

/obj/docking_port/mobile/marine_dropship/serica/proc/abort_if_protected()
	var/turf/target = get_turf(destination)
	var/error = get_roof_error(target) || get_tower_error(target)
	if(!error)
		return FALSE
	remove_ripples()
	set_idle()
	marine_announcement("Descent aborted. [error]", MAIN_AI_SYSTEM, 'sound/effects/double_klaxon.ogg')
	return TRUE

/obj/docking_port/mobile/marine_dropship/serica/set_mode(new_mode)
	if(new_mode == SHUTTLE_RECALL)
		timer = 0
		new_mode = SHUTTLE_IDLE
	. = ..(new_mode)
	if(new_mode != SHUTTLE_IDLE || !istype(destination, /obj/docking_port/stationary/marine_dropship/serica) || destination.loc == loc)
		return
	reset_landing_site()
	qdel(destination, TRUE)
	destination = null
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		SShijack.initiate_ftl_crash()
	else if(world.time >= SERICA_AUTO_LAUNCH_TIME)
		addtimer(CALLBACK(src, PROC_REF(auto_launch)), 10 SECONDS, TIMER_UNIQUE)
	QDEL_LIST(approach_effects)
	if(descent_lights)
		apply_descent_lighting(1)
		stop_hyperspace()

/obj/docking_port/mobile/marine_dropship/serica/proc/reset_landing_site()
	for(var/obj/docking_port/stationary/port in disabled_lzs)
		port.disabled = FALSE
	disabled_lzs = null
	for(var/obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/gear as anything in landing_gear)
		gear.alpha = 0
		gear.set_light(0)

/obj/docking_port/mobile/marine_dropship/serica/enterTransit()
	previous = get_docked()
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		setTimer(20 SECONDS - prearrivalTime)
	else
		SSticker.mode.ds_first_drop(src)
		xeno_announcement("My children, a vast metal hive is descending from the sky. The tallhosts will soon be upon us.", "everything", QUEEN_MOTHER_ANNOUNCE)
		shipwide_ai_announcement("Entering atmosphere. All hands, secure for descent.", sound_to_play = 'sound/effects/double_klaxon.ogg')
	set_combat_lighting()
	addtimer(CALLBACK(src, PROC_REF(hull_shudder)), 8 SECONDS, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)
	addtimer(CALLBACK(src, PROC_REF(breach_atmosphere)), max(1, timeLeft(1) - 12 SECONDS), TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)
	start_hyperspace()
	if(mode != SHUTTLE_CALL)
		return
	var/area/sky/sky = GLOB.areas_by_type[/area/sky] || new
	var/turf/center = get_turf(destination)
	for(var/deck in 1 to zdepth)
		center = SSmapping.get_turf_above(center)
		for(var/turf/open/space/tile in RECT_TURFS(dwidth + 15, dheight + 15, center))
			CHECK_TICK
			tile.change_area(tile.loc, sky)
			tile.ChangeTurf(/turf/open_space, /turf/open_space)

/obj/docking_port/mobile/marine_dropship/serica/on_start_prearrival()
	. = ..()
	var/turf/site = get_turf(destination)
	landing_audio('sound/vehicles/Dropships/serica_approach.ogg', 50, 70, site)
	QDEL_LIST(approach_effects)
	show_flight_shadow(site, prearrivalTime - SHUTTLE_RIPPLE_TIME)
	approach_effects += new /datum/fire_support_warning(site, 0, "SERICA LANDING", prearrivalTime, "#ff9944", list(
		"min_x" = -dwidth, "max_x" = dwidth,
		"min_y" = -dheight, "max_y" = dheight,
	))
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		marine_announcement("Uncontrolled descent. Braking jets offline. Brace for impact!", HIJACK_ANNOUNCE, 'sound/effects/double_klaxon.ogg')
	else
		marine_announcement("Final approach. Braking jets fire in twelve seconds.", MAIN_AI_SYSTEM, 'sound/effects/double_klaxon.ogg')
		addtimer(CALLBACK(src, PROC_REF(deploy_gear)), prearrivalTime - 10 SECONDS)
		addtimer(CALLBACK(src, PROC_REF(brake)), prearrivalTime - 6 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(brace)), prearrivalTime - 3 SECONDS)

/obj/docking_port/mobile/marine_dropship/serica/proc/docked_craft_areas()
	. = list()
	for(var/obj/docking_port/stationary/berth as anything in SSshuttle.stationary)
		if(!ispath(berth.area_type, area_type) && !istype(berth, /obj/docking_port/stationary/lifeboat_dock/serica))
			continue
		var/obj/docking_port/mobile/craft = berth.get_docked()
		if(craft && craft != hijack_wreck && !istype(craft, /obj/docking_port/mobile/vehicle_elevator))
			. += craft.shuttle_areas

/obj/docking_port/mobile/marine_dropship/serica/on_prearrival()
	landing_audio('sound/vehicles/Dropships/serica_touchdown_cabin.ogg', 90, 90, get_turf(destination), 'sound/vehicles/Dropships/serica_touchdown.ogg')
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		SShijack.unlock_all_dropship_doors()
		SShijack.disallow_dropship_launching()
		SShijack.disallow_dropship_pad_landing()
		SShijack.escape_possible = FALSE
		shakeship(8, 5, TRUE)
	else
		shudder(5, 0.6)
	apply_descent_lighting(0)
	QDEL_LIST(approach_effects)
	shuttle_areas += docked_craft_areas()

	for(var/area/deck as anything in shuttle_areas)
		for(var/turf/source in deck)
			CHECK_TICK
			if(istype(source, /turf/open/space))
				continue
			var/list/layers = list() + source.baseturfs
			source.baseturfs = list(/turf/open/space, /turf/baseturf_skipover/shuttle) + (layers - GLOB.blacklisted_automated_baseturfs)

	clear_landing_zone()

/obj/docking_port/mobile/marine_dropship/serica/proc/touchdown()
	set_blast_doors(FALSE)
	var/turf/site = get_turf(src)
	new /obj/effect/shockwave(site, width + 10, 0.5, QUAD_EASING|EASE_OUT)
	if(mode != SHUTTLE_CRASHED)
		addtimer(CALLBACK(src, PROC_REF(settle)), 0.7 SECONDS)
	shuttle_areas -= docked_craft_areas()
	var/list/hangars = list(
		SSshuttle.getDock(ALMAYER_DROPSHIP_LZ1),
		SSshuttle.getDock(ALMAYER_DROPSHIP_LZ2),
		SSshuttle.getDock(SERICA_RESPONSE_BAY),
		SSshuttle.getDock("almayer vehicle"),
	)
	for(var/obj/docking_port/stationary/berth as anything in hangars)
		for(var/turf/tile as anything in berth.return_turfs(upper_level = !!berth.width_upper))
			var/boundary = tile.baseturfs.Find(/turf/baseturf_skipover/shuttle)
			berth_boundaries[tile] = boundary
			tile.baseturfs.Cut(boundary, boundary + 1)

	for(var/turf/open/tile in return_turfs())
		if(shuttle_areas[tile.loc])
			tile.update_icon()

	addtimer(CALLBACK(src, PROC_REF(apply_descent_lighting), 0.4), 0.5 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(apply_descent_lighting), 1), 5.5 SECONDS)
	INVOKE_ASYNC(src, PROC_REF(stop_hyperspace))

	for(var/mob/living/bystander as anything in GLOB.alive_mob_list)
		if(bystander.z != z || bystander.buckled || is_in_shuttle_bounds(bystander) || get_dist(src, bystander) > dheight + 6)
			continue
		for(var/turf/tile as anything in RANGE_TURFS(6, bystander))
			if(shuttle_areas[tile.loc])
				bystander.Superslow(1)
				shake_camera(bystander, 3, 0.6)
				to_chat(bystander, SPAN_WARNING("The ground buckles beneath you as the Serica touches down!"))
				break

/obj/docking_port/stationary/marine_dropship/serica
	name = "Serica landing site"
	id = "serica-landing"
	width = /obj/docking_port/mobile/marine_dropship/serica::width
	height = /obj/docking_port/mobile/marine_dropship/serica::height
	dwidth = /obj/docking_port/mobile/marine_dropship/serica::dwidth
	dheight = /obj/docking_port/mobile/marine_dropship/serica::dheight

/obj/docking_port/stationary/marine_dropship/serica/on_arrival(obj/docking_port/mobile/arriving_shuttle)
	. = ..()
	var/obj/docking_port/mobile/marine_dropship/serica/ship = arriving_shuttle
	if(GLOB.almayer_orbital_cannon)
		GLOB.almayer_orbital_cannon.is_disabled = TRUE
	ship.touchdown()
	SSshuttle.landed_serica = ship
	ship.refresh_comms_and_minimaps()
	for(var/obj/structure/machinery/telecomms/relay/preset/tower/mapcomms/tower in GLOB.all_static_telecomms_towers)
		tower.handle_xeno_acquisition()
	if(ship.mode == SHUTTLE_CRASHED)
		SShijack.crashed = TRUE
		SShijack.explode_pumps()
		SShijack.explode_apcs()
		return
	ship.evac_unlock_time = last_dock_time + 30 MINUTES
	for(var/side in list(-1, 1))
		ship.deploy_ramp_sentry(locate(x + side * 15, y - 5, z), locate(x + side * 15, y + 1, z), side < 0 ? WEST : EAST)
		ship.deploy_ramp_sentry(locate(x + side * 11, y + 11, z), locate(x + side * 6, y + 11, z), NORTH)
	marine_announcement("Touchdown confirmed. Orbital cannon and supply pod launchers offline.", MAIN_AI_SYSTEM)
	addtimer(CALLBACK(GLOB.hive_datum[XENO_HIVE_NORMAL], TYPE_PROC_REF(/datum/hive_status, evo_screech), TRUE), 5 SECONDS)

/obj/docking_port/mobile/marine_dropship/serica/onShuttleMove(turf/newT, turf/oldT, list/movement_force, move_dir, obj/docking_port/stationary/old_dock, obj/docking_port/mobile/moving_dock)
	. = ..()
	var/turf/elevator = GLOB.supply_controller.supply_elevator
	var/datum/shuttle/ferry/supply/supply = GLOB.supply_controller.shuttle
	supply.Elevator_x = elevator.x + x - oldT.x
	supply.Elevator_y = elevator.y + y - oldT.y
	supply.Elevator_z = elevator.z + z - oldT.z
	GLOB.supply_controller.supply_elevator = locate(supply.Elevator_x, supply.Elevator_y, supply.Elevator_z)

/obj/docking_port/mobile/marine_dropship/serica/proc/get_asrs_exit()
	var/turf/ground = SSmapping.get_turf_below(GLOB.supply_controller.supply_elevator)
	var/list/exits = RANGE_TURFS(2, ground)
	for(var/obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/gear as anything in landing_gear)
		exits -= gear.locs
	while(length(exits))
		var/turf/open/tile = pick_n_take(exits)
		if(istype(tile) && !is_exit_out_of_bounds(tile) && !is_blocked_turf(tile))
			return tile

/obj/docking_port/stationary/vehicle_elevator/almayer/serica
	name = "Serica Vehicle Elevator Dock"

/obj/docking_port/stationary/vehicle_elevator/almayer/serica/on_arrival(obj/docking_port/mobile/arriving_shuttle)
	. = ..()
	var/obj/docking_port/mobile/ship = SSshuttle.getShuttle(DROPSHIP_SERICA)
	ship.shuttle_areas += arriving_shuttle.shuttle_areas
	var/obj/vehicle/multitile/vehicle = locate() in get_turf(src)
	if(vehicle && vehicle.dir != NORTH)
		var/next_move = vehicle.next_move
		vehicle.try_rotate(turning_angle(vehicle.dir, NORTH))
		vehicle.next_move = next_move

/obj/docking_port/stationary/vehicle_elevator/almayer/serica/on_departure(obj/docking_port/mobile/departing_shuttle)
	. = ..()
	var/obj/docking_port/mobile/ship = SSshuttle.getShuttle(DROPSHIP_SERICA)
	ship.shuttle_areas -= departing_shuttle.shuttle_areas

/obj/structure/prop/turret/serica
	name = "point-defense turret"
	desc = "A twin-barreled gun mount on the Serica's outer hull."
	bound_width = 32
	pixel_x = -16
	pixel_y = 4
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

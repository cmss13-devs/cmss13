#define SERICA_REACTOR_HALT 6
#define SERICA_BLAST_CLEARANCE (15 SECONDS)
#define SERICA_TAKEOFF_TIME (30 SECONDS)

/obj/docking_port/mobile/marine_dropship/serica
	var/list/underlying_areas = list()
	var/list/berth_boundaries = list()
	var/list/reactors = list()
	var/disabled_reactors = 0
	var/evac_unlock_time = 0
	var/charge_end_time = 0
	var/paused_charge = 0
	var/next_charge_warning
	var/liftoff_time = 0
	var/last_launch_second
	var/obj/structure/machinery/nuclearbomb/evac_nuke
	var/ramps_locked = FALSE

/obj/docking_port/mobile/marine_dropship/serica/preflight_check(list/old_turfs, list/new_turfs, list/areas_to_move, rotation)
	. = ..()
	if(. || !is_mainship_level(z))
		return
	for(var/i in 1 to length(old_turfs))
		if(old_turfs[old_turfs[i]] & MOVE_AREA)
			var/turf/site = new_turfs[i]
			underlying_areas[site] = site.loc

/obj/docking_port/mobile/marine_dropship/serica/proc/can_evacuate()
	return SSshuttle.landed_serica == src && mode == SHUTTLE_IDLE && SSticker.current_state == GAME_STATE_PLAYING && !SSticker.mode.round_finished

/obj/docking_port/mobile/marine_dropship/serica/proc/can_start_evacuation()
	return can_evacuate() && world.time >= evac_unlock_time && !charge_end_time && !liftoff_time

/obj/docking_port/mobile/marine_dropship/serica/proc/nearest_boarding_ramp(turf/origin)
	if(!origin || ramps_locked)
		return
	var/nearest_distance = INFINITY
	for(var/obj/structure/machinery/door/poddoor/almayer/locked/serica/seal as anything in blast_doors)
		var/distance = get_dist_sqrd(origin, seal)
		if(distance < nearest_distance)
			nearest_distance = distance
			. = seal

/obj/docking_port/mobile/marine_dropship/serica/proc/evacuation_status()
	if(mode == SHUTTLE_CRASHED)
		return list("AO evacuation: Engines offline")
	if(liftoff_time)
		return list("AO evacuation: [evac_nuke ? "Emergency override, " : ""]liftoff in [duration2text_sec(max(0, liftoff_time - world.time))]")
	if(!charge_end_time)
		if(world.time < evac_unlock_time)
			return list("AO evacuation available in [duration2text_sec(evac_unlock_time - world.time)]")
		return list("AO evacuation: Awaiting orders")

	var/status = "Insufficient reactor output"
	if(disabled_reactors < SERICA_REACTOR_HALT)
		status = "Engines ready in [duration2text_sec(max(0, charge_end_time - world.time))]"
	return list("AO evacuation: [status]", "Reactors damaged: [disabled_reactors]/[length(reactors)]")

/obj/docking_port/mobile/marine_dropship/serica/proc/start_evacuation(mob/user)
	if(!can_start_evacuation())
		return FALSE
	charge_end_time = world.time + 20 MINUTES
	disabled_reactors = 0
	next_charge_warning = 10
	log_game("[key_name(user)] ordered [src] to withdraw from the AO.")
	log_ares_security("AO Withdrawal", "Ordered the Serica to evacuate the AO.", user)
	marine_announcement("Command has ordered a withdrawal. All personnel, return to the Serica and defend the ramps. Full engine charge in 20 minutes.", MAIN_AI_SYSTEM)
	xeno_announcement(SPAN_XENOANNOUNCE("The tallhosts are preparing to flee! Damage the reactors in Engineering on the third deck to stop their escape!"), "everything", XENO_GENERAL_ANNOUNCE)
	update_reactors()
	return TRUE

/obj/docking_port/mobile/marine_dropship/serica/proc/evacuation_abort_time_left()
	if(!charge_end_time || liftoff_time || !can_evacuate())
		return 0
	var/remaining = disabled_reactors >= SERICA_REACTOR_HALT ? paused_charge : charge_end_time - world.time
	return max(0, remaining - 10 MINUTES)

/obj/docking_port/mobile/marine_dropship/serica/proc/abort_evacuation(mob/user)
	if(!evacuation_abort_time_left())
		return FALSE
	charge_end_time = 0
	paused_charge = 0
	next_charge_warning = 0
	if(disabled_reactors < SERICA_REACTOR_HALT)
		cancel_liftoff()
	log_game("[key_name(user)] aborted [src]'s AO withdrawal.")
	log_ares_security("AO Withdrawal", "Aborted the Serica's AO withdrawal.", user)
	marine_announcement("Command has cancelled the withdrawal. Resume ground operations.", MAIN_AI_SYSTEM)
	xeno_announcement(SPAN_XENOANNOUNCE("The tallhosts have abandoned their escape!"), "everything", XENO_GENERAL_ANNOUNCE)
	return TRUE

/obj/docking_port/mobile/marine_dropship/serica/proc/update_reactors()
	var/previous = disabled_reactors
	disabled_reactors = 0
	for(var/obj/structure/machinery/power/power_generator/reactor/reactor as anything in reactors)
		if(QDELETED(reactor) || reactor.buildstate)
			disabled_reactors++
	if(disabled_reactors >= SERICA_REACTOR_HALT)
		if(previous >= SERICA_REACTOR_HALT)
			return
		paused_charge = max(0, charge_end_time - world.time)
		cancel_liftoff()
		marine_announcement("WARNING. Insufficient reactor output. Main engine startup sequence suspended. Repair the reactors in Engineering on Deck 3.", MAIN_AI_SYSTEM, 'sound/effects/double_klaxon.ogg')
		xeno_announcement(SPAN_XENOANNOUNCE("The metal hive is grounded! Hold the reactor room to keep the tallhosts from escaping."), "everything", XENO_GENERAL_ANNOUNCE)
		return

	if(previous >= SERICA_REACTOR_HALT)
		charge_end_time = world.time + paused_charge
		if(!paused_charge)
			return
		update_launch_lighting()
		xeno_announcement(SPAN_XENOANNOUNCE("The metal hive begins to rumble once more! The tallhosts have repaired their machinery. Stop them before they escape!"), "everything", XENO_GENERAL_ANNOUNCE)
		marine_announcement("Reactor output within operational parameters. Resuming main engine startup sequence.", MAIN_AI_SYSTEM)
	else if(disabled_reactors && !previous)
		marine_announcement("WARNING. Reactor damage detected in Deck 3 Engineering.", MAIN_AI_SYSTEM)

/obj/docking_port/mobile/marine_dropship/serica/proc/warn_evacuation(minutes)
	if(minutes == 1)
		next_charge_warning = 0
		update_launch_lighting()
		marine_announcement("ATTENTION. One minute to main engine readiness. All personnel aboard, take your seats and secure yourselves for orbital ascent.", MAIN_AI_SYSTEM, 'sound/effects/double_klaxon.ogg')
		return
	next_charge_warning = minutes > 5 ? 5 : 1
	marine_announcement("Full engine charge in [minutes] minutes. All remaining personnel, return to the Serica immediately.", MAIN_AI_SYSTEM)

/obj/docking_port/mobile/marine_dropship/serica/proc/nuclear_override(obj/structure/machinery/nuclearbomb/bomb)
	if(bomb.z != z || bomb.timeleft > SERICA_TAKEOFF_TIME + SERICA_BLAST_CLEARANCE || !can_evacuate() || is_aboard_mainship(bomb))
		return
	var/deadline = max(world.time, bomb.explosion_time - SERICA_BLAST_CLEARANCE)
	if(liftoff_time)
		liftoff_time = min(liftoff_time, deadline)
		if(evac_nuke && (!evac_nuke.timing || bomb.explosion_time < evac_nuke.explosion_time))
			evac_nuke = bomb
		return

	evac_nuke = bomb
	begin_liftoff(deadline)

/obj/docking_port/mobile/marine_dropship/serica/proc/begin_liftoff(deadline)
	liftoff_time = deadline
	update_launch_lighting()
	last_launch_second = SERICA_TAKEOFF_TIME / (1 SECONDS)
	var/seconds = max(0, ceil((liftoff_time - world.time) / (1 SECONDS)))
	var/reason = evac_nuke ? "WARNING. Nuclear detonation imminent. Initiating emergency burn." : "Main engines at full power. Commencing orbital ascent sequence."
	var/orders = seconds > 10 ? "Liftoff in [seconds] seconds. All boarding ramps will seal at T-minus ten seconds." : "All personnel, brace for immediate liftoff."
	marine_announcement("[reason] [orders]", MAIN_AI_SYSTEM, 'sound/effects/double_klaxon.ogg')
	xeno_announcement(SPAN_XENOANNOUNCE(evac_nuke ? "DO NOT LET THEM ESCAPE." : "STOP THEM. NOW."), "everything", XENO_GENERAL_ANNOUNCE)

/obj/docking_port/mobile/marine_dropship/serica/proc/check_evacuation()
	if(!can_evacuate())
		charge_end_time = 0
		cancel_liftoff()
		return
	if(evac_nuke && !ramps_locked && (QDELETED(evac_nuke) || !evac_nuke.timing))
		cancel_liftoff()
		marine_announcement("Countdown interrupted. [charge_end_time ? "Reverting to standard launch procedures." : "Emergency launch terminated."]", MAIN_AI_SYSTEM)
	if(liftoff_time)
		advance_liftoff()
		return
	if(!charge_end_time)
		return
	update_reactors()
	if(disabled_reactors >= SERICA_REACTOR_HALT)
		return
	var/remaining = charge_end_time - world.time
	if(remaining <= 0)
		charge_end_time = 0
		begin_liftoff(world.time + SERICA_TAKEOFF_TIME)
	else if(next_charge_warning && remaining <= next_charge_warning MINUTES)
		warn_evacuation(ceil(remaining / (1 MINUTES)))

/obj/docking_port/mobile/marine_dropship/serica/proc/cancel_liftoff()
	landing_audio('sound/vehicles/Dropships/serica_rundown.ogg', 40, 60, get_turf(src))
	liftoff_time = 0
	evac_nuke = null
	if(ramps_locked)
		ramps_locked = FALSE
		set_blast_doors(FALSE)
		QDEL_LIST(approach_effects)
	update_launch_lighting()

/obj/docking_port/mobile/marine_dropship/serica/proc/update_launch_lighting()
	if(liftoff_time || (charge_end_time && disabled_reactors < SERICA_REACTOR_HALT && charge_end_time - world.time <= 1 MINUTES))
		if(!descent_lights)
			set_combat_lighting()
	else if(descent_lights)
		apply_descent_lighting(1)

/obj/docking_port/mobile/marine_dropship/serica/proc/advance_liftoff()
	var/seconds = ceil((liftoff_time - world.time) / (1 SECONDS))
	var/previous = last_launch_second
	last_launch_second = seconds
	if(seconds == previous)
		return
	if(seconds in list(15, 12, 9))
		landing_audio('sound/effects/klaxon1.ogg', 45, 50, get_turf(src))
	if(seconds > 10)
		return
	if(!ramps_locked)
		ramps_locked = TRUE
		set_blast_doors(TRUE)
		marine_announcement("Sealing exterior ramps. All hands, brace for liftoff.", MAIN_AI_SYSTEM, landing_sound)
		apply_descent_lighting(0.25)
		landing_audio('sound/effects/metal_creaking.ogg', 55, 28, get_turf(src))
		shudder(12, 0.24)
	if(seconds <= 0)
		return_to_orbit()
		return
	if(previous > 7 && seconds <= 7)
		for(var/list/nozzle as anything in engine_offsets)
			var/turf/ground = locate(x + nozzle[1], y + nozzle[2], z)
			approach_effects += new /obj/effect/overlay/temp/serica_jet/launch(ground)
		landing_audio('sound/vehicles/Dropships/serica_brake_cabin.ogg', 45, 70, get_turf(src), 'sound/vehicles/Dropships/serica_brake.ogg')
		shudder(24, 0.34)
	if(previous > 2 && seconds <= 2)
		cabin_sparks()
		shudder(16, 0.5)

/obj/docking_port/mobile/marine_dropship/serica/proc/return_to_orbit()
	var/turf/site = get_turf(src)
	var/obj/docking_port/stationary/marine_dropship/serica/landing_dock = locate() in site
	var/list/embarked_areas = docked_craft_areas()
	shuttle_areas += embarked_areas
	// put the floor back
	for(var/turf/tile as anything in berth_boundaries)
		var/list/layers = list() + tile.baseturfs
		layers.Insert(berth_boundaries[tile], /turf/baseturf_skipover/shuttle)
		tile.baseturfs = layers

	launch_shockwave(site)
	shudder(12, 0.65)
	landing_audio('sound/vehicles/Dropships/serica_liftoff.ogg', 65, 95, site)
	var/result = initiate_docking(previous, force = TRUE)
	shuttle_areas -= embarked_areas
	charge_end_time = 0
	if(result != DOCKING_SUCCESS)
		for(var/turf/tile as anything in berth_boundaries)
			var/boundary = berth_boundaries[tile]
			tile.baseturfs.Cut(boundary, boundary + 1)
		cancel_liftoff()
		message_admins("Serica liftoff failed with docking error [result].")
		marine_announcement("Launch failure. Exterior ramp controls restored.", MAIN_AI_SYSTEM)
		return

	liftoff_time = 0
	qdel(landing_dock, TRUE)
	for(var/turf/tile as anything in underlying_areas)
		tile.change_area(tile.loc, underlying_areas[tile])
	underlying_areas.Cut()
	berth_boundaries.Cut()
	reset_landing_site()
	departure_wake(site)
	new /obj/effect/shockwave(site, width + 10, 0.5, QUAD_EASING|EASE_OUT)
	apply_descent_lighting(0.45)
	addtimer(CALLBACK(src, PROC_REF(landing_audio), 'sound/weapons/dropship_sonic_boom.ogg', 0, 75), 2 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(finish_ascent)), 6 SECONDS)
	SSshuttle.landed_serica = null
	refresh_comms_and_minimaps()
	finish_evacuation()

/obj/docking_port/mobile/marine_dropship/serica/proc/finish_ascent()
	apply_descent_lighting(1)
	shipwide_ai_announcement("Orbital insertion complete. Stable orbit established.")

/obj/docking_port/mobile/marine_dropship/serica/proc/finish_evacuation()
	for(var/obj/structure/machinery/nuclearbomb/bomb in GLOB.processing_machines)
		if(bomb.z != landing_site.z || !bomb.timing || bomb.safety)
			continue
		if(!evac_nuke?.timing || bomb.explosion_time < evac_nuke.explosion_time)
			evac_nuke = bomb

	// give the nuke a chance to kill everyone before we count survivors
	if(!QDELETED(evac_nuke) && evac_nuke.timing)
		RegisterSignal(evac_nuke, list(COMSIG_NUKE_DISARMED, COMSIG_PARENT_QDELETING), PROC_REF(on_nuke_resolved))
		return
	resolve_withdrawal(!!evac_nuke)

/obj/docking_port/mobile/marine_dropship/serica/proc/on_nuke_resolved(obj/structure/machinery/nuclearbomb/bomb)
	SIGNAL_HANDLER
	UnregisterSignal(bomb, list(COMSIG_NUKE_DISARMED, COMSIG_PARENT_QDELETING))
	INVOKE_NEXT_TICK(src, PROC_REF(resolve_withdrawal), TRUE)

/obj/docking_port/mobile/marine_dropship/serica/proc/resolve_withdrawal(check_win)
	set waitfor = FALSE
	evac_nuke = null
	if(check_win && !SSticker.mode.round_finished)
		SSticker.mode.check_win()
	SShijack.complete_withdrawal(from_evacuation = TRUE)

/obj/docking_port/stationary/serica_orbit
	name = "Serica orbital berth"
	id = "serica-orbit"
	area_type = SHUTTLE_DEFAULT_UNDERLYING_AREA
	width = /obj/docking_port/mobile/marine_dropship/serica::width
	height = /obj/docking_port/mobile/marine_dropship/serica::height
	dwidth = /obj/docking_port/mobile/marine_dropship/serica::dwidth
	dheight = /obj/docking_port/mobile/marine_dropship/serica::dheight

#undef SERICA_REACTOR_HALT
#undef SERICA_TAKEOFF_TIME
#undef SERICA_BLAST_CLEARANCE

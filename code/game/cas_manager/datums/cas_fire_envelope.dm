/datum/cas_fire_envelope
	var/obj/structure/machinery/computer/dropship_weapons/linked_console
	var/list/datum/cas_fire_mission/missions
	var/fire_length
	var/grace_period //how much time you have after initiating fire mission and before you can't change firemissions
	var/first_warning
	var/second_warning
	var/third_warning
	var/execution_start
	var/flyoff_period //how much time it takes after shots fired to get off the map. CAS is vulnerable here
	var/cooldown_period //how much time you have to wait before new Fire Mission run
	var/soundeffect //what sound effect to play
	var/step_delay
	var/max_offset

	var/mission_error
	/// Required completion time for a transport firemission, or zero for an ordinary flyby.
	var/transport_deadline = 0

	var/stat = FIRE_MISSION_STATE_IDLE
	var/firemission_initiate_time = 0
	var/exit_phase_end = 0 // end of the firemission sequence

	var/recorded_dir = NORTH
	var/recorded_offset = 0
	var/datum/cas_signal/recorded_loc = null

	var/obj/effect/firemission_guidance/guidance
	var/atom/tracked_object
	var/datum/fire_support_warning/tacmap_warning
	var/datum/cas_fire_mission/warning_mission
	var/turf/warning_target
	var/warning_direction

	/// Saved fire mission offsets, keyed by mission and equipment configuration.
	var/list/saved_equipment_configs = list()

/datum/cas_fire_envelope/New()
	..()
	missions = list()

/datum/cas_fire_envelope/Destroy(force, ...)
	change_current_loc()
	clear_tacmap_warning()
	linked_console = null
	saved_equipment_configs = null
	return ..()

/datum/cas_fire_envelope/ui_data(mob/user)
	. = list()
	.["missions"] = list()
	for(var/datum/cas_fire_mission/mission in missions)
		.["missions"] += list(mission.ui_data(user))

/datum/cas_fire_envelope/proc/update_weapons(list/obj/structure/dropship_equipment/weapon/weapons)
	save_equipment_configs(weapons)

	for(var/datum/cas_fire_mission/mission as anything in missions)
		mission.update_weapons(weapons, fire_length, saved_equipment_configs)
	refresh_tacmap_warning()

/// Saves fire mission configurations for equipment that is about to be removed.
/datum/cas_fire_envelope/proc/save_equipment_configs(list/obj/structure/dropship_equipment/weapon/current_weapons)
	var/list/current_attach_ids = list()
	for(var/obj/structure/dropship_equipment/weapon/weapon as anything in current_weapons)
		if(weapon?.ship_base?.attach_id)
			current_attach_ids += weapon.ship_base.attach_id

	for(var/datum/cas_fire_mission/mission as anything in missions)
		for(var/datum/cas_fire_mission_record/record as anything in mission.records)
			if(!record.weapon?.ship_base?.attach_id)
				continue
			var/attach_id = record.weapon.ship_base.attach_id
			if(attach_id in current_attach_ids)
				continue
			save_equipment_config(mission, record.weapon)

/// Saves one weapon's current fire mission configuration.
/datum/cas_fire_envelope/proc/save_equipment_config(datum/cas_fire_mission/mission, obj/structure/dropship_equipment/weapon/weapon)
	if(!mission || !weapon?.ship_base?.attach_id)
		return

	var/attach_id = weapon.ship_base.attach_id
	var/datum/cas_fire_mission_record/record = mission.record_for_weapon(attach_id)
	if(!record)
		return

	if(!saved_equipment_configs[mission])
		saved_equipment_configs[mission] = list()

	var/list/mission_configs = saved_equipment_configs[mission]
	mission_configs[mission.get_equipment_config_key(weapon)] = record.offsets.Copy()
	mission_configs[mission.get_equipment_config_key(weapon, fallback = TRUE)] = record.offsets.Copy()

/datum/cas_fire_envelope/proc/generate_mission(firemission_name, length)
	if(!missions || !linked_console)
		return null
	var/list/obj/structure/dropship_equipment/weapons = list()
	var/shuttle_tag = linked_console.shuttle_tag
	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
	for(var/obj/structure/dropship_equipment/equipment as anything in dropship.equipments)
		if(equipment.is_weapon)
			weapons += equipment

	var/datum/cas_fire_mission/new_fire_mission = new()
	for(var/obj/structure/dropship_equipment/weapon/weapon as anything in weapons)
		new_fire_mission.build_new_record(weapon, fire_length, saved_equipment_configs)

	new_fire_mission.name = firemission_name
	new_fire_mission.mission_length = length
	missions += new_fire_mission
	return new_fire_mission

	//-1 - system error, 0 - mission error, 1 - all good
/datum/cas_fire_envelope/proc/update_mission(mission_id, weapon_id, offset_step, offset, skip_checks = 0)
	mission_error = null
	if(stat > FIRE_MISSION_STATE_IN_TRANSIT && stat < FIRE_MISSION_STATE_COOLDOWN)
		mission_error = "Fire Mission is under way already."
		return FIRE_MISSION_NOT_EXECUTABLE
	if(!missions[mission_id])
		return FIRE_MISSION_NOT_EXECUTABLE
	var/datum/cas_fire_mission/mission = missions[mission_id]
	if(!mission)
		return FIRE_MISSION_NOT_EXECUTABLE

	if(mission.mission_length > fire_length)
		mission_error = "Fire Mission length ([mission.mission_length]) exceeds current vehicle capability ([fire_length]). Check equipment configuration."
		return FIRE_MISSION_NOT_EXECUTABLE

	var/datum/cas_fire_mission_record/fire_mission_record = mission.record_for_weapon(weapon_id)
	if(!fire_mission_record)
		return FIRE_MISSION_NOT_EXECUTABLE
	if(!fire_mission_record.offsets || isnull(fire_mission_record.offsets[offset_step]))
		return FIRE_MISSION_NOT_EXECUTABLE
	var/old_offset = fire_mission_record.offsets[offset_step]
	if(offset == null)
		offset = "-"
	fire_mission_record.offsets[offset_step] = offset

	var/check_result = mission.check(linked_console)
	if(check_result == FIRE_MISSION_CODE_ERROR)
		return FIRE_MISSION_NOT_EXECUTABLE
	if(check_result == FIRE_MISSION_ALL_GOOD)
		save_equipment_config(mission, fire_mission_record.weapon)
		refresh_tacmap_warning()
		return FIRE_MISSION_ALL_GOOD
	if(check_result == FIRE_MISSION_WEAPON_OUT_OF_AMMO)
		save_equipment_config(mission, fire_mission_record.weapon)
		refresh_tacmap_warning()
		return FIRE_MISSION_ALL_GOOD

	mission_error = mission.error_message(check_result)
	if(skip_checks)
		save_equipment_config(mission, fire_mission_record.weapon)
		refresh_tacmap_warning()
		return FIRE_MISSION_ALL_GOOD

	//we have mission error. Fill the thing and restore previous state
	fire_mission_record.offsets[offset_step] = old_offset

	return FIRE_MISSION_ALL_GOOD

/datum/cas_fire_envelope/proc/execute_firemission(datum/cas_signal/signal, target_turf,dir, mission_id, mob/user)
	if(signal?.direct_fire_only)
		mission_error = "Moving laser marks are only available for direct fire."
		return FIRE_MISSION_NOT_EXECUTABLE
	if(stat != FIRE_MISSION_STATE_IDLE)
		mission_error = "Fire Mission is under way already."
		return FIRE_MISSION_NOT_EXECUTABLE
	if(!missions[mission_id])
		mission_error = "No Fire Mission selected."
		return FIRE_MISSION_NOT_EXECUTABLE
	if(!(dir in GLOB.cardinals))
		mission_error = "Incorrect direction."
		return FIRE_MISSION_BAD_DIRECTION
	mission_error = null
	var/datum/cas_fire_mission/mission = missions[mission_id]

	if(mission.mission_length > fire_length)
		mission_error = "Fire Mission length ([mission.mission_length]) exceeds current vehicle capability ([fire_length]). Check equipment configuration."
		return FIRE_MISSION_CODE_ERROR

	var/check_result = mission.check(linked_console)
	if(check_result != FIRE_MISSION_ALL_GOOD)
		mission_error = mission.error_message(check_result)
		return FIRE_MISSION_CODE_ERROR

	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(linked_console.shuttle_tag)
	transport_deadline = 0
	if(dropship && !dropship.in_flyby)
		mission_error = dropship.get_transport_firemission_error(mission, get_required_flight_time())
		if(mission_error)
			return FIRE_MISSION_NOT_EXECUTABLE
		transport_deadline = world.time + get_required_flight_time()

	//actual firemission code
	execute_firemission_unsafe(signal, target_turf, dir, mission, user)
	return FIRE_MISSION_ALL_GOOD

/datum/cas_fire_envelope/proc/firemission_status_message()
	switch(stat)
		if(null)
			return "Unknown Status"
		if(FIRE_MISSION_STATE_IDLE)
			return "Idle"
		if(FIRE_MISSION_STATE_IN_TRANSIT)
			return "In Transit"
		if(FIRE_MISSION_STATE_ON_TARGET)
			return "On Target"
		if(FIRE_MISSION_STATE_FIRING)
			return "Firing"
		if(FIRE_MISSION_STATE_OFF_TARGET)
			return "Off Target"
		if(FIRE_MISSION_STATE_COOLDOWN)
			return "Returning to Sub-Orbital"

/datum/cas_fire_envelope/proc/change_target_loc(datum/cas_signal/marker)
	if(marker?.direct_fire_only)
		mission_error = "Laser acquired targets are only available for direct fire."
		return FALSE
	if(!marker)
		recorded_loc = null
		return TRUE
	var/turf/TU = get_turf(marker.signal_loc)
	if(!istype(TU))
		mission_error = "Can't find target."
		return FALSE
	recorded_loc = marker
	return TRUE

/datum/cas_fire_envelope/proc/change_current_loc(location, atom/object)
	if(object || !location)
		untrack_object()
	if(!location)
		if(!guidance)
			return
		for(var/mob/M in guidance.users)
			if(istype(M) && M.client)
				M.reset_view()
			UnregisterSignal(M, COMSIG_MOB_RESISTED)
		QDEL_NULL(guidance)
		return
	if(!guidance)
		guidance = new /obj/effect/firemission_guidance()
	guidance.forceMove(location)
	guidance.updateCameras(linked_console)
	if(object)
		tracked_object = object
		RegisterSignal(tracked_object, COMSIG_PARENT_QDELETING, PROC_REF(on_tracked_object_del))

/// Call to unregister the on_tracked_object_del behavior
/datum/cas_fire_envelope/proc/untrack_object()
	if(tracked_object)
		UnregisterSignal(tracked_object, COMSIG_PARENT_QDELETING)
		tracked_object = null

/// Signal handler for when we are viewing a object in cam is qdel'd (but camera actually is actually some other obj)
/datum/cas_fire_envelope/proc/on_tracked_object_del(atom/target)
	SIGNAL_HANDLER
	tracked_object = null
	change_current_loc()

/datum/cas_fire_envelope/proc/user_is_guided(user)
	return guidance && (user in guidance.users)


/datum/cas_fire_envelope/proc/add_user_to_tracking(user)
	if(!guidance)
		return
	var/mob/M = user
	if(istype(M) && M.client)
		M.reset_view(guidance)
		apply_upgrade(user)
		if(!(user in guidance.users))
			guidance.users += user
			RegisterSignal(user, COMSIG_MOB_RESISTED, PROC_REF(exit_cam_resist))

/datum/cas_fire_envelope/proc/apply_upgrade(user)
	var/mob/M = user
	if(linked_console.upgraded == MATRIX_NVG)
		if(linked_console.power <= 8)
			M.add_client_color_matrix("matrix_nvg", 99, color_matrix_multiply(color_matrix_saturation(0), color_matrix_from_string(linked_console.matrix_color)))
			M.overlay_fullscreen("matrix_blur", /atom/movable/screen/fullscreen/brute/nvg, 3)
		M.overlay_fullscreen("matrix", /atom/movable/screen/fullscreen/flash/noise/nvg)
		M.lighting_alpha = LIGHTING_PLANE_ALPHA_SOMEWHAT_INVISIBLE
		M.sync_lighting_plane_alpha()


/datum/cas_fire_envelope/proc/remove_upgrades(user)
	var/mob/M = user
	if(linked_console.upgraded == MATRIX_NVG)
		M.remove_client_color_matrix("matrix_nvg")
		M.clear_fullscreen("matrix")
		M.clear_fullscreen("matrix_blur")
		M.lighting_alpha = LIGHTING_PLANE_ALPHA_VISIBLE
		M.sync_lighting_plane_alpha()
	if(linked_console.upgraded == MATRIX_WIDE)
		M.client?.change_view(7, M)
	else
		return


/datum/cas_fire_envelope/proc/remove_user_from_tracking(user)
	if(!guidance)
		return
	var/mob/M = user
	if(user && (user in guidance.users))
		if(istype(M) && M.client)
			M.reset_view()
			remove_upgrades(user)
		guidance.users -= user
		UnregisterSignal(user, COMSIG_MOB_RESISTED)
	guidance.clearCameras(linked_console)

/datum/cas_fire_envelope/proc/exit_cam_resist(mob/user)
	SIGNAL_HANDLER

	remove_user_from_tracking(user)


/datum/cas_fire_envelope/proc/check_firemission_loc(datum/cas_signal/target_turf)
	return TRUE //redefined in child class

/// Step 1: Sets the stat to FIRE_MISSION_STATE_ON_TARGET and starts the sound effect for the fire mission.
/datum/cas_fire_envelope/proc/play_sound(atom/target_turf)
	stat = FIRE_MISSION_STATE_ON_TARGET
	change_current_loc(target_turf)
	playsound(target_turf, soundeffect, vol = 70, vary = TRUE, sound_range = 50, falloff = 8)

/// Step 2, 3, 4: Warns nearby mobs of the incoming fire mission. Warning as 1 is non-precise, whereas 2 and 3 are precise.
/datum/cas_fire_envelope/proc/chat_warning(atom/target_turf, range = 10, warning_number = 1)
	var/ds_identifier = "LARGE BIRD"
	var/fm_identifier = "SPIT FIRE"
	var/relative_dir
	for(var/mob/mob in range(15, target_turf))
		if (mob.mob_flags & KNOWS_TECHNOLOGY)
			ds_identifier = "DROPSHIP"
			fm_identifier = "FIRE"
		if(get_turf(mob) == target_turf)
			relative_dir = 0
		else
			relative_dir = Get_Compass_Dir(mob, target_turf)
		switch(warning_number)
			if(1)
				mob.show_message( \
					SPAN_HIGHDANGER("YOU HEAR THE [ds_identifier] ROAR AS IT PREPARES TO [fm_identifier] NEAR YOU!"),SHOW_MESSAGE_VISIBLE, \
					SPAN_HIGHDANGER("YOU HEAR SOMETHING FLYING CLOSER TO YOU!") , SHOW_MESSAGE_AUDIBLE \
				)
			if(2)
				mob.show_message( \
					SPAN_HIGHDANGER("A [ds_identifier] FLIES [SPAN_UNDERLINE(relative_dir ? uppertext(("TO YOUR " + dir2text(relative_dir))) : uppertext("right above you"))]!"), SHOW_MESSAGE_VISIBLE, \
					SPAN_HIGHDANGER("YOU HEAR SOMETHING GO [SPAN_UNDERLINE(relative_dir ? uppertext(("TO YOUR " + dir2text(relative_dir))) : uppertext("right above you"))]!"), SHOW_MESSAGE_AUDIBLE \
				)
			if(3)
				mob.show_message( \
					SPAN_HIGHDANGER("A [ds_identifier] FLIES [SPAN_UNDERLINE(relative_dir ? uppertext(("TO YOUR " + dir2text(relative_dir))) : uppertext("right above you"))]!"), SHOW_MESSAGE_VISIBLE, \
					SPAN_HIGHDANGER("YOU HEAR SOMETHING GO [SPAN_UNDERLINE(relative_dir ? uppertext(("TO YOUR " + dir2text(relative_dir))) : uppertext("right above you"))]!"), SHOW_MESSAGE_AUDIBLE \
				)

/// Step 5: Actually executes the fire mission updating stat to FIRE_MISSION_STATE_FIRING and then FIRE_MISSION_STATE_OFF_TARGET
/datum/cas_fire_envelope/proc/open_fire(atom/target_turf,datum/cas_fire_mission/mission,dir, mob/user)
	if(QDELETED(mission))
		clear_tacmap_warning()
		stat = FIRE_MISSION_STATE_OFF_TARGET
		return
	if(transport_deadline && !can_continue_transport_firemission(mission))
		clear_tacmap_warning()
		to_chat(user, SPAN_WARNING("Transport Fire Mission aborted: [mission_error]"))
		stat = FIRE_MISSION_STATE_OFF_TARGET
		return
	refresh_tacmap_warning()
	stat = FIRE_MISSION_STATE_FIRING
	var/result = mission.execute_firemission(linked_console, target_turf, dir, fire_length, step_delay, src, user)
	stat = FIRE_MISSION_STATE_OFF_TARGET
	addtimer(CALLBACK(src, PROC_REF(clear_tacmap_warning)), 1 SECONDS)
	// shadow effect only appears after firemission finishes firing
	var/exit_duration = min(CAS_SHADOW_EXIT_DURATION, exit_phase_end - world.time)
	if(result == FIRE_MISSION_ALL_GOOD && exit_duration > 0)
		var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(linked_console.shuttle_tag)
		if(dropship)
			show_cas_exit_shadow(get_turf(target_turf), dir, mission.mission_length, exit_duration, dropship)

/// Step 6: Sets the fire mission stat to FIRE_MISSION_STATE_COOLDOWN
/datum/cas_fire_envelope/proc/flyoff()
	stat = FIRE_MISSION_STATE_COOLDOWN

/// Step 7: Sets the fire mission stat to FIRE_MISSION_STATE_IDLE
/datum/cas_fire_envelope/proc/end_cooldown()
	clear_tacmap_warning()
	stat = FIRE_MISSION_STATE_IDLE
	transport_deadline = 0
	firemission_initiate_time = 0

/datum/cas_fire_envelope/proc/clear_tacmap_warning()
	SIGNAL_HANDLER
	if(warning_mission)
		UnregisterSignal(warning_mission, COMSIG_PARENT_QDELETING)
	warning_mission = null
	warning_target = null
	QDEL_NULL(tacmap_warning)

/datum/cas_fire_envelope/proc/refresh_tacmap_warning()
	QDEL_NULL(tacmap_warning)
	if(!warning_mission || !warning_target || linked_console?.faction != FACTION_MARINE)
		return
	var/list/rectangle = warning_mission.get_tacmap_rectangle(warning_direction)
	if(rectangle)
		tacmap_warning = new(warning_target, 0, "CAS", execution_start + fire_length * step_delay + 30 SECONDS, "#54c7ec", rectangle)

/datum/cas_fire_envelope/proc/start_tacmap_warning(datum/cas_fire_mission/mission, turf/target, direction)
	clear_tacmap_warning()
	if(QDELETED(mission) || !target || linked_console?.faction != FACTION_MARINE)
		return
	warning_mission = mission
	warning_target = target
	warning_direction = direction
	RegisterSignal(mission, COMSIG_PARENT_QDELETING, PROC_REF(clear_tacmap_warning))
	refresh_tacmap_warning()

/// Flyoff is scheduled from launch
/datum/cas_fire_envelope/proc/get_required_flight_time()
	return max(flyoff_period, execution_start + fire_length * step_delay)

/// Revalidate after the approach and between volleys, in case the timer or mission was changed
/datum/cas_fire_envelope/proc/can_continue_transport_firemission(datum/cas_fire_mission/mission)
	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(linked_console?.shuttle_tag)
	if(!dropship)
		mission_error = "Dropship unavailable."
		return FALSE
	mission_error = dropship.get_transport_firemission_error(mission, max(0, transport_deadline - world.time))
	return !mission_error


/datum/cas_fire_envelope/proc/execute_firemission_unsafe(datum/cas_signal/signal, turf/target_turf, dir, datum/cas_fire_mission/mission, mob/user)
	stat = FIRE_MISSION_STATE_IN_TRANSIT
	if(!target_turf)
		stat = FIRE_MISSION_STATE_IDLE
		mission_error = "Target lost."
		return
	if(!check_firemission_loc(signal))
		stat = FIRE_MISSION_STATE_IDLE
		mission_error = "Target is off bounds or obstructed."
		return
	firemission_initiate_time = world.time
	to_chat(user, SPAN_ALERT("Fire Mission underway!"))
	start_tacmap_warning(mission, target_turf, dir)
	// Confirm the accepted mission before the lase can end during the approach.
	signal?.notify_cas_fire(linked_console, TRUE)
	exit_phase_end = world.time + flyoff_period

	var/obj/effect/firemission_effect = new(target_turf)

	firemission_effect.icon = 'icons/obj/items/weapons/projectiles.dmi'
	firemission_effect.icon_state = "laser_target2"
	firemission_effect.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	firemission_effect.invisibility = INVISIBILITY_MAXIMUM
	QDEL_IN(firemission_effect, 12 SECONDS)


	notify_ghosts(header = "CAS Fire Mission", message = "[user ? user : "Someone"] is launching Fire Mission '[mission.name]' at [get_area(target_turf)].", source = firemission_effect)
	msg_admin_niche("[user ? key_name(user) : "Someone"] is launching Fire Mission '[mission.name]' at ([target_turf.x],[target_turf.y],[target_turf.z])", target_turf)

	SScmtv.spectate_event("Firemission Inbound", target_turf, when_start = execution_start - 1 SECONDS)

	addtimer(CALLBACK(src, PROC_REF(play_sound), target_turf), grace_period)
	addtimer(CALLBACK(src, PROC_REF(chat_warning), target_turf, 15, 1), first_warning)
	addtimer(CALLBACK(src, PROC_REF(chat_warning), target_turf, 15, 2), second_warning)
	addtimer(CALLBACK(src, PROC_REF(chat_warning), target_turf, 10, 3), third_warning)
	addtimer(CALLBACK(src, PROC_REF(open_fire), target_turf, mission,dir, user), execution_start)
	addtimer(CALLBACK(src, PROC_REF(flyoff)), flyoff_period)
	addtimer(CALLBACK(src, PROC_REF(end_cooldown)), cooldown_period)

/**
 * Change attack vector for firemission
 */
/datum/cas_fire_envelope/proc/change_direction(new_dir)
	if(stat > FIRE_MISSION_STATE_IN_TRANSIT)
		mission_error = "Fire Mission is under way already."
		return FALSE
	if(!(new_dir in GLOB.cardinals))
		mission_error = "Direction has to be cardinal (i.e. North/South/West/East)"
		return FALSE
	recorded_dir = new_dir
	return TRUE

/datum/cas_fire_envelope/proc/change_offset(new_offset) // Not currently used
	if(stat > FIRE_MISSION_STATE_IN_TRANSIT)
		mission_error = "Fire Mission is under way already."
		return FALSE
	if(new_offset < 0)
		mission_error = "Offset cannot be negative."
		return FALSE
	if(new_offset > max_offset)
		mission_error = "Offset cannot be greater than [max_offset]."
		return FALSE
	recorded_offset = new_offset
	return TRUE

/datum/cas_fire_envelope/proc/delete_firemission(mission_id)
	if(stat > FIRE_MISSION_STATE_IN_TRANSIT && stat < FIRE_MISSION_STATE_COOLDOWN)
		mission_error = "Fire Mission is under way already."
		return FALSE
	if(!missions[mission_id])
		mission_error = "Fire Mission ID corrupted or already deleted."
		return FALSE
	var/datum/cas_fire_mission/mission = missions[mission_id]
	missions -= mission
	saved_equipment_configs -= mission
	qdel(mission)
	return TRUE

/datum/cas_fire_envelope/uscm_dropship
	fire_length = 12
	grace_period = 5 SECONDS
	first_warning = 6 SECONDS
	second_warning = 8 SECONDS
	third_warning = 9 SECONDS
	execution_start = 10 SECONDS
	flyoff_period = 15 SECONDS
	cooldown_period = 25 SECONDS
	soundeffect = 'sound/weapons/dropship_sonic_boom.ogg' //BOOM~WOOOOOSH~HSOOOOOW~BOOM
	step_delay = 3
	max_offset = 12

	var/z_level_restriction = TRUE

/datum/cas_fire_envelope/uscm_dropship/change_target_loc(datum/cas_signal/marker)
	if(!marker)
		return ..(marker)
	var/turf/TU = get_turf(marker.signal_loc)
	if(!is_ground_level(TU.z) && z_level_restriction)
		mission_error = "USCM Dropships can only operate with planetside targets."
		return FALSE
	return ..(marker)

/datum/cas_fire_envelope/uscm_dropship/check_firemission_loc(datum/cas_signal/target_turf)
	return istype(target_turf) && target_turf.valid_signal()

//debugging procs
/obj/structure/machinery/computer/dropship_weapons/proc/generate_mission(firemission_name, length)
	firemission_envelope.generate_mission(firemission_name, length)

/obj/structure/machinery/computer/dropship_weapons/proc/update_mission(mission_id, weapon_id, offset_step, offset)
	var/result = firemission_envelope.update_mission(mission_id, weapon_id, offset_step, offset)
	if(result != FIRE_MISSION_ALL_GOOD)
		return firemission_envelope.mission_error
	return "OK"

// Used in the simulation room for firemission testing.
/obj/structure/machinery/computer/dropship_weapons/proc/execute_firemission(obj/location, offset, dir, mission_id)
	var/result = firemission_envelope.execute_firemission(get_turf(location), offset, dir, mission_id)
	if(result != FIRE_MISSION_ALL_GOOD)
		return firemission_envelope.mission_error
	return "OK"

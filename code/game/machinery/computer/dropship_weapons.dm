/obj/structure/machinery/computer/dropship_weapons
	name = "abstract dropship weapons controls"
	desc = "A computer to manage equipment, weapons and simulations installed on the dropship."
	density = TRUE
	icon = 'icons/obj/structures/machinery/shuttle-parts.dmi'
	icon_state = "consoleright"
	var/faction = FACTION_MARINE
	circuit = null
	unslashable = TRUE
	unacidable = TRUE
	explo_proof = TRUE
	var/shuttle_tag  // Used to know which shuttle we're linked to.
	var/obj/structure/dropship_equipment/selected_equipment //the currently selected equipment installed on the shuttle this console controls.
	var/datum/cas_fire_envelope/firemission_envelope
	var/datum/cas_fire_mission/selected_firemission
	var/datum/cas_fire_mission/editing_firemission
	var/firemission_signal //id of the signal
	var/in_firemission_mode = FALSE
	var/upgraded = MATRIX_DEFAULT // we transport upgrade var from matrixdm
	var/matrix_color = NV_COLOR_GREEN //color of matrix, only used when we upgrade to nv
	var/power //level of the property
	var/datum/cas_signal/selected_cas_signal
	var/datum/simulator/simulation
	var/datum/cas_fire_mission/configuration

	// Cameras
	var/camera_target_id
	var/list/operator_map_aims = list()
	/// shared between camera/firemission targeting
	var/datum/weakref/acknowledged_target_ref
	/// current target
	var/datum/weakref/feedback_target_ref
	var/camera_width = 11
	var/camera_height = 11
	var/camera_map_name
	///Tracks equipment with a camera that is deployed and we are viewing
	var/obj/structure/dropship_equipment/camera_area_equipment = null

	var/registered = FALSE

	var/minimap_flag = MINIMAP_FLAG_USCM
	/// Shared map variant currently displayed to each operator.
	var/list/operator_maps = list()
	/// Aim layers registered only in the operator's console window.
	var/list/reticle_layers = list()
	/// client ceiling layers used by the user viewing this console.
	var/list/atom/movable/screen/minimap_ceiling_layer/ceiling_layers = list()

	/// Last fire mission offsets received from the UI.
	var/last_ui_offset_x = 0
	var/last_ui_offset_y = 0
	/// Direct-fire offsets received from the UI.
	var/direct_x_offset_value = 0
	var/direct_y_offset_value = 0
	var/obj/effect/overlay/temp/dropship_reticle/direct_fire_reticle = null

/obj/structure/machinery/computer/dropship_weapons/New()
	..()
	if(firemission_envelope)
		firemission_envelope.linked_console = src

/obj/structure/machinery/computer/dropship_weapons/Initialize()
	. = ..()
	simulation = new()

	RegisterSignal(src, COMSIG_CAMERA_MAPNAME_ASSIGNED, PROC_REF(camera_mapname_update))
	RegisterSignal(src, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, PROC_REF(on_feedback_shuttle_move))

	// camera setup
	AddComponent(/datum/component/camera_manager/dropship)
	SEND_SIGNAL(src, COMSIG_CAMERA_CLEAR)

/obj/structure/machinery/computer/dropship_weapons/Destroy()
	for(var/mob/operator as anything in operator_maps.Copy())
		unregister_tacmap(operator)
	operator_map_aims.Cut()
	if(selected_cas_signal)
		UnregisterSignal(selected_cas_signal, COMSIG_PARENT_QDELETING)
		selected_cas_signal = null
	selected_equipment = null
	clear_direct_fire_reticle()
	QDEL_NULL(firemission_envelope)
	UnregisterSignal(src, list(COMSIG_CAMERA_MAPNAME_ASSIGNED, COMSIG_ATOM_AFTER_SHUTTLE_MOVE))
	. = ..()

/obj/structure/machinery/computer/dropship_weapons/proc/clear_direct_fire_reticle(atom/movable/screen/plane_master/above_lighting = null)
	if(!direct_fire_reticle)
		return
	if(above_lighting)
		above_lighting.vis_contents -= direct_fire_reticle
	QDEL_NULL(direct_fire_reticle)

/obj/structure/machinery/computer/dropship_weapons/proc/camera_mapname_update(source, value)
	camera_map_name = value

/obj/structure/machinery/computer/dropship_weapons/proc/unregister_tacmap(mob/user)
	var/atom/movable/screen/minimap/map = operator_maps[user]
	if(!map)
		return

	map.popout_viewers -= user.client
	map.release_personal_markers(user.client)
	user.client?.using_popout_tacmap = FALSE
	user.client?.clear_map(map.assigned_map)
	qdel(ceiling_layers[user])
	qdel(reticle_layers[user])
	ceiling_layers -= user
	reticle_layers -= user
	operator_maps -= user

/obj/structure/machinery/computer/dropship_weapons/attack_hand(mob/user)
	if(..())
		return

	if(!allowed(user))
		// TODO: Restore cas simulator
		to_chat(user, SPAN_WARNING("Weapons modification access denied."))
		return TRUE
		// everyone can access the simulator, requested feature.
		/*to_chat(user, SPAN_WARNING("Weapons modification access denied, attempting to launch simulation."))

		if(!selected_firemission)
			to_chat(user, SPAN_WARNING("Firemission must be selected before attempting to run the simulation."))
			return TRUE

		tgui_interact(user)
		return FALSE*/

	user.set_interaction(src)
	ui_interact(user)

/obj/structure/machinery/computer/dropship_weapons/attackby(obj/item/W, mob/user as mob)
	if(istype(W, /obj/item/frame/matrix_frame))
		var/obj/item/frame/matrix_frame/matrix = W
		if(matrix.state == ASSEMBLY_LOCKED)
			user.drop_held_item(W, src)
			W.forceMove(src)
			to_chat(user, SPAN_NOTICE("You swap the matrix in the dropship guidance camera system, destroying the older part in the process."))
			upgraded = matrix.upgrade
			power = matrix.power

		else
			to_chat(user, SPAN_WARNING("Matrix is not complete!"))

/obj/structure/machinery/computer/dropship_weapons/proc/equipment_update(obj/docking_port/mobile/marine_dropship/dropship)
	SIGNAL_HANDLER
	var/list/obj/structure/dropship_equipment/weapons = list()
	for(var/obj/structure/dropship_equipment/weapon/weap in dropship.equipments)
		weapons.Add(weap)
	firemission_envelope.update_weapons(weapons)

/obj/structure/machinery/computer/dropship_weapons/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 0)
	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
	if(!istype(dropship))
		return

	var/screen_mode = 0
	if(firemission_envelope)
		if(!istype(editing_firemission))
			editing_firemission = null

		if(editing_firemission)
			var/error_code = editing_firemission.check(src)
			var/can_edit = error_code != FIRE_MISSION_CODE_ERROR
			if(!can_edit)
				editing_firemission = null
				//abort

		if((screen_mode != 0 && in_firemission_mode) || !selected_firemission)
			in_firemission_mode = FALSE
		if(selected_firemission && in_firemission_mode)
			if(selected_firemission.check(src)!=FIRE_MISSION_ALL_GOOD)
				in_firemission_mode = FALSE
				selected_firemission = null
		if(selected_firemission && in_firemission_mode)
			screen_mode = 3
			if(firemission_envelope.recorded_loc && (!firemission_envelope.recorded_loc.signal_loc || !firemission_envelope.recorded_loc.signal_loc:loc))
				firemission_envelope.recorded_loc = null

		if(screen_mode != 3 || !selected_firemission || dropship.mode != SHUTTLE_CALL)
			update_location(user, null)

	tgui_interact(user)

/obj/structure/machinery/computer/dropship_weapons/tgui_interact(mob/user, datum/tgui/ui)
	if(!registered)
		var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
		RegisterSignal(dropship, list(COMSIG_DROPSHIP_ADD_EQUIPMENT, COMSIG_DROPSHIP_REMOVE_EQUIPMENT), PROC_REF(equipment_update))
		registered = TRUE

	ui = SStgui.try_update_ui(user, src, ui) // This may result in ui_close and thus unregister_tacmap
	if(!ui)
		ui = new(user, src, "DropshipWeaponsConsole", "Weapons Console")
		if(ui.open()) // Only if we made a UI and opened it now do we want to set up stuff
			setup_tacmap(user)
			SEND_SIGNAL(src, COMSIG_CAMERA_REGISTER_UI, user)

/obj/structure/machinery/computer/dropship_weapons/proc/setup_tacmap(mob/user, zlevel, drawing=TRUE)
	if(!user.client)
		return
	if(!zlevel)
		var/list/ground_zlevels = SSmapping.levels_by_trait(ZTRAIT_GROUND)
		zlevel = ground_zlevels[1]
	if(!zlevel)
		return

	var/atom/movable/screen/minimap_ceiling_layer/ceiling_layer = ceiling_layers[user]
	var/was_ceiling_on = ceiling_layer?.enabled
	unregister_tacmap(user)
	var/atom/movable/screen/minimap/map = get_dropship_map(zlevel, drawing)
	if(!map)
		return

	operator_maps[user] = map
	user.client.using_popout_tacmap = TRUE
	user.client.register_map_obj(map)
	map.popout_viewers |= user.client
	map.track_personal_markers(user.client)
	map.update_fire_support_warnings()

	ceiling_layer = new(null, map.assigned_map, map.target, map.transform)
	ceiling_layer.set_enabled(was_ceiling_on)
	ceiling_layers[user] = ceiling_layer
	user.client.register_map_obj(ceiling_layer)

	var/atom/movable/screen/personal_tacmap_markers/dropship_reticle/reticle = new
	reticle.screen_loc = map.screen_loc
	reticle.assigned_map = map.assigned_map
	reticle.transform = map.transform
	reticle_layers[user] = reticle
	user.client.register_map_obj(reticle)
	update_operator_reticle(user)

/// All operators viewing the same faction, floor and drawing mode use the same map window ID.
/obj/structure/machinery/computer/dropship_weapons/proc/get_dropship_map(zlevel, drawing)
	var/atom/movable/screen/minimap/map = SSminimaps.fetch_minimap_object(zlevel, minimap_flag | MINIMAP_FLAG_DROPSHIP, live=TRUE, drawing=drawing)
	if(!map)
		return

	if(!map.assigned_map)
		map.assigned_map = "dropship_[REF(map)]_map"
		map.screen_loc = "[map.assigned_map]:1,1"
		map.appearance_flags = NONE
		var/matrix/map_transform = matrix()
		map_transform.Translate(-16, 14)
		map.transform = map_transform
		map.del_on_map_removal = FALSE
		map.track_popout_viewers = TRUE
		map.update_drawing_overlay(show_cic_drawings = FALSE)
	return map

/obj/structure/machinery/computer/dropship_weapons/ui_close(mob/user)
	. = ..()
	operator_map_aims -= user

	unregister_tacmap(user)
	SEND_SIGNAL(src, COMSIG_CAMERA_UNREGISTER_UI, user)
	simulation.stop_watching(user)

/obj/structure/machinery/computer/dropship_weapons/ui_status(mob/user, datum/ui_state/state)
	. = ..()
	if(inoperable())
		return UI_CLOSE
	if(!faction)
		return UI_CLOSE

	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[faction]
	if(!cas_group)
		return UI_CLOSE

/obj/structure/machinery/computer/dropship_weapons/ui_state(mob/user)
	return GLOB.not_incapacitated_and_adjacent_strict_state

/obj/structure/machinery/computer/dropship_weapons/ui_data(mob/user)
	. = list()
	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
	if (!istype(dropship))
		return

	var/datum/cas_signal/sig = get_cas_signal(camera_target_id)
	if(camera_target_id && !sig)
		set_camera_target(null)

	.["screen_mode"] = get_screen_mode()
	var/atom/movable/screen/minimap/map = operator_maps[user]
	.["camera_map_ref"] = camera_map_name
	if(map)
		update_operator_reticle(user)
		.["tactical_map_ref"] = map.assigned_map

	// dropship info
	.["shuttle_state"] = dropship.mode
	.["fire_mission_enabled"] = dropship.in_flyby || dropship.has_transport_firemission_computer()
	.["flight_time"] = dropship.timeLeft(10)
	.["max_flight_duration"] = dropship.callTime * 0.1
	.["max_refuel_duration"] = dropship.rechargeTime * 0.1

	// equipment info
	.["equipment_data"] = get_sanitised_equipment(user, dropship)

	.["matrix_upgrade"] = upgraded
	.["nvg_available"] = (upgraded == MATRIX_NVG)
	var/datum/component/camera_manager/camera_component = GetComponent(/datum/component/camera_manager)
	.["nvg_enabled"] = camera_component ? camera_component.nvg_enabled : FALSE

	// medevac targets
	.["medevac_targets"] = list()
	for(var/obj/structure/dropship_equipment/equipment as anything in dropship.equipments)
		if (istype(equipment, /obj/structure/dropship_equipment/medevac_system))
			var/obj/structure/dropship_equipment/medevac_system/medevac = equipment
			.["medevac_targets"] += medevac.ui_data(user)
	// fultons

	.["fulton_targets"] = list()
	for(var/obj/structure/dropship_equipment/equipment as anything in dropship.equipments)
		if (istype(equipment, /obj/structure/dropship_equipment/fulton_system))
			var/obj/structure/dropship_equipment/fulton_system/fult = equipment
			.["fulton_targets"] += fult.ui_data(user)

	.["targets_data"] = get_targets()
	.["camera_target"] = camera_target_id
	.["firemission_x_offset"] = last_ui_offset_x
	.["firemission_y_offset"] = last_ui_offset_y
	.["firemission_max_offset"] = firemission_envelope ? firemission_envelope.max_offset : 0

	if(selected_equipment)
		.["selected_eqp"] = selected_equipment.ship_base.attach_id
		if(selected_equipment.ammo_equipped)
			var/obj/structure/ship_ammo/ammo_equipped = selected_equipment.ammo_equipped
			.["selected_eqp_ammo_name"] = sanitize(copytext(ammo_equipped.name, 1, MAX_MESSAGE_LEN))
			.["selected_eqp_ammo_amt"] = ammo_equipped.ammo_count
			.["selected_eqp_max_ammo_amt"] = ammo_equipped.max_ammo_count

	// firemission info
	.["has_firemission"] = !!firemission_envelope
	.["can_firemission"] = selected_firemission && dropship.mode == SHUTTLE_CALL
	if(editing_firemission)
		.["editing_firemission"] = editing_firemission
		.["editing_firemission_length"] = editing_firemission ? editing_firemission.mission_length : 0
		var/error_code = editing_firemission.check(src)
		.["current_mission_error"] = error_code != FIRE_MISSION_ALL_GOOD ? editing_firemission.error_message(error_code) : null
		.["firemission_edit_data"] = get_edit_firemission_data()

	if(firemission_envelope)
		.["can_launch_firemission"] = selected_firemission && dropship.mode == SHUTTLE_CALL && firemission_envelope.stat != FIRE_MISSION_STATE_IDLE
		.["firemission_data"] = get_firemission_data(user)
		.["firemission_max_length"] = firemission_envelope.fire_length
		.["firemission_state"] = firemission_envelope.stat
		.["firemission_offset"] = firemission_envelope.recorded_offset
		.["firemission_message"] = firemission_envelope.firemission_status_message()
		.["firemission_name"] = selected_firemission ? selected_firemission.name : ""
		.["firemission_step"] = firemission_envelope.stat
		.["firemission_selected_laser"] = firemission_envelope.recorded_loc ? firemission_envelope.recorded_loc.get_name() : "NOT SELECTED"
		.["firemission_initiate_time"] = firemission_envelope.firemission_initiate_time
		.["firemission_execution_start"] = firemission_envelope.execution_start
		.["firemission_cooldown_period"] = firemission_envelope.cooldown_period

	.["configuration"] = configuration
	.["dummy_mode"] = simulation.dummy_mode
	.["worldtime"] = world.time
	.["nextdetonationtime"] = simulation.detonation_cooldown
	.["detonation_cooldown"] = simulation.detonation_cooldown_time
	var/offset_ceiling = null
	if(camera_target_id)
		if(sig && sig.signal_loc)
			var/turf/base_turf = get_turf(sig.signal_loc)
			if(base_turf)
				var/x_offset = last_ui_offset_x
				var/y_offset = last_ui_offset_y
				var/turf/offset_turf = locate(base_turf.x + x_offset, base_turf.y + y_offset, base_turf.z)
				if(offset_turf)
					var/area/offset_area = get_area(offset_turf)
					if(offset_area)
						offset_ceiling = offset_area.ceiling
	.["offset_ceiling_protection_tier"] = offset_ceiling

/obj/structure/machinery/computer/dropship_weapons/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/obj/docking_port/mobile/marine_dropship/shuttle = SSshuttle.getShuttle(shuttle_tag)
	if(shuttle.is_hijacked)
		return

	var/mob/user = ui.user
	var/atom/movable/screen/minimap/tacmap_holder = operator_maps[user]
	switch(action)
		if("button_push")
			playsound(src, get_sfx("terminal_button"), 25, FALSE)
			return FALSE

		if("select_equipment")
			var/base_tag = params["equipment_id"]
			ui_equip_interact(user, base_tag)
			return TRUE

		if("start_watching")
			simulation.start_watching(user)
			. = TRUE

		if("stop_watching")
			simulation.stop_watching(user)
			. = TRUE

		if("execute_simulated_firemission")
			if(!configuration)
				to_chat(user, SPAN_WARNING("No configured firemission."))
				return
			simulate_firemission(user)
			. = TRUE

		if("switch_firemission")
			configuration = tgui_input_list(user, "Select firemission to simulate", "Select firemission", firemission_envelope.missions, 30 SECONDS)
			if(!selected_firemission)
				to_chat(user, SPAN_WARNING("No configured firemission."))
				return
			if(!configuration)
				configuration = selected_firemission
			. = TRUE

		if("switchmode")
			simulation.dummy_mode = tgui_input_list(user, "Select target type to simulate", "Target type", simulation.target_types, 30 SECONDS)
			if(!simulation.dummy_mode)
				simulation.dummy_mode = CLF_MODE
			. = TRUE

		if("set-camera")
			var/target_camera = params["equipment_id"]
			set_camera_target(target_camera)
			set_operator_map_aim(user, selected_cas_signal, get_turf(selected_cas_signal?.linked_cam))
			return TRUE

		if("set-camera-sentry")
			var/equipment_tag = params["equipment_id"]
			for(var/obj/structure/dropship_equipment/equipment as anything in shuttle.equipments)
				var/mount_point = equipment.ship_base.attach_id
				if(mount_point != equipment_tag)
					continue
				if(istype(equipment, /obj/structure/dropship_equipment/sentry_holder))
					var/obj/structure/dropship_equipment/sentry_holder/sentry = equipment
					var/obj/structure/machinery/defenses/sentry/defense = sentry.deployed_turret
					if(defense.has_camera)
						defense.set_range()
						camera_area_equipment = sentry
						SEND_SIGNAL(src, COMSIG_CAMERA_SET_AREA, defense.range_bounds, defense.loc.z)
				return TRUE

		if("auto-deploy")
			var/equipment_tag = params["equipment_id"]
			for(var/obj/structure/dropship_equipment/equipment as anything in shuttle.equipments)
				var/mount_point = equipment.ship_base.attach_id
				if(mount_point != equipment_tag)
					continue

				if(istype(equipment, /obj/structure/dropship_equipment/sentry_holder))
					var/obj/structure/dropship_equipment/sentry_holder/sentry = equipment
					sentry.auto_deploy = !sentry.auto_deploy
					return TRUE

				if(istype(equipment, /obj/structure/dropship_equipment/mg_holder))
					var/obj/structure/dropship_equipment/mg_holder/mg = equipment
					mg.auto_deploy = !mg.auto_deploy
				return TRUE

		if("clear-camera")
			set_camera_target(null)
			set_operator_map_aim(user, null, null)
			return TRUE

		if("medevac-target")
			var/equipment_tag = params["equipment_id"]
			for(var/obj/structure/dropship_equipment/equipment as anything in shuttle.equipments)
				var/mount_point = equipment.ship_base.attach_id
				if(mount_point != equipment_tag)
					continue
				if (istype(equipment, /obj/structure/dropship_equipment/medevac_system))
					var/obj/structure/dropship_equipment/medevac_system/medevac = equipment
					var/target_ref = params["ref"]
					medevac.automate_interact(user, target_ref)
					if(medevac.linked_stretcher)
						SEND_SIGNAL(src, COMSIG_CAMERA_SET_TARGET, medevac.linked_stretcher, 5, 5)
				return TRUE

		if("fulton-target")
			var/equipment_tag = params["equipment_id"]
			for(var/obj/structure/dropship_equipment/equipment as anything in shuttle.equipments)
				var/mount_point = equipment.ship_base.attach_id
				if(mount_point != equipment_tag)
					continue
				if (istype(equipment, /obj/structure/dropship_equipment/fulton_system))
					var/obj/structure/dropship_equipment/fulton_system/fulton = equipment
					var/target_ref = params["ref"]
					fulton.automate_interact(user, target_ref)
				return TRUE

		if("fire-weapon")
			var/weapon_tag = params["eqp_tag"]
			var/obj/structure/dropship_equipment/weapon/DEW = get_weapon(weapon_tag)
			if(!DEW)
				return FALSE

			var/datum/cas_signal/sig = get_cas_signal(camera_target_id)
			if(!sig)
				return FALSE

			if(ui_open_fire(user, shuttle, camera_target_id, DEW))
				if(firemission_envelope)
					firemission_envelope.untrack_object()
			return TRUE

		if("deploy-equipment")
			var/equipment_tag = params["equipment_id"]
			for(var/obj/structure/dropship_equipment/equipment as anything in shuttle.equipments)
				var/mount_point = equipment.ship_base.attach_id
				if(mount_point != equipment_tag)
					continue
				if(camera_area_equipment == equipment)
					set_camera_target(null)
				equipment.equipment_interact(user)
				return TRUE

		if("firemission-create")
			var/name = strip_html(params["firemission_name"], MAX_NAME_LEN)
			var/length = params["firemission_length"]
			var/length_n = text2num(length)
			if(!length_n)
				to_chat(user, SPAN_WARNING("Incorrect input format."))
				return FALSE
			ui_create_firemission(user, name, length_n)
			return TRUE

		if("firemission-set-length")
			var/firemission_tag = text2num(params["firemission_tag"])
			var/firemission_length = text2num(params["firemission_length"])
			return ui_set_firemission_length(user, firemission_tag, firemission_length)

		if("firemission-delete")
			var/name = params["firemission_name"]
			ui_delete_firemission(user, name)
			return TRUE

		if("firemission-dual-offset-camera")
			var/target_id = params["target_id"]
			direct_x_offset_value = text2num(params["direct_x_offset_value"])
			direct_y_offset_value = text2num(params["direct_y_offset_value"])
			// we don't want rapid offset changes to trigger admin warnings
			// and block the user from accessing TGUI
			// we change the minute_count
			user.client.reduce_minute_count()
			set_firemission_camera_offset(
				target_id = target_id,
				horizontal_offset = text2num(params["x_offset_value"]),
				vertical_offset = text2num(params["y_offset_value"]),
				refresh_equipment = TRUE,
				operator = user,
			)

			return TRUE

		if("nvg-enable")
			if(upgraded != MATRIX_NVG)
				to_chat(user, SPAN_WARNING("The matrix is not upgraded with night vision."))
				return FALSE
			if(user.client?.prefs?.night_vision_preference)
				matrix_color = user.client.prefs.nv_color_list[user.client.prefs.night_vision_preference]
			SEND_SIGNAL(src, COMSIG_CAMERA_SET_NVG, 5, matrix_color)
			return TRUE

		if("nvg-disable")
			SEND_SIGNAL(src, COMSIG_CAMERA_CLEAR_NVG)
			return TRUE

		if("firemission-edit")
			var/fm_tag = text2num(params["tag"])
			var/weapon_id = text2num(params["weapon_id"])
			var/offset_id = text2num(params["offset_id"])
			var/offset_value = text2num(params["offset_value"])
			return ui_firemission_change_offset(user, fm_tag, weapon_id, offset_id + 1, offset_value)

		if("firemission-execute")
			var/fm_tag = text2num(params["tag"])
			var/direction = params["direction"]
			var/target_id = params["target_id"]
			var/offset_x_value = params["offset_x_value"]
			var/offset_y_value = params["offset_y_value"]

			if(!ui_select_firemission(user, fm_tag))
				playsound(src, 'sound/machines/terminal_error.ogg', 5, 1)
				return FALSE
			if(!update_direction(user, text2num(direction)))
				playsound(src, 'sound/machines/terminal_error.ogg', 5, 1)
				return FALSE
			if(!ui_select_laser_firemission(user, shuttle, target_id))
				playsound(src, 'sound/machines/terminal_error.ogg', 5, 1)
				return FALSE

			initiate_firemission(user, fm_tag, direction, text2num(offset_x_value), text2num(offset_y_value))
			return TRUE
		if("paradrop-lock")
			var/obj/docking_port/mobile/marine_dropship/linked_shuttle = SSshuttle.getShuttle(shuttle_tag)
			if(!linked_shuttle)
				return FALSE
			if(linked_shuttle.mode != SHUTTLE_CALL)
				return FALSE
			if(linked_shuttle.paradrop_signal)
				clear_locked_turf_and_lock_aft()
				return TRUE
			var/datum/cas_signal/sig = get_cas_signal(camera_target_id)
			if(!sig)
				to_chat(user, SPAN_WARNING("No signal chosen."))
				return FALSE
			var/turf/location = get_turf(sig.signal_loc)
			var/area/location_area = get_area(location)
			if(CEILING_IS_PROTECTED(location_area.ceiling, CEILING_PROTECTION_TIER_1))
				to_chat(user, SPAN_WARNING("Target is obscured."))
				return FALSE
			var/equipment_tag = params["equipment_id"]
			var/obj/structure/dropship_equipment/paradrop_system/paradrop_system = null
			for(var/obj/structure/dropship_equipment/equipment as anything in shuttle.equipments)
				var/mount_point = equipment.ship_base.attach_id
				if(mount_point != equipment_tag)
					continue
				if(istype(equipment, /obj/structure/dropship_equipment/paradrop_system))
					paradrop_system = equipment
					if(paradrop_system.system_cooldown > world.time)
						to_chat(user, SPAN_WARNING("You toggled the system too recently."))
						return
					paradrop_system.system_cooldown = world.time + 5 SECONDS
					paradrop_system.visible_message(SPAN_NOTICE("[equipment] hums as it locks to a signal."))
					break
			linked_shuttle.paradrop_signal = sig
			if(paradrop_system)
				paradrop_system.on_signal_lock()
			addtimer(CALLBACK(src, PROC_REF(open_aft_for_paradrop)), 2 SECONDS)
			RegisterSignal(linked_shuttle.paradrop_signal, COMSIG_PARENT_QDELETING, PROC_REF(clear_locked_turf_and_lock_aft))
			RegisterSignal(linked_shuttle, COMSIG_SHUTTLE_SETMODE, PROC_REF(clear_locked_turf_and_lock_aft))
			return TRUE

		if("tacmap-ceiling-toggle")
			var/atom/movable/screen/minimap_ceiling_layer/ceiling_layer = ceiling_layers[user]
			if(!ceiling_layer)
				return FALSE
			ceiling_layer.set_enabled(!ceiling_layer.enabled)
			return TRUE

		if("tacmap-drawing-toggle")
			if(!tacmap_holder)
				return FALSE
			setup_tacmap(user, tacmap_holder.target, !tacmap_holder.drawing)
			return TRUE

		if("tacmap-up")
			if(!tacmap_holder)
				return FALSE
			if(!SSmapping.same_z_map(tacmap_holder.target, tacmap_holder.target+1))
				to_chat(user, SPAN_WARNING("This is already the highest Z-level."))
				return FALSE
			setup_tacmap(user, tacmap_holder.target+1, tacmap_holder.drawing)
			return TRUE

		if("tacmap-down")
			if(!tacmap_holder)
				return FALSE
			if(!SSmapping.same_z_map(tacmap_holder.target, tacmap_holder.target-1))
				to_chat(user, SPAN_WARNING("This is already the lowest Z-level."))
				return FALSE
			setup_tacmap(user, tacmap_holder.target-1, tacmap_holder.drawing)
			return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/open_aft_for_paradrop()
	var/obj/docking_port/mobile/marine_dropship/shuttle = SSshuttle.getShuttle(shuttle_tag)
	if(!shuttle || !shuttle.paradrop_signal || shuttle.mode != SHUTTLE_CALL)
		return
	shuttle.door_control.control_doors("force-unlock", "aft", TRUE)

/obj/structure/machinery/computer/dropship_weapons/proc/clear_locked_turf_and_lock_aft()
	SIGNAL_HANDLER
	var/obj/docking_port/mobile/marine_dropship/shuttle = SSshuttle.getShuttle(shuttle_tag)
	if(!shuttle)
		return
	shuttle.door_control.control_doors("force-lock", "aft", TRUE)
	visible_message(SPAN_WARNING("[src] displays an alert as it loses the paradrop target."))
	for(var/obj/structure/dropship_equipment/paradrop_system/parad in shuttle.equipments)
		parad.visible_message(SPAN_WARNING("[parad] displays an alert as it loses the paradrop target."))
		parad.on_signal_lost()
	UnregisterSignal(shuttle.paradrop_signal, COMSIG_PARENT_QDELETING)
	UnregisterSignal(shuttle, COMSIG_SHUTTLE_SETMODE)
	shuttle.paradrop_signal = null

/obj/structure/machinery/computer/dropship_weapons/proc/get_weapon(eqp_tag)
	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
	for(var/obj/structure/dropship_equipment/weapon/dropship_weapon in dropship.equipments)
		if(ref(dropship_weapon) == eqp_tag)
			return dropship_weapon
	return

/obj/structure/machinery/computer/dropship_weapons/proc/get_cas_signal(target_ref, valid_only = FALSE)
	if(!target_ref)
		return

	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[faction]
	for(var/datum/cas_signal/sig in cas_group.cas_signals)
		if(sig.target_id == target_ref)
			if(valid_only && !sig.valid_signal())
				continue
			return sig

/obj/structure/machinery/computer/dropship_weapons/proc/set_operator_map_aim(mob/user, datum/cas_signal/signal, turf/camera_turf)
	if(!user)
		return
	if(!signal || !camera_turf)
		operator_map_aims -= user
	else
		operator_map_aims[user] = list("signal" = signal, "turf" = camera_turf)
	update_operator_reticle(user)

/obj/structure/machinery/computer/dropship_weapons/proc/update_operator_reticle(mob/user)
	var/atom/movable/screen/personal_tacmap_markers/dropship_reticle/reticle = reticle_layers[user]
	var/atom/movable/screen/minimap/map = operator_maps[user]
	if(reticle && map)
		reticle.set_aim(get_operator_map_aim(user), map.target)

/obj/structure/machinery/computer/dropship_weapons/proc/get_operator_map_aim(mob/user)
	var/list/aim = operator_map_aims[user]
	if(!aim)
		return
	var/datum/cas_signal/signal = aim["signal"]
	var/datum/cas_iff_group/group = GLOB.cas_groups[faction]
	if(QDELETED(signal) || !(signal in group?.cas_signals))
		return
	var/obj/source = signal.signal_loc
	if(QDELETED(source) || !isturf(source.loc) || source.z != signal.z_initial)
		return
	return aim["turf"]

/obj/structure/machinery/computer/dropship_weapons/proc/set_camera_target(target_ref)
	camera_area_equipment = null
	if(firemission_envelope)
		firemission_envelope.untrack_object()
	if(selected_cas_signal)
		UnregisterSignal(selected_cas_signal, COMSIG_PARENT_QDELETING)
		selected_cas_signal = null

	var/datum/cas_signal/target = get_cas_signal(target_ref)
	camera_target_id = target_ref
	acknowledge_laser_target(target)
	clear_direct_fire_reticle()

	if(target && target.signal_loc)
		selected_cas_signal = target
		RegisterSignal(selected_cas_signal, COMSIG_PARENT_QDELETING, PROC_REF(on_cas_signal_deleted))
		var/turf/target_turf = get_turf(target.signal_loc)
		if(target_turf)
			direct_fire_reticle = new /obj/effect/overlay/temp/dropship_reticle(target_turf)

	if(!target)
		SEND_SIGNAL(src, COMSIG_CAMERA_CLEAR)
		return

	var/cam_width = camera_width
	var/cam_height = camera_height
	if(upgraded == MATRIX_WIDE)
		cam_width = cam_width * 1.5
		cam_height = cam_height * 1.5

	SEND_SIGNAL(src, COMSIG_CAMERA_SET_TARGET, target.linked_cam, cam_width, cam_height)

/obj/structure/machinery/computer/dropship_weapons/proc/on_cas_signal_deleted(datum/cas_signal/source)
	SIGNAL_HANDLER
	if(source != selected_cas_signal)
		return
	selected_cas_signal = null
	camera_target_id = null
	clear_direct_fire_reticle()
	SEND_SIGNAL(src, COMSIG_CAMERA_CLEAR)

/obj/structure/machinery/computer/dropship_weapons/proc/get_screen_mode()
	. = 0
	if(selected_equipment)
		. = selected_equipment.screen_mode
	if(editing_firemission && editing_firemission.check(src) != FIRE_MISSION_CODE_ERROR)
		. = 2
	if(selected_firemission && in_firemission_mode)
		. = 3
/obj/structure/machinery/computer/dropship_weapons/proc/get_firemission_data(mob/user)
	. = list()
	var/firemission_id = 1
	for(var/datum/cas_fire_mission/firemission in firemission_envelope.missions)
		var/error_code = firemission.check(src)

		var/selected = firemission == selected_firemission
		var/can_edit = error_code != FIRE_MISSION_CODE_ERROR && !selected

		var/can_interact = firemission_envelope.stat == FIRE_MISSION_STATE_IDLE && error_code == FIRE_MISSION_ALL_GOOD
		var/list/fm_data = firemission.ui_data(user)
		fm_data["mission_tag"] = firemission_id
		fm_data["can_edit"] = can_edit
		fm_data["can_interact"] = can_interact
		fm_data["selected"] = selected
		. += list(fm_data)

		firemission_id++

/obj/structure/machinery/computer/dropship_weapons/proc/get_edit_firemission_data()
	. = list()
	if(!editing_firemission)
		return
	for(var/datum/cas_fire_mission_record/firerec as anything in editing_firemission.records)
		var/gimbal = firerec.get_offsets()
		var/ammo = firerec.get_ammo()
		var/offsets = new /list(length(firerec.offsets))
		for(var/idx = 1; idx < length(firerec.offsets); idx++)
			offsets[idx] = firerec.offsets[idx] == null ? "-" : firerec.offsets[idx]
			. += list(
				"name" = sanitize(copytext(firerec.weapon.name, 1, 50)),
				"ammo" = ammo,
				"gimbal" = gimbal,
				"offsets" = firerec.offsets
			)

/obj/structure/machinery/computer/dropship_weapons/proc/get_sanitised_equipment(mob/user, obj/docking_port/mobile/marine_dropship/dropship)
	. = list()
	for(var/obj/structure/dropship_equipment/equipment as anything in dropship.equipments)
		var/list/data = list(
			"name" = equipment.name,
			"shorthand" = equipment.shorthand,
			"eqp_tag" = ref(equipment),
			"is_weapon" = equipment.is_weapon,
			"is_interactable" = equipment.is_interactable,
			"mount_point" = equipment.ship_base.attach_id,
			"is_missile" = equipment.is_missile,
			"ammo_name" = equipment.ammo_equipped?.name,
			"ammo" = equipment.ammo_equipped?.ammo_count,
			"max_ammo" = equipment.ammo_equipped?.max_ammo_count,
			"firemission_delay" = equipment.ammo_equipped?.fire_mission_delay,
			"burst" = equipment.ammo_equipped?.ammo_used_per_firing,
			"icon_state" = equipment.icon_state,
			"data" = equipment.ui_data(user)
		)

		if(istype(equipment, /obj/structure/dropship_equipment/weapon))
			var/obj/structure/dropship_equipment/weapon/weapon = equipment
			data["last_fired"] = weapon.last_fired
			data["firing_delay"] = weapon.firing_delay

		if(istype(equipment, /obj/structure/dropship_equipment/medevac_system))
			var/obj/structure/dropship_equipment/medevac_system/medevac = equipment
			data["medevac_cooldown"] = medevac.medevac_cooldown

		if(istype(equipment, /obj/structure/dropship_equipment/paradrop_system))
			var/obj/structure/dropship_equipment/paradrop_system/paradrop = equipment
			data["system_cooldown"] = paradrop.system_cooldown

		if(istype(equipment, /obj/structure/dropship_equipment/sentry_holder))
			var/obj/structure/dropship_equipment/sentry_holder/sentry = equipment
			data["deployment_cooldown"] = sentry.deployment_cooldown

		if(istype(equipment, /obj/structure/dropship_equipment/mg_holder))
			var/obj/structure/dropship_equipment/mg_holder/mg = equipment
			data["deployment_cooldown"] = mg.deployment_cooldown

		if(istype(equipment, /obj/structure/dropship_equipment/electronics/spotlights))
			var/obj/structure/dropship_equipment/electronics/spotlights/spotlight = equipment
			data["spotlights_cooldown"] = spotlight.spotlights_cooldown

		if(istype(equipment, /obj/structure/dropship_equipment/fulton_system))
			var/obj/structure/dropship_equipment/fulton_system/fulton = equipment
			data["fulton_cooldown"] = fulton.fulton_cooldown

		. += list(data)

		equipment.linked_console = src


/obj/structure/machinery/computer/dropship_weapons/proc/get_targets()
	. = list()
	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[faction]
	for(var/datum/cas_signal/LT as anything in cas_group.cas_signals)
		if(!LT.valid_signal())
			continue
		var/turf/object = get_turf(LT.signal_loc)
		if(!is_ground_level(object.z))
			continue
		var/area/laser_area = get_area(LT.signal_loc)
		. += list(
			list(
				"target_name" = "[LT.name] ([laser_area.name])",
				"target_tag" = LT.target_id,
				"ceiling_protection_tier" = laser_area.ceiling
			)
		)

/obj/structure/machinery/computer/dropship_weapons/proc/ui_equip_interact(mob/user, base_tag)
	var/obj/docking_port/mobile/marine_dropship/shuttle = SSshuttle.getShuttle(shuttle_tag)
	var/obj/structure/dropship_equipment/E = shuttle.equipments[base_tag]
	E.linked_console = src
	E.equipment_interact(user)

/obj/structure/machinery/computer/dropship_weapons/proc/ui_open_fire(mob/weapon_operator, obj/docking_port/mobile/marine_dropship/dropship, targ_id, obj/structure/dropship_equipment/weapon/override_weapon = null)
	var/obj/structure/dropship_equipment/weapon/DEW = override_weapon ? override_weapon : selected_equipment
	if(!DEW || !DEW.is_weapon)
		to_chat(weapon_operator, SPAN_WARNING("No weapon selected."))
		return FALSE
	if(ishuman(weapon_operator))
		var/mob/living/carbon/human/human_operator = weapon_operator
		if(!human_operator.allow_gun_usage)
			to_chat(human_operator, SPAN_WARNING("Your programming prevents you from operating dropship weaponry!"))
			return FALSE
		if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/ceasefire))
			to_chat(human_operator, SPAN_WARNING("You will not break the ceasefire by doing that!"))
			return FALSE
	if(!skillcheck(weapon_operator, SKILL_PILOT, DEW.skill_required)) //only pilots can fire dropship weapons.
		to_chat(weapon_operator, SPAN_WARNING("You don't have the training to fire this weapon!"))
		return FALSE
	if(dropship.mode != SHUTTLE_CALL)
		to_chat(weapon_operator, SPAN_WARNING("Dropship can only fire while in flight."))
		return FALSE
	if(!faction)
		return FALSE//no faction, no weapons
	if(dropship.door_override)
		return FALSE
	if(!dropship.in_flyby && !DEW.can_fire_during_transport())
		to_chat(weapon_operator, SPAN_WARNING("[DEW] requires a Fire Mission flight type to be fired."))
		return FALSE

	if(DEW.gunnery_only)
		to_chat(weapon_operator, SPAN_WARNING("[DEW] can only be fired manually via the gunnery console."))
		return FALSE

	if(!DEW.ammo_equipped || DEW.ammo_equipped.ammo_count <= 0)
		to_chat(weapon_operator, SPAN_WARNING("[DEW] has no ammo."))
		return FALSE
	if(DEW.last_fired > world.time - DEW.firing_delay)
		to_chat(weapon_operator, SPAN_WARNING("[DEW] just fired, wait for it to cool down."))
		return FALSE
	if(firemission_envelope.stat > FIRE_MISSION_STATE_IDLE && firemission_envelope.stat < FIRE_MISSION_STATE_COOLDOWN)
		to_chat(weapon_operator, SPAN_WARNING("A Fire Mission is already underway."))
		return FALSE

	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[faction]

	if(!cas_group)
		return FALSE//broken group. No fighting

	for(var/datum/cas_signal/LT in cas_group.cas_signals)
		if(LT.target_id != targ_id || !LT.valid_signal())
			continue
		if(!LT.signal_loc)
			return FALSE
		var/turf/TU = get_turf(LT.signal_loc)
		var/area/targ_area = get_area(LT.signal_loc)
		var/is_outside = FALSE
		if(is_ground_level(TU.z))
			switch(targ_area.ceiling)
				if(CEILING_NONE)
					is_outside = TRUE
				if(CEILING_GLASS)
					is_outside = TRUE
		var/obj/structure/ship_ammo/SA = DEW.ammo_equipped
		if(!is_outside && !SA.cavebreaker && (!SA.metalbreaker || CEILING_IS_PROTECTED(targ_area.ceiling, CEILING_PROTECTION_TIER_2)))
			to_chat(weapon_operator, SPAN_WARNING("INVALID TARGET: target must be visible from high altitude."))
			return FALSE
		if(protected_by_pylon(TURF_PROTECTION_CAS, TU))
			to_chat(weapon_operator, SPAN_WARNING("INVALID TARGET: biological-pattern interference with signal."))
			return FALSE
		if(!SA.can_fire_at(TU, weapon_operator))
			return FALSE

		DEW.open_fire(LT.signal_loc, weapon_operator)
		LT.notify_cas_fire(src)
		return TRUE
	return FALSE

/obj/structure/machinery/computer/dropship_weapons/proc/ui_create_firemission(mob/weapon_operator, firemission_name, firemission_length)
	if(!skillcheck(weapon_operator, SKILL_PILOT, SKILL_PILOT_TRAINED)) //only pilots can fire dropship weapons.
		to_chat(weapon_operator, SPAN_WARNING("A screen with graphics and walls of physics and engineering values open, you immediately force it closed."))
		return FALSE
	// Check name
	if(!firemission_name || length(firemission_name) < 1)
		to_chat(weapon_operator, SPAN_WARNING("Name too short (at least 1 symbols)."))
		return FALSE
	// Check length
	if(firemission_length < 1 || firemission_length != round(firemission_length))
		to_chat(weapon_operator, SPAN_WARNING("Incorrect input format."))
		return FALSE
	if(firemission_length > firemission_envelope.fire_length)
		to_chat(weapon_operator, SPAN_WARNING("Fire Mission is longer than allowed by this vehicle. Re-input name and length."))
		return FALSE
	if(firemission_envelope.stat != FIRE_MISSION_STATE_IDLE)
		to_chat(weapon_operator, SPAN_WARNING("Vehicle has to be idle to allow Fire Mission editing and creation."))
		return FALSE

	for(var/datum/cas_fire_mission/mission in firemission_envelope.missions)
		if(firemission_name == mission.name)
			to_chat(weapon_operator, SPAN_WARNING("Fire Mission name must be unique."))
			return FALSE
	//everything seems to be fine now
	firemission_envelope.generate_mission(firemission_name, firemission_length)
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/ui_set_firemission_length(mob/weapon_operator, firemission_tag, firemission_length)
	if(!skillcheck(weapon_operator, SKILL_PILOT, SKILL_PILOT_TRAINED))
		to_chat(weapon_operator, SPAN_WARNING("A screen with graphics and walls of physics and engineering values open, you immediately force it closed."))
		return FALSE
	if(firemission_envelope.stat != FIRE_MISSION_STATE_IDLE)
		to_chat(weapon_operator, SPAN_WARNING("Vehicle has to be idle to allow Fire Mission editing and creation."))
		return FALSE
	if(firemission_tag < 1 || firemission_tag > length(firemission_envelope.missions))
		to_chat(weapon_operator, SPAN_WARNING("Fire Mission ID corrupted or already deleted."))
		return FALSE
	if(firemission_length < 1 || firemission_length != round(firemission_length))
		to_chat(weapon_operator, SPAN_WARNING("Incorrect input format."))
		return FALSE
	if(firemission_length > firemission_envelope.fire_length)
		to_chat(weapon_operator, SPAN_WARNING("Fire Mission is longer than allowed by this vehicle."))
		return FALSE

	var/datum/cas_fire_mission/firemission = firemission_envelope.missions[firemission_tag]
	firemission.mission_length = firemission_length
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/ui_delete_firemission(mob/weapon_operator, firemission_tag)
	if(!skillcheck(weapon_operator, SKILL_PILOT, SKILL_PILOT_TRAINED)) //only pilots can fire dropship weapons.
		to_chat(weapon_operator, SPAN_WARNING("A screen with graphics and walls of physics and engineering values open, you immediately force it closed."))
		return FALSE
	if(firemission_tag > length(firemission_envelope.missions))
		to_chat(weapon_operator, SPAN_WARNING("Fire Mission ID corrupted or already deleted."))
		return FALSE
	if(selected_firemission == firemission_envelope.missions[firemission_tag])
		to_chat(weapon_operator, SPAN_WARNING("Can't delete selected Fire Mission."))
		return FALSE
	var/result = firemission_envelope.delete_firemission(firemission_tag)
	if(!result)
		to_chat(weapon_operator, SPAN_WARNING("Unable to delete Fire Mission while in combat."))
		return FALSE
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/ui_select_firemission(mob/weapon_operator, firemission_tag)
	if(!skillcheck(weapon_operator, SKILL_PILOT, SKILL_PILOT_TRAINED)) //only pilots can fire dropship weapons.
		to_chat(weapon_operator, SPAN_WARNING("A screen with graphics and walls of physics and engineering values open, you immediately force it closed."))
		return FALSE
	if(firemission_envelope.stat > FIRE_MISSION_STATE_IDLE && firemission_envelope.stat < FIRE_MISSION_STATE_COOLDOWN)
		to_chat(weapon_operator, SPAN_WARNING("Fire Mission already underway."))
		return FALSE
	if(firemission_tag > length(firemission_envelope.missions))
		to_chat(weapon_operator, SPAN_WARNING("Fire Mission ID corrupted or deleted."))
		return FALSE
	if(selected_firemission == firemission_envelope.missions[firemission_tag])
		selected_firemission = null
	else
		selected_firemission = firemission_envelope.missions[firemission_tag]
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/ui_firemission_change_offset(mob/weapons_operator, fm_tag, weapon_id, offset_id, offset_value)
	if(!skillcheck(weapons_operator, SKILL_PILOT, SKILL_PILOT_TRAINED)) //only pilots can fire dropship weapons.
		to_chat(weapons_operator, SPAN_WARNING("A screen with graphics and walls of physics and engineering values open, you immediately force it closed."))
		return FALSE

	var/result = firemission_envelope.update_mission(fm_tag, weapon_id, offset_id, offset_value)
	if(result != FIRE_MISSION_ALL_GOOD)
		playsound(src, 'sound/machines/terminal_error.ogg', 5, 1)
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/ui_select_laser_firemission(mob/weapons_operator, obj/docking_port/mobile/marine_dropship/dropship, laser)
	if(!laser)
		to_chat(weapons_operator, SPAN_WARNING("Bad Target."))
		return FALSE
	if(!skillcheck(weapons_operator, SKILL_PILOT, SKILL_PILOT_TRAINED)) //only pilots can fire dropship weapons.
		to_chat(weapons_operator, SPAN_WARNING("A screen with graphics and walls of physics and engineering values open, you immediately force it closed."))
		return FALSE
	if(firemission_envelope.stat > FIRE_MISSION_STATE_IDLE && firemission_envelope.stat < FIRE_MISSION_STATE_COOLDOWN)
		to_chat(weapons_operator, SPAN_WARNING("Fire Mission already underway."))
		return FALSE
	if(dropship.mode != SHUTTLE_CALL)
		to_chat(weapons_operator, SPAN_WARNING("Shuttle has to be in orbit."))
		return FALSE
	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[faction]
	var/datum/cas_signal/cas_sig
	for(var/datum/cas_signal/LT as anything in cas_group.cas_signals)
		if(LT.target_id == laser  && LT.valid_signal())
			cas_sig = LT
	if(!cas_sig)
		to_chat(weapons_operator, SPAN_WARNING("Target lost or obstructed."))
		return FALSE

	return update_location(weapons_operator, cas_sig)

/obj/structure/machinery/computer/dropship_weapons/proc/initiate_firemission(mob/user, fmId, dir, offset_x, offset_y)
	set waitfor = 0
	var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
	if (!istype(dropship))
		return FALSE
	if(dropship.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("Dropship must be in flight."))
		return FALSE
	if(!dropship.in_flyby && !dropship.has_transport_firemission_computer())
		to_chat(user, SPAN_WARNING("Has to be in Fly By mode or have an installed avionics computer."))
		return FALSE
	if (dropship.timer && dropship.timeLeft(1) < firemission_envelope.flyoff_period)
		to_chat(user, SPAN_WARNING("Not enough time to complete the Fire Mission."))
		return FALSE
	var/datum/cas_signal/recorded_loc = firemission_envelope.recorded_loc
	var/obj/source = recorded_loc.signal_loc
	var/turf/target = locate(
		source.x + offset_x,
		source.y + offset_y,
		source.z
	)
	var/result = firemission_envelope.execute_firemission(recorded_loc, target, dir, fmId, user)
	if(result != FIRE_MISSION_ALL_GOOD)
		to_chat(user, SPAN_WARNING("Screen beeps with an error: [firemission_envelope.mission_error]"))
		return FALSE
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/acknowledge_laser_target(datum/cas_signal/target)
	// switching to a non-lase target (like a flare or flag) clears acknowledgement
	if(feedback_target_ref?.resolve() != target)
		acknowledged_target_ref = null
	feedback_target_ref = target ? WEAKREF(target) : null
	if(!target)
		acknowledged_target_ref = null
		return
	if(acknowledged_target_ref?.resolve() == target)
		return
	if(!target.valid_signal())
		return
	var/obj/designator = target.designator_ref?.resolve()
	var/acknowledged = FALSE
	if(istype(designator, /obj/item/device/binoculars/range/designator))
		var/obj/item/device/binoculars/range/designator/binoculars = designator
		acknowledged = binoculars.acknowledge_cas_target(src)
	else if(istype(designator, /obj/structure/vulture_spotter_tripod/tactical))
		var/obj/structure/vulture_spotter_tripod/tactical/tripod = designator
		acknowledged = tripod.acknowledge_cas_target(src)
	// Only remember successful feedback, so a target selected before takeoff can retry.
	if(acknowledged)
		acknowledged_target_ref = WEAKREF(target)

/obj/structure/machinery/computer/dropship_weapons/proc/on_feedback_shuttle_move()
	SIGNAL_HANDLER
	acknowledged_target_ref = null
	addtimer(CALLBACK(src, PROC_REF(acknowledge_selected_laser)), 0)

/obj/structure/machinery/computer/dropship_weapons/proc/acknowledge_selected_laser()
	acknowledge_laser_target(feedback_target_ref?.resolve())

/obj/structure/machinery/computer/dropship_weapons/proc/update_location(mob/user, new_location)
	var/result = firemission_envelope.change_target_loc(new_location)
	if(!result)
		to_chat(user, SPAN_WARNING("Screen beeps with an error: [firemission_envelope.mission_error]"))
		return FALSE
	acknowledge_laser_target(new_location)
	return TRUE

/// Moves the active CAS fire mission camera one tile in the given direction.
/obj/structure/machinery/computer/dropship_weapons/proc/offset_firemission_camera(direction, mob/operator)
	if(!camera_target_id || !firemission_envelope)
		return FALSE

	var/horizontal_offset_change = 0
	var/vertical_offset_change = 0
	switch(direction)
		if(NORTH)
			vertical_offset_change = 1
		if(SOUTH)
			vertical_offset_change = -1
		if(EAST)
			horizontal_offset_change = 1
		if(WEST)
			horizontal_offset_change = -1
		else
			return FALSE

	var/new_horizontal_offset = clamp(last_ui_offset_x + horizontal_offset_change, -firemission_envelope.max_offset, firemission_envelope.max_offset)
	var/new_vertical_offset = clamp(last_ui_offset_y + vertical_offset_change, -firemission_envelope.max_offset, firemission_envelope.max_offset)
	if(new_horizontal_offset == last_ui_offset_x && new_vertical_offset == last_ui_offset_y)
		return TRUE
	return set_firemission_camera_offset(
		target_id = camera_target_id,
		horizontal_offset = new_horizontal_offset,
		vertical_offset = new_vertical_offset,
		operator = operator,
	)

/// Sets the CAS fire mission camera offset after validating its target and range.
/obj/structure/machinery/computer/dropship_weapons/proc/set_firemission_camera_offset(target_id, horizontal_offset, vertical_offset, refresh_equipment = FALSE, mob/operator)
	if(!target_id || !firemission_envelope)
		return FALSE

	var/datum/cas_signal/cas_signal = get_cas_signal(target_id, valid_only = TRUE)
	if(!cas_signal)
		return FALSE
	acknowledge_laser_target(cas_signal)

	horizontal_offset = clamp(horizontal_offset, -firemission_envelope.max_offset, firemission_envelope.max_offset)
	vertical_offset = clamp(vertical_offset, -firemission_envelope.max_offset, firemission_envelope.max_offset)
	var/turf/signal_turf = get_turf(cas_signal.signal_loc)
	if(!signal_turf)
		return FALSE

	var/turf/new_target = locate(signal_turf.x + horizontal_offset, signal_turf.y + vertical_offset, signal_turf.z)
	if(!new_target)
		return FALSE

	last_ui_offset_x = horizontal_offset
	last_ui_offset_y = vertical_offset
	camera_target_id = target_id
	camera_area_equipment = null
	firemission_envelope.change_current_loc(location = new_target, object = cas_signal)
	set_operator_map_aim(operator, cas_signal, new_target)

	if(refresh_equipment)
		var/obj/docking_port/mobile/marine_dropship/dropship = SSshuttle.getShuttle(shuttle_tag)
		if(dropship)
			for(var/obj/structure/dropship_equipment/equipment as anything in dropship.equipments)
				equipment.update_equipment()
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/update_direction(mob/user, new_direction)
	var/result = firemission_envelope.change_direction(new_direction)
	if(!result)
		to_chat(user, SPAN_WARNING("Screen beeps with an error: [firemission_envelope.mission_error]"))
		return FALSE
	return TRUE

/obj/structure/machinery/computer/dropship_weapons/proc/update_trace_loc(mob/user)
	if(!firemission_envelope)
		return
	if(firemission_envelope.recorded_loc == null || firemission_envelope.recorded_dir == null || firemission_envelope.recorded_offset == null)
		return
	if(firemission_envelope.recorded_loc.obstructed_signal())
		if(firemission_envelope.user_is_guided(user))
			to_chat(user, SPAN_WARNING("Signal Obstructed. You have to go in blind."))
		return
	var/sx = 0
	var/sy = 0
	switch(firemission_envelope.recorded_dir)
		if(NORTH) //default direction
			sx = 0
			sy = 1
		if(SOUTH)
			sx = 0
			sy = -1
		if(EAST)
			sx = 1
			sy = 0
		if(WEST)
			sx = -1
			sy = 0
	var/turf/tt_turf = get_turf(firemission_envelope.recorded_loc.signal_loc)
	if(!tt_turf)
		return
	var/turf/shootloc = locate(tt_turf.x + sx*firemission_envelope.recorded_offset, tt_turf.y + sy*firemission_envelope.recorded_offset,tt_turf.z)
	if(!shootloc)
		return
	var/area/laser_area = get_area(shootloc)
	if(!istype(laser_area) || CEILING_IS_PROTECTED(laser_area.ceiling, CEILING_PROTECTION_TIER_1))
		if(firemission_envelope.user_is_guided(user))
			to_chat(user, SPAN_WARNING("Vision Obstructed. You have to go in blind."))
		firemission_envelope.change_current_loc()
	else
		firemission_envelope.change_current_loc(shootloc)
	return TRUE

/obj/structure/prop/dropship_weapons/dropship1
	name = "\improper 'Alamo' weapons controls"
	icon = 'icons/obj/structures/machinery/shuttle-parts.dmi'
	icon_state = "consoleright"
	unslashable = TRUE
	unacidable = TRUE
	explo_proof = TRUE

/obj/structure/machinery/computer/dropship_weapons/dropship1
	name = "\improper 'Alamo' weapons controls"
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_WY_FLIGHT)
	firemission_envelope = new /datum/cas_fire_envelope/uscm_dropship()
	shuttle_tag = DROPSHIP_ALAMO

/obj/structure/machinery/computer/dropship_weapons/dropship_omaha
	name = "\improper 'Omaha' weapons controls"
	icon = 'icons/obj/structures/machinery/omaha/controls.dmi'
	icon_state = "system_monitor"
	density = FALSE
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_WY_FLIGHT)
	firemission_envelope = new /datum/cas_fire_envelope/uscm_dropship()
	shuttle_tag = DROPSHIP_OMAHA
	layer = OBJ_LAYER + 0.01

/obj/structure/machinery/computer/dropship_weapons/dropship2
	name = "\improper 'Normandy' weapons controls"
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_WY_FLIGHT)
	firemission_envelope = new /datum/cas_fire_envelope/uscm_dropship()
	shuttle_tag = DROPSHIP_NORMANDY

/obj/structure/machinery/computer/dropship_weapons/dropship_midway
	name = "\improper 'Midway' weapons controls"
	icon = 'icons/obj/structures/machinery/midway/controls.dmi'
	icon_state = "system_monitor"
	density = FALSE
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_WY_FLIGHT)
	firemission_envelope = new /datum/cas_fire_envelope/uscm_dropship()
	shuttle_tag = DROPSHIP_MIDWAY
	layer = OBJ_LAYER + 0.01

/obj/structure/machinery/computer/dropship_weapons/dropship3
	name = "\improper 'Saipan' weapons controls"
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_WY_FLIGHT)
	firemission_envelope = new /datum/cas_fire_envelope/uscm_dropship()
	shuttle_tag = DROPSHIP_SAIPAN

/obj/structure/machinery/computer/dropship_weapons/proc/simulate_firemission(mob/living/user)
	if(!configuration)
		to_chat(user, SPAN_WARNING("Configure a firemission before attempting to run the simulation."))
		return
	if(configuration.check(src) != FIRE_MISSION_ALL_GOOD)
		to_chat(user, SPAN_WARNING("Configured firemission has errors, fix the errors before attempting to run the simulation."))
		return

	simulation.spawn_mobs(user)

	if(!simulation.sim_camera)
		to_chat(user, SPAN_WARNING("The simulator has malfunctioned!"))

	//acutal firemission
	configuration.simulate_execute_firemission(src, get_turf(simulation.sim_camera), user)

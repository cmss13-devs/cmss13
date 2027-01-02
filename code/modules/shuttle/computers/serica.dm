/obj/structure/machinery/computer/shuttle/serica
	name = "USS Serica landing computer"
	desc = "A flight computer for plotting the Serica's descent."
	icon_state = "shuttle"
	shuttleId = DROPSHIP_SERICA
	req_access = list(ACCESS_MARINE_SENIOR)

/obj/structure/machinery/computer/shuttle/serica/attack_hand(mob/user)
	if(..())
		return TRUE
	if(!allowed(user))
		to_chat(user, SPAN_WARNING("Command access required."))
		return TRUE
	tgui_interact(user)

/obj/structure/machinery/computer/shuttle/serica/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SericaLanding", "USS Serica Landing Control")
		ui.open()

/obj/structure/machinery/computer/shuttle/serica/ui_state(mob/user)
	return GLOB.not_incapacitated_and_adjacent_strict_state

/obj/structure/machinery/computer/shuttle/serica/ui_status(mob/user, datum/ui_state/state)
	. = ..()
	if(inoperable() || !ishuman(user) || user.z != z || isRemoteControlling(user) || !allowed(user))
		return UI_CLOSE

/obj/structure/machinery/computer/shuttle/serica/ui_static_data(mob/user)
	var/datum/hud_displays/map = SSminimaps.minimaps_by_z["[SSmapping.ground_surface]"]
	var/atom/movable/screen/minimap/tacmap = SSminimaps.fetch_minimap_object(SSmapping.ground_surface, MINIMAP_FLAG_USCM, live = TRUE, drawing = TRUE)
	var/icon/snapshot = tacmap?.publication_icon()
	if(!snapshot || snapshot.Width() != MINIMAP_PIXEL_SIZE || snapshot.Height() != MINIMAP_PIXEL_SIZE)
		snapshot = map.hud_image
	snapshot = icon(snapshot, "", SOUTH, 1)
	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.getShuttle(shuttleId, warn = FALSE)
	var/list/lower_deck = list()
	var/list/sites = list()
	if(ship && serica_deploying() && !SSobjectives.first_drop_complete)
		sites = ship.landing_sites
		var/list/bounds = ship.return_coords()
		for(var/row = bounds[4]; row >= bounds[2]; row--)
			var/mask = ""
			for(var/column in bounds[1] to bounds[3])
				var/turf/tile = locate(column, row, ship.z)
				mask += ship.shuttle_areas[tile.loc] ? "1" : "0"
			lower_deck += mask
	return list(
		"colony" = SSmapping.configs[GROUND_MAP].map_name,
		"map" = "data:image/png;base64,[icon2base64_costly(snapshot)]",
		"size" = MINIMAP_PIXEL_SIZE,
		"scale" = MINIMAP_SCALE,
		"x_offset" = map.x_offset,
		"y_offset" = map.y_offset,
		"landing_sites" = sites,
		"lower_deck" = lower_deck,
	)

/obj/structure/machinery/computer/shuttle/serica/ui_data(mob/user)
	. = list("site" = null, "status" = null, "error" = null, "lz_status" = null, "decision_in" = 0)
	if(SSticker.mode?.round_finished || SSticker.current_state == GAME_STATE_FINISHED)
		.["status"] = "Operation complete. Flight controls offline."
		return
	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.getShuttle(shuttleId, warn = FALSE)
	if(!ship)
		.["status"] = "Flight controls offline."
		return
	if(SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
		.["status"] = SShijack.crashed ? "Crash landing confirmed. Flight controls offline." : "Uncontrolled descent. Brace for impact."
		return
	if(!serica_deploying())
		.["status"] = "The Serica will remain in orbit for this operation."
		if(SSmapping.configs[GROUND_MAP].environment_traits[ZTRAIT_IN_SPACE])
			.["status"] = "The Serica cannot land on a space station. Deploy by dropship."
		.["lz_status"] = SSticker.mode.active_lz ? "Primary LZ · [SSticker.mode.primary_lz_name()]" : "Designate the primary LZ at the Groundside Operations Console."
		return
	if(is_ground_level(ship.z))
		.["status"] = "Landing complete."
	else if(ship.mode != SHUTTLE_IDLE)
		.["status"] = "Landing sequence in progress."
	else if(SSobjectives.first_drop_complete)
		.["status"] = "Withdrawal complete."
	else
		var/datum/game_mode/colonialmarines/ground_assault/operation = SSticker.mode
		if(operation.deployment_timer)
			.["decision_in"] = max(1, ceil(timeleft(operation.deployment_timer) / (1 SECONDS)))
		.["unlock_in"] = ceil(ship.launch_delay() / (1 SECONDS))
		.["auto_launch_in"] = max(0, ceil((SERICA_AUTO_LAUNCH_TIME - world.time) / (1 SECONDS)))
	var/turf/landing_site = ship.landing_site
	if(landing_site)
		var/list/names = list()
		if(!.["status"])
			var/list/affected_lzs = list()
			if(SSshuttle.lockdown || !ship.canMove())
				.["error"] = "Flight operations are suspended."
			else
				.["error"] = ship.get_site_error(landing_site, affected_lzs, check_roof = FALSE)
			for(var/obj/docking_port/stationary/port as anything in affected_lzs)
				names += port.id == DROPSHIP_LZ1 ? "LZ1" : "LZ2"
		.["site"] = list("x" = landing_site.x, "y" = landing_site.y, "area" = landing_site.loc.name, "closing_lzs" = english_list(names, ""))

/obj/structure/machinery/computer/shuttle/serica/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.getShuttle(shuttleId, warn = FALSE)
	var/datum/game_mode/colonialmarines/ground_assault/operation = SSticker.mode
	if(!istype(operation) || operation.use_fixed_lzs || operation.round_finished || SSticker.current_state != GAME_STATE_PLAYING)
		return
	if(!ship || ship.mode != SHUTTLE_IDLE || !is_mainship_level(ship.z) || SSobjectives.first_drop_complete)
		return
	if(operation.deployment_timer)
		if((action != "orbit" && action != "land") || timeleft(operation.deployment_timer) <= 0)
			return
		log_game("[key_name(ui.user)] ordered [ship] to [action == "orbit" ? "remain in orbit" : "land on the colony"].")
		operation.commit_deployment(action == "orbit")
		return TRUE
	if(!isnum(params["x"]) || !isnum(params["y"]))
		return

	var/turf/target = locate(round(params["x"]), round(params["y"]), SSmapping.ground_surface)
	switch(action)
		if("select")
			var/error = ship.get_site_error(target)
			ship.landing_site = error ? null : target
			if(error)
				to_chat(ui.user, SPAN_WARNING(error))
			return TRUE
		if("launch")
			if(!target || target != ship.landing_site)
				return TRUE
			var/error = ship.launch(target)
			if(error)
				to_chat(ui.user, SPAN_WARNING(error))
			else
				log_game("[key_name(ui.user)] launched [ship] towards [AREACOORD(target)].")
			return TRUE

#define MAX_SAVED_COORDINATES 3

#define HIDE_ALMAYER 2
#define HIDE_GROUND 1
#define HIDE_NONE 0

GLOBAL_LIST_EMPTY_TYPED(active_overwatch_consoles, /obj/structure/machinery/computer/overwatch)

/obj/structure/machinery/computer/overwatch
	name = "Overwatch Console"
	desc = "State of the art machinery for giving orders to a squad."
	icon_state = "dummy"
	unslashable = TRUE
	unacidable = TRUE

	var/datum/squad/current_squad
	var/datum/squad/squad
	var/state = 0
	/// If skill check is forgone.
	var/no_skill_req
	var/obj/structure/machinery/camera/cam = null
	var/obj/item/camera_holder = null
	var/list/network = list(CAMERA_NET_OVERWATCH)
	var/x_supply = 0
	var/y_supply = 0
	var/z_supply = 0
	var/x_bomb = 0
	var/y_bomb = 0
	var/z_bomb = 0
	var/living_marines_sorting = FALSE
	/// The overwatch computer is busy launching an OB/SB, lock controls
	var/busy_lockout = FALSE
	/// If dead marines in the squad are listed
	var/dead_hidden = FALSE
	/// The z level ignored when showing marines.
	var/z_hidden = 0
	/// individual marine hiding control - list of string references
	var/marine_filter = list()
	var/marine_filter_enabled = TRUE
	var/faction = FACTION_MARINE
	var/obj/structure/orbital_cannon/current_orbital_cannon
	var/datum/component/tacmap/tacmap

	var/minimap_flag = MINIMAP_FLAG_USCM
	var/list/possible_options = list("Blue" = "crtblue", "Green" = "crtgreen", "Yellow" = "crtyellow", "Red" = "crtred", "Purple" = "crtpurple")
	var/list/chosen_theme = list("Blue", "Green", "Yellow", "Red", "Purple")
	var/command_channel_key = ":v"

	var/freq = CRYO_FREQ

	/// List of saved coordinates, format of ["x", "y", "z", "comment"]
	var/list/saved_coordinates = list()
	/// Currently selected UI theme
	var/ui_theme = "crtblue"
	var/list/concurrent_users = list()
	var/ob_cannon_safety = FALSE
	var/announcement_title = COMMAND_ANNOUNCE
	var/announcement_faction = FACTION_MARINE
	var/add_pmcs = FALSE
	var/show_command_squad = FALSE
	var/tgui_interaction_distance = 1

	var/list/invalid_turfs = list(/turf/open/space, /turf/open_space, /turf/open/slippery)

	/// requesting a distress beacon
	COOLDOWN_DECLARE(cooldown_request)
	/// messaging HC (admins)
	COOLDOWN_DECLARE(cooldown_central)
	/// making a groundside announcement
	COOLDOWN_DECLARE(cooldown_message)
	/// making a shipside announcement
	COOLDOWN_DECLARE(cooldown_shipside_message)

/obj/structure/machinery/computer/overwatch/groundside_operations
	name = "Groundside Operations Console"
	desc = "This can be used for various important functions."
	icon_state = "comm"
	req_access = list(ACCESS_MARINE_SENIOR)
	// should be usable even without OW training
	no_skill_req = TRUE
	show_command_squad = TRUE
	tgui_interaction_distance = 3

/obj/structure/machinery/computer/overwatch/Initialize()
	. = ..()
	if(faction == FACTION_MARINE)
		GLOB.active_overwatch_consoles += src
		current_orbital_cannon = GLOB.almayer_orbital_cannon
		ob_cannon_safety = GLOB.ob_cannon_safety

	tacmap = AddComponent(/datum/component/tacmap/overwatch, has_drawing_tools=TRUE, minimap_flag=minimap_flag, has_update=TRUE, drawing=TRUE)

/obj/structure/machinery/computer/overwatch/Destroy()
	GLOB.active_overwatch_consoles -= src
	current_orbital_cannon = null
	concurrent_users = null
	tacmap = null
	if(camera_holder)
		disconnect_holder()
	return ..()

/obj/structure/machinery/computer/overwatch/groundside_operations/Destroy()
	for(var/datum/squad/root_squad in GLOB.RoleAuthority.squads)
		root_squad.release_overwatch()
		break

	GLOB.active_overwatch_consoles -= src
	current_orbital_cannon = null
	concurrent_users = null
	if(camera_holder)
		disconnect_holder()
	return ..()

/obj/structure/machinery/computer/overwatch/proc/connect_holder(new_holder)
	camera_holder = new_holder
	SEND_SIGNAL(camera_holder, COMSIG_OW_CONSOLE_OBSERVE_START, WEAKREF(src))
	RegisterSignal(camera_holder, COMSIG_BROADCAST_HEAR_TALK, PROC_REF(transfer_talk))
	RegisterSignal(camera_holder, COMSIG_BROADCAST_SEE_EMOTE, PROC_REF(transfer_emote))

/obj/structure/machinery/computer/overwatch/proc/disconnect_holder()
	SEND_SIGNAL(camera_holder, COMSIG_OW_CONSOLE_OBSERVE_END, WEAKREF(src))
	UnregisterSignal(camera_holder, COMSIG_BROADCAST_HEAR_TALK)
	UnregisterSignal(camera_holder, COMSIG_BROADCAST_SEE_EMOTE)
	camera_holder = null

/obj/structure/machinery/computer/overwatch/attackby(obj/I as obj, mob/user as mob)  //Can't break or disassemble.
	return

/obj/structure/machinery/computer/overwatch/bullet_act(obj/projectile/Proj) //Can't shoot it
	return FALSE

/obj/structure/machinery/computer/overwatch/proc/toggle_ob_cannon_safety()
	playsound(loc, 'sound/machines/ping.ogg', 75)
	ob_cannon_safety = GLOB.ob_cannon_safety

/obj/structure/machinery/computer/overwatch/attack_remote(mob/user as mob)
	return attack_hand(user)

/obj/structure/machinery/computer/overwatch/attack_hand(mob/user)
	if(..())  //Checks for power outages
		return

	if(istype(src, /obj/structure/machinery/computer/overwatch/almayer/broken))
		return

	if(!skillcheck(user, SKILL_OVERWATCH, SKILL_OVERWATCH_TRAINED) && !no_skill_req)
		to_chat(user, SPAN_WARNING("You don't have the training to use [src]."))
		return

	if(!allowed(user))
		to_chat(user, SPAN_WARNING("Console access denied."))
		return

	if((user.contents.Find(src) || (in_range(src, user) && istype(loc, /turf))) || (isSilicon(user)))
		user.set_interaction(src)
	if(camera_holder)
		if(istype(get_area(camera_holder), /area/shuttle))
			var/atom/movable/screen/plane_master/roof_dropship/roof_plane = user.hud_used?.plane_masters["[DROPSHIP_ROOF_PLANE]"]
			roof_plane?.Hide()
	tgui_interact(user)

/obj/structure/machinery/computer/overwatch/get_examine_text(mob/user)
	. = ..()

	. += SPAN_NOTICE("Alt-Click this machine to change the UI theme.")

/obj/structure/machinery/computer/overwatch/clicked(mob/user, list/mods)

	if(!ishuman(user))
		return ..()
	if(mods[ALT_CLICK]) //Changing UI theme
		var/tgui_input_theme = tgui_input_list(user, "Choose a UI theme:", "UI Theme", chosen_theme)
		if(!possible_options)
			return
		if(!possible_options[tgui_input_theme])
			return
		ui_theme = possible_options[tgui_input_theme]
		return TRUE
	. = ..()

/obj/structure/machinery/computer/overwatch/ui_static_data(mob/user)
	var/list/data = list()

	return data

/obj/structure/machinery/computer/overwatch/groundside_operations/ui_static_data(mob/user)
	var/list/data = list()
	data["distress_time_lock"] = DISTRESS_TIME_LOCK

	return data

/obj/structure/machinery/computer/overwatch/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		if(istype(src, /obj/structure/machinery/computer/overwatch/groundside_operations))
			ui = new(user, src, "CentralOverwatchConsole", "Groundside Operations Console")
		else
			ui = new(user, src, "OverwatchConsole", "Overwatch Console")
		ui.open()

/obj/structure/machinery/computer/overwatch/proc/count_marines(list/data, datum/squad/index_squad, variable_format)
	var/leader_count = 0
	var/ftl_count = 0
	var/spec_count = 0
	var/medic_count = 0
	var/engi_count = 0
	var/smart_count = 0
	var/marine_count = 0

	var/leaders_alive = 0
	var/ftl_alive = 0
	var/spec_alive= 0
	var/medic_alive= 0
	var/engi_alive = 0
	var/smart_alive = 0
	var/marines_alive = 0

	var/specialist_type

	var/turf/SL_turf

	if(index_squad && index_squad.name == "Root")
		var/list/command_data = get_command_squad(data)
		return command_data

	if(current_squad.squad_leader)
		SL_turf = SSshuttle.landed_serica ? SSinterior.get_exterior_turf(current_squad.squad_leader) : get_turf(current_squad.squad_leader)

	for(var/marine in current_squad.marines_list)
		if(!marine)
			continue //just to be safe
		var/mob_name = "unknown"
		var/mob_state = ""
		var/has_helmet = FALSE
		var/role = "unknown"
		var/rank = "unknown"
		var/acting_sl = ""
		var/fteam = ""
		var/distance = "???"
		var/area_name = "???"
		var/is_squad_leader = FALSE
		var/mob/living/carbon/human/marine_human


		if(ishuman(marine))
			marine_human = marine
			if(istype(marine_human.loc, /obj/structure/machinery/cryopod)) //We don't care much for these
				continue
			mob_name = marine_human.real_name
			var/area/current_area = get_area(marine_human)
			var/turf/current_turf = SSshuttle.landed_serica ? SSinterior.get_exterior_turf(marine_human) : get_turf(marine_human)
			if(!current_turf)
				continue
			if(current_area)
				area_name = sanitize_area(current_area.name)

			switch(z_hidden)
				if(HIDE_ALMAYER)
					if(is_aboard_mainship(current_turf))
						continue
				if(HIDE_GROUND)
					if(is_ground_level(current_turf.z) && !is_aboard_mainship(current_turf))
						continue

			var/obj/item/card/id/card = marine_human.get_idcard()
			if(marine_human.job)
				role = marine_human.job
			else if(card?.rank) //decapitated marine is mindless,
				role = card.rank
			rank = card?.paygrade

			if(current_squad.squad_leader)
				if(marine_human == current_squad.squad_leader)
					distance = "N/A"
					if(current_squad.name == SQUAD_SOF)
						if(marine_human.job == JOB_MARINE_RAIDER_CMD)
							acting_sl = " (direct command)"
						else if(marine_human.job != JOB_MARINE_RAIDER_SL)
							acting_sl = " (acting TL)"
					else if(marine_human.job != JOB_SQUAD_LEADER)
						acting_sl = " (acting SL)"
					is_squad_leader = TRUE
				else if(current_turf && (current_turf.z == SL_turf.z))
					if(SSshuttle.landed_serica)
						distance = "[get_dist(current_turf, SL_turf)] ([dir2text_short(Get_Compass_Dir(SL_turf, current_turf))])"
					else
						distance = "[get_dist(marine_human, current_squad.squad_leader)] ([dir2text_short(Get_Compass_Dir(current_squad.squad_leader, marine_human))])"


			switch(marine_human.stat)
				if(CONSCIOUS)
					mob_state = "Conscious"

				if(UNCONSCIOUS)
					mob_state = "Unconscious"

				if(DEAD)
					mob_state = "Dead"

			if(marine_has_camera(marine_human))
				has_helmet = TRUE

			if(!marine_human.key || !marine_human.client)
				if(marine_human.stat != DEAD)
					mob_state += " (SSD)"


			if(marine_human.assigned_fireteam)
				fteam = " [marine_human.assigned_fireteam]"

		else //listed marine was deleted or gibbed, all we have is their name
			for(var/datum/data/record/marine_record as anything in GLOB.data_core.general)
				if(marine_record.fields["name"] == marine)
					role = marine_record.fields["real_rank"]
					break
			mob_state = "Dead"
			mob_name = marine


		switch(role)
			if(JOB_SQUAD_LEADER, JOB_UPP_LEADER)
				leader_count++
				if(mob_state != "Dead")
					leaders_alive++
			if(JOB_SQUAD_TEAM_LEADER)
				ftl_count++
				if(mob_state != "Dead")
					ftl_alive++
			if(JOB_SQUAD_SPECIALIST, JOB_UPP_SPECIALIST)
				spec_count++
				if(marine_human)
					var/obj/item/card/id/card = marine_human.get_idcard()
					if(card?.assignment) //decapitated marine is mindless,
						if(specialist_type)
							specialist_type = "MULTIPLE"
						else
							var/list/spec_type = splittext(card.assignment, "(")
							if(islist(spec_type) && (length(spec_type) > 1))
								specialist_type = splittext(spec_type[2], ")")[1]
				else if(!specialist_type)
					specialist_type = "UNKNOWN"
				if(mob_state != "Dead")
					spec_alive++
			if(JOB_SQUAD_MEDIC, JOB_UPP_MEDIC)
				medic_count++
				if(mob_state != "Dead")
					medic_alive++
			if(JOB_SQUAD_ENGI, JOB_UPP_ENGI)
				engi_count++
				if(mob_state != "Dead")
					engi_alive++
			if(JOB_SQUAD_SMARTGUN)
				smart_count++
				if(mob_state != "Dead")
					smart_alive++
			if(JOB_SQUAD_MARINE, JOB_UPP)
				marine_count++
				if(mob_state != "Dead")
					marines_alive++

		var/marine_data = list(list(
			"name" = mob_name,
			"state" = mob_state,
			"has_helmet" = has_helmet,
			"role" = role,
			"acting_sl" = acting_sl,
			"fteam" = fteam,
			"distance" = distance,
			"area_name" = area_name,
			"ref" = REF(marine),
			"rank" = rank,
			))
		data["marines"] += marine_data
		if(is_squad_leader)
			if(!data["squad_leader"])
				data["squad_leader"] = marine_data[1]
				leader_count++
				marine_count--

	for(var/obj/structure/overwatch_camera_tripod/tripod_camera as anything in GLOB.deployed_tripod_cameras) // add cameras to list o' marines
		if(current_squad && current_squad.name != "Root")
			if(!tripod_camera.squad || tripod_camera.squad != current_squad) // tldr: show cameras in root squad if placed by non-squad marines
				continue
		if(!tripod_camera.camera || !tripod_camera.camera.can_use()) // skip broken (code) or damaged (in-game) cameras
			continue // ToDO: There should be an error log if camera is missing camera comp.
		if(!tripod_camera.loc) // skip null location cameras
			continue // ToDO: Error Log if camera has no LOC
		var/turf/camera_turf = SSshuttle.landed_serica ? SSinterior.get_exterior_turf(tripod_camera) : get_turf(tripod_camera)
		if(!camera_turf)
			continue
		switch(z_hidden)
			if(HIDE_ALMAYER)
				if(is_aboard_mainship(camera_turf))
					continue
			if(HIDE_GROUND)
				if(is_ground_level(camera_turf.z) && !is_aboard_mainship(camera_turf))
					continue
		var/area/camera_area = get_area(tripod_camera)
		var/camera_area_name = camera_area ? sanitize_area(camera_area.name) : "Unknown"
		var/list/camera_data = list(
			"name" = tripod_camera.label,
			"state" = "Active",
			"has_helmet" = TRUE, // can't click the button in OW if set to false
			"role" = "Tripod Camera",
			"acting_sl" = "", // not sure if i need to null these or not
			"fteam" = "",
			"distance" = "N/A",
			"area_name" = camera_area_name,
			"ref" = REF(tripod_camera),
			"rank" = "",
		)
		data["marines"] += list(camera_data)

	data["total_deployed"] = leader_count + ftl_count + spec_count + medic_count + engi_count + smart_count + marine_count
	data["living_count"] = leaders_alive + ftl_alive + spec_alive + medic_alive + engi_alive + smart_alive + marines_alive

	data["leader_count"] = leader_count
	data["ftl_count"] = ftl_count
	data["spec_count"] = spec_count
	data["medic_count"] = medic_count
	data["engi_count"] = engi_count
	data["smart_count"] = smart_count

	data["leaders_alive"] = leaders_alive
	data["ftl_alive"] = ftl_alive
	data["spec_alive"] = spec_alive
	data["medic_alive"] = medic_alive
	data["engi_alive"] = engi_alive
	data["smart_alive"] = smart_alive
	data["specialist_type"] = specialist_type ? specialist_type : "NONE"

	return data


/obj/structure/machinery/computer/overwatch/proc/get_command_squad(list/data)
	var/list/marine_leaders = list()

	var/co_count = 0
	var/xo_count = 0
	var/so_count = 0

	var/co_alive = 0
	var/xo_alive = 0
	var/so_alive = 0

	if(!show_command_squad)
		return

	marine_leaders = list(GLOB.marine_leaders[JOB_CO], GLOB.marine_leaders[JOB_XO])
	marine_leaders |= (GLOB.marine_leaders[JOB_SO])

	for(var/marine in marine_leaders)
		if(!marine)
			continue
		var/mob_name = "unknown"
		var/mob_state = ""
		var/has_helmet = FALSE
		var/role = "unknown"
		var/rank = "unknown"

		var/area_name = "???"
		var/mob/living/carbon/human/marine_human

		if(ishuman(marine))
			marine_human = marine
		if(istype(marine_human.loc, /obj/structure/machinery/cryopod))
			continue
		mob_name = marine_human.real_name
		var/area/current_area = get_area(marine_human)
		var/turf/current_turf = SSshuttle.landed_serica ? SSinterior.get_exterior_turf(marine_human) : get_turf(marine_human)
		if(!current_turf)
			continue
		if(current_area)
			area_name = sanitize_area(current_area.name)

		switch(z_hidden)
			if(HIDE_ALMAYER)
				if(is_aboard_mainship(current_turf))
					continue
			if(HIDE_GROUND)
				if(is_ground_level(current_turf.z) && !is_aboard_mainship(current_turf))
					continue

		var/obj/item/card/id/card = marine_human.get_idcard()
		if(marine_human.job)
			role = marine_human.job
		else if(card?.rank)
			role = card.rank
		rank = card?.paygrade



		switch(marine_human.stat)
			if(CONSCIOUS)
				mob_state = "Conscious"

			if(UNCONSCIOUS)
				mob_state = "Unconscious"

			if(DEAD)
				mob_state = "Dead"

		if(marine_has_camera(marine_human))
			has_helmet = TRUE

		switch(role)
			if(JOB_CO)
				co_count++
				if(mob_state != "Dead")
					co_alive++

			if(JOB_XO)
				xo_count++
				if(mob_state != "Dead")
					xo_alive++

			if(JOB_SO)
				so_count++
				if(mob_state != "Dead")
					so_alive++

		var/marine_data = list(list("name" = mob_name, "state" = mob_state, "has_helmet" = has_helmet, "role" = role, "area_name" = area_name, "ref" = REF(marine), "rank" = rank))
		data["marines"] += marine_data

	data["total_deployed"] = co_count + xo_count + so_count
	data["living_count"] = co_alive + xo_alive + so_alive

	return data

/obj/structure/machinery/computer/overwatch/proc/get_verified_coordinate_turf(list/coordinate)
	if(!current_squad || coordinate["squad"] != current_squad || !isnum(coordinate["x"]) || !isnum(coordinate["y"]) || !isnum(coordinate["z"]))
		return
	var/world_x = deobfuscate_x(coordinate["x"])
	var/world_y = deobfuscate_y(coordinate["y"])
	var/world_z = deobfuscate_z(coordinate["z"])
	if(GLOB.acquired_binocular_coordinates["[world_x],[world_y],[world_z]"])
		return locate(world_x, world_y, world_z)

/obj/structure/machinery/computer/overwatch/ui_data(mob/user)
	var/list/data = list()

	pack_radio_data(data)
	data["theme"] = ui_theme

	if(!current_squad)
		data["squad_list"] = list()
		for(var/datum/squad/current_squad in GLOB.RoleAuthority.squads)
			if(current_squad.active && !current_squad.overwatch_officer && current_squad.faction == faction && current_squad.name != "Root")
				data["squad_list"] += current_squad.name
		return data

	data["current_squad"] = current_squad.name

	data["primary_objective"] = current_squad.primary_objective
	data["secondary_objective"] = current_squad.secondary_objective

	data["marines"] = list()

	data = count_marines(data)

	data["z_hidden"] = z_hidden

	data["saved_coordinates"] = list()
	for(var/i in 1 to length(saved_coordinates))
		var/list/coordinate = saved_coordinates[i]
		data["saved_coordinates"] += list(list(
			"x" = coordinate["x"],
			"y" = coordinate["y"],
			"z" = coordinate["z"],
			"comment" = coordinate["comment"],
			"index" = i,
			"minimap_eligible" = !!get_verified_coordinate_turf(coordinate),
		))

	var/has_supply_pad = FALSE
	var/obj/structure/closet/crate/supply_crate
	if(current_squad.drop_pad)
		supply_crate = locate() in current_squad.drop_pad.loc
		has_supply_pad = TRUE
	data["can_launch_crates"] = has_supply_pad
	data["supply_disabled"] = serica_landed()
	data["has_crate_loaded"] = supply_crate
	data["can_launch_obs"] = current_orbital_cannon
	if(current_orbital_cannon)
		data["ob_disabled"] = serica_deploying()
		data["ob_cooldown"] = COOLDOWN_TIMELEFT(current_orbital_cannon, ob_firing_cooldown)
		data["ob_loaded"] = current_orbital_cannon.chambered_tray
		data["ob_safety"] = ob_cannon_safety

	data["supply_cooldown"] = COOLDOWN_TIMELEFT(current_squad, next_supplydrop)
	data["operator"] = operator.name

	return data


/obj/structure/machinery/computer/overwatch/groundside_operations/ui_data(mob/user)
	var/list/data = list()

	pack_radio_data(data)
	data["theme"] = ui_theme

	if(!current_squad)
		data["squad_list"] = list()
		for(var/datum/squad/current_squad in GLOB.RoleAuthority.squads)
			if(current_squad.active && !current_squad.overwatch_officer && current_squad.faction == faction && current_squad.name != "Root")
				data["squad_list"] += current_squad.name
		return data

	data["current_squad"] = current_squad.name

	for(var/datum/squad/index_squad in GLOB.RoleAuthority.squads)
		if(index_squad.active && index_squad.faction == faction && index_squad.name != "Root")
			var/list/squad_data = list(list(
				"name" = index_squad.name,
			"primary_objective" = index_squad.primary_objective,
			"secondary_objective" = index_squad.secondary_objective,
			"overwatch_officer" = index_squad.overwatch_officer,
			"ref" = REF(index_squad),
			))
			data["squad_data"] += squad_data

	data["z_hidden"] = z_hidden

	data["can_launch_obs"] = current_orbital_cannon
	if(current_orbital_cannon)
		data["ob_disabled"] = serica_deploying()
		data["ob_cooldown"] = COOLDOWN_TIMELEFT(current_orbital_cannon, ob_firing_cooldown)
		data["ob_loaded"] = current_orbital_cannon.chambered_tray
		data["ob_safety"] = ob_cannon_safety
		if(current_orbital_cannon.tray.warhead)
			data["ob_warhead"] = current_orbital_cannon.tray.warhead.warhead_kind
	if(GLOB.almayer_aa_cannon?.protecting_section)
		data["aa_targeting"] = GLOB.almayer_aa_cannon.protecting_section

	data["marines"] = list()
	data = count_marines(data, current_squad)

	if(operator)
		data["operator"] = operator.name

	var/obj/docking_port/mobile/marine_dropship/serica/ship = SSshuttle.landed_serica
	if(ship)
		data["primary_lz"] = ship.ramps_locked ? "RAMPS SEALED" : "SERICA RAMPS"
		data["evacuation_abort_time_left"] = allowed(user) ? ship.evacuation_abort_time_left() : 0
	else if(SSticker.mode.active_lz)
		data["primary_lz"] = SSticker.mode.active_lz
	data["alert_level"] = GLOB.security_level
	data["evac_status"] = SShijack.evac_status
	data["can_order_evacuation"] = SShijack.can_order_evacuation(user)
	data["hijack_plan"] = SShijack.hijack_plan
	data["sd_unlocked"] = SShijack.sd_unlocked
	data["hijack_started"] = SShijack.hijack_status >= HIJACK_OBJECTIVES_SHIP_INBOUND
	data["can_select_hijack_plan"] = allowed(user) && SShijack.can_select_hijack_plan()
	data["serica"] = istype(SSticker.mode, /datum/game_mode/colonialmarines/ground_assault)
	data["ground_assault"] = serica_deploying()
	data["evacuation_status"] = ship?.evacuation_status()
	data["withdrawal_available"] = SShijack.withdrawal_available
	data["withdrawal_end_time"] = SShijack.withdrawal_end_time
	data["can_start_withdrawal"] = allowed(user) && (ship ? ship.can_start_evacuation() : SShijack.can_start_withdrawal())
	data["world_time"] = world.time

	data["time_request"] = cooldown_request

	var/datum/squad/marine/echo/echo_squad = locate() in GLOB.RoleAuthority.squads
	data["echo_squad_active"] = echo_squad.active

	return data

/obj/structure/machinery/computer/overwatch/ui_state(mob/user)
	return GLOB.not_incapacitated_and_adjacent_strict_state

/obj/structure/machinery/computer/overwatch/ui_status(mob/user)

	if(inoperable())
		return UI_CLOSE

	if(!ishumansynth_strict(user) || (user.stat == DEAD))
		return UI_CLOSE

	if((user.stat == UNCONSCIOUS) || !allowed(user))
		return UI_DISABLED

	if(get_dist(src, user) <= tgui_interaction_distance)
		return UI_INTERACTIVE

	// if none of the above were true, something is very wrong
	return UI_CLOSE

/obj/structure/machinery/computer/overwatch/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/user = ui.user
	switch(action)
		if("pick_squad")
			if(current_squad)
				return
			var/datum/squad/selected_squad
			for(var/datum/squad/searching_squad in GLOB.RoleAuthority.squads)
				if(searching_squad.active && !searching_squad.overwatch_officer && searching_squad.faction == faction && searching_squad.name == params["squad"])
					selected_squad = searching_squad
					break

			if(!selected_squad)
				return

			if(selected_squad.assume_overwatch(user))
				current_squad = selected_squad
				operator = user
				if(current_squad.name == "Root")
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Welcome [operator.name], access credentials verified. All tactical functions initialized.")]")
				else
					current_squad.send_squad_message("Attention - Your squad has been selected for Overwatch. Check your Status pane for objectives.", displayed_icon = src)
					current_squad.send_squad_message("Your Overwatch officer is: [operator.name].", displayed_icon = src)
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Tactical data for squad '[current_squad]' loaded. All tactical functions initialized.")]")
				return TRUE

		if("logout")
			if(istype(src, /obj/structure/machinery/computer/overwatch/groundside_operations))
				for(var/datum/squad/resolve_root in GLOB.RoleAuthority.squads)
					if(resolve_root.name == "Root" && resolve_root.faction == faction)
						current_squad = resolve_root	// manually overrides the target squad to 'root', since goc's don't know how
						break
			if(current_squad?.release_overwatch())
				if(isSilicon(user))
					current_squad.send_squad_message("Attention. [operator.name] has released overwatch system control. Overwatch functions deactivated.", displayed_icon = src)
					to_chat(user, "[icon2html(src, user)] [SPAN_BOLDNOTICE("Overwatch system control override disengaged.")]")
				else
					var/mob/living/carbon/human/human_operator = operator
					var/obj/item/card/id/ID = human_operator.get_idcard()
					current_squad.send_squad_message("Attention. [ID ? "[ID.rank] ":""][operator ? "[operator.name]":"sysadmin"] is no longer your Overwatch officer. Overwatch functions deactivated.", displayed_icon = src)
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Overwatch systems deactivated. Goodbye, [ID ? "[ID.rank] ":""][operator ? "[operator.name]":"sysadmin"].")]")
			operator = null
			current_squad = null
			if(cam)
				for(var/datum/weakref/user_ref in concurrent_users)
					var/mob/concurrent = user_ref.resolve()
					if(!concurrent)
						continue
					stop_watching_camera(concurrent)
					concurrent.UnregisterSignal(cam, COMSIG_PARENT_QDELETING)
			cam = null
			if(camera_holder)
				disconnect_holder()
			camera_holder = null
			ui.close()
			return TRUE

		if("message")
			if(current_squad)
				var/input = sanitize_control_chars(tgui_input_text(user, "Please write a message to announce to the squad:", "Squad Message"))
				if(input)
					current_squad.transmit_alert("", input, "", "Squad Message:", user) //message, adds username
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Message '[input]' sent to all Marines of squad '[current_squad]'.")]")
					log_overwatch("[key_name(user)] sent '[input]' to squad [current_squad].")

		if("sl_message")
			if(current_squad)
				var/input = sanitize_control_chars(tgui_input_text(user, "Please write a message to announce to the squad leader - it cannot be garbled:", "SL Message"))
				if(input)
					current_squad.transmit_alert("", input, "", "Squad Leader Message:", user, only_leader=TRUE) //message, adds username, only to leader
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Message '[input]' sent to Squad Leader [current_squad.squad_leader] of squad '[current_squad]'.")]")
					log_overwatch("[key_name(user)] sent '[input]' to Squad Leader [current_squad.squad_leader] of squad [current_squad].")

		if("remind_primary")
			if(current_squad) //This is already checked, but ehh.
				if(current_squad.primary_objective)
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Reminding '[current_squad]' of primary objectives: [current_squad.primary_objective].")]")
					current_squad.remind_objective(primary=TRUE)

		if("remind_secondary")
			if(current_squad) //This is already checked, but ehh.
				if(current_squad.secondary_objective)
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Reminding '[current_squad]' of secondary objectives: [current_squad.secondary_objective].")]")
					current_squad.remind_objective(primary=FALSE)

		if("set_primary")
			var/input = sanitize_control_chars(tgui_input_text(user, "What will be the squad's primary objective?", "Primary Objective"))
			var/datum/squad/target_squad = current_squad
			if(params["target_squad_ref"])
				target_squad = locate(params["target_squad_ref"])
			if(target_squad && input)
				target_squad.transmit_objective(input, primary=TRUE)
				visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Primary objective of squad '[target_squad]' set to '[input]'.")]")
				log_overwatch("[key_name(user)] set [target_squad]'s primary objective to '[input]'.")
				return TRUE

		if("set_secondary")
			var/input = sanitize_control_chars(tgui_input_text(user, "What will be the squad's secondary objective?", "Secondary Objective"))
			var/datum/squad/target_squad = current_squad
			if(params["target_squad_ref"])
				target_squad = locate(params["target_squad_ref"])
			if(target_squad && input)
				target_squad.transmit_objective(input, primary=FALSE)
				visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Secondary objective of squad '[target_squad]' set to '[input]'.")]")
				log_overwatch("[key_name(user)] set [target_squad]'s secondary objective to '[input]'.")
				return TRUE

		if("replace_lead")
			if(!params["ref"])
				return
			change_lead(user, params["ref"])
			return TRUE

		if("insubordination")
			mark_insubordination()
			return TRUE

		if("transfer_marine")
			transfer_squad()
			return TRUE

		if("change_locations_ignored")
			switch(z_hidden)
				if(HIDE_NONE)
					z_hidden = HIDE_ALMAYER
					to_chat(user, "[icon2html(src, user)] [SPAN_NOTICE("Marines on the [MAIN_SHIP_NAME == MAP_SERICA ? "Serica" : "Almayer"] are now hidden.")]")
				if(HIDE_ALMAYER)
					z_hidden = HIDE_GROUND
					to_chat(user, "[icon2html(src, user)] [SPAN_NOTICE("Marines on the ground are now hidden.")]")
				else
					z_hidden = HIDE_NONE
					to_chat(user, "[icon2html(src, user)] [SPAN_NOTICE("No location is ignored anymore.")]")
			return TRUE

		if("tacmap_unpin")
			if(user in tacmap.interactees)
				tacmap.on_unset_interaction(user)
			else
				tacmap.close_popout_tacmaps(user)
				tacmap.show_tacmap(user)

		if("dropbomb")
			if(isnull(params["x"]) || isnull(params["y"]) || isnull(params["z"]))
				return
			x_bomb = text2num(params["x"])
			y_bomb = text2num(params["y"])
			z_bomb = text2num(params["z"])
			if(current_orbital_cannon.is_disabled || serica_deploying())
				to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("Orbital bombardment cannon disabled!")]")
			else if(!COOLDOWN_FINISHED(current_orbital_cannon, ob_firing_cooldown))
				to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("Orbital bombardment cannon not yet ready to fire again! Please wait [COOLDOWN_TIMELEFT(current_orbital_cannon, ob_firing_cooldown)/10] seconds.")]")
			else
				handle_bombard(user)

		if("dropsupply")
			if(isnull(params["x"]) || isnull(params["y"]) || isnull(params["z"]))
				return
			x_supply = text2num(params["x"])
			y_supply = text2num(params["y"])
			z_supply = text2num(params["z"])
			if(current_squad)
				if(!COOLDOWN_FINISHED(current_squad, next_supplydrop))
					to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("Supply drop not yet ready to launch again!")]")
				else
					handle_supplydrop(user)

		if("save_coordinates")
			if(isnull(params["x"]) || isnull(params["y"]) || isnull(params["z"]))
				return
			if(length(saved_coordinates) >= MAX_SAVED_COORDINATES)
				popleft(saved_coordinates)
			saved_coordinates += list(list("x" = text2num(params["x"]), "y" = text2num(params["y"]), "z" = text2num(params["z"]), "squad" = current_squad))
			SSminimaps.refresh_fire_support_warnings()
			return TRUE

		if("change_coordinate_comment")
			if(!params["index"] || !params["comment"])
				return
			var/index = text2num(params["index"])
			if(length(saved_coordinates) + 1 < index)
				return
			saved_coordinates[index]["comment"] = params["comment"]
			return TRUE

		if("watch_camera")
			if(isRemoteControlling(user))
				to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("Unable to override console camera viewer. Track with camera instead.")]")
				return
			if(!params["target_ref"])
				return
			if(!current_squad)
				return

			var/atom/target_ref = locate(params["target_ref"])
			var/obj/structure/machinery/camera/new_cam = null
			var/obj/item/new_holder = null
			var/atom/cam_target = null

			if(ishuman(target_ref)) // not strict since synths can be placed in OW squads
				var/mob/living/carbon/human/Human = target_ref
				cam_target = Human
				new_holder = Human.get_camera_holder()
				if(new_holder)
					new_cam = new_holder.get_camera()
			else if(istype(target_ref, /obj/structure/overwatch_camera_tripod))
				var/obj/structure/overwatch_camera_tripod/tripod_camera = target_ref
				if(tripod_camera.camera)
					new_cam = tripod_camera.camera
					cam_target = tripod_camera
			else
				to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("Invalid target.")]")
				return

			if(user.interactee != src) //if we multitasking
				user.set_interaction(src)
				if(cam == new_cam) //if we switch to a console that is already watching this cam
					return
			if(!new_cam || !new_cam.can_use())
				to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("Searching for camera. No camera found for this target!")]")
			else if(cam && cam == new_cam)//click the camera you're watching a second time to stop watching.
				visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Stopping camera view.")]")
				for(var/datum/weakref/user_ref in concurrent_users)
					var/mob/concurrent = user_ref.resolve()
					if(!concurrent)
						continue
					stop_watching_camera(concurrent)
					concurrent.UnregisterSignal(cam, COMSIG_PARENT_QDELETING)
				disconnect_holder()
				cam = null
			else if(user.client.view != GLOB.world_view_size)
				to_chat(user, SPAN_WARNING("You're too busy peering through binoculars."))
			else
				for(var/datum/weakref/user_ref in concurrent_users)
					var/mob/concurrent = user_ref.resolve()
					if(!concurrent)
						continue
					if(cam)
						concurrent.UnregisterSignal(cam, COMSIG_PARENT_QDELETING)
					start_watching_camera(concurrent, new_cam)
					if(cam_target)
						set_onscreen_text(concurrent, cam_target)
					concurrent.RegisterSignal(new_cam, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/mob, reset_observer_view_on_deletion))
				if(camera_holder)
					disconnect_holder()
				cam = new_cam
				if(new_holder)
					if(istype(get_area(new_holder), /area/shuttle))
						var/atom/movable/screen/plane_master/roof_dropship/roof_plane = user.hud_used?.plane_masters["[DROPSHIP_ROOF_PLANE]"]
						roof_plane?.Hide()
					connect_holder(new_holder)

		if("change_operator")
			if(operator != user)
				if(operator && isSilicon(operator))
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("AI override in progress. Access denied.")]")
					return
				if(istype(src, /obj/structure/machinery/computer/overwatch/groundside_operations))
					for(var/datum/squad/resolve_root in GLOB.RoleAuthority.squads)
						if(resolve_root.name == "Root" && resolve_root.faction == faction)
							current_squad = resolve_root	// manually overrides the target squad to 'root', since goc's don't know how
							break
				if(!current_squad || current_squad.assume_overwatch(user))
					operator = user
				if(isSilicon(user))
					to_chat(user, "[icon2html(src, user)] [SPAN_BOLDNOTICE("Overwatch system AI override protocol successful.")]")
					current_squad?.send_squad_message("Attention. [operator.name] has engaged overwatch system control override.", displayed_icon = src)
				else
					var/mob/living/carbon/human/human = operator
					var/obj/item/card/id/ID = human.get_idcard()
					visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Basic overwatch systems initialized. Welcome, [ID ? "[ID.rank] ":""][operator.name]. Please select a squad.")]")
					current_squad?.send_squad_message("Attention. Your Overwatch officer is now [ID ? "[ID.rank] ":""][operator.name].", displayed_icon = src)
				return TRUE

		// groundside ops functions

		if("red_alert")
			set_security_level(SEC_LEVEL_RED)

		if("change_sec_level")
			var/list/alert_list = list(num2seclevel(SEC_LEVEL_GREEN), num2seclevel(SEC_LEVEL_BLUE))
			switch(GLOB.security_level)
				if(SEC_LEVEL_GREEN)
					alert_list -= num2seclevel(SEC_LEVEL_GREEN)
				if(SEC_LEVEL_BLUE)
					alert_list -= num2seclevel(SEC_LEVEL_BLUE)
				if(SEC_LEVEL_DELTA)
					return

			var/level_selected = tgui_input_list(user, "What alert would you like to set it as?", "Alert Level", alert_list)
			if(!level_selected)
				return

			set_security_level(seclevel2num(level_selected), log = ARES_LOG_NONE)
			log_game("[key_name(user)] has changed the security level to [get_security_level()].")
			message_admins("[key_name_admin(user)] has changed the security level to [get_security_level()].")
			log_ares_security("Manual Security Update", "Changed the security level to [get_security_level()].", user)

		if("gather_index_squad_data")
			var/squad = params["squad"]
			if(!squad)
				return
			if(squad == "root" && show_command_squad)
				for(var/datum/squad/resolve_root in GLOB.RoleAuthority.squads)
					if(resolve_root.name == "Root" && resolve_root.faction == faction)
						current_squad = resolve_root	// manually overrides the target squad to 'root', since goc's don't know how
			else
				current_squad = locate(params["squad"])

		if("announce")
			var/mob/living/carbon/human/human_user = user	// does not use operator, in case they are not operating, and cannot be operated by another operator, on behalf of the operator
			var/obj/item/card/id/idcard = human_user.get_active_hand()
			var/bio_fail = FALSE
			var/announcement_type = params["announcement_type"]
			if(!istype(idcard))
				idcard = human_user.get_idcard()
			if(!idcard)
				bio_fail = TRUE
			else if(!idcard.check_biometrics(human_user))
				bio_fail = TRUE
			if(bio_fail)
				to_chat(human_user, SPAN_WARNING("Biometrics failure! You require an authenticated ID card to perform this action!"))
				return FALSE

			if(user.client.prefs.muted & MUTE_IC)
				to_chat(user, SPAN_DANGER("You cannot send Announcements (muted)."))
				return

			if((!COOLDOWN_FINISHED(src, cooldown_message) && announcement_type == "groundside") || (!COOLDOWN_FINISHED(src, cooldown_shipside_message) && announcement_type == "shipside"))
				to_chat(user, SPAN_WARNING("Please allow at least [COOLDOWN_COMM_MESSAGE*0.1] second\s to pass between announcements."))
				return FALSE
			if(announcement_faction != FACTION_MARINE && user.faction != announcement_faction)
				to_chat(user, SPAN_WARNING("Access denied."))
				return
			var/input = stripped_multiline_input(user, "Please write a message to announce to the station crew.", "Priority Announcement", "")
			if(!input || !(user in dview(1, src)))
				return FALSE

			var/signed = null
			if(ishuman(user))
				var/mob/living/carbon/human/human = user
				var/obj/item/card/id/id = human.get_idcard()
				if(id)
					var/paygrade = get_paygrades(id.paygrade, FALSE, human.gender)
					signed = "[paygrade] [id.registered_name]"

				if(announcement_type == "shipside")
					shipwide_ai_announcement(input, COMMAND_SHIP_ANNOUNCE, signature = signed)
					message_admins("[key_name(user)] has made a shipwide announcement.")
					log_announcement("[key_name(user)] has announced the following to the ship: [input]")
					COOLDOWN_START(src, cooldown_shipside_message, COOLDOWN_COMM_MESSAGE)
				else
					marine_announcement(input, announcement_title, faction_to_display = announcement_faction, add_PMCs = add_pmcs, signature = signed)
					message_admins("[key_name(user)] has made a command announcement.")
					log_announcement("[key_name(user)] has announced the following: [input]")
					COOLDOWN_START(src, cooldown_message, COOLDOWN_COMM_MESSAGE)

		if("selectlz")
			SSticker.mode.pick_a_lz(user)

		if("messageUSCM")
			if(!COOLDOWN_FINISHED(src, cooldown_central))
				to_chat(user, SPAN_WARNING("Arrays are re-cycling. Please stand by."))
				return FALSE
			var/input = stripped_input(user, "Please choose a message to transmit to USCM. Please be aware that this process is very expensive, and abuse will lead to termination. Transmission does not guarantee a response. There is a small delay before you may send another message. Be clear and concise.", "To abort, send an empty message.", "")
			if(!input || !(user in dview(1, src)) || !COOLDOWN_FINISHED(src, cooldown_central))
				return FALSE

			high_command_announce(input, user)
			to_chat(user, SPAN_NOTICE("Message transmitted."))
			log_announcement("[key_name(user)] has made an USCM announcement: [input]")
			COOLDOWN_START(src, cooldown_central, COOLDOWN_COMM_CENTRAL)

		if("award")
			open_medal_panel(user, src)

		if("activate_echo")
			var/mob/living/carbon/human/human_user = user
			var/obj/item/card/id/idcard = human_user.get_active_hand()
			var/bio_fail = FALSE
			if(!istype(idcard))
				idcard = human_user.get_idcard()
			if(!idcard)
				bio_fail = TRUE
			else if(!idcard.check_biometrics(human_user))
				bio_fail = TRUE
			if(bio_fail)
				to_chat(human_user, SPAN_WARNING("Biometrics failure! You require an authenticated ID card to perform this action!"))
				return FALSE

			var/reason = strip_html(input(user, "What is the purpose of Echo Squad?", "Activation Reason"))
			if(!reason)
				return
			if(alert(user, "Confirm activation of Echo Squad for [reason]", "Confirm Activation", "Yes", "No") != "Yes") return
			var/datum/squad/marine/echo/echo_squad = locate() in GLOB.RoleAuthority.squads
			if(!echo_squad)
				visible_message(SPAN_BOLDNOTICE("ERROR: Unable to locate Echo Squad database."))
				return
			echo_squad.engage_squad(TRUE)
			message_admins("[key_name(user)] activated Echo Squad for '[reason]'.")

		if("distress")
			if(!SSticker.mode || SSshuttle.landed_serica)
				return FALSE

			if(SShijack.in_ftl)
				to_chat(user, SPAN_WARNING("The ship's hyperdrive is currently active - a beacon cannot be launched."))
				return FALSE

			if(SShijack.crashed || SShijack.hijack_status == HIJACK_OBJECTIVES_GROUND_CRASH)
				to_chat(user, SPAN_WARNING("The ship's systems are unresponsive - a beacon cannot be launched."))
				return FALSE

			if(GLOB.security_level == SEC_LEVEL_DELTA)
				to_chat(user, SPAN_WARNING("The ship is already undergoing self destruct procedures!"))
				return FALSE

			for(var/client/C in GLOB.admins)
				if((R_ADMIN|R_MOD) & C.admin_holder.rights)
					playsound_client(C,'sound/effects/sos-morse-code.ogg',10)
			SSticker.mode.request_ert(user)
			to_chat(user, SPAN_NOTICE("A distress beacon request has been sent to USCM Central Command."))
			COOLDOWN_START(src, cooldown_request, COOLDOWN_COMM_REQUEST)
			return TRUE

		if("evacuation_start")
			if(!SShijack.can_order_evacuation(user))
				return FALSE
			if(GLOB.security_level < SEC_LEVEL_RED)
				to_chat(user, SPAN_WARNING("The ship must be under red alert in order to enact evacuation procedures."))
				return FALSE

			if(SShijack.evac_admin_denied)
				to_chat(user, SPAN_WARNING("The USCM has placed a lock on deploying the evacuation pods."))
				return FALSE

			if(!SShijack.initiate_evacuation())
				to_chat(user, SPAN_WARNING("You are unable to initiate an evacuation procedure right now!"))
				return FALSE

			log_game("[key_name(user)] has called for an emergency evacuation.")
			message_admins("[key_name_admin(user)] has called for an emergency evacuation.")
			log_ares_security("Initiate Evacuation", "Called for an emergency evacuation.", user)

		if("evacuation_cancel")
			if(!SShijack.can_order_evacuation(user))
				return FALSE
			var/mob/living/carbon/human/human_user = user
			var/obj/item/card/id/idcard = human_user.get_active_hand()
			var/bio_fail = FALSE
			if(!istype(idcard))
				idcard = human_user.get_idcard()
			if(!istype(idcard))
				bio_fail = TRUE
			else if(!idcard.check_biometrics(human_user))
				bio_fail = TRUE
			if(bio_fail)
				to_chat(human_user, SPAN_WARNING("Biometrics failure! You require an authenticated ID card to perform this action!"))
				return FALSE

			if(!SShijack.cancel_evacuation())
				to_chat(user, SPAN_WARNING("You are unable to cancel the evacuation right now!"))
				return FALSE

			log_game("[key_name(user)] has canceled the emergency evacuation.")
			message_admins("[key_name_admin(user)] has canceled the emergency evacuation.")
			log_ares_security("Cancel Evacuation", "Cancelled the emergency evacuation.", user)

		if("general_quarters")
			var/datum/ares_datacore/datacore = GLOB.ares_datacore
			if(GLOB.security_level < SEC_LEVEL_RED)
				log_game("[key_name(user)] set red alert via the groundside operations console.")
				message_admins("[key_name_admin(user)] set red alert via the groundside operations console.")
				log_ares_security("Manual Security Update", "Changed the security level to red.", user)
				set_security_level(SEC_LEVEL_RED, no_sound = TRUE, announce = FALSE)
			if(!COOLDOWN_FINISHED(datacore, ares_quarters_cooldown))
				to_chat(user, SPAN_WARNING("It has not been long enough since the last General Quarters call!"))
				playsound(src, 'sound/machines/buzz-two.ogg', 15, 1)
				return FALSE
			COOLDOWN_START(datacore, ares_quarters_cooldown, 10 MINUTES)
			shipwide_ai_announcement("ATTENTION! GENERAL QUARTERS. ALL HANDS, MAN YOUR BATTLESTATIONS.", MAIN_AI_SYSTEM, 'sound/effects/GQfullcall.ogg')
			log_game("[key_name(user)] has called for general quarters via the groundside operations console.")
			message_admins("[key_name_admin(user)] has called for general quarters via the groundside operations console.")
			log_ares_security("General Quarters", "Called for general quarters via the groundside operations console.", user)
			. = TRUE

/obj/structure/machinery/computer/overwatch/groundside_operations/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("withdrawal_start")
			if(!allowed(ui.user))
				return FALSE
			if(serica_deploying())
				return SSshuttle.landed_serica?.start_evacuation(ui.user)
			return SShijack.start_withdrawal()

		if("withdrawal_abort")
			if(!allowed(ui.user))
				return FALSE
			return SSshuttle.landed_serica?.abort_evacuation(ui.user)

		if("hijack_plan")
			if(!allowed(ui.user))
				return FALSE
			return SShijack.select_hijack_plan(params["plan"])

/obj/structure/machinery/computer/overwatch/proc/transfer_talk(obj/item/camera, mob/living/sourcemob, message, verb = "says", datum/language/language, italics = FALSE, show_message_above_tv = FALSE)
	SIGNAL_HANDLER
	if(inoperable())
		return
	var/target_zs = SSradio.get_available_tcomm_zs(freq)
	if(!(z == sourcemob.z) && !((z in target_zs) && (sourcemob.z in target_zs)))
		return
	if(show_message_above_tv)
		langchat_speech(message, get_mobs_in_view(7, src), language, sourcemob.langchat_color, FALSE, LANGCHAT_FAST_POP, list(sourcemob.langchat_styles))
	for(var/datum/weakref/user_ref in concurrent_users)
		var/mob/user = user_ref.resolve()
		if(user?.client?.prefs && !user.client.prefs.lang_chat_disabled && !user.ear_deaf && user.say_understands(sourcemob, language))
			sourcemob.langchat_display_image(user)

/obj/structure/machinery/computer/overwatch/proc/transfer_emote(obj/item/camera, mob/living/sourcemob, emote, audible = FALSE, show_message_above_tv = FALSE)
	SIGNAL_HANDLER
	if(inoperable())
		return
	var/target_zs = SSradio.get_available_tcomm_zs(freq)
	if(audible && !(z == sourcemob.z) && !((z in target_zs) && (sourcemob.z in target_zs)))
		return
	if(show_message_above_tv)
		langchat_speech(emote, get_mobs_in_view(7, src), skip_language_check = TRUE, animation_style = LANGCHAT_FAST_POP, additional_styles = list("emote"))
	for(var/datum/weakref/user_ref in concurrent_users)
		var/mob/user = user_ref.resolve()
		if(user?.client?.prefs && (user.client.prefs.toggles_langchat & LANGCHAT_SEE_EMOTES) && (!audible || !user.ear_deaf))
			sourcemob.langchat_display_image(user)

/obj/structure/machinery/computer/overwatch/proc/change_lead(mob/user, sl_ref)
	if(!user)
		return

	if(!current_squad)
		return

	var/mob/living/carbon/human/selected_sl = locate(sl_ref) in current_squad.marines_list
	if(!selected_sl)
		return
	if(!istype(selected_sl))
		return

	if(!istype(selected_sl) || !selected_sl.mind || selected_sl.stat == DEAD) //marines_list replaces mob refs of gibbed marines with just a name string
		to_chat(user, "[icon2html(src, usr)] [SPAN_WARNING("[selected_sl] is KIA!")]")
		return
	if(selected_sl == current_squad.squad_leader)
		to_chat(user, "[icon2html(src, usr)] [SPAN_WARNING("[selected_sl] is already the Squad Leader!")]")
		return
	if(jobban_isbanned(selected_sl, JOB_SQUAD_LEADER))
		to_chat(user, "[icon2html(src, usr)] [SPAN_WARNING("[selected_sl] is unfit to lead!")]")
		return
	if(current_squad.squad_leader)
		current_squad.send_message("Attention: [current_squad.squad_leader] is [current_squad.squad_leader.stat == DEAD ? "stepping down" : "demoted"]. A new Squad Leader has been set: [selected_sl.real_name].")
		visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Squad Leader [current_squad.squad_leader] of squad '[current_squad]' has been [current_squad.squad_leader.stat == DEAD ? "replaced" : "demoted and replaced"] by [selected_sl.real_name]! Logging to enlistment files.")]")
		var/old_lead = current_squad.squad_leader
		current_squad.demote_squad_leader(current_squad.squad_leader.stat != DEAD)
		SStracking.start_tracking(current_squad.tracking_id, old_lead)
	else
		current_squad.send_message("Attention: A new Squad Leader has been set: [selected_sl.real_name].")
		visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("[selected_sl.real_name] is the new Squad Leader of squad '[current_squad]'! Logging to enlistment file.")]")

	to_chat(selected_sl, "[icon2html(src, selected_sl)] <font size='3' color='blue'><B>Overwatch: You've been promoted to \'[selected_sl.job == JOB_SQUAD_LEADER ? "SQUAD LEADER" : "ACTING SQUAD LEADER"]\' for [current_squad.name]. Your headset has access to the command channel ([command_channel_key]).</B></font>")
	to_chat(user, "[icon2html(src, usr)] [selected_sl.real_name] is [current_squad]'s new leader!")

	if(selected_sl.assigned_fireteam)
		if(selected_sl == current_squad.fireteam_leaders[selected_sl.assigned_fireteam])
			current_squad.unassign_ft_leader(selected_sl.assigned_fireteam, TRUE, FALSE)
		current_squad.unassign_fireteam(selected_sl, FALSE)

	current_squad.squad_leader = selected_sl
	current_squad.update_squad_leader()
	current_squad.update_free_mar()

	SStracking.set_leader(current_squad.tracking_id, selected_sl)
	SStracking.start_tracking("marine_sl", selected_sl)

	if(selected_sl.job == JOB_SQUAD_LEADER)//a real SL
		selected_sl.comm_title = "SL"
	else //an acting SL
		selected_sl.comm_title = "aSL"
	ADD_TRAIT(selected_sl, TRAIT_ACTING_LEAD, TRAIT_SOURCE_SQUAD_LEADER)

	var/obj/item/device/radio/headset/sl_headset = selected_sl.get_type_in_ears(/obj/item/device/radio/headset/almayer)
	switch(faction)
		if (FACTION_UPP)
			sl_headset = selected_sl.get_type_in_ears(/obj/item/device/radio/headset/distress/UPP)

	if(sl_headset)
		switch(faction)
			if (FACTION_UPP)
				sl_headset.keys += new /obj/item/device/encryptionkey/upp/command/acting(sl_headset)
			else
				sl_headset.keys += new /obj/item/device/encryptionkey/squadlead/acting(sl_headset)
		sl_headset.recalculateChannels()
	var/obj/item/card/id/card = selected_sl.get_idcard()
	if(card)
		switch(faction)
			if (FACTION_MARINE)
				card.access += ACCESS_MARINE_LEADER
	selected_sl.hud_set_squad()
	selected_sl.update_inv_head() //updating marine helmet leader overlays
	selected_sl.update_inv_wear_suit()

	var/obj/item/device/radio/headset/earpiece = selected_sl.get_type_in_ears(/obj/item/device/radio/headset)
	if(earpiece)
		earpiece.locate_setting = TRACKER_LZ

/obj/structure/machinery/computer/overwatch/check_eye(mob/user)
	if(user.is_mob_incapacitated(TRUE) || ui_status(user) == UI_CLOSE || user.blinded) //user can't see - not sure why canmove is here.
		user.unset_interaction()
	else if(!cam || !cam.can_use()) //camera doesn't work, is no longer selected or is gone
		for(var/datum/weakref/user_ref in concurrent_users)
			var/mob/concurrent = user_ref.resolve()
			if(!concurrent)
				continue
			if(cam)
				concurrent.UnregisterSignal(cam, COMSIG_PARENT_QDELETING)
			stop_watching_camera(concurrent)
		if(camera_holder)
			disconnect_holder()
		cam = null

/obj/structure/machinery/computer/overwatch/on_set_interaction(mob/user)
	if(user.interactee != src)
		user.unset_interaction()
	..()
	if(!isRemoteControlling(user))
		concurrent_users += WEAKREF(user)
		if(cam)
			if(user.client.view != GLOB.world_view_size)
				to_chat(user, SPAN_WARNING("You're too busy peering through binoculars."))
				return
			start_watching_camera(user, cam)
			set_onscreen_text(user, camera_holder.loc)
			user.RegisterSignal(cam, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/mob, reset_observer_view_on_deletion))

/obj/structure/machinery/computer/overwatch/on_unset_interaction(mob/user)
	..()
	if(!isRemoteControlling(user) && concurrent_users)
		if(cam)
			user.UnregisterSignal(cam, COMSIG_PARENT_QDELETING)
		stop_watching_camera(user)
		concurrent_users -= WEAKREF(user)

/obj/structure/machinery/computer/overwatch/ui_close(mob/user)
	..()
	if(user.interactee == src)
		user.unset_interaction()
	if(tacmap) // It could be destroyed now
		tacmap.on_unset_interaction(user)
		tacmap.close_popout_tacmaps(user)
	if(!istype(get_area(src), /area/shuttle))
		var/atom/movable/screen/plane_master/roof_dropship/roof_plane = user.hud_used?.plane_masters["[DROPSHIP_ROOF_PLANE]"]
		roof_plane?.Show()

/// checks if the human has an overwatch camera at all
/obj/structure/machinery/computer/overwatch/proc/marine_has_camera(mob/living/carbon/human/marine)
	if(istype(marine.head, /obj/item/clothing/head/helmet/marine))
		return TRUE
	if(istype(marine.wear_l_ear, /obj/item/device/overwatch_camera) || istype(marine.wear_r_ear, /obj/item/device/overwatch_camera))
		return TRUE
	if(istype(marine.glasses, /obj/item/clothing/glasses/night/m56_goggles))
		return TRUE
	return FALSE
/// returns the overwatch camera the human is wearing
/obj/item/proc/get_camera()
	return null

/obj/item/clothing/head/helmet/marine/get_camera()
	return camera

/obj/item/device/overwatch_camera/get_camera()
	return camera

/obj/item/clothing/glasses/night/m56_goggles/get_camera()
	return camera

///returns camera holder
/mob/living/carbon/human/proc/get_camera_holder()
	if(istype(head, /obj/item/clothing/head/helmet/marine))
		var/obj/item/clothing/head/helmet/marine/helm = head
		return helm
	var/obj/item/clothing/glasses/night/m56_goggles/goggles
	if(istype(glasses, /obj/item/clothing/glasses/night/m56_goggles))
		goggles = glasses
		return goggles
	var/obj/item/device/overwatch_camera/cam_gear
	if(istype(wear_l_ear, /obj/item/device/overwatch_camera))
		cam_gear = wear_l_ear
		return cam_gear
	if(istype(wear_r_ear, /obj/item/device/overwatch_camera))
		cam_gear = wear_r_ear
		return cam_gear

// Alerts all groundside marines about the incoming OB
/obj/structure/machinery/computer/overwatch/proc/alert_ob(turf/target)
	var/area/ob_area = get_area(target)
	if(!ob_area)
		return
	var/ob_type = current_orbital_cannon.tray.warhead ? current_orbital_cannon.tray.warhead.warhead_kind : "UNKNOWN"

	for(var/datum/squad/S in GLOB.RoleAuthority.squads)
		if(!S.active)
			continue
		for(var/mob/living/carbon/human/M in S.marines_list)
			if(!is_ground_level(M.z))
				continue
			if(M.stat != CONSCIOUS || !M.client)
				continue
			playsound_client(M.client, 'sound/effects/ob_alert.ogg', M)
			to_chat(M, SPAN_HIGHDANGER("Orbital bombardment launch command detected!"))
			to_chat(M, SPAN_DANGER("Launch command informs [ob_type] warhead. Estimated impact area: [ob_area.name]"))


/obj/structure/machinery/computer/overwatch/proc/mark_insubordination()
	if(!usr)
		return
	if(!current_squad)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("No squad selected!")]")
		return
	var/mob/living/carbon/human/wanted_marine = tgui_input_list(usr, "Report a marine for insubordination", "Mark for Insubordination", current_squad.marines_list)
	if(!wanted_marine)
		return
	if(!istype(wanted_marine))//gibbed/deleted, all we have is a name.
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("[wanted_marine] is missing in action.")]")
		return

	var/marine_ref = WEAKREF(wanted_marine)
	for(var/datum/data/record/E in GLOB.data_core.general)
		if(E.fields["ref"] == marine_ref)
			for(var/datum/data/record/R in GLOB.data_core.security)
				if(R.fields["id"] == E.fields["id"])
					if(!findtext(R.fields["ma_crim"],"Insubordination."))
						R.fields["criminal"] = "*Arrest*"
						if(R.fields["ma_crim"] == "None")
							R.fields["ma_crim"] = "Insubordination."
						else
							R.fields["ma_crim"] += "Insubordination."

						var/insub = "[icon2html(src, usr)] [SPAN_BOLDNOTICE("[wanted_marine] has been reported for insubordination. Logging to enlistment file.")]"
						if(isRemoteControlling(usr))
							usr << insub
						else
							visible_message(insub)
						to_chat(wanted_marine, "[icon2html(src, wanted_marine)] <font size='3' color='blue'><B>Overwatch:</b> You've been reported for insubordination by your overwatch officer.</font>")
						wanted_marine.sec_hud_set_security_status()
					return

/obj/structure/machinery/computer/overwatch/proc/transfer_squad()
	if(!usr)
		return
	if(!current_squad)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("No squad selected!")]")
		return
	var/datum/squad/S = current_squad
	var/mob/living/carbon/human/transfer_marine = tgui_input_list(usr, "Choose marine to transfer", "Transfer Marine", current_squad.marines_list)
	if(!transfer_marine || S != current_squad) //don't change overwatched squad, idiot.
		return

	if(!istype(transfer_marine) || !transfer_marine.mind || transfer_marine.stat == DEAD) //gibbed, decapitated, dead
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("[transfer_marine] is unable to be transferred!")]")
		return

	var/obj/item/card/id/card = transfer_marine.get_idcard()
	if(!card)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("Transfer aborted. [transfer_marine] isn't wearing an ID.")]")
		return

	var/list/available_squads = list()
	for(var/datum/squad/squad as anything in GLOB.RoleAuthority.squads)
		if(squad.active && !squad.locked && squad.faction == faction && squad.name != "Root")
			available_squads += squad

	var/datum/squad/new_squad = tgui_input_list(usr, "Choose the marine's new squad", "Squad Selection", available_squads)
	if(!new_squad || S != current_squad)
		return

	if(!istype(transfer_marine) || !transfer_marine.mind || transfer_marine.stat == DEAD)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("[transfer_marine] is KIA.")]")
		return

	card = transfer_marine.get_idcard()
	if(!card)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("Transfer aborted. [transfer_marine] isn't wearing an ID.")]")
		return

	var/datum/squad/old_squad = transfer_marine.assigned_squad
	if(new_squad == old_squad)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("[transfer_marine] is already in [new_squad]!")]")
		return

	if(GLOB.RoleAuthority.check_squad_capacity(transfer_marine, new_squad))
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("Transfer aborted. [new_squad] can't have another [transfer_marine.job].")]")
		return

	. = transfer_marine_to_squad(transfer_marine, new_squad, old_squad, card)
	if(.)
		visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("[transfer_marine] has been transferred from squad '[old_squad]' to squad '[new_squad]'. Logging to enlistment file.")]")
		to_chat(transfer_marine, "[icon2html(src, transfer_marine)] <font size='3' color='blue'><B>\[Overwatch\]:</b> You've been transferred to [new_squad]!</font>")
	else
		visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("[transfer_marine] transfer from squad '[old_squad]' to squad '[new_squad]' unsuccessful.")]")

/obj/structure/machinery/computer/overwatch/proc/handle_bombard(mob/user)
	if(!user)
		return

	if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/disable_ob) || ob_cannon_safety)
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("A remote lock has been placed on the orbital cannon.")]")
		return

	if(busy_lockout)
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The [name] is busy processing another action!")]")
		return

	if(!current_squad)
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("No squad selected!")]")
		return

	if(!current_orbital_cannon.chambered_tray)
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The orbital cannon has no ammo chambered.")]")
		return

	if(current_orbital_cannon.action_queued)
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The orbital cannon is busy processing another bombardment!")]")
		return

	var/x_coord = deobfuscate_x(x_bomb)
	var/y_coord = deobfuscate_y(y_bomb)
	var/z_coord = deobfuscate_z(z_bomb)

	if(!is_ground_level(z_coord))
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The target zone appears to be out of bounds. Please check coordinates.")]")
		return

	var/turf/targetted_turf = locate(x_coord, y_coord, z_coord)

	if(isnull(targetted_turf) || is_type_in_list(targetted_turf, invalid_turfs))
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The target zone appears to be out of bounds. Please check coordinates.")]")
		return

	if(protected_by_pylon(TURF_PROTECTION_OB, targetted_turf))
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The target zone has strong biological protection. The orbital strike cannot reach here.")]")
		return

	var/area/targetted_area = get_area(targetted_turf)

	if(istype(targetted_area) && CEILING_IS_PROTECTED(targetted_area.ceiling, CEILING_DEEP_UNDERGROUND))
		to_chat(user, "[icon2html(src, user)] [SPAN_WARNING("The target zone is deep underground. The orbital strike cannot reach here.")]")
		return

	//All set, let's do this.
	busy_lockout = TRUE
	current_orbital_cannon.action_queued = TRUE
	visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Orbital bombardment request for squad '[current_squad]' accepted. Orbital cannons are now calibrating.")]")
	playsound(targetted_turf,'sound/effects/alert.ogg', 25, 1)  //Placeholder
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/structure/machinery/computer/overwatch, alert_ob), targetted_turf), 2 SECONDS)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/structure/machinery/computer/overwatch, begin_fire)), 6 SECONDS)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/obj/structure/machinery/computer/overwatch, fire_bombard), user, targetted_turf), 6 SECONDS + 6)

/obj/structure/machinery/computer/overwatch/proc/begin_fire()
	for(var/mob/living/carbon/human in GLOB.alive_mob_list)
		if(is_mainship_level(human.z) && !human.stat) //USS Almayer decks.
			to_chat(human, SPAN_WARNING("The deck of the [MAIN_SHIP_NAME] shudders as the orbital cannons open fire on the colony."))
			if(human.client)
				shake_camera(human, 10, 1)
	visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("Orbital bombardment for squad '[current_squad]' has fired! Impact imminent!")]")
	current_squad.send_message("WARNING! Ballistic trans-atmospheric launch detected! Get outside of Danger Close!")

/obj/structure/machinery/computer/overwatch/proc/fire_bombard(mob/user,turf/targetted_turf)
	if(!targetted_turf)
		return

	var/ob_name = lowertext(current_orbital_cannon.tray.warhead.name)
	var/mutable_appearance/warhead_appearance = mutable_appearance(current_orbital_cannon.tray.warhead.icon, current_orbital_cannon.tray.warhead.icon_state)
	notify_ghosts(header = "Bombardment Inbound", message = "\A [ob_name] targeting [get_area(targetted_turf)] has been fired!", source = targetted_turf, alert_overlay = warhead_appearance, extra_large = TRUE)

	SScmtv.spectate_event("Orbital Bombardment", targetted_turf, 40 SECONDS, zoom_out = TRUE)

	/// Project ARES interface log.
	log_ares_bombardment(user.name, ob_name, "Bombardment fired at X:[obfuscate_x(targetted_turf.x)], Y:[obfuscate_y(targetted_turf.y)], Z:[obfuscate_z(targetted_turf.z)] in [get_area(targetted_turf)]")

	if(istype(targetted_turf))
		current_orbital_cannon.fire_ob_cannon(targetted_turf, user, current_squad)
		user.count_niche_stat(STATISTICS_NICHE_OB)
	busy_lockout = FALSE
	current_orbital_cannon.action_queued = FALSE

/obj/structure/machinery/computer/overwatch/proc/handle_supplydrop(mob/user)
	SHOULD_NOT_SLEEP(TRUE)
	if(!user)
		return

	if(serica_landed())
		to_chat(user, SPAN_WARNING("Supply pod launchers offline. Estimated time to impact is zero seconds."))
		return

	if(busy_lockout)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("The [name] is busy processing another action!")]")
		return

	var/obj/structure/closet/crate/crate = locate() in current_squad.drop_pad.loc //This thing should ALWAYS exist.
	if(!istype(crate))
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("No crate was detected on the drop pad. Get Requisitions on the line!")]")
		return

	var/x_coord = deobfuscate_x(x_supply)
	var/y_coord = deobfuscate_y(y_supply)
	var/z_coord = deobfuscate_z(z_supply)

	if(!is_ground_level(z_coord))
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("The target zone appears to be out of bounds. Please check coordinates.")]")
		return

	var/turf/targetted_turf = locate(x_coord, y_coord, z_coord)
	if(!targetted_turf)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("Error, invalid coordinates.")]")
		return

	var/area/A = get_area(targetted_turf)
	if(A && CEILING_IS_PROTECTED(A.ceiling, CEILING_PROTECTION_TIER_2))
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("The landing zone is underground. The supply drop cannot reach here.")]")
		return

	if(is_type_in_list(targetted_turf, invalid_turfs) || targetted_turf.density)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("The landing zone appears to be obstructed or out of bounds. Package would be lost on drop.")]")
		return

	if(crate.opened)
		to_chat(usr, "[icon2html(src, usr)] [SPAN_WARNING("The crate is not secure on the drop pad. Get Requisitions to close the crate!")]")
		return

	busy_lockout = TRUE
	crate.visible_message(SPAN_WARNING("\The [crate] loads into a launch tube. Stand clear!"))
	SEND_SIGNAL(crate, COMSIG_STRUCTURE_CRATE_SQUAD_LAUNCHED, current_squad)
	COOLDOWN_START(current_squad, next_supplydrop, 500 SECONDS)
	user.count_niche_stat(STATISTICS_NICHE_CRATES)

	playsound(crate.loc,'sound/effects/bamf.ogg', 50, 1)  //Ehh
	var/obj/structure/droppod/supply/pod = new(null, crate)
	pod.launch(targetted_turf)
	log_ares_requisition("Supply Drop", "Launch [crate.name] to X:[obfuscate_x(targetted_turf.x)], Y:[obfuscate_y(targetted_turf.y)], Z:[obfuscate_z(targetted_turf.z)].", usr.real_name)
	log_game("[key_name(usr)] launched supply drop '[crate.name]' to X[x_coord], Y[y_coord].")
	visible_message("[icon2html(src, viewers(src))] [SPAN_BOLDNOTICE("'[crate.name]' supply drop launched! Another launch will be available in five minutes.")]")
	busy_lockout = FALSE

/obj/structure/machinery/computer/overwatch/proc/start_watching_camera(mob/watcher, atom/target)
	watcher.reset_view(target)

	var/atom/movable/plane_master_controller/non_master/plane_controller = watcher.hud_used.plane_master_controllers[PLANE_MASTERS_NON_MASTER]
	if(!plane_controller)
		return

	plane_controller.add_filter("overwatch_saturation", 1, color_matrix_filter(color_matrix_saturation(0.65)))

	var/icon/overlay_icon = icon('icons/mob/hud/minimap_overlay.dmi')
	var/overlay_color = rgb(255, 255, 255, 128)
	plane_controller.add_filter("overwatch_overlay1", 3, layering_filter(x = -480, y = 0, color=overlay_color, icon = overlay_icon, blend_mode = BLEND_INSET_OVERLAY))
	plane_controller.add_filter("overwatch_overlay2", 4, layering_filter(x = 0, y = 0, color=overlay_color, icon = overlay_icon, blend_mode = BLEND_INSET_OVERLAY))
	plane_controller.add_filter("overwatch_overlay3", 5, layering_filter(x = -480, y = 480, color=overlay_color, icon = overlay_icon, blend_mode = BLEND_INSET_OVERLAY))
	plane_controller.add_filter("overwatch_overlay4", 6, layering_filter(x = 0, y = 480, color=overlay_color, icon = overlay_icon, blend_mode = BLEND_INSET_OVERLAY))
	plane_controller.add_filter("overwatch_overlay5", 7, layering_filter(x = 480, y = 0, color=overlay_color, icon = overlay_icon, blend_mode = BLEND_INSET_OVERLAY))
	plane_controller.add_filter("overwatch_overlay6", 8, layering_filter(x = 480, y = 480, color=overlay_color, icon = overlay_icon, blend_mode = BLEND_INSET_OVERLAY))

	RegisterSignal(watcher.client, COMSIG_CLIENT_RESET_VIEW, PROC_REF(clear_overwatch_overlay), TRUE)

/obj/structure/machinery/computer/overwatch/proc/stop_watching_camera(mob/watcher, atom/target)
	watcher.reset_view(null) // This will call the below proc via the above registered signal
	//Why so complicated? Many things may reset our view (resisting being the most common one)

/obj/structure/machinery/computer/overwatch/proc/clear_overwatch_overlay(client/watcher)
	SIGNAL_HANDLER
	UnregisterSignal(watcher, COMSIG_CLIENT_RESET_VIEW)
	set_onscreen_text(watcher.mob, null)
	var/atom/movable/plane_master_controller/non_master/plane_controller = watcher.mob.hud_used.plane_master_controllers[PLANE_MASTERS_NON_MASTER]
	if(!plane_controller)
		return

	plane_controller.remove_filter("overwatch_saturation")

	plane_controller.remove_filter("overwatch_overlay1")
	plane_controller.remove_filter("overwatch_overlay2")
	plane_controller.remove_filter("overwatch_overlay3")
	plane_controller.remove_filter("overwatch_overlay4")
	plane_controller.remove_filter("overwatch_overlay5")
	plane_controller.remove_filter("overwatch_overlay6")


/obj/structure/machinery/computer/overwatch/proc/set_onscreen_text(mob/watcher, atom/target)
	if(target == null)
		watcher.hud_used.overwatch_text.maptext = ""
		return
	else if(istype(target, /mob/living/carbon/human))
		var/mob/living/carbon/human/watched_marine = target
		var/obj/item/card/id/card = watched_marine.get_idcard()
		var/marine_rank = ""
		if(card && card.paygrade)
			var/datum/paygrade/watched_marine_paygrade = GLOB.paygrades[card.paygrade]
			if(watched_marine_paygrade)
				marine_rank = watched_marine_paygrade.prefix + ". "

		var/area/current_area = get_area(watched_marine)
		var/job_name = ""
		if(watched_marine.job)
			job_name = watched_marine.job
		else if(card?.rank) //decapitated marine is mindless,
			job_name = card.rank

		var/health_color = ""
		var/health_status
		switch(watched_marine.stat)
			if(CONSCIOUS)
				health_status = "Alive"
				health_color = "green"
			if(UNCONSCIOUS)
				health_status = "Unconscious"
				health_color = "yellow"
			if(DEAD)
				health_status = "Dead"
				health_color = "red"

		var/name_part = "<span class='langchat langchat_yell'>[marine_rank][watched_marine.real_name]</span><br>"
		var/location_part = "<span class='langchat' style='font-size: 7px;'>[sanitize_area(current_area.name)]</span><br>"
		var/job_part = "<span class='langchat' style='font-size: 6px;'>[job_name] - </span>"
		var/living_part = "<span class='langchat' style='color: [health_color]'>[health_status]</span>"

		watcher.hud_used.overwatch_text.maptext = name_part + location_part + job_part + living_part

	else if(istype(target, /obj/structure/overwatch_camera_tripod)) // on-screen text - in theory you can't click on a downed camera
		var/obj/structure/overwatch_camera_tripod/tripod = target
		var/area/current_area = get_area(tripod)
		var/area_name = current_area ? sanitize_area(current_area.name) : "Unknown"
		var/name_part = "<span class='langchat langchat_yell'>[tripod.label]</span><br>"
		var/location_part = "<span class='langchat' style='font-size: 7px;'>[area_name]</span><br>"
		var/job_part = "<span class='langchat' style='font-size: 6px;'>Tripod Camera</span>"
		watcher.hud_used.overwatch_text.maptext = name_part + location_part + job_part

/obj/structure/machinery/computer/overwatch/almayer
	density = FALSE
	icon = 'icons/obj/structures/machinery/computer.dmi'
	icon_state = "overwatch"

/obj/structure/machinery/computer/overwatch/almayer/broken
	name = "Broken Overwatch Console"

/obj/structure/machinery/computer/overwatch/almayer/small
	icon = 'icons/obj/vehicles/interiors/arc.dmi'
	icon_state = "overwatch_computer"

/obj/structure/machinery/computer/overwatch/almayer/dropship
	name = "Overwatch console"
	icon = 'icons/obj/structures/machinery/omaha/modules.dmi'
	icon_state = "overwatch_module"
	density = FALSE
	layer = WALL_OBJ_LAYER

/obj/structure/machinery/computer/overwatch/almayer/dropship/omaha
	icon = 'icons/obj/structures/machinery/omaha/modules.dmi'
	icon_state = "overwatch_module"

/obj/structure/overwatch_dummy
	density = FALSE
	icon = 'icons/obj/structures/machinery/omaha/modules.dmi'
	icon_state = "overwatch_module_dummy"
	layer = ABOVE_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	unslashable = TRUE
	unacidable = TRUE
	pixel_x = -6
	pixel_y = -10

/obj/structure/machinery/computer/overwatch/almayer/dropship/midway
	icon = 'icons/obj/structures/machinery/midway/modules.dmi'

/obj/structure/overwatch_dummy/midway
	icon = 'icons/obj/structures/machinery/midway/modules.dmi'
	icon_state = "overwatch_module_dummy"

/obj/structure/machinery/computer/overwatch/clf
	faction = FACTION_CLF
	freq = CLF_FREQ

/obj/structure/machinery/computer/overwatch/upp
	faction = FACTION_UPP
	freq = UPP_FREQ
	minimap_flag = MINIMAP_FLAG_UPP
	command_channel_key = "#v"
	ui_theme = "crtupp"
	possible_options = list("UPP" = "crtupp", "Green" = "crtgreen", "Yellow" = "crtyellow", "Red" = "crtred")
	chosen_theme = list("UPP", "Green", "Yellow", "Red")

/obj/structure/machinery/computer/overwatch/pmc
	faction = FACTION_PMC
	freq = PMC_FREQ
/obj/structure/machinery/computer/overwatch/twe
	faction = FACTION_TWE
	freq = RMC_FREQ
/obj/structure/machinery/computer/overwatch/freelance
	faction = FACTION_FREELANCER
	freq = DUT_FREQ

/obj/structure/supply_drop
	name = "Supply Drop Pad"
	desc = "Place a crate on here to allow bridge Overwatch officers to drop them on people's heads."
	icon = 'icons/effects/warning_stripes.dmi'
	anchored = TRUE
	density = FALSE
	unslashable = TRUE
	unacidable = TRUE
	plane = FLOOR_PLANE
	layer = 2.1 //It's the floor, man
	var/squad = SQUAD_MARINE_1
	var/sending_package = 0

/obj/structure/supply_drop/ex_act(severity, direction)
	return FALSE

/obj/structure/supply_drop/Initialize(mapload, ...)
	. = ..()
	GLOB.supply_drop_list += src
	for(var/datum/squad/glob_squad in GLOB.RoleAuthority.squads)
		if(squad == glob_squad.name)
			if(glob_squad.drop_pad)
				return
			else
				glob_squad.drop_pad = src
				return

/obj/structure/supply_drop/Destroy()
	GLOB.supply_drop_list -= src
	for(var/datum/squad/glob_squad in GLOB.RoleAuthority.squads)
		if(squad == glob_squad.name)
			glob_squad.drop_pad = null
	return ..()

/obj/structure/supply_drop/alpha
	icon_state = "alphadrop"
	squad = SQUAD_MARINE_1

/obj/structure/supply_drop/bravo
	icon_state = "bravodrop"
	squad = SQUAD_MARINE_2

/obj/structure/supply_drop/charlie
	icon_state = "charliedrop"
	squad = SQUAD_MARINE_3

/obj/structure/supply_drop/delta
	icon_state = "deltadrop"
	squad = SQUAD_MARINE_4

/obj/structure/supply_drop/echo //extra supply drop pad
	icon_state = "echodrop"
	squad = SQUAD_MARINE_5

//======UPP=======

/obj/structure/supply_drop/upp1
	icon_state = "alphadrop"
	squad = SQUAD_UPP_1

/obj/structure/supply_drop/upp2
	icon_state = "bravodrop"
	squad = SQUAD_UPP_2

/obj/structure/supply_drop/upp3
	icon_state = "charliedrop"
	squad = SQUAD_UPP_3

/obj/structure/supply_drop/upp4
	icon_state = "deltadrop"
	squad = SQUAD_UPP_4

/obj/structure/machinery/computer/overwatch/proc/get_radio_clarity()
	var/ground_z = length(SSmapping.levels_by_trait(ZTRAIT_GROUND)) ? SSmapping.levels_by_trait(ZTRAIT_GROUND)[1] : null
	if(ground_z in SSradio.last_command_zs)
		return 100
	var/current_clarity = SSradio.faction_coms_clarity[faction]
	if(!current_clarity)
		current_clarity = CONFIG_GET(number/announcement_max_clarity)
	return current_clarity

/obj/structure/machinery/computer/overwatch/proc/pack_radio_data(list/data)
	var/clarity = get_radio_clarity()
	data["radio_clarity"] = clarity
	if(clarity >= 80)
		data["clarity_color"] = "good"
		data["clarity_status"] = "STABLE"
	else if(clarity >= 45)
		data["clarity_color"] = "average"
		data["clarity_status"] = "DEGRADED"
	else
		data["clarity_color"] = "bad"
		data["clarity_status"] = "CRITICAL BLACKOUT"

/obj/structure/machinery/computer/overwatch/groundside_operations/apc
	name = "TOC Overwatch Console"
	desc = "The Tactical Operations Center overwatch console. Many different screens make up the display. A large scribbled text is next to one of the monitors.. WARNING: THE SHIPS GROUNDSIDE OPERATIONS CONSOLE MUST NOT BE LOGGED IN AT THE SAME TIME!"
	icon = 'icons/obj/structures/machinery/toc.dmi'
	icon_state = "toc"
	bound_width = 64
	bound_height = 32
	layer = ABOVE_TABLE_LAYER
	density = TRUE

/obj/structure/machinery/computer/overwatch/groundside_operations/arc
	icon = 'icons/obj/vehicles/interiors/arc.dmi'
	icon_state = "groundsideop_computer"

#undef HIDE_ALMAYER
#undef HIDE_GROUND
#undef HIDE_NONE

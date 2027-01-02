/client/proc/adjust_predator_round()
	set name = "Adjust Predator Slots"
	set desc = "Adjust the slot modifier for predators."
	set category = "Server.Round"

	if(!admin_holder)
		return

	if(!SSticker?.mode)
		to_chat(src, SPAN_WARNING("The game hasn't started yet!"))
		return

	var/cur_extra = SSticker.mode.pred_count_modifier
	var/cur_count = SSticker.mode.pred_current_num
	var/cur_max = SSticker.mode.calculate_pred_max()
	var/real_count = length(SSticker.mode.yautja_hunters)
	var/possible_min = min(cur_count - cur_max, cur_extra)
	var/value = tgui_input_number(src, "How many additional predators can join? Current predator count: [cur_count]/[cur_max] (Real: [real_count]) Current setting: [cur_extra]", "Input:", default = cur_extra, min_value = possible_min, integer_only = TRUE)

	if(isnull(value))
		return

	if(value == cur_extra)
		return

	cur_count = SSticker.mode.pred_current_num // values could have changed since asking
	cur_max = SSticker.mode.calculate_pred_max()
	possible_min = min(cur_count - cur_max, cur_extra)

	// If we are reducing the count and that exceeds how much we could reduce it by
	if(value < possible_min)
		to_chat(src, SPAN_NOTICE("Aborting. Number cannot result in a max less than current pred count. (current: [cur_count]/[cur_max], current extra: [cur_extra], attempted: [value])"))
		return

	SSticker.mode.pred_count_modifier = value
	message_admins("[key_name_admin(usr)] adjusted the additional pred amount from [cur_extra] to [value].")

/datum/admins/proc/force_predator_round()
	set name = "Toggle Predator Round"
	set desc = "Force-toggle a predator round for the round type. Only works on maps that support Predator spawns."
	set category = "Server.Round"

	// note: This is a proof of concept. ideally, scenario parameters should all be changeable in the same UI, rather than writing snowflake code everywhere like this
	if(!SSticker || SSticker.current_state < GAME_STATE_PLAYING || !SSticker.mode)
		var/enabled = FALSE
		if(SSnightmare.get_scenario_value("predator_round"))
			enabled = TRUE
		var/ret = tgui_alert(usr, "Are you sure you want to force-toggle a predator round? Nightmare Scenario has the upcoming round as a [(enabled ? "PREDATOR" : "NORMAL")] round.", "Toggle Predator Round", list("Yes", "No"))
		if(ret == "Yes")
			SSnightmare.set_scenario_value("predator_round", !enabled)
			message_admins("[key_name_admin(usr)] has [!enabled ? "allowed predators to spawn" : "prevented predators from spawning"].")
		return

	var/datum/game_mode/predator_round = SSticker.mode
	if(tgui_alert(usr, "Are you sure you want to force-toggle a predator round? Predators are currently [(predator_round.flags_round_type & MODE_PREDATOR) ? "ENABLED" : "DISABLED"].", "Toggle Predator Round", list("Yes", "No")) != "Yes")
		return

	if(!(predator_round.flags_round_type & MODE_PREDATOR))
		var/datum/job/pred_job = GLOB.RoleAuthority.roles_for_mode[JOB_PREDATOR]
		if(istype(pred_job) && !pred_job.spawn_positions)
			pred_job.set_spawn_positions(GLOB.players_preassigned)
		predator_round.flags_round_type |= MODE_PREDATOR
		REDIS_PUBLISH("byond.round", "type" = "predator-round", "map" = SSmapping.configs[GROUND_MAP].map_name)
	else
		predator_round.flags_round_type &= ~MODE_PREDATOR

	message_admins("[key_name_admin(usr)] has [(predator_round.flags_round_type & MODE_PREDATOR) ? "allowed predators to spawn" : "prevented predators from spawning"].")
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_PREDATOR_ROUND_TOGGLED)

/datum/admins/proc/force_pathogen_round()
	set name = "Toggle Pathogen Round"
	set desc = "Force-toggle a pathogen round for the round type."
	set category = "Server.Round"

	if(GLOB.master_mode != GAMEMODE_DISTRESS_SIGNAL && GLOB.master_mode != GAMEMODE_FORWARD_BASE)
		to_chat(usr, SPAN_WARNING("You cannot toggle Pathogen round when the mode is not distress or forward base."))
		return FALSE
	if(SSticker.current_state > GAME_STATE_PREGAME)
		to_chat(usr, SPAN_WARNING("You cannot toggle Pathogen when the round has already started."))
		return FALSE

	if(tgui_alert(usr, "Are you sure you want to force-toggle a Pathogen round? Pathogen is currently [GLOB.pathogen_round ? "ENABLED" : "DISABLED"].", "Toggle Pathogen Round", list("Yes", "No")) != "Yes")
		return FALSE
	GLOB.pathogen_round = !GLOB.pathogen_round
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_PATHOGEN]
	hive.latejoin_burrowed = GLOB.pathogen_round
	message_admins("[key_name_admin(usr)] has [GLOB.pathogen_round ? "made it a pathogen round" : "made it a normal round"].")
	return TRUE

/datum/admins/proc/force_colony_joe_round()
	set name = "Toggle Colony Working Joe Spawning"
	set desc = "Force-toggle a colony joe round for the round type. Only works on maps that support colony joe spawns."
	set category = "Server.Round"

	if(!SSticker || SSticker.current_state < GAME_STATE_PLAYING || !SSticker.mode)
		to_chat(usr, SPAN_WARNING("Wait for the round to start!"))
		return

	if(length(SSmapping.configs[GROUND_MAP].colony_joe_types) == 0)
		to_chat(usr, SPAN_WARNING("This map doesn't support colony joes!"))
		return

	var/datum/game_mode/joe_round = SSticker.mode
	if(tgui_alert(usr, "Are you sure you want to force-toggle Colony Joe spawning? Colony Joes are currently [(joe_round.flags_round_type & MODE_COLONY_JOE) ? "ENABLED" : "DISABLED"].", "Toggle Colony Joe Spawning", list("Yes", "No")) != "Yes")
		return

	if(!(joe_round.flags_round_type & MODE_COLONY_JOE))
		joe_round.flags_round_type |= MODE_COLONY_JOE
	else
		joe_round.flags_round_type &= ~MODE_COLONY_JOE

	message_admins("[key_name_admin(usr)] has [(joe_round.flags_round_type & MODE_COLONY_JOE) ? "allowed colony joes to spawn" : "prevented colony joes from spawning"].")
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_COLONY_JOE_ROUND_TOGGLED)

/client/proc/free_slot()
	set name = "Free Job Slots"
	set category = "Server.Round"

	if(!admin_holder)
		return

	var/roles[] = new
	var/i
	var/datum/job/J
	for(i in GLOB.RoleAuthority.roles_for_mode) //All the roles in the game.
		J = GLOB.RoleAuthority.roles_for_mode[i]
		if(J.total_positions > 0 && J.current_positions > 0)
			roles += i

	to_chat(usr, SPAN_BOLDNOTICE("There is not a single taken job slot."))
	var/role = input("This list contains all roles that have at least one slot taken.\nPlease select role slot to free.", "Free role slot")  as null|anything in roles
	if(!role)
		return
	GLOB.RoleAuthority.free_role_admin(GLOB.RoleAuthority.roles_for_mode[role], TRUE, src)


/client/proc/modify_job_slot()
	set name = "Adjust Job Slots"
	set category = "Server.Round"

	if(!admin_holder)
		return

	if(!SSticker || SSticker.current_state == GAME_STATE_STARTUP)
		to_chat(src, SPAN_WARNING("The game is still setting up, please try again later."))
		return

	var/roles[] = new
	var/datum/job/selected_job

	var/active_role_names = GLOB.gamemode_roles[GLOB.master_mode]
	if(!active_role_names)
		active_role_names = GLOB.ROLES_DISTRESS_SIGNAL

	for(var/role_name as anything in active_role_names)
		var/datum/job/job = GLOB.RoleAuthority.roles_by_name[role_name]
		if(!job)
			continue
		roles += role_name

	var/role = tgui_input_list(src, "Select a role to modify.", "Modify amount of slots", roles, 60 SECONDS)
	if(!role)
		return

	selected_job = GLOB.RoleAuthority.roles_by_name[role]

	if(isnull(selected_job.scaled) && SSticker.current_state == GAME_STATE_PREGAME)
		if(tgui_alert(src, "[selected_job.title] is overriden.\nAmount of roundstart slots available: [selected_job.spawn_positions]\nDo you want to reset the override?", "Reset job slot override?", list("Yes", "No"), 30 SECONDS) == "Yes")
			if(SSticker.current_state != GAME_STATE_PREGAME)
				to_chat(usr, SPAN_BOLDNOTICE("Resetting the job's slots is no longer available because the game has started."))
				return
			selected_job.spawn_positions = initial(selected_job.spawn_positions)
			selected_job.total_positions = initial(selected_job.total_positions)
			selected_job.scaled = initial(selected_job.scaled)
			message_admins("[key_name(usr)] reset the override of job slots for [selected_job.title].")
			return

	var/existing_positions = selected_job.total_positions
	var/scaled_state = selected_job.scaled ? "Yes" : isnull(selected_job.scaled) ? "Forced False" : "No"
	var/slot_number = tgui_input_number(src, "How many slots should [selected_job.title] have?\nCurrently taken slots: [selected_job.current_positions]\nTotal amount of slots opened this round: [selected_job.total_positions_so_far]\nAmount of roundstart slots available: [selected_job.spawn_positions]\nCurrently scaled? [scaled_state]", "Number of slots", existing_positions, min_value=-1)
	if(isnull(slot_number))
		return

	if(tgui_alert(src, "Altering slots will disable automatic slot scaling, are you sure?", "Confirm?", list("Yes", "No"), 30 SECONDS) != "Yes")
		return

	UNTIL(SSticker.current_state != GAME_STATE_SETTING_UP)

	if(SSticker.current_state == GAME_STATE_PREGAME)
		selected_job.spawn_positions = slot_number
		selected_job.total_positions = slot_number
		selected_job.scaled = null
	else
		if(!GLOB.RoleAuthority.modify_role(selected_job, slot_number))
			to_chat(usr, SPAN_BOLDNOTICE("Can't set job slots to be less than amount of log-ins or you are setting amount of slots less than minimal. Free slots first."))
			return
		selected_job.scaled = null
	message_admins("[key_name(usr)] adjusted job slots of [selected_job.title] to be [slot_number] [SSticker.current_state == GAME_STATE_PREGAME ? "during pregame" : "after roundstart"].")


/client/proc/check_antagonists()
	set name = "Check Antagonists"
	set category = "Server.Round"
	if(admin_holder)
		admin_holder.check_antagonists()
		log_admin("[key_name(usr)] checked antagonists.")
	return

/client/proc/check_round_status()
	set name = "Round Status"
	set category = "Server.Round"
	if(admin_holder)
		admin_holder.check_round_status()
		log_admin("[key_name(usr)] checked round status.")
	return

/datum/admins/proc/end_round()
	set name = "End Round"
	set desc = "Immediately ends the round, be very careful."
	set category = "Server.Round"

	if(!check_rights(R_SERVER) || !SSticker.mode)
		return

	// trying to end the round before it even starts. bruh
	if(!SSticker.mode)
		return

	if(tgui_alert(usr, "Are you sure you want to end the round?", "End Round", list("Yes", "No"), 0) != "Yes")
		return

	var/winstate = tgui_input_list(usr, "What do you want the round end state to be?", "End Round", list("Custom", "Admin Intervention", MODE_INFESTATION_X_MAJOR, MODE_INFESTATION_X_MINOR, MODE_INFESTATION_M_MAJOR, MODE_INFESTATION_M_MINOR, MODE_INFESTATION_DRAW_DEATH, MODE_FACTION_CLASH_UPP_MAJOR, MODE_FACTION_CLASH_UPP_MINOR, MODE_INFECTION_ZOMBIE_WIN, MODE_GENERIC_DRAW_NUKE, MODE_BATTLEFIELD_W_MAJOR, MODE_BATTLEFIELD_W_MINOR, MODE_BATTLEFIELD_DRAW_STALEMATE, MODE_BATTLEFIELD_DRAW_DEATH))

	if(winstate == "Custom")
		winstate = tgui_input_text(usr, "Please enter a custom round end state.", "End Round", timeout = 0)
	if(!winstate)
		return

	SSticker.force_ending = TRUE
	SSticker.mode.round_finished = winstate

	message_admins("[key_name(usr)] has made the round end early - [winstate].")
	for(var/client/C in GLOB.admins)
		to_chat(C, {"
		<hr>
		[SPAN_CENTERBOLD("Staff-Only Alert: <EM>[usr.key]</EM> has made the round end early - [winstate]")]
		<hr>
		"})
	return

/datum/admins/proc/delay()
	set name = "Delay Round Start/End"
	set desc = "Delay the game start/end."
	set category = "Server.Round"

	if(!check_rights(R_SERVER))
		return
	if(SSticker.current_state != GAME_STATE_PREGAME)
		if(SSticker.delay_end)
			if(tgui_alert(usr, "Round end delay is already enabled, are you sure you want to disable it?", "Confirmation", list("Yes", "No"), 30 SECONDS) != "Yes")
				return
		SSticker.delay_end = !SSticker.delay_end
		message_admins("[SPAN_NOTICE("[key_name(usr)] [SSticker.delay_end ? "delayed the round end" : "has made the round end normally"].")]")
		for(var/client/C in GLOB.admins)
			to_chat(C, {"<hr>
			[SPAN_CENTERBOLD("Staff-Only Alert: <EM>[usr.key]</EM> [SSticker.delay_end ? "delayed the round end" : "has made the round end normally"]")]
			<hr>"})
		return
	else
		SSticker.delay_start = !SSticker.delay_start
		message_admins("[SPAN_NOTICE("[key_name(usr)] [SSticker.delay_start ? "delayed the round start" : "has made the round start normally"].")]")
		to_chat(world, SPAN_CENTERBOLD("The game start has been [SSticker.delay_start ? "delayed" : "continued"]."))
		return

/datum/admins/proc/startnow()
	set name = "Start Round"
	set desc = "Start the round RIGHT NOW"
	set category = "Server.Round"
	var/response = tgui_alert(usr, "Are you sure you want to start the round early?", "Force Start Round", list("Yes", "Bypass Checks", "No"), 30 SECONDS)
	if (response != "Yes" && response != "Bypass Checks")
		return FALSE
	SSticker.bypass_checks = response == "Bypass Checks"
	if (SSticker.current_state == GAME_STATE_STARTUP)
		message_admins("Game is setting up and will launch as soon as it is ready.")
		message_admins(SPAN_ADMINNOTICE("[usr.key] has started the process to start the game when loading is finished."))
		while (SSticker.current_state == GAME_STATE_STARTUP)
			sleep(50) // it patiently waits for the game to be ready here before moving on.
	if (SSticker.current_state == GAME_STATE_PREGAME)
		SSticker.request_start()
		message_admins(SPAN_BLUE("[usr.key] has started the game."))

		return TRUE
	else
		to_chat(usr, "<font color='red'>Error: Start Now: Game has already started.</font>")
		return FALSE

/client/proc/toggle_cdn()
	set name = "Toggle CDN"
	set category = "Server"
	var/static/admin_disabled_cdn_transport = null
	if(alert(usr, "Are you sure you want to toggle CDN asset transport?", "Confirm", "Yes", "No") != "Yes")
		return

	var/current_transport = CONFIG_GET(string/asset_transport)
	if(!current_transport || current_transport == "simple")
		if(admin_disabled_cdn_transport)
			CONFIG_SET(string/asset_transport, admin_disabled_cdn_transport)
			admin_disabled_cdn_transport = null
			SSassets.OnConfigLoad()
			message_admins("[key_name_admin(usr)] re-enabled the CDN asset transport")
			return

		to_chat(usr, SPAN_ADMINNOTICE("The CDN is not enabled!"))
		if(alert(usr, "CDN asset transport is not enabled! If you're having issues with assets, you can also try disabling filename mutations.", "CDN asset transport is not enabled!", "Try disabling filename mutations", "Nevermind") == "Try disabling filename mutations")
			SSassets.transport.dont_mutate_filenames = !SSassets.transport.dont_mutate_filenames
			message_admins("[key_name_admin(usr)] [(SSassets.transport.dont_mutate_filenames ? "disabled" : "re-enabled")] asset filename transforms.")
		return

	admin_disabled_cdn_transport = current_transport
	CONFIG_SET(string/asset_transport, "simple")
	SSassets.OnConfigLoad()
	SSassets.transport.dont_mutate_filenames = TRUE
	message_admins("[key_name_admin(usr)] disabled CDN asset transport")

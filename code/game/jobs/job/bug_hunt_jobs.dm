GLOBAL_LIST_INIT(bug_hunt_upp_presets, list(
	JOB_CO = /datum/equipment_preset/upp/officer/major/dressed/bug_hunt,
	JOB_XO = /datum/equipment_preset/upp/officer/kapitan/dressed/bug_hunt,
	JOB_SQUAD_LEADER = /datum/equipment_preset/upp/leader/dressed/bug_hunt,
	JOB_SQUAD_TEAM_LEADER = /datum/equipment_preset/upp/leader/dressed/bug_hunt/section,
	JOB_SQUAD_MEDIC = /datum/equipment_preset/upp/medic/dressed/bug_hunt,
	JOB_SQUAD_ENGI = /datum/equipment_preset/upp/sapper/dressed/bug_hunt,
	JOB_TANK_CREW = /datum/equipment_preset/upp/tank/dressed/bug_hunt,
	JOB_SQUAD_SMARTGUN = /datum/equipment_preset/upp/machinegunner/dressed/bug_hunt,
	JOB_SQUAD_MARINE = /datum/equipment_preset/upp/soldier/dressed/bug_hunt,
	JOB_SYNTH = /datum/equipment_preset/synth/upp/dressed/bug_hunt,
))

// The lobby needs the preset before the round's jobs have been configured.
/datum/job/proc/get_bug_hunt_upp_preset()
	var/faction
	if(SSticker.mode && SSticker.current_state >= GAME_STATE_PLAYING)
		var/datum/game_mode/bug_hunt/mode = SSticker.mode
		if(!istype(mode))
			return
		faction = mode.human_faction
	else if(GLOB.master_mode == GAMEMODE_BUG_HUNT)
		faction = SSticker.get_bug_hunt_platoon()
	if(faction == FACTION_UPP)
		var/list/mappings = GLOB.gamemode_role_mappings[GAMEMODE_BUG_HUNT]
		return GLOB.equipment_presets.gear_path_presets_list[GLOB.bug_hunt_upp_presets[mappings[type] || title]]

/datum/job/proc/get_bug_hunt_upp_briefing(role)
	switch(role)
		if(JOB_SQUAD_LEADER)
			return "<a href='[generate_wiki_link()]'>Coordinate the squads after landing.</a> Account for every trooper and keep the Platoon Commander and Operations Officer informed of your progress."
		if(JOB_SQUAD_TEAM_LEADER)
			return "Lead your squad in locating and destroying the hive cores. Report to the Platoon Sergeant and be ready to take over if they fall."
		if(JOB_SQUAD_MEDIC)
			return "<a href='[generate_wiki_link()]'>Treat the wounded</a> and arrange evacuation for those who need surgery. Keep your Squad Sergeant informed of casualties."
		if(JOB_SQUAD_ENGI)
			return "Restore power, clear obstacles and <a href='[generate_wiki_link()]'>build fortifications</a> where your Squad Sergeant needs them."
		if(JOB_TANK_CREW)
			return "Operate and maintain the platoon's APC. Coordinate transport and casualty evacuation with the Operations Officer."
		if(JOB_SQUAD_SMARTGUN)
			return "Provide <a href='[generate_wiki_link()]'>heavy weapons support</a> for your squad. Stay in contact with your Squad Sergeant."
		if(JOB_SQUAD_MARINE)
			return "Report to your Squad Sergeant before the drop. Once groundside, <a href='[CONFIG_GET(string/wikiarticleurl)]/[URL_WIKI_MARINE_QUICKSTART]'>stay with your squad</a> and report any hive cores you find."
	var/briefing = replacetext(entry_message_body, "USCM", "UPP")
	return replacetext(briefing, "marines", "soldiers")

/datum/job/command/commander/bug_hunt
	title = JOB_PLATOON_COMMANDER
	role_ban_alternative = JOB_CO
	total_positions = 1
	spawn_positions = 1
	flags_startup_parameters = ROLE_ADD_TO_DEFAULT|ROLE_ADMIN_NOTIFY|ROLE_WHITELISTED|ROLE_ADD_TO_SQUAD
	gear_preset = /datum/equipment_preset/uscm_co/bug_hunt

/datum/job/command/commander/bug_hunt/get_whitelist_status(client/player)
	return WHITELIST_NORMAL

/datum/job/command/executive/bug_hunt
	title = JOB_OPERATIONS_OFFICER
	role_ban_alternative = JOB_XO
	total_positions = 1
	spawn_positions = 1
	flags_startup_parameters = ROLE_ADD_TO_DEFAULT|ROLE_ADMIN_NOTIFY|ROLE_ADD_TO_SQUAD
	gear_preset = /datum/equipment_preset/uscm_ship/xo/bug_hunt
	supervisors = "the platoon commander"

/datum/job/marine/leader/bug_hunt
	title = JOB_PLATOON_SERGEANT
	role_ban_alternative = JOB_SQUAD_LEADER
	total_positions = 1
	spawn_positions = 1
	gear_preset = /datum/equipment_preset/uscm/leader/bug_hunt
	supervisors = "the platoon commander and operations officer"

/datum/job/marine/tl/bug_hunt
	title = JOB_RECON_SECTION_LEADER
	role_ban_alternative = JOB_SQUAD_TEAM_LEADER
	total_positions = 2
	spawn_positions = 2
	gear_preset = /datum/equipment_preset/uscm/tl/bug_hunt
	supervisors = "the platoon sergeant"
	entry_message_body = "Lead your section in locating and destroying the xenomorph hive cores. Keep your marines together, and be prepared to assume command if the Platoon Sergeant is incapacitated."

/datum/job/marine/medic/bug_hunt
	title = JOB_RECON_CORPSMAN
	role_ban_alternative = JOB_SQUAD_MEDIC
	total_positions = 4
	spawn_positions = 4
	gear_preset = /datum/equipment_preset/uscm/medic/bug_hunt
	supervisors = "the platoon sergeant and your section leader"

/datum/job/marine/medic/bug_hunt/set_spawn_positions(count)
	return

/datum/job/marine/medic/bug_hunt/get_total_positions(latejoin)
	return latejoin ? total_positions : spawn_positions

/datum/job/marine/engineer/bug_hunt
	title = JOB_RECON_ENGINEER
	role_ban_alternative = JOB_SQUAD_ENGI
	total_positions = 3
	spawn_positions = 3
	gear_preset = /datum/equipment_preset/uscm/engineer/bug_hunt
	supervisors = "the platoon sergeant and your section leader"

/datum/job/marine/engineer/bug_hunt/set_spawn_positions(count)
	return

/datum/job/marine/engineer/bug_hunt/get_total_positions(latejoin)
	return latejoin ? total_positions : spawn_positions

/datum/job/command/tank_crew/bug_hunt
	title = JOB_RECON_CREWMAN
	role_ban_alternative = JOB_TANK_CREW
	total_positions = 1
	spawn_positions = 1
	scaled = FALSE
	flags_startup_parameters = ROLE_ADD_TO_DEFAULT|ROLE_ADD_TO_SQUAD
	gear_preset = /datum/equipment_preset/uscm/tank/bug_hunt
	supervisors = "the platoon commander and operations officer"

/datum/job/command/tank_crew/bug_hunt/get_total_positions(latejoin)
	return latejoin ? total_positions : spawn_positions

/datum/job/marine/smartgunner/bug_hunt
	title = JOB_RECON_SMARTGUNNER
	role_ban_alternative = JOB_SQUAD_SMARTGUN
	total_positions = 2
	spawn_positions = 2
	scaled = FALSE
	gear_preset = /datum/equipment_preset/uscm/sg/bug_hunt
	supervisors = "the platoon sergeant and your section leader"

/datum/job/marine/smartgunner/bug_hunt/get_total_positions(latejoin)
	return latejoin ? total_positions : spawn_positions

/datum/job/marine/standard/bug_hunt
	title = JOB_RECON_RIFLEMAN
	role_ban_alternative = JOB_SQUAD_MARINE
	gear_preset = /datum/equipment_preset/uscm/pfc/bug_hunt
	supervisors = "the platoon sergeant and your section leader"

/datum/job/marine/standard/bug_hunt/set_spawn_positions(count)
	return

/datum/job/civilian/synthetic/bug_hunt
	title = JOB_RECON_SYNTHETIC
	role_ban_alternative = JOB_SYNTH
	total_positions = 1
	spawn_positions = 1
	scaled = FALSE
	flags_startup_parameters = ROLE_ADD_TO_DEFAULT|ROLE_ADMIN_NOTIFY|ROLE_WHITELISTED|ROLE_CUSTOM_SPAWN|ROLE_ADD_TO_SQUAD
	gear_preset = /datum/equipment_preset/synth/uscm/bug_hunt/equipped
	supervisors = "the platoon commander and operations officer"

/datum/job/civilian/synthetic/bug_hunt/get_whitelist_status(client/player)
	return WHITELIST_NORMAL

/datum/job/civilian/synthetic/bug_hunt/get_total_positions(latejoin)
	return latejoin ? total_positions : spawn_positions

/datum/game_mode/bug_hunt/proc/setup_platoon_roster()
	for(var/job_path in role_mappings)
		var/datum/job/job = GLOB.RoleAuthority.roles_by_path[job_path]
		job.gear_preset = initial(job.gear_preset)
		job.disp_title = initial(job.disp_title) || job.title
		if(human_faction != FACTION_UPP)
			continue
		var/datum/equipment_preset/marine_preset = GLOB.equipment_presets.gear_path_presets_list[job.gear_preset]
		job.gear_preset = GLOB.bug_hunt_upp_presets[role_mappings[job_path]]
		var/datum/equipment_preset/upp_preset = GLOB.equipment_presets.gear_path_presets_list[job.gear_preset]
		job.disp_title = upp_preset.manifest_title
		upp_preset.access = upp_preset.access|marine_preset.access

	for(var/datum/squad/squad as anything in GLOB.RoleAuthority.squads)
		if(squad.faction != FACTION_MARINE && squad.faction != FACTION_UPP)
			continue
		squad.lock_squad(TRUE)
		squad.roundstart = FALSE
	var/datum/squad/recon = GLOB.RoleAuthority.squads_by_type[/datum/squad/marine/alpha]
	var/datum/squad/presentation = GLOB.RoleAuthority.squads_by_type[human_faction == FACTION_UPP ? /datum/squad/upp/one : /datum/squad/marine/forecon]
	recon.name = "Recon"
	recon.faction = human_faction
	recon.prepend_squad_name_to_assignment = FALSE
	recon.radio_freq = human_faction == FACTION_UPP ? UPP_FREQ : SOF_FREQ
	recon.equipment_color = human_faction == FACTION_UPP ? "#3D6F43" : initial(presentation.equipment_color)
	recon.chat_color = initial(presentation.chat_color)
	recon.minimap_color = initial(presentation.minimap_color)
	recon.background_icon = initial(presentation.background_icon)
	recon.omni_squad_vendor = TRUE
	recon.roles_cap[JOB_SQUAD_SMARTGUN] = 2
	recon.roundstart = TRUE
	recon.engage_squad(TRUE)

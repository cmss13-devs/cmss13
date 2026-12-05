/datum/game_mode/bug_hunt
	name = GAMEMODE_BUG_HUNT
	config_tag = GAMEMODE_BUG_HUNT
	required_players = 1
	votable = TRUE
	max_players = 50
	flags_round_type = MODE_INFESTATION|MODE_PREDATOR|MODE_NEW_SPAWN
	latejoin_larva_drop = 0
	latejoin_larva_drop_early = 0
	var/hive_core_count = 3
	var/destroyed_hive_cores = 0
	xeno_respawn_delay = 60 SECONDS
	role_mappings = list(
		/datum/job/command/commander/bug_hunt = JOB_CO,
		/datum/job/command/executive/bug_hunt = JOB_XO,
		/datum/job/marine/leader/bug_hunt = JOB_SQUAD_LEADER,
		/datum/job/marine/tl/bug_hunt = JOB_SQUAD_TEAM_LEADER,
		/datum/job/marine/medic/bug_hunt = JOB_SQUAD_MEDIC,
		/datum/job/marine/engineer/bug_hunt = JOB_SQUAD_ENGI,
		/datum/job/command/tank_crew/bug_hunt = JOB_TANK_CREW,
		/datum/job/marine/smartgunner/bug_hunt = JOB_SQUAD_SMARTGUN,
		/datum/job/marine/standard/bug_hunt = JOB_SQUAD_MARINE,
		/datum/job/civilian/synthetic/bug_hunt = JOB_SYNTH,
	)

/datum/game_mode/bug_hunt/get_roles_list()
	return GLOB.ROLES_BUG_HUNT

/datum/game_mode/bug_hunt/proc/can_use_dropship(mob/user)
	if(SSobjectives.first_drop_complete)
		return TRUE
	return user == acting_commander || (user.job in list(JOB_CO, JOB_XO, JOB_SYNTH, JOB_TANK_CREW, JOB_SQUAD_LEADER))

/datum/game_mode/bug_hunt/pre_setup()
	for(var/datum/squad/marine/squad in GLOB.RoleAuthority.squads)
		squad.lock_squad(TRUE)
		squad.roundstart = FALSE
	var/datum/squad/recon = GLOB.RoleAuthority.squads_by_type[/datum/squad/marine/alpha]
	var/datum/squad/forecon = GLOB.RoleAuthority.squads_by_type[/datum/squad/marine/forecon]
	recon.name = "Recon"
	recon.prepend_squad_name_to_assignment = FALSE
	recon.radio_freq = SOF_FREQ
	recon.equipment_color = initial(forecon.equipment_color)
	recon.chat_color = initial(forecon.chat_color)
	recon.minimap_color = initial(forecon.minimap_color)
	recon.background_icon = initial(forecon.background_icon)
	recon.omni_squad_vendor = TRUE
	recon.roles_cap[JOB_SQUAD_SMARTGUN] = 2
	recon.roundstart = TRUE
	recon.engage_squad(TRUE)
	. = ..()
	for(var/obj/structure/blocker/forcefield/blocker in world)
		if(istype(blocker, /obj/structure/blocker/forcefield/vehicles) || istype(blocker, /obj/structure/blocker/forcefield/multitile_vehicles))
			qdel(blocker)
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	hive.allow_no_queen_actions = TRUE
	hive.allow_no_queen_evo = TRUE
	hive.allow_queen_evolve = FALSE
	hive.tacmap_requires_queen = FALSE
	hive.tacmap_live_requires_queen_ovi = FALSE
	hive.allow_core_larva_spawning = FALSE
	hive.hive_structure_types -= XENO_STRUCTURE_CORE
	LAZYADD(hive.blacklisted_castes, XENO_CASTE_QUEEN)
	setup_hive_cores()
	for(var/obj/docking_port/stationary/marine_dropship/dock in SSshuttle.stationary)
		if(!is_ground_level(dock.z) || dock.faction != FACTION_MARINE)
			continue
		var/turf/cabin_turf = get_turf(dock)
		if(!istype(cabin_turf, /turf/open_space))
			cabin_turf = SSmapping.get_turf_above(cabin_turf)
			dock.forceMove(cabin_turf)
		dock.area_type = cabin_turf.loc.type
		dock.width = 17
		dock.height = 24
		dock.dwidth = 8
		dock.dheight = 12
	SSradio.update_cache()
	setup_auto_queen()

/datum/game_mode/bug_hunt/proc/setup_hive_cores()
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	hive.hive_structures_limit[XENO_STRUCTURE_CORE] = hive_core_count
	for(var/list/spawn_pool as anything in list(GLOB.objective_landmarks_medium, GLOB.objective_landmarks_far, GLOB.queen_spawns))
		var/turf/core_turf = get_turf(pick(spawn_pool))
		for(var/obj/obstacle in core_turf)
			if(obstacle.density)
				qdel(obstacle)
		new /obj/effect/alien/resin/special/pylon/core/bug_hunt(core_turf, hive)
		var/list/pillar_turfs = list()
		for(var/turf/open/pillar_turf in oview(2, core_turf))
			var/area/pillar_area = get_area(pillar_turf)
			if(!pillar_area.is_resin_allowed || istype(pillar_turf, /turf/open/space) || is_blocked_turf(pillar_turf) || (locate(/obj/effect/landmark/queen_spawn) in pillar_turf) || (locate(/obj/structure/machinery/door) in pillar_turf) || (locate(/obj/effect/alien/resin) in pillar_turf))
				continue
			pillar_turfs += pillar_turf
		for(var/pillar_index in 1 to min(2, length(pillar_turfs)))
			new /obj/effect/alien/resin/acid_pillar/strong/bug_hunt(pick_n_take(pillar_turfs), hive.hivenumber)

	hive.hive_structures_limit[XENO_STRUCTURE_CORE] = 0

/datum/game_mode/bug_hunt/ds_first_landed(obj/docking_port/stationary/marine_dropship/dropship)
	. = ..()
	xeno_announcement("The tallhosts have landed. Defend the hive and drive them from this world!", XENO_HIVE_NORMAL, QUEEN_MOTHER_ANNOUNCE)
	for(var/mob/living/carbon/xenomorph/xeno as anything in GLOB.xeno_mob_list)
		qdel(get_action(xeno, /datum/action/xeno_action/onclick/plant_weeds/predrop))
		qdel(get_action(xeno, /datum/action/xeno_action/onclick/choose_resin/predrop))
		qdel(get_action(xeno, /datum/action/xeno_action/activable/secrete_resin/predrop))
		for(var/datum/action/xeno_action/action in xeno.actions)
			if(istype(action, /datum/action/xeno_action/onclick/plant_weeds) || istype(action, /datum/action/xeno_action/activable/secrete_resin))
				action.plasma_cost = initial(action.plasma_cost)

/datum/game_mode/bug_hunt/proc/get_xeno_population_limit(marine_count = count_marines())
	return max(2, floor(marine_count / 3)) + floor(marine_count / 10) + destroyed_hive_cores

/datum/game_mode/bug_hunt/check_xeno_late_join(mob/xeno_candidate, check_population = FALSE)
	if(SSticker.current_state != GAME_STATE_PLAYING || !xeno_candidate?.client || !..() || round_finished)
		return FALSE
	if(check_population)
		var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
		var/marine_count = count_marines()
		var/xeno_count = hive.get_real_total_xeno_count()
		var/xeno_limit = get_xeno_population_limit(marine_count)
		if(xeno_count >= xeno_limit)
			to_chat(xeno_candidate, SPAN_WARNING("The hive has reached its population limit of ([xeno_limit] xenomorphs for [marine_count] living marines)."))
			return FALSE
	return TRUE

/** Offers the existing support Queen or a tier-one xeno at a selected core, rechecking eligibility after dialogs. */
/datum/game_mode/bug_hunt/attempt_to_join_as_xeno(mob/xeno_candidate, instant_join = FALSE)
	if(!isobserver(xeno_candidate) || !check_xeno_late_join(xeno_candidate))
		return FALSE
	var/mob/dead/observer/observer = xeno_candidate
	observer.client.prefs.be_special |= BE_ALIEN
	observer.admin_larva_protection = FALSE
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	var/list/castes = XENO_T1_CASTES
	castes -= hive.blacklisted_castes
	for(var/caste_name in castes)
		var/datum/caste_datum/caste = GLOB.xeno_datum_list[caste_name]
		if(caste.minimum_evolve_time > ROUND_TIME || !caste.can_play_caste(xeno_candidate.client))
			castes -= caste_name
	var/queen_option = "Queen (off-map, permanently on ovipositor)"
	var/mob/living/carbon/xenomorph/queen/bug_hunt/queen = hive.living_xeno_queen
	if(istype(queen) && !queen.client && queen.stat != DEAD)
		castes += queen_option
	if(!length(castes))
		return FALSE
	var/caste_choice = tgui_input_list(xeno_candidate, "Choose a caste.", "Join as Xeno", castes, timeout = 10 SECONDS, theme = "hive_status")
	if(!caste_choice)
		return FALSE
	if(caste_choice == queen_option)
		if(QDELETED(queen) || queen.client || queen.stat == DEAD || !check_xeno_late_join(xeno_candidate) || !(xeno_candidate in get_alien_candidates(hive)))
			return FALSE
		var/datum/job/antag/xenos/queen/queen_job = GLOB.RoleAuthority.roles_by_path[/datum/job/antag/xenos/queen]
		if(!GLOB.RoleAuthority.check_role_entry(xeno_candidate, queen_job, ignore_positions = TRUE))
			to_chat(xeno_candidate, SPAN_WARNING("You do not meet the requirements to play as Queen."))
			return FALSE
		if(!transfer_xeno(xeno_candidate, queen))
			return FALSE
		queen.aghosted = TRUE
		return queen
	if(!check_xeno_late_join(xeno_candidate, check_population = TRUE))
		return FALSE

	var/list/cores = hive.hive_structures[XENO_STRUCTURE_CORE]
	if(!length(cores))
		return FALSE
	var/list/core_choices = list()
	var/list/area_name_counts = list()
	for(var/obj/effect/alien/resin/special/pylon/core/spawn_core as anything in cores)
		core_choices[avoid_assoc_duplicate_keys(get_area_name(spawn_core), area_name_counts)] = spawn_core
	var/core_choice = tgui_input_list(xeno_candidate, "Choose a hive core to spawn at.", "Join as Xeno", core_choices, timeout = 10 SECONDS, theme = "hive_status")
	if(!core_choice)
		return FALSE
	var/obj/effect/alien/resin/special/pylon/core/core = core_choices[core_choice]
	if(QDELETED(core) || !check_xeno_late_join(xeno_candidate, check_population = TRUE) || !(xeno_candidate in get_alien_candidates(hive)))
		return FALSE
	var/xeno_type = GLOB.RoleAuthority.get_caste_by_text(caste_choice)
	var/mob/living/carbon/xenomorph/new_xeno = new xeno_type(get_turf(core), null, hive.hivenumber)
	if(!transfer_xeno(xeno_candidate, new_xeno))
		qdel(new_xeno)
		return FALSE
	return new_xeno


/datum/game_mode/bug_hunt/announce()
	to_world(SPAN_ROUNDHEADER("The current game mode is - BUG HUNT!"))
	to_world(SPAN_ROUNDBODY("A USCM Force Reconnaissance platoon has been deployed to [SSmapping.configs[GROUND_MAP].map_name] to eradicate a confirmed Xenomorph infestation."))

/datum/game_mode/bug_hunt/check_fax_responder_late_join(mob/responder, show_warning = TRUE)
	return FALSE

/datum/game_mode/bug_hunt/pick_queen_spawn(mob/player, hivenumber = XENO_HIVE_NORMAL)
	var/datum/hive_status/hive = GLOB.hive_datum[hivenumber]
	var/mob/living/carbon/xenomorph/queen/bug_hunt/queen = hive.living_xeno_queen
	if(!transfer_xeno(player, queen))
		return
	queen.aghosted = TRUE
	qdel(player)
	return get_turf(queen)

/datum/game_mode/bug_hunt/proc/setup_auto_queen()
	var/turf/queen_turf = locate(1, 1, SSmapping.levels_by_trait(ZTRAIT_GROUND)[1])
	for(var/turf/wall_turf as anything in RANGE_TURFS(1, queen_turf))
		if(wall_turf != queen_turf)
			wall_turf.ChangeTurf(/turf/closed/wall/mineral/bone_resin)
	queen_turf = queen_turf.ChangeTurf(/turf/open/floor/plating)

	var/mob/living/carbon/xenomorph/queen/bug_hunt/queen = new(queen_turf, null, XENO_HIVE_NORMAL)
	queen.aghosted = TRUE //so people can't take over her by ctrl-clicking
	queen.status_flags |= GODMODE
	var/obj/effect/alien/weeds/node/pylon/queen_weeds = new(queen_turf, null, queen)
	queen_weeds.explo_proof = TRUE
	queen.mount_ovipositor()
	queen.auto_queen = TRUE

/datum/game_mode/bug_hunt/post_setup()
	initialize_post_marine_gear_list()
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	if(!hive.living_xeno_queen.client)
		notify_ghosts("The Bug Hunt Queen is available: off-map and permanently on her ovipositor. Use Join as Xeno to take control.", source = hive.living_xeno_queen)
	hive.stored_larva = 0
	hive.hive_ui.update_all_data()
	addtimer(CALLBACK(src, PROC_REF(ares_online)), 5 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(ares_command_check)), 5 MINUTES)
	addtimer(CALLBACK(src, PROC_REF(mission_briefing)), 2 MINUTES)
	return ..()

/datum/game_mode/bug_hunt/ares_online()
	var/area/golden_arrow/ship = GLOB.areas_by_type[/area/golden_arrow]
	if(ship)
		ship.lightswitch = TRUE
		ship.power_change()
	shipwide_ai_announcement("[MAIN_AI_SYSTEM]. Online. Good morning, marines.", "[MAIN_AI_SYSTEM] Online", 'sound/AI/ares_online.ogg')

/datum/game_mode/bug_hunt/proc/mission_briefing()
	var/briefing = "Snake Eaters, this is SOCOM Actual. Intelligence confirms a Class IV xenomorph infestation on [SSmapping.configs[GROUND_MAP].map_name], due to that, Special Operations Command has authorized a full extermination operation."
	briefing += "\n\nYour platoon will conduct an insertion deep into infested territory. There is no civilian presence in the AO, as such, all surface movement is to be considered hostile. Expect contact from the moment you touch down."
	briefing += "\n\nThe infestation has grown too extensive to eradicate through direct combat alone. As long as the hive cores remain intact, the enemy will continue to replenish its numbers. Locate and destroy all hive cores and return to the [MAIN_SHIP_NAME]."
	briefing += "\n\nGood hunting, Snake Eaters. SOCOM Actual out."
	marine_announcement(briefing, "USCM Special Operations Command", 'sound/AI/commandreport.ogg')
	var/xeno_briefing = "The tallhosts will soon descend upon this world to destroy our hive. Our [hive_core_count] hive cores must be defended, if every core is destroyed, the hive is lost."
	xeno_briefing += "\n\nEvery sister can summon weeds and walls prior to the talls arrival for free. Prepare your killing grounds."
	xeno_announcement(xeno_briefing, XENO_HIVE_NORMAL, QUEEN_MOTHER_ANNOUNCE)

/datum/game_mode/bug_hunt/check_win()
	if(SSticker.current_state != GAME_STATE_PLAYING || round_finished)
		return
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	var/cores_remaining = hive.has_structure(XENO_STRUCTURE_CORE)
	if(cores_remaining)
		if(!SSobjectives.first_drop_complete)
			return
		hive.check_antidelay(force = TRUE)
		for(var/mob/living/carbon/human/marine as anything in GLOB.alive_human_list)
			if(marine.faction != FACTION_MARINE || iszombie(marine) || marine.hivenumber)
				continue
			var/turf/location = get_turf(marine)
			if(!location)
				continue
			if(SSinterior.in_interior(location))
				var/datum/interior/interior = SSinterior.get_interior_by_coords(location.x, location.y, location.z)
				location = get_turf(interior?.exterior)
			if(is_ground_level(location?.z) || is_reserved_level(location?.z))
				return

	var/surviving_marines = 0
	for(var/mob/living/carbon/human/marine as anything in GLOB.human_mob_list)
		if(marine.stat != DEAD && marine.faction == FACTION_MARINE && !iszombie(marine) && !marine.hivenumber)
			surviving_marines++
	var/datum/entity/statistic/marine_participants = round_stats?.participants[FACTION_MARINE]
	if(!cores_remaining)
		if(marine_participants?.value > 0 && surviving_marines <= marine_participants.value * 0.5)
			round_finished = MODE_INFESTATION_M_MINOR
		else
			round_finished = MODE_INFESTATION_M_MAJOR
	else if(destroyed_hive_cores >= 2 || (marine_participants?.value > 0 && surviving_marines >= marine_participants.value * 0.5))
		round_finished = MODE_INFESTATION_X_MINOR
	else
		round_finished = MODE_INFESTATION_X_MAJOR

/datum/game_mode/bug_hunt/check_finished()
	check_win()
	return !!round_finished

/datum/game_mode/bug_hunt/declare_completion()
	announce_ending()
	var/marine_victory = round_finished == MODE_INFESTATION_M_MAJOR || round_finished == MODE_INFESTATION_M_MINOR
	send_end_round_music(marine_victory ? 'sound/theme/winning_triumph1.ogg' : 'sound/theme/sad_loss1.ogg')
	if(GLOB.round_statistics)
		GLOB.round_statistics.game_mode = name
		GLOB.round_statistics.round_length = world.time
		GLOB.round_statistics.round_result = round_finished
		GLOB.round_statistics.end_round_player_population = length(GLOB.clients)
		GLOB.round_statistics.log_round_statistics()
	calculate_end_statistics()
	var/end_icon = marine_victory ? "marine_major" : "xeno_major"
	if(round_finished == MODE_INFESTATION_M_MINOR)
		end_icon = "marine_minor"
	else if(round_finished == MODE_INFESTATION_X_MINOR)
		end_icon = "xeno_minor"
	show_end_statistics(end_icon)
	GLOB.round_statistics?.save()

/datum/game_mode/bug_hunt/end_round_message()
	return "Round has ended. [round_finished]."


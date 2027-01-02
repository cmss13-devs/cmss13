GLOBAL_LIST_INIT(bug_hunt_platoons, list(
	FACTION_MARINE = "USCM Force Reconnaissance",
	FACTION_UPP = "UPP Airborne Naval Infantry",
))

/proc/bug_hunt_faction_choices()
	var/list/choices = list()
	for(var/faction, platoon in GLOB.bug_hunt_platoons)
		choices[platoon] = faction
	return choices

/proc/bug_hunt_mode_name(faction)
	return "[GAMEMODE_BUG_HUNT] ([GLOB.bug_hunt_platoons[faction]])"

/datum/game_mode/bug_hunt
	name = GAMEMODE_BUG_HUNT
	config_tag = GAMEMODE_BUG_HUNT
	required_players = 1
	votable = TRUE
	max_players = 50
	flags_round_type = MODE_INFESTATION|MODE_PREDATOR|MODE_NEW_SPAWN
	static_comms_amount = 0
	latejoin_larva_drop = 0
	latejoin_larva_drop_early = 0
	xeno_respawn_delay = 60 SECONDS
	xeno_crawl_layer = ABOVE_XENO_LAYER
	xeno_crawl_attack_delay_multiplier = 2
	respawn_delay = 5 MINUTES
	human_faction = FACTION_MARINE
	chain_of_command = list(JOB_CO, JOB_XO, JOB_SQUAD_LEADER, JOB_SQUAD_TEAM_LEADER, JOB_TANK_CREW, JOB_SQUAD_ENGI, JOB_SQUAD_MEDIC, JOB_SQUAD_MARINE)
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
	var/hive_core_count = 0
	var/destroyed_hive_cores = 0
	var/list/landing_zone_centers = list()
	var/minimum_lz_distance = 30
	var/list/xeno_join_reservations = list()
	var/list/xeno_slot_cooldowns = list()

/datum/game_mode/bug_hunt/get_roles_list()
	return GLOB.ROLES_BUG_HUNT

/datum/game_mode/bug_hunt/proc/can_use_dropship(mob/user)
	if(SSobjectives.first_drop_complete)
		return TRUE
	var/static/list/pilot_roles = list(JOB_CO, JOB_XO, JOB_SYNTH, JOB_TANK_CREW, JOB_SQUAD_LEADER)
	return user.faction == human_faction && (user == acting_commander || (user.job in pilot_roles))

/datum/game_mode/bug_hunt/pre_setup()
	human_faction = SSticker.get_bug_hunt_platoon()
	name = bug_hunt_mode_name(human_faction)
	setup_platoon_roster()
	. = ..()
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	hive.allow_no_queen_actions = TRUE
	hive.allow_no_queen_evo = TRUE
	hive.allow_queen_evolve = FALSE
	hive.evolution_min_health = 0.75
	hive.override_evilution(3, TRUE)
	hive.tacmap_requires_queen = FALSE
	hive.tacmap_live_requires_queen_ovi = FALSE
	hive.allow_core_larva_spawning = FALSE
	hive.hive_structure_types -= XENO_STRUCTURE_CORE
	hive.hive_structures_limit[XENO_STRUCTURE_CORE] = 0
	LAZYADD(hive.blacklisted_castes, XENO_CASTE_QUEEN)
	hive.blacklisted_castes += XENO_T3_CASTES
	setup_hive_cores(hive)
	setup_platoon_equipment()
	SSradio.update_cache()
	setup_auto_queen()

/datum/game_mode/bug_hunt/proc/can_place_hive_core(atom/site, list/cores)
	var/area/site_area = get_area(site)
	if(site_area?.is_landing_zone)
		return FALSE

	var/const/minimum_core_distance = 30
	for(var/atom/other_site as anything in cores)
		if(other_site.z == site.z && get_dist(other_site, site) < minimum_core_distance)
			return FALSE
	for(var/turf/center as anything in landing_zone_centers)
		if(center.z == site.z && get_dist(center, site) < minimum_lz_distance)
			return FALSE
	return TRUE

/datum/game_mode/bug_hunt/proc/pick_hive_core_turfs(list/pools, list/chosen = list(), pool_index = 1)
	if(pool_index > length(pools))
		return chosen

	var/max_cores = length(chosen) + length(pools) - pool_index + 1
	var/list/best = chosen
	for(var/turf/site as anything in pools[pool_index])
		if(!can_place_hive_core(site, chosen))
			continue
		var/list/layout = pick_hive_core_turfs(pools, chosen + site, pool_index + 1)
		if(length(layout) == max_cores)
			return layout
		if(length(layout) > length(best))
			best = layout

	if(length(best) == max_cores - 1)
		return best
	var/list/without_pool = pick_hive_core_turfs(pools, chosen, pool_index + 1)
	return length(without_pool) > length(best) ? without_pool : best

/datum/game_mode/bug_hunt/proc/setup_hive_cores(datum/hive_status/hive)
	var/main_z
	for(var/obj/docking_port/stationary/marine_dropship/landing_port in SSshuttle.stationary)
		if(landing_port.id != DROPSHIP_LZ1 && landing_port.id != DROPSHIP_LZ2)
			continue
		var/turf/landing_surface = get_turf(landing_port)
		if(!landing_surface)
			continue
		landing_zone_centers += landing_surface
		if(landing_port.id == DROPSHIP_LZ1 || !main_z)
			main_z = landing_surface.z
	if(!main_z)
		main_z = SSmapping.levels_by_trait(ZTRAIT_GROUND)[1]

	var/datum/map_config/ground_map = config.maplist[GROUND_MAP][SSmapping.configs[GROUND_MAP].map_name]
	var/high_pop_map = ground_map?.config_min_users >= 100
	var/list/spawn_pools = list(GLOB.objective_landmarks_medium, GLOB.objective_landmarks_far)
	if(high_pop_map)
		minimum_lz_distance = 60
	else
		spawn_pools += list(GLOB.queen_spawns)
	var/list/candidate_pools = list()
	for(var/list/spawn_pool as anything in spawn_pools)
		var/list/candidates = list()
		for(var/obj/effect/landmark/landmark as anything in spawn_pool)
			if(landmark.z != main_z)
				continue
			if(spawn_pool != GLOB.queen_spawns)
				var/area/spawn_area = get_area(landmark)
				if(CEILING_IS_PROTECTED(spawn_area.ceiling, CEILING_PROTECTION_TIER_3))
					continue
			candidates |= get_turf(landmark)
		if(!length(candidates))
			continue
		shuffle_inplace(candidates)
		candidate_pools += list(candidates)
		if(high_pop_map && spawn_pool == GLOB.objective_landmarks_far)
			candidate_pools += list(candidates)

	var/list/core_turfs = pick_hive_core_turfs(candidate_pools)
	if(high_pop_map && length(candidate_pools) == 3 && length(core_turfs) < 3)
		var/list/medium_sites = candidate_pools[1]
		var/list/far_sites = candidate_pools[2]
		var/list/alternate = pick_hive_core_turfs(list(medium_sites, far_sites, medium_sites))
		if(length(alternate) > length(core_turfs))
			core_turfs = alternate

	for(var/turf/core_turf as anything in core_turfs)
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

	hive_core_count = hive.has_special_structure(XENO_STRUCTURE_CORE)

/datum/game_mode/bug_hunt/proc/update_hive_core_count(datum/hive_status/hive)
	if(!hive_core_count || hive.hivenumber != XENO_HIVE_NORMAL)
		return

	var/previous_losses = destroyed_hive_cores
	destroyed_hive_cores = max(0, hive_core_count - hive.has_special_structure(XENO_STRUCTURE_CORE))
	if(destroyed_hive_cores == previous_losses)
		return

	var/tier_one_delay = get_tier_one_evolution_delay()
	for(var/mob/living/carbon/xenomorph/drone/drone in hive.totalXenos)
		if(COOLDOWN_TIMELEFT(drone, tier_one_evolution_time))
			drone.set_tier_one_evolution_time(drone.creation_time + tier_one_delay)

	if(!previous_losses)
		hive.blacklisted_castes -= XENO_T3_CASTES
	else if(!destroyed_hive_cores)
		hive.blacklisted_castes |= XENO_T3_CASTES
	else
		return
	hive.hive_ui.update_xeno_counts()

/datum/game_mode/bug_hunt/proc/get_tier_one_evolution_delay()
	return 30 SECONDS - destroyed_hive_cores * 10 SECONDS

/datum/game_mode/bug_hunt/ds_first_landed(obj/docking_port/stationary/marine_dropship/landing_zone)
	. = ..()
	xeno_announcement("The tallhosts have landed. Defend the hive and drive them from this world!", XENO_HIVE_NORMAL, QUEEN_MOTHER_ANNOUNCE)
	for(var/mob/living/carbon/xenomorph/xeno as anything in GLOB.xeno_mob_list)
		xeno.remove_predrop_building()

	var/obj/docking_port/mobile/marine_dropship/dropship = landing_zone.get_docked()
	if(!istype(dropship))
		return
	for(var/area/shuttle_area as anything in dropship.shuttle_areas)
		for(var/obj/structure/machinery/door/airlock/hatch/cockpit/door in shuttle_area)
			door.req_access = null
			door.req_one_access = null
		for(var/obj/structure/machinery/door_control/shuttle_ramp/ramp in shuttle_area)
			ramp.req_one_access = null
		for(var/obj/deployer/shuttle/dropship/ramp_button/deployer in shuttle_area)
			if(deployer.linked_button)
				deployer.linked_button.req_one_access = null

/datum/game_mode/bug_hunt/proc/get_xeno_population_limit(human_count, initial_slots = INFINITY)
	return job_slot_formula(human_count, 3, 0, 1, max(1, initial_slots))

/datum/game_mode/bug_hunt/proc/is_platoon_member(mob/living/carbon/human/human)
	return human.faction == human_faction && !iszombie(human) && !human.hivenumber && !HAS_TRAIT(human, TRAIT_NESTED)

/datum/game_mode/bug_hunt/proc/in_xeno_cap_area(mob/person, list/counted_levels)
	var/turf/location = SSinterior.get_exterior_turf(person)
	return (location?.z in counted_levels) && !istype(location, /turf/open/space)

/datum/game_mode/bug_hunt/proc/count_humans_for_xeno_cap()
	var/static/list/predrop_traits = list(ZTRAIT_GROUND, ZTRAIT_MARINE_MAIN_SHIP, ZTRAIT_RESERVED)
	var/list/counted_levels = SSobjectives.first_drop_complete ? SSmapping.levels_by_trait(ZTRAIT_GROUND) : SSmapping.levels_by_any_trait(predrop_traits)
	var/living = 0
	var/dead = 0
	for(var/mob/living/carbon/human/human as anything in GLOB.human_mob_list)
		if(human.spawned_corpse || issynth(human) || isyautja(human) || !is_platoon_member(human))
			continue
		if(!in_xeno_cap_area(human, counted_levels))
			continue
		if(human.stat == DEAD)
			dead++
		else
			living++
	for(var/mob/dead/mob_marker/marker as anything in GLOB.marker_mob_list)
		if(!marker.from_spawned_corpse && marker.faction == human_faction && in_xeno_cap_area(marker, counted_levels))
			dead++
	return list("living" = living, "dead" = dead, "weighted" = living + dead * 0.75)

/datum/game_mode/bug_hunt/proc/get_xeno_join_warning()
	var/human_count = count_humans_for_xeno_cap()["living"]
	if(!human_count)
		return
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	var/xeno_count = hive.get_real_total_xeno_count()
	if(human_count > xeno_count * 8)
		return "danger"
	if(human_count >= xeno_count * 6)
		return "caution"

/datum/game_mode/bug_hunt/get_xeno_respawn_delay(mob/living/carbon/xenomorph/xeno)
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	var/xeno_limit = get_xeno_population_limit(count_humans_for_xeno_cap()["weighted"])
	var/occupancy = min(1, hive.get_real_total_xeno_count() / xeno_limit)
	var/delay = round((xeno_respawn_delay - destroyed_hive_cores * 20 SECONDS) * occupancy)
	var/core_delay = 10 SECONDS - destroyed_hive_cores * 2.5 SECONDS
	if(delay <= core_delay)
		return delay

	for(var/mob/living/carbon/human/human as anything in GLOB.alive_human_list)
		var/turf/location = SSinterior.get_exterior_turf(human)
		for(var/obj/effect/alien/resin/special/pylon/core/bug_hunt/core in location?.linked_pylons)
			if(core.node?.is_in_range(location))
				return core_delay
	return delay

/datum/game_mode/bug_hunt/check_xeno_late_join(mob/xeno_candidate)
	return SSticker.current_state == GAME_STATE_PLAYING && !round_finished && xeno_candidate?.client && ..()

/datum/game_mode/bug_hunt/proc/on_xeno_death(datum/source, mob/living/carbon/xenomorph/xeno)
	SIGNAL_HANDLER
	if(!xeno.counts_for_slots || xeno.hivenumber != XENO_HIVE_NORMAL)
		return
	if(should_block_game_interaction(xeno))
		var/area/death_area = get_area(xeno)
		if(!(death_area?.flags_atom & AREA_ALLOW_XENO_JOIN))
			return
	xeno_slot_cooldowns[WEAKREF(xeno)] = world.time + 5 SECONDS

	if(xeno.evolution_stored <= 0)
		return

	var/list/recipients = list()
	for(var/mob/living/carbon/xenomorph/survivor as anything in xeno.hive.totalXenos)
		if(survivor.caste.evolution_allowed && !survivor.lock_evolve)
			recipients += survivor
	if(!length(recipients))
		return

	var/share = xeno.evolution_stored / length(recipients)
	xeno.evolution_stored = 0
	xeno.got_evolution_message = FALSE
	for(var/mob/living/carbon/xenomorph/recipient as anything in recipients)
		recipient.evolution_stored += share

/datum/game_mode/bug_hunt/proc/has_xeno_slot(mob/dead/observer/observer, datum/hive_status/hive)
	var/list/humans = count_humans_for_xeno_cap()
	var/xeno_count = hive.get_real_total_xeno_count()
	var/xeno_limit = get_xeno_population_limit(humans["weighted"])
	if(xeno_count >= xeno_limit)
		var/location = SSobjectives.first_drop_complete ? "on the ground" : "in the platoon"
		var/personnel = human_faction == FACTION_UPP ? "UPP personnel" : "marines"
		to_chat(observer, SPAN_WARNING("The hive has reached its population limit of [xeno_limit] xenomorph\s for [humans["living"]] living and [humans["dead"]] dead [personnel] [location]. The dead count at 75%."))
		return FALSE
	for(var/mob/dead/observer/pending as anything in xeno_join_reservations)
		if(!pending?.client || xeno_join_reservations[pending] <= world.time)
			xeno_join_reservations -= pending
	var/available_slots = xeno_limit - xeno_count - length(xeno_join_reservations)
	if(available_slots <= 0)
		to_chat(observer, SPAN_WARNING("Other players are currently spawning. Please wait."))
		return FALSE

	var/next_expiry = INFINITY
	for(var/datum/weakref/dead_xeno, ready_at in xeno_slot_cooldowns)
		if(ready_at <= world.time || (dead_xeno.resolve() in hive.totalXenos))
			xeno_slot_cooldowns -= dead_xeno
			continue
		next_expiry = min(next_expiry, ready_at)
	if(length(xeno_slot_cooldowns) >= available_slots)
		to_chat(observer, SPAN_WARNING("The next xenomorph slot cooldown ends in [DisplayTimeText(next_expiry - world.time)]."))
		return FALSE
	return TRUE

/datum/game_mode/bug_hunt/attempt_to_join_as_xeno(mob/xeno_candidate, instant_join = FALSE, obj/effect/alien/resin/special/pylon/core/bug_hunt/selected_core)
	if(!isobserver(xeno_candidate) || !check_xeno_late_join(xeno_candidate))
		return FALSE
	var/mob/dead/observer/observer = xeno_candidate
	if(!observer.client.prefs || xeno_join_reservations[observer] > world.time)
		return FALSE
	if(!observer.check_xeno_respawn_delay())
		return FALSE
	if(!selected_core)
		observer.client.prefs.be_special |= BE_ALIEN
		observer.admin_larva_protection = FALSE

	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	if(!observer.is_alien_candidate(hive))
		return FALSE
	var/datum/caste_datum/drone = GLOB.xeno_datum_list[XENO_CASTE_DRONE]
	var/can_spawn_drone = !(XENO_CASTE_DRONE in hive.blacklisted_castes) && drone.minimum_evolve_time <= ROUND_TIME && drone.can_play_caste(observer.client)
	var/message = "Take control of the Queen?"
	var/list/choices = list()
	if(can_spawn_drone && has_xeno_slot(observer, hive))
		var/list/area_name_counts = list()
		for(var/obj/effect/alien/resin/special/pylon/core/bug_hunt/spawn_core in hive.hive_structures[XENO_STRUCTURE_CORE])
			if(selected_core && spawn_core != selected_core)
				continue
			if(!spawn_core.can_spawn_xeno())
				continue
			choices[avoid_assoc_duplicate_keys(get_area_name(spawn_core), area_name_counts)] = spawn_core
		if(!length(choices))
			to_chat(observer, SPAN_WARNING(selected_core ? "That hive core isn't ready." : "No hive core is ready."))
		else
			message = "Choose a hive core to emerge as a Drone. You can evolve into another Tier 1 caste after [DisplayTimeText(get_tier_one_evolution_delay())]."

	var/reserve_slot = length(choices) > 0
	var/mob/living/carbon/xenomorph/queen/bug_hunt/queen = hive.living_xeno_queen
	if(!selected_core && istype(queen) && !queen.client && queen.stat != DEAD)
		choices["Queen (off-map, permanently on ovipositor)"] = queen
	if(!length(choices))
		return FALSE

	var/const/timeout = 10 SECONDS
	var/expires_at = world.time + timeout
	if(reserve_slot)
		xeno_join_reservations[observer] = expires_at
	var/choice = tgui_input_list(observer, message, "Join as Xeno", choices, timeout = timeout, theme = "hive_status")
	if(reserve_slot)
		if(xeno_join_reservations[observer] != expires_at)
			return FALSE
		xeno_join_reservations -= observer
	if(!choice || world.time >= expires_at)
		return FALSE
	var/atom/target = choices[choice]
	if(QDELETED(target) || !check_xeno_late_join(observer) || !observer.is_alien_candidate(hive))
		return FALSE
	if(!observer.check_xeno_respawn_delay())
		return FALSE

	if(target == queen)
		if(queen != hive.living_xeno_queen || queen.client || queen.stat == DEAD)
			return FALSE
		var/datum/job/antag/xenos/queen/queen_job = GLOB.RoleAuthority.roles_by_path[/datum/job/antag/xenos/queen]
		if(!GLOB.RoleAuthority.check_role_entry(observer, queen_job, ignore_positions = TRUE))
			to_chat(observer, SPAN_WARNING("You do not meet the requirements to play as Queen."))
			return FALSE
		if(!transfer_xeno(observer, queen))
			return FALSE
		queen.aghosted = TRUE
		return queen

	var/obj/effect/alien/resin/special/pylon/core/bug_hunt/core = target
	if((XENO_CASTE_DRONE in hive.blacklisted_castes) || !has_xeno_slot(observer, hive) || !core.claim_spawn(observer))
		return FALSE
	var/mob/living/carbon/xenomorph/drone/new_xeno = new(get_turf(core), null, hive.hivenumber, world.time + get_tier_one_evolution_delay())
	if(!transfer_xeno(observer, new_xeno))
		COOLDOWN_RESET(core, xeno_spawn_cooldown)
		qdel(new_xeno)
		return FALSE
	return new_xeno

/datum/game_mode/bug_hunt/announce()
	to_world(SPAN_ROUNDHEADER("The current game mode is - [name]!"))
	var/force_name = human_faction == FACTION_UPP ? "2nd Platoon of the UPP's 173rd Airborne Reconnaissance" : "A USCM Force Reconnaissance platoon"
	to_world(SPAN_ROUNDBODY("[force_name] has been deployed to [SSmapping.configs[GROUND_MAP].map_name] to eradicate a confirmed Xenomorph infestation."))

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
	RegisterSignal(SSdcs, COMSIG_GLOB_XENO_DEATH, PROC_REF(on_xeno_death))
	initialize_post_marine_gear_list()
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	if(!hive.living_xeno_queen.client)
		notify_ghosts("The Bug Hunt Queen is available. She is permanently off-map and permanently on her ovipositor. Use Join as Xeno to take control.", source = hive.living_xeno_queen)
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
	shipwide_ai_announcement("[MAIN_AI_SYSTEM]. Online. Good morning, [human_faction == FACTION_UPP ? "comrades" : "marines"].", "[MAIN_AI_SYSTEM] Online", 'sound/AI/ares_online.ogg')

/datum/game_mode/bug_hunt/proc/mission_briefing()
	var/briefing
	if(human_faction == FACTION_UPP)
		briefing = "Comrades, this is Colonel Ganbaatar. I have received orders from the Military Council concerning the situation on [SSmapping.configs[GROUND_MAP].map_name]."
		briefing += "\n\nThe colony has fallen silent. Our reconnaissance elements have since confirmed the presence of hostile extraterrestrial lifeforms in considerable numbers. The Presidium has declared the entire settlement a quarantine zone."
		briefing += "\n\nThe responsibility for liquidating this infestation has been entrusted to the Smoldering Sons."
		briefing += "\n\nIntelligence has identified a number of organic structures responsible for the continued propagation of these creatures. Your platoon will make planetfall, locate and destroy every hive core, and withdraw to the [MAIN_SHIP_NAME] upon completion of your assignment."
		briefing += "\n\nGlory to the Union. Ganbataar out."
	else
		briefing = "Snake Eaters, this is SOCOM Actual. Intelligence confirms a Class IV xenomorph infestation on [SSmapping.configs[GROUND_MAP].map_name], due to that, Special Operations Command has authorized a full extermination operation."
		briefing += "\n\nYour platoon will conduct an insertion deep into infested territory. There is no civilian presence in the AO, as such, all surface movement is to be considered hostile. Expect contact from the moment you touch down."
		briefing += "\n\nThe infestation has grown too extensive to eradicate through direct combat alone. As long as the hive cores remain intact, the enemy will continue to replenish its numbers. Locate and destroy all hive cores and return to the [MAIN_SHIP_NAME]."
		briefing += "\n\nGood hunting, Snake Eaters. SOCOM Actual out."
	marine_announcement(briefing, human_faction == FACTION_UPP ? "UPP Fourth Fleet Command" : "USCM Special Operations Command", 'sound/AI/commandreport.ogg', human_faction)
	var/xeno_briefing = "The tallhosts will soon descend upon this world to destroy our hive. Our [hive_core_count] hive cores must be defended, if every core is destroyed, the hive is lost."
	xeno_briefing += "\n\nWe can only evolve into Tier 3 castes after the first hive core falls."
	xeno_briefing += "\n\nEvery sister can summon weeds and walls prior to the talls arrival for free. Prepare your killing grounds."
	xeno_announcement(xeno_briefing, XENO_HIVE_NORMAL, QUEEN_MOTHER_ANNOUNCE)

/datum/game_mode/bug_hunt/process()
	for(var/mob/player as anything in GLOB.player_list)
		if(player.stat != DEAD || isnewplayer(player))
			continue
		var/datum/player_details/details = GLOB.player_details[player.persistent_ckey]
		if(details?.human_spawns != 1 || details.human_respawn_notified)
			continue
		var/time_left = player.get_respawn_time_left()
		if(isnull(time_left) || time_left > 0)
			continue

		details.human_respawn_notified = TRUE
		to_chat(player, SPAN_BOLDNOTICE("Your human respawn is ready. Use OOC > Respawn to return to the lobby."))

/datum/game_mode/bug_hunt/proc/is_on_ground(mob/living/carbon/human/human)
	var/turf/location = SSinterior.get_exterior_turf(human)
	return is_ground_level(location?.z) || is_reserved_level(location?.z)

/datum/game_mode/bug_hunt/check_win()
	if(SSticker.current_state != GAME_STATE_PLAYING || round_finished)
		return
	var/datum/hive_status/hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	var/cores_remaining = hive.has_structure(XENO_STRUCTURE_CORE)
	if(cores_remaining)
		if(!SSobjectives.first_drop_complete)
			return
		hive.check_antidelay(force = TRUE)

	var/surviving_humans = 0
	for(var/mob/living/carbon/human/human as anything in GLOB.alive_human_list)
		if(!is_platoon_member(human))
			continue
		if(cores_remaining && is_on_ground(human))
			return
		surviving_humans++

	var/datum/entity/statistic/human_participants = round_stats?.participants[human_faction]
	if(!cores_remaining)
		if(human_participants?.value > 0 && surviving_humans <= human_participants.value * 0.5)
			round_finished = MODE_INFESTATION_M_MINOR
		else
			round_finished = MODE_INFESTATION_M_MAJOR
		return

	var/two_cores_destroyed = destroyed_hive_cores >= 2
	var/half_survived = human_participants?.value > 0 && surviving_humans >= human_participants.value * 0.5
	if(two_cores_destroyed && half_survived)
		round_finished = MODE_BATTLEFIELD_DRAW_STALEMATE
	else if(two_cores_destroyed || half_survived)
		round_finished = MODE_INFESTATION_X_MINOR
	else
		round_finished = MODE_INFESTATION_X_MAJOR

/datum/game_mode/bug_hunt/check_finished()
	check_win()
	return !!round_finished

/datum/game_mode/bug_hunt/declare_completion()
	var/result = get_round_result()
	announce_ending(result)
	var/victory = (round_finished == MODE_INFESTATION_M_MINOR || round_finished == MODE_INFESTATION_X_MINOR) ? "minor" : "major"
	var/end_icon = "xeno_[victory]"
	var/musical_track = 'sound/theme/sad_loss1.ogg'
	switch(result)
		if(MODE_FACTION_CLASH_UPP_MAJOR, MODE_FACTION_CLASH_UPP_MINOR)
			end_icon = "upp_[victory]"
			musical_track = 'sound/theme/lastmanstanding_upp.ogg'
		if(MODE_INFESTATION_M_MAJOR, MODE_INFESTATION_M_MINOR)
			end_icon = "marine_[victory]"
			musical_track = 'sound/theme/winning_triumph1.ogg'
		if(MODE_BATTLEFIELD_DRAW_STALEMATE)
			end_icon = "draw"
			musical_track = 'sound/theme/neutral_hopeful2.ogg'
	send_end_round_music(musical_track)
	if(GLOB.round_statistics)
		GLOB.round_statistics.game_mode = name
		GLOB.round_statistics.round_length = world.time
		GLOB.round_statistics.round_result = round_finished
		GLOB.round_statistics.end_round_player_population = length(GLOB.clients)
		GLOB.round_statistics.log_round_statistics()
	calculate_end_statistics()
	show_end_statistics(end_icon)
	declare_fun_facts()
	GLOB.round_statistics?.save()

/datum/game_mode/bug_hunt/end_round_message()
	return "Round has ended. [get_round_result()]."

/datum/game_mode/bug_hunt/proc/get_round_result()
	if(human_faction == FACTION_UPP)
		switch(round_finished)
			if(MODE_INFESTATION_M_MAJOR)
				return MODE_FACTION_CLASH_UPP_MAJOR
			if(MODE_INFESTATION_M_MINOR)
				return MODE_FACTION_CLASH_UPP_MINOR
	return round_finished

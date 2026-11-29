#define FORWARD_BASE_FOG_DURATION (18 MINUTES) // From roundstart. 00:23 if the pre-game length wasnt changed
#define FORWARD_BASE_FOG_WARNING (1 MINUTES) // How many minutes before FORWARD_BASE_FOG_DURATION. 00:24 if the pre-game length wasnt changed
#define FORWARD_BASE_COMMS_FAILURE (2 MINUTES) // How many minutes after FORWARD_BASE_FOG_DURATION. 00:25 if the pre-game length wasnt changed
#define FORWARD_BASE_TURRET_BATTERY_DURATION (30 MINUTES) // From roundstart. 00:35 if the pre-game length wasnt changed
#define FORWARD_BASE_PYLON_INTERVAL (5 MINUTES) // Amount of time it takes for Hive Surge to unlock after holding two pylons
#define FORWARD_BASE_LARVA_INTERVAL (5 MINUTES) // How long it takes for xenos to start accumulating burrowed larva after holding both pylons
#define FORWARD_BASE_LARVA_AMOUNT 1 // Amount of larva gained per interval of the above

/datum/game_mode/colonialmarines/forward_base
	name = GAMEMODE_FORWARD_BASE
	config_tag = GAMEMODE_FORWARD_BASE
	votable = TRUE
	max_players = 70
	var/hive_pylon_timer
	var/hive_pylons_charged = FALSE
	var/base_empty_since

/datum/game_mode/colonialmarines/forward_base/proc/update_hive_surge(datum/hive_status/hive)
	if(hive.hivenumber != XENO_HIVE_NORMAL)
		return
	if(LAZYLEN(hive.active_endgame_pylons) < 2)
		deltimer(hive_pylon_timer)
		hive_pylon_timer = null
		hive_pylons_charged = FALSE
		return
	if(!hive_pylon_timer)
		hive_pylon_timer = addtimer(CALLBACK(src, PROC_REF(pylon_rewards), hive), FORWARD_BASE_PYLON_INTERVAL, TIMER_STOPPABLE)

/datum/game_mode/colonialmarines/forward_base/proc/pylon_rewards(datum/hive_status/hive)
	hive_pylon_timer = null
	if(LAZYLEN(hive.active_endgame_pylons) < 2)
		return
	if(!hive_pylons_charged)
		hive_pylons_charged = TRUE
		if(!(locate(/datum/hivebuff/hive_surge) in hive.used_hivebuffs))
			xeno_announcement("Hive Surge is now available as a boon for your Queen to purchase for free. Use it to reshape your caste to assault the tallhost fortress!", hive.hivenumber, QUEEN_MOTHER_ANNOUNCE)
	else
		hive.stored_larva += FORWARD_BASE_LARVA_AMOUNT
		hive.hive_ui.update_burrowed_larva()
	hive_pylon_timer = addtimer(CALLBACK(src, PROC_REF(pylon_rewards), hive), FORWARD_BASE_LARVA_INTERVAL, TIMER_STOPPABLE)

/datum/game_mode/colonialmarines/forward_base/get_roles_list()
	return ..() - list(JOB_DROPSHIP_PILOT, JOB_FIELD_DOCTOR)

/datum/game_mode/colonialmarines/forward_base/allow_early_drone_evolution()
	return ROUND_TIME < FORWARD_BASE_FOG_DURATION

/datum/game_mode/colonialmarines/forward_base/map_announcement()
	marine_announcement("Bad timing, marines. The CLF hit the regional military communications network and demolished the nearest long-range relay station. We've got this emergency channel to you, but that's about it. I can't coordinate another unit into your area, meaning, I can't get you the reinforcements you requested. You have a fortified position and enough ammunition to finish the job. You're on your own. Cameron out.", "BRIGADIER GENERAL CAMERON - CHINOOK 91 GSO STATION", 'sound/AI/commandreport.ogg')
	xeno_announcement("A hive of armed tallhosts have fortified themselves in a nest at the edge of our territory. The dense mist conceals them from you, but it is beginning to fade. Be patient. Soon, the way to the hosts will be clear.", "everything", QUEEN_MOTHER_ANNOUNCE)

/datum/game_mode/colonialmarines/forward_base/ares_conclude()
	marine_announcement("Well, marines, the regional relay is finally back online. I was halfway through getting your reinforcements moving when your all-clear came through. Seems you didn't need them after all. Saves me the trouble. Count your dead and send me the casualty reports. Cameron out.", "BRIGADIER GENERAL CAMERON - CHINOOK 91 GSO STATION", 'sound/AI/commandreport.ogg')

/datum/game_mode/colonialmarines/forward_base/pre_setup()
	. = ..()
	SSradio.include_reserved_in_available = TRUE
	SSradio.update_cache()
	for(var/obj/structure/machinery/computer/shuttle/dropship/flight/console in GLOB.machines)
		if(console.linked_lz && istype(get_area(console), /area/forward_base))
			active_lz = console
			break
	for(var/obj/effect/landmark/lv624/fog_blocker/fog in GLOB.landmarks_list)
		fog.time_to_dispel = FORWARD_BASE_FOG_DURATION

/datum/game_mode/colonialmarines/forward_base/post_setup()
	. = ..()
	var/datum/tech/arc/arc_tech = SStechtree.trees[TREE_MARINE]?.get_node(/datum/tech/arc)
	if(arc_tech)
		arc_tech.supply_pack_type = /datum/supply_packs/arc_components
		arc_tech.name = "ARC Components"
		arc_tech.node.name = arc_tech.name
		arc_tech.desc = "Purchases the components needed for the broken ARC in the base garage. Components are delivered through ASRS."
		arc_tech.announce_name = "ARC COMPONENTS AUTHORIZED"
		arc_tech.announce_message = "Replacement components for the base's ARC have been authorized and will be delivered through ASRS."
	if(GLOB.almayer_orbital_cannon)
		COOLDOWN_START(GLOB.almayer_orbital_cannon, ob_firing_cooldown, FORWARD_BASE_FOG_DURATION - ROUND_TIME)
	addtimer(CALLBACK(src, PROC_REF(disable_base_comms)), FORWARD_BASE_FOG_DURATION + FORWARD_BASE_COMMS_FAILURE - ROUND_TIME)
	addtimer(CALLBACK(src, PROC_REF(warn_resin_clear)), FORWARD_BASE_FOG_DURATION - ROUND_TIME)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(xeno_announcement), "The mist is almost gone. In one minute, the tallhosts will be exposed. Gather yourselves and prepare to tear their nest apart.", "everything", QUEEN_MOTHER_ANNOUNCE), FORWARD_BASE_FOG_DURATION - FORWARD_BASE_FOG_WARNING - ROUND_TIME)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(marine_announcement), "WARNING. HOSTILE CONTACT IMMINENT. Atmospheric obscuration is rapidly dissipating and will be lost within sixty seconds. ALL COMBAT PERSONNEL, assume defensive positions immediately.", "BASE PERIMETER ALERT", 'sound/effects/siren.ogg'), FORWARD_BASE_FOG_DURATION - FORWARD_BASE_FOG_WARNING - ROUND_TIME)
	var/obj/docking_port/stationary/marine_dropship/landing_zone = SSshuttle.getDock(active_lz.linked_lz)
	for(var/obj/docking_port/stationary/marine_dropship/landing_port in SSshuttle.stationary)
		if(!is_ground_level(landing_port.z))
			continue
		// Midway's ramp lowers to the mapped pad, one floor below its cabin.
		var/turf/cabin_level = SSmapping.get_turf_above(get_turf(landing_port))
		landing_port.forceMove(cabin_level)
		landing_port.area_type = cabin_level.loc.type
		landing_port.width = landing_zone.width
		landing_port.height = landing_zone.height
		landing_port.dwidth = landing_zone.dwidth
		landing_port.dheight = landing_zone.dheight
	SSshuttle.action_load(SSmapping.all_shuttle_templates[/datum/map_template/shuttle/midway], landing_zone)
	for(var/obj/structure/machinery/computer/shuttle/dropship/flight/console in GLOB.machines)
		console.time_lock = FORWARD_BASE_FOG_DURATION

/datum/game_mode/colonialmarines/forward_base/proc/disable_base_comms()
	marine_announcement("WARNING. BASE RELAY BACKUP BATTERY DEPLETED. Military radio coverage is offline. Recommended action: activate a civilian communications tower to restore communications through the colony network.", "BASE COMMUNICATIONS ALERT", 'sound/AI/commandreport.ogg')
	for(var/obj/structure/machinery/telecomms/relay/preset/tower/all/relay in GLOB.telecomms_list)
		if(istype(get_area(relay), /area/forward_base))
			relay.toggled = FALSE
			relay.update_state()

/datum/game_mode/colonialmarines/forward_base/warn_resin_clear(obj/docking_port/mobile/marine_dropship)
	if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/lz_weeding))
		return
	clear_proximity_resin()
	marine_announcement("WARNING. PERIMETER DECONTAMINATION ACTIVE. C10-W weedkiller is being dispersed around the base perimiter.", "BASE PERIMETER ALERT", 'sound/effects/rocketpod_fire.ogg')

/datum/game_mode/colonialmarines/forward_base/get_valid_sentry_turfs(left, bottom, z, width, height, list/structures_to_ignore)
	// Midway's landing surface is below the raised docking port.
	var/turf/landing_surface = SSmapping.get_turf_below(locate(left, bottom, z))
	return ..(left, bottom, landing_surface.z, width, height, structures_to_ignore)

/datum/game_mode/colonialmarines/forward_base/spawn_lz_sentry(turf/target, list/structures_to_break)
	var/obj/structure/machinery/sentry_holder/landing_zone/forward_base/holder = new(target)
	holder.deploy_sentry()

/datum/game_mode/colonialmarines/forward_base/is_holding(atom/target)
	var/turf/location = get_turf(target)
	if(!location)
		return FALSE
	if(SSinterior.in_interior(location))
		var/datum/interior/interior = SSinterior.get_interior_by_coords(location.x, location.y, location.z)
		if(interior?.exterior)
			location = get_turf(interior.exterior)
	for(var/obj/docking_port/mobile/marine_dropship/shuttle in SSshuttle.mobile)
		if(!shuttle.forward_base_lz || !is_reserved_level(shuttle.z))
			continue
		if(shuttle.is_in_shuttle_bounds(location) || (location in shuttle.assigned_transit?.reserved_area?.reserved_turfs))
			return TRUE
	return FALSE

/datum/game_mode/colonialmarines/forward_base/check_win()
	if(SSticker.current_state != GAME_STATE_PLAYING || round_finished)
		return
	if(ROUND_TIME < 10 MINUTES)
		return
	if(!count_marines(SSmapping.levels_by_any_trait(list(ZTRAIT_GROUND, ZTRAIT_RESERVED))))
		round_finished = MODE_INFESTATION_X_MAJOR
		return
	. = ..()
	if(round_finished)
		return
	var/datum/hive_status/main_hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
	if(!main_hive.see_humans_on_tacmap)
		var/living_humans = 0
		for(var/mob/living/carbon/human/human as anything in GLOB.alive_human_list)
			var/turf/human_turf = get_turf(human)
			if(!is_holding(human) && (is_ground_level(human_turf?.z) || is_reserved_level(human_turf?.z)))
				living_humans++
		if(living_humans < main_hive.get_real_total_xeno_count() * HIJACK_RATIO_FOR_TACMAP)
			main_hive.see_humans_on_tacmap = TRUE
			main_hive.tacmap_requires_queen = FALSE
			main_hive.tacmap_live_requires_queen_ovi = FALSE
			SEND_SIGNAL(main_hive, COMSIG_XENO_REVEAL_TACMAP)
			xeno_announcement("There is only a handful of tallhosts left, they are now visible on our hive mind map.", XENO_HIVE_NORMAL, SPAN_ANNOUNCEMENT_HEADER_BLUE("[QUEEN_MOTHER_ANNOUNCE]"))
	for(var/mob/living/carbon/human/human as anything in GLOB.human_mob_list)
		if(human.stat != DEAD && istype(get_area(human), /area/forward_base))
			base_empty_since = null
			return
	var/xeno_in_base = FALSE
	for(var/mob/living/carbon/xenomorph/xeno as anything in GLOB.living_xeno_list)
		if(xeno.stat == DEAD || (FACTION_MARINE in xeno.iff_tag?.faction_groups) || !istype(get_area(xeno), /area/forward_base))
			continue
		xeno_in_base = TRUE
		break
	if(!xeno_in_base)
		base_empty_since = null
		return
	if(isnull(base_empty_since))
		base_empty_since = world.time
	if(world.time >= base_empty_since + 5 MINUTES)
		round_finished = MODE_INFESTATION_X_MINOR

/datum/game_mode/colonialmarines/forward_base/check_finished()
	if(round_finished == MODE_INFESTATION_M_MAJOR)
		var/datum/hive_status/main_hive = GLOB.hive_datum[XENO_HIVE_NORMAL]
		if(main_hive.see_humans_on_tacmap)
			round_finished = MODE_INFESTATION_M_MINOR
	return ..()

/obj/structure/machinery/defenses/sentry/premade/deployable/colony/landing_zone/forward_base
	battery_duration = FORWARD_BASE_TURRET_BATTERY_DURATION

/obj/structure/machinery/sentry_holder/landing_zone/forward_base
	turret_path = /obj/structure/machinery/defenses/sentry/premade/deployable/colony/landing_zone/forward_base

#undef FORWARD_BASE_FOG_DURATION
#undef FORWARD_BASE_FOG_WARNING
#undef FORWARD_BASE_COMMS_FAILURE
#undef FORWARD_BASE_TURRET_BATTERY_DURATION
#undef FORWARD_BASE_PYLON_INTERVAL
#undef FORWARD_BASE_LARVA_INTERVAL
#undef FORWARD_BASE_LARVA_AMOUNT

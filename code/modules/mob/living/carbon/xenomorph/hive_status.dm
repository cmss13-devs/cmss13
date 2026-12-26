/datum/hive_status
	var/name = FACTION_XENOMORPH

	// Used for the faction of the xenomorph. Not recommended to modify.
	var/internal_faction

	/// Short Hive ID as string used in stats reporting
	var/reporting_id = "normal"

	var/hivenumber = XENO_HIVE_NORMAL
	var/mob/living/carbon/xenomorph/queen/living_xeno_queen
	var/mob/living/carbon/xenomorph/king/living_xeno_king
	var/egg_planting_range = 15

	/// Toggles for the hive that are reset on queen death unless hive_flags_locked
	var/hive_flags = XENO_SLASH_ALLOW_ALL|XENO_CONSTRUCTION_ALLOW_ALL|XENO_DECONSTRUCTION_ALLOW_ALL

	/// Whether hive_flags are locked (as in cannot be changed by a queen)
	var/hive_flags_locked = FALSE

	var/hive_orders = "" //What orders should the hive have
	var/color = null
	var/ui_color = null // Color for hive status collapsible buttons and xeno count list
	var/prefix = ""
	var/queen_leader_limit = 4
	var/list/open_xeno_leader_positions = list(1, 2, 3, 4) // Ordered list of xeno leader positions (indexes in xeno_leader_list) that are not occupied
	var/list/xeno_leader_list[4] // Ordered list (i.e. index n holds the nth xeno leader)
	var/stored_larva = 0

	///used by /datum/hive_status/proc/increase_larva_after_burst() to support non-integer increases to larva
	var/partial_larva = 0
	/// Assoc list of free slots available to specific castes
	var/list/free_slots = list(
		/datum/caste_datum/burrower = 1,
		/datum/caste_datum/hivelord = 1,
		/datum/caste_datum/carrier = 1,
	)
	/// Assoc list of slots currently used by specific castes (for calculating free_slot usage)
	var/list/used_slots = list()
	/// list of living tier2 xenos
	var/list/tier_2_xenos = list()
	/// list of living tier3 xenos
	var/list/tier_3_xenos = list()
	/// list of living xenos
	var/list/totalXenos = list()
	/// list of previously living xenos (hardrefs currently)
	var/list/total_dead_xenos = list()
	var/xeno_queen_timer
	var/isSlotOpen = TRUE //Set true for starting alerts only after the hive has reached its full potential
	var/obj/effect/alien/resin/special/pylon/core/hive_location = null //Set to ref every time a core is built, for defining the hive location

	/// Slots are divided by this value to reach final value.
	var/tier_slot_divisor = 1
	var/larva_gestation_multiplier = 1
	var/bonus_larva_spawn_chance = 1
	var/hijack_burrowed_surge = FALSE //at hijack, start spawning lots of burrowed
	/// how many burrowed is going to spawn during larva surge
	var/hijack_burrowed_left = 0

	var/dynamic_evolution = TRUE
	var/evolution_rate = 3 // Only has use if dynamic_evolution is false
	var/evolution_bonus = 0
	var/evolution_locked = FALSE

	var/allow_no_queen_actions = FALSE
	var/allow_no_queen_evo = FALSE
	var/evolution_without_ovipositor = TRUE //Temporary for the roundstart.
	/// Set to false if you want to prevent evolutions into Queens
	var/allow_queen_evolve = TRUE
	/// Set to true if you want to prevent bursts and spawns of new xenos. Will also prevent healing if the queen no longer exists
	var/hardcore = FALSE
	/// Set to false if you want to prevent getting burrowed larva from latejoin marines
	var/latejoin_burrowed = TRUE

	var/list/hive_inherited_traits

	// Cultist Info
	var/mob/living/carbon/leading_cult_sl

	//List of how many maximum of each special structure you can have
	var/list/hive_structures_limit = list(
		XENO_STRUCTURE_CORE = 1,
		XENO_STRUCTURE_CLUSTER = 8,
		XENO_STRUCTURE_EGGMORPH = 6,
		XENO_STRUCTURE_RECOVERY = 6,
		XENO_STRUCTURE_PLASMA_TREE = 3,
		XENO_STRUCTURE_PYLON = 2,
	)

	var/list/hive_structure_types = list(
		XENO_STRUCTURE_CORE = /datum/construction_template/xenomorph/core,
		XENO_STRUCTURE_CLUSTER = /datum/construction_template/xenomorph/cluster,
		XENO_STRUCTURE_EGGMORPH = /datum/construction_template/xenomorph/eggmorph,
		XENO_STRUCTURE_RECOVERY = /datum/construction_template/xenomorph/recovery,
		XENO_STRUCTURE_PLASMA_TREE = /datum/construction_template/xenomorph/plasma_tree,
	)

	var/list/list/hive_structures = list() //Stringref list of structures that have been built
	var/list/list/hive_constructions = list() //Stringref list of structures that are being built

	/// Lazylist of possible caste defines the hive disallows evolution to
	var/list/blacklisted_castes = ALL_PATHOGEN_CREATURES
	/// List of caste defines associated with a maximum capacity number.
	var/list/restricted_castes = null

	var/datum/hive_status_ui/hive_ui
	var/datum/mark_menu_ui/mark_ui
	var/datum/hive_faction_ui/faction_ui

	var/list/tunnels = list()

	var/list/allies = list()
	/// The list of factions this hive is forbidden to ally with.
	var/list/banned_allies
	/// Admin override var.
	var/allow_banned_allies = FALSE

	var/list/resin_marks = list()

	var/list/designer_marks = list()

	var/list/banished_ckeys = list()

	var/hivecore_cooldown = FALSE

	var/need_round_end_check = FALSE

	//Joining as Facehugger vars
	/// When can huggers join the round
	var/hugger_timelock = 15 MINUTES
	/// How many huggers can the hive support
	var/playable_hugger_limit = 0
	/// Minimum number of huggers available at any hive size
	var/playable_hugger_minimum = 2
	/// This number divides the total xenos counted for slots to give the max number of facehuggers
	var/playable_hugger_max_divisor = 4

	/// How many lesser drones the hive can support
	var/lesser_drone_limit = 0
	/// Slots available for lesser drones will never go below this number
	var/lesser_drone_minimum = 2
	/// This number divides the total xenos counted for slots to give the max number of lesser drones
	var/playable_lesser_drones_max_divisor = 3

	var/minimap_type = MINIMAP_FLAG_XENO

	/// Can this hive see humans on the tacmap
	var/see_humans_on_tacmap = FALSE

	/// Does the queen need to exist for xenos to see
	var/tacmap_requires_queen = TRUE
	/// Does the queen need to be on ovi for tacmap to be constantly updated
	var/tacmap_live_requires_queen_ovi = TRUE

	var/list/available_nicknumbers = list()


	/// Hive buffs
	var/buff_points = HIVE_STARTING_BUFFPOINTS
	var/max_buff_points = HIVE_MAX_BUFFPOINTS

	/// List of references to the currently active hivebuffs
	var/list/active_hivebuffs
	/// List of references to used hivebuffs
	var/list/used_hivebuffs
	/// List of references to used hivebuffs currently on cooldown
	var/list/cooldown_hivebuffs

	/// List of references to hive pylons active in the game world
	var/list/active_endgame_pylons

	/*Stores the image()'s for the xeno evolution radial menu
	To add an image for your caste - add an icon to icons/mob/xenos/radial_xenos.dmi
	Icon size should be 32x32, to make them fit within the radial menu border size your icon 22x22 and leave 10px transparent border.
	The name of the icon should be the same as the XENO_CASTE_ define for that caste eg. #define XENO_CASTE_DRONE "Drone"
	*/
	var/static/list/evolution_menu_images

	/// Has a King hatchery
	var/has_hatchery = FALSE

	// Hive Stat Modifiers
	// Makes sweeping increases/decreases to certain stats of Xenos in the Hive
	// Flat decreases obviously just need - added before the value (except for speed cause speed is special and needs the opposite)
	var/list/hive_stat_modifier_multiplier = list(
		"damage" = XENO_HIVE_STATMOD_MULT_NONE,
		"health" = XENO_HIVE_STATMOD_MULT_NONE,
		"armor" = XENO_HIVE_STATMOD_MULT_NONE,
		"explosivearmor" = XENO_HIVE_STATMOD_MULT_NONE,
		"plasmapool" = XENO_HIVE_STATMOD_MULT_NONE,
		"plasmagain" = XENO_HIVE_STATMOD_MULT_NONE,
		"speed" = XENO_HIVE_STATMOD_MULT_NONE,
		"evasion" = XENO_HIVE_STATMOD_MULT_NONE,
	)
	var/list/hive_stat_modifier_flat = list(
		"damage" = XENO_HIVE_STATMOD_FLAT_NONE,
		"health" = XENO_HIVE_STATMOD_FLAT_NONE,
		"armor" = XENO_HIVE_STATMOD_FLAT_NONE,
		"explosivearmor" = XENO_HIVE_STATMOD_FLAT_NONE,
		"plasmapool" = XENO_HIVE_STATMOD_FLAT_NONE,
		"plasmagain" = XENO_HIVE_STATMOD_FLAT_NONE,
		"speed" = XENO_HIVE_STATMOD_FLAT_NONE,
		"evasion" = XENO_HIVE_STATMOD_FLAT_NONE,
	)

/datum/hive_status/New()
	hive_ui = new(src)
	mark_ui = new(src)
	faction_ui = new(src)
	minimap_type = get_minimap_flag_for_faction(hivenumber)
	if(!internal_faction)
		internal_faction = name
	for(var/number in 1 to 999)
		available_nicknumbers += number
	LAZYINITLIST(active_hivebuffs)
	LAZYINITLIST(used_hivebuffs)
	LAZYINITLIST(active_endgame_pylons)

	if(hivenumber != XENO_HIVE_NORMAL)
		return

	if(!evolution_menu_images)
		evolution_menu_images = list()
		generate_evo_menu_images()

	RegisterSignal(SSdcs, COMSIG_GLOB_POST_SETUP, PROC_REF(post_setup))

	setup_banned_allies()

///Generate the image()'s required for the evolution radial menu.
/datum/hive_status/proc/generate_evo_menu_images()
	for(var/datum/caste_datum/caste as anything in subtypesof(/datum/caste_datum))
		evolution_menu_images[initial(caste.caste_type)] = image('icons/mob/xenos/radial_xenos.dmi', initial(caste.caste_type))

/datum/hive_status/proc/post_setup()
	SIGNAL_HANDLER

	setup_evolution_announcements()
	setup_pylon_limits()

/datum/hive_status/proc/setup_evolution_announcements()
	for(var/time in GLOB.xeno_evolve_times)
		if(time == "0")
			continue

		addtimer(CALLBACK(src, PROC_REF(announce_evolve_available), GLOB.xeno_evolve_times[time]), text2num(time))

/// Sets up limits on pylons in New() for potential futureproofing with more static comms
/datum/hive_status/proc/setup_pylon_limits()
	hive_structures_limit[XENO_STRUCTURE_PYLON] = length(GLOB.all_static_telecomms_towers) || 2

/datum/hive_status/proc/announce_evolve_available(list/datum/caste_datum/available_castes)

	var/list/castes_available = list()
	for(var/datum/caste_datum/current_caste as anything in available_castes)
		castes_available += initial(current_caste.caste_type)

	castes_available -= blacklisted_castes
	if(!length(castes_available))
		return

	var/castes = castes_available.Join(", ")
	xeno_message(SPAN_XENOANNOUNCE("The Hive is now strong enough to support: [castes]"))
	xeno_maptext("The Hive can now support: [castes]", "Hive Strengthening")
	evo_screech()

/datum/hive_status/proc/evo_screech()
	for(var/mob/current_mob as anything in GLOB.mob_list)
		if(!is_ground_level(current_mob.z))
			continue

		if(!current_mob.client)
			continue

		playsound_client(current_mob.client, get_sfx("evo_screech"), current_mob.loc, 70, "minor")

		if(ishuman_strict(current_mob))
			to_chat(current_mob, SPAN_HIGHDANGER("You hear a distant screech and feel your insides freeze up... something new is with you in this colony."))

		if(issynth(current_mob))
			to_chat(current_mob, SPAN_HIGHDANGER("You hear the distant call of an unknown bioform, it sounds like they're informing others to change form. You begin to analyze and decrypt the strange vocalization."))

/datum/hive_status/proc/setup_banned_allies()
	banned_allies = DEFAULT_ALLY_BAN_LIST
	banned_allies -= name

/// Adds a xeno to this hive
/datum/hive_status/proc/add_xeno(mob/living/carbon/xenomorph/X)
	if(!X || !istype(X))
		return

	// If the xeno is part of another hive, they should be removed from that one first
	if(X.hive && X.hive != src)
		X.hive.remove_xeno(X, TRUE)

	// Already in the hive
	if(X in totalXenos)
		return

	// Can only have one queen.
	if(isqueen(X))// || is_pathogen_overmind(X))
		if(!living_xeno_queen && !should_block_game_interaction(X)) // Don't consider xenos in admin level
			set_living_xeno_queen(X)

	X.hivenumber = hivenumber
	X.hive = src

	X.set_faction(internal_faction)

	if(X.hud_list)
		X.hud_update()

	var/area/A = get_area(X)
	if(!should_block_game_interaction(X) || (A.flags_atom & AREA_ALLOW_XENO_JOIN))
		totalXenos += X
		if(X.tier == 2)
			tier_2_xenos += X
		else if(X.tier == 3)
			tier_3_xenos += X

	// Xenos are a fuckfest of cross-dependencies of different datums that are initialized at different times
	// So don't even bother trying updating UI here without large refactors

/// Removes the xeno from the hive
/datum/hive_status/proc/remove_xeno(mob/living/carbon/xenomorph/xeno, hard = FALSE, light_mode = FALSE)
	if(!xeno || !istype(xeno))
		return

	// Make sure the xeno was in the hive in the first place
	if(!(xeno in totalXenos))
		return

	// This might be a redundant check now that Queen/Destroy() checks, but doesn't hurt to double check
	if(living_xeno_queen == xeno)
		var/mob/living/carbon/xenomorph/queen/next_queen = null
		for(var/mob/living/carbon/xenomorph/queen/queen in totalXenos)
			if(!should_block_game_interaction(queen) && queen != src && !QDELETED(queen))
				next_queen = queen
				break

		set_living_xeno_queen(next_queen) // either null or a queen

	// We allow "soft" removals from the hive (the xeno still retains information about the hive)
	// This is so that xenos can add themselves back to the hive if they should die or otherwise go "on leave" from the hive
	if(hard)
		xeno.hivenumber = 0
		xeno.hive = null
#ifndef UNIT_TESTS // Since this is a hard ref, we shouldn't confuse create_and_destroy
	else
		total_dead_xenos += xeno
#endif

	totalXenos -= xeno
	if(xeno.tier == 2)
		tier_2_xenos -= xeno
	else if(xeno.tier == 3)
		tier_3_xenos -= xeno

	// Only handle free slots if the xeno is not in tdome
	if(!should_block_game_interaction(xeno))
		var/selected_caste = GLOB.xeno_datum_list[xeno.caste_type]?.type
		if(used_slots[selected_caste])
			used_slots[selected_caste]--

	if(!light_mode)
		hive_ui.update_xeno_counts()
		hive_ui.xeno_removed(xeno)

/datum/hive_status/proc/set_living_xeno_queen(mob/living/carbon/xenomorph/queen/queen)
	if(!queen)
		SStracking.delete_leader("hive_[hivenumber]")
		SStracking.stop_tracking("hive_[hivenumber]", living_xeno_queen)
		SShive_status.wait = 10 SECONDS
	else
		SStracking.set_leader("hive_[hivenumber]", queen)
		SShive_status.wait = 2 SECONDS

	SEND_SIGNAL(src, COMSIG_HIVE_NEW_QUEEN, queen)
	living_xeno_queen = queen

	recalculate_hive()

/// SIGNAL_HANDLER for COMSIG_HIVE_NEW_QUEEN to handle a one-time refund of larva if there is no round start queen
/datum/hive_status/proc/grant_extra_larva_on_queen(datum/hive_status/hive, mob/living/carbon/xenomorph/queen/new_queen)
	SIGNAL_HANDLER

	if(!new_queen)
		return
	UnregisterSignal(src, COMSIG_HIVE_NEW_QUEEN)
	if(living_xeno_queen)
		return // If somehow we're swapping queens and this is somehow registered
	stored_larva++

/datum/hive_status/proc/recalculate_hive()
	//No leaders for a Hive without a Queen!
	queen_leader_limit = living_xeno_queen ? initial(queen_leader_limit) : 0

	if (length(xeno_leader_list) > queen_leader_limit)
		var/diff = 0
		for (var/i in queen_leader_limit + 1 to length(xeno_leader_list))
			if(!open_xeno_leader_positions.Remove(i))
				remove_hive_leader(xeno_leader_list[i])
			diff++
		xeno_leader_list.len -= diff // Changing the size of xeno_leader_list needs to go at the end or else it won't iterate through the list properly
	else if (length(xeno_leader_list) < queen_leader_limit)
		for (var/i in length(xeno_leader_list) + 1 to queen_leader_limit)
			open_xeno_leader_positions += i
			xeno_leader_list.len++

	hive_ui.update_all_data()

/datum/hive_status/proc/add_hive_leader(mob/living/carbon/xenomorph/xeno)
	if(!xeno)
		return FALSE //How did this even happen?
	if(!length(open_xeno_leader_positions))
		return FALSE //Too many leaders already (no available xeno leader positions)
	if(xeno.hive_pos != NORMAL_XENO)
		return FALSE //Already on the list
	var/leader_num = open_xeno_leader_positions[1]
	xeno_leader_list[leader_num] = xeno
	xeno.hive_pos = XENO_LEADER_HIVE_POS(leader_num)
	xeno.handle_xeno_leader_pheromones()
	xeno.hud_update() // To add leader star
	open_xeno_leader_positions -= leader_num

	xeno.update_minimap_icon()

	give_action(xeno, /datum/action/xeno_action/activable/info_marker)

	hive_ui.update_xeno_keys()
	return TRUE

/datum/hive_status/proc/remove_hive_leader(mob/living/carbon/xenomorph/xeno, light_mode = FALSE)
	if(!istype(xeno) || !IS_XENO_LEADER(xeno))
		return FALSE

	var/leader_num = GET_XENO_LEADER_NUM(xeno)

	xeno_leader_list[leader_num] = null

	if(!light_mode) // Don't run side effects during deletions. Better yet, replace all this by signals someday
		xeno.hive_pos = NORMAL_XENO
		xeno.handle_xeno_leader_pheromones()
		xeno.hud_update() // To remove leader star

	// Need to maintain ascending order of open_xeno_leader_positions
	for (var/i in 1 to queen_leader_limit)
		if (i > length(open_xeno_leader_positions) || open_xeno_leader_positions[i] > leader_num)
			open_xeno_leader_positions.Insert(i, leader_num)
			break

	if(!light_mode)
		hive_ui.update_xeno_keys()

	for(var/obj/effect/alien/resin/marker/leaderless_mark in resin_marks) //no resin_mark limit abuse
		if(leaderless_mark.createdby == xeno.nicknumber)
			qdel(leaderless_mark)

	xeno.update_minimap_icon()

	remove_action(xeno, /datum/action/xeno_action/activable/info_marker)

	return TRUE

/datum/hive_status/proc/replace_hive_leader(mob/living/carbon/xenomorph/original, mob/living/carbon/xenomorph/replacement)
	if(!replacement || replacement.hive_pos != NORMAL_XENO)
		return remove_hive_leader(original)

	var/leader_num = GET_XENO_LEADER_NUM(original)

	xeno_leader_list[leader_num] = replacement

	original.hive_pos = NORMAL_XENO
	original.handle_xeno_leader_pheromones()
	original.hud_update() // To remove leader star
	remove_action(original, /datum/action/xeno_action/activable/info_marker)

	replacement.hive_pos = XENO_LEADER_HIVE_POS(leader_num)
	replacement.handle_xeno_leader_pheromones()
	replacement.hud_update() // To add leader star
	give_action(replacement, /datum/action/xeno_action/activable/info_marker)

	hive_ui.update_xeno_keys()

/datum/hive_status/proc/handle_xeno_leader_pheromones()
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		xeno.handle_xeno_leader_pheromones()

/// Returns a count of xenos that can potentially evolve to queen (larva and tier 1 that aren't job banned)
/datum/hive_status/proc/get_potential_queen_count()
	var/potential_queens = 0
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(xeno.stat == DEAD)
			continue
		switch(xeno.tier)
			if(0)
				if(!islarva(xeno) || ispredalienlarva(xeno))
					continue
				if(xeno.client && xeno.ckey && !jobban_isbanned(xeno, XENO_CASTE_QUEEN))
					potential_queens++
			if(1)
				if(isnull(xeno.caste.evolves_to) || !length(xeno.caste.evolves_to))
					continue
				if(xeno.client && xeno.ckey && !jobban_isbanned(xeno, XENO_CASTE_QUEEN))
					potential_queens++
	return potential_queens

/*
 * Helper procs for the Hive Status UI
 * These are all called by the hive status UI manager to update its data
 */

/// Returns a list of how many of each caste of xeno there are, sorted by tier
/datum/hive_status/proc/get_xeno_counts()
	// Every caste is manually defined here so you get
	var/list/xeno_counts = list(
		// Yes, Queen is technically considered to be tier 0
		list(XENO_CASTE_LARVA = 0, XENO_CASTE_QUEEN = 0),
		list(XENO_CASTE_DRONE = 0, XENO_CASTE_RUNNER = 0, XENO_CASTE_SENTINEL = 0, XENO_CASTE_DEFENDER = 0),
		list(XENO_CASTE_HIVELORD = 0, XENO_CASTE_BURROWER = 0, XENO_CASTE_CARRIER = 0, XENO_CASTE_LURKER = 0, XENO_CASTE_SPITTER = 0, XENO_CASTE_WARRIOR = 0),
		list(XENO_CASTE_BOILER = 0, XENO_CASTE_CRUSHER = 0, XENO_CASTE_PRAETORIAN = 0, XENO_CASTE_RAVAGER = 0, XENO_CASTE_DESPOILER = 0),
	)

	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		//don't show xenos in the thunderdome when admins test stuff.
		if(should_block_game_interaction(xeno))
			var/area/cur_area = get_area(xeno)
			if(!(cur_area.flags_atom & AREA_ALLOW_XENO_JOIN))
				continue

		if(xeno.caste && xeno.counts_for_slots)
			xeno_counts[xeno.caste.tier+1][xeno.caste.caste_type]++

	return xeno_counts

/// Returns number of xenos in the given hive that are the searched caste.
/datum/hive_status/proc/get_caste_count(caste_to_check)
	if(!caste_to_check)
		return
	var/caste_count = 0
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		//don't show xenos in the thunderdome when admins test stuff.
		if(should_block_game_interaction(xeno))
			var/area/cur_area = get_area(xeno)
			if(!(cur_area.flags_atom & AREA_ALLOW_XENO_JOIN))
				continue

		if(xeno.caste && xeno.counts_for_slots && (xeno.caste.caste_type == caste_to_check))
			caste_count++

	return caste_count

/// Returns the full minimap icon as base64 string.
/datum/hive_status/proc/get_xeno_icons()
	// Must match hardcoded xeno counts order.
	var/list/xeno_icons = list(
		list(XENO_CASTE_LARVA = "", XENO_CASTE_QUEEN = "", XENO_CASTE_PREDALIEN_LARVA = "", XENO_CASTE_HELLHOUND = "", PATHOGEN_CREATURE_BURSTER = "", PATHOGEN_CREATURE_POPPER = "", PATHOGEN_CREATURE_ABER_BURSTER = "", PATHOGEN_CREATURE_ARCHON = "",),
		list(XENO_CASTE_DRONE = "", XENO_CASTE_RUNNER = "", XENO_CASTE_SENTINEL = "", XENO_CASTE_DEFENDER = "", XENO_CASTE_PREDALIEN = "", PATHOGEN_CREATURE_SPRINTER = "", PATHOGEN_CREATURE_NEOPHYTE = "", PATHOGEN_CREATURE_ABERRATION = ""),
		list(XENO_CASTE_HIVELORD = "", XENO_CASTE_BURROWER = "", XENO_CASTE_CARRIER = "", XENO_CASTE_LURKER = "", XENO_CASTE_SPITTER = "", XENO_CASTE_WARRIOR = "", PATHOGEN_CREATURE_NEOMORPH = "", PATHOGEN_CREATURE_BLIGHT = ""),
		list(XENO_CASTE_BOILER = "", XENO_CASTE_CRUSHER = "", XENO_CASTE_PRAETORIAN = "", XENO_CASTE_RAVAGER = "", XENO_CASTE_DESPOILER = "", PATHOGEN_CREATURE_CONDITOR = "", PATHOGEN_CREATURE_BRUTE = "", PATHOGEN_CREATURE_VENATOR = "", PATHOGEN_CREATURE_HARBINGER = ""),
	)

	for(var/caste in GLOB.xeno_datum_list)
		var/datum/caste_datum/caste_datum = GLOB.xeno_datum_list[caste]

		// Special castes like king will not show up.
		if(caste_datum.tier < 0 || caste_datum.tier >= length(xeno_icons) || !(caste_datum.caste_type in xeno_icons[caste_datum.tier+1]))
			continue

		xeno_icons[caste_datum.tier+1][caste_datum.caste_type] = GLOB.minimap_icons[caste_datum.minimap_icon]

	return xeno_icons

/// Returns the default minimap icon background, as specified on drone caste.
/datum/hive_status/proc/get_xeno_background()
	var/datum/caste_datum/drone = GLOB.xeno_datum_list[XENO_CASTE_DRONE]

	return GLOB.minimap_icons[drone.minimap_background]

/**
 * Returns a sorted list of some basic info (stuff that's needed for sorting) about all the xenos in the hive
 * The idea is that we sort this list, and use it as a "key" for all the other information (especially the nicknumber)
 * in the hive status UI. That way we can minimize the amount of sorts performed by only calling this when xenos are created/disposed
 */
/datum/hive_status/proc/get_xeno_keys()
	var/list/xenos = list()

	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(should_block_game_interaction(xeno))
			var/area/cur_area = get_area(xeno)
			if(!(cur_area.flags_atom & AREA_ALLOW_XENO_JOIN))
				continue

		if(!(xeno in GLOB.living_xeno_list))
			continue

		// This looks weird, but in DM adding List A to List B actually adds each item in List B to List A, not List B itself.
		// Having a nested list like this sort of tricks it into adding the list instead.
		// In this case this results in an array of different 'xeno' dictionaries, rather than just a dictionary.
		xenos += list(list(
			"nicknumber" = xeno.nicknumber,
			"tier" = xeno.tier, // This one is only important for sorting
			"is_leader" = (IS_XENO_LEADER(xeno)),
			"is_queen" = istype(xeno.caste, /datum/caste_datum/queen),
			"caste_type" = xeno.caste_type
		))

	// Make it all nice and fancy by sorting the list before returning it
	var/list/sorted_keys = sort_xeno_keys(xenos)
	if(length(sorted_keys))
		return sorted_keys
	return xenos

/**
 * This sorts the xeno info list by multiple criteria. Prioritized in order:
 * 1. Queen
 * 2. Leaders
 * 3. Tier
 * It uses a slightly modified insertion sort to accomplish this
 */
/datum/hive_status/proc/sort_xeno_keys(list/xenos)
	if(!length(xenos))
		return

	var/list/sorted_list = xenos.Copy()

	if(!length(sorted_list))
		return

	for(var/index in 2 to length(sorted_list))
		var/j = index

		while(j > 1)
			var/current = sorted_list[j]
			var/prev = sorted_list[j-1]

			// Queen comes first, always
			if(current["is_queen"])
				sorted_list.Swap(j-1, j)
				j--
				continue

			// don't muck up queen's slot
			if(prev["is_queen"])
				j--
				continue

			// Leaders before normal xenos
			if(!prev["is_leader"] && current["is_leader"])
				sorted_list.Swap(j-1, j)
				j--
				continue

			// Make sure we're only comparing leaders to leaders and non-leaders to non-leaders when sorting
			// This means we get leaders sorted first, then non-leaders sorted
			// Sort by tier first, higher tiers over lower tiers, and then by name alphabetically

			// Could not think of an elegant way to write this
			if(!(current["is_leader"]^prev["is_leader"])\
				&& (prev["tier"] < current["tier"]\
				|| prev["tier"] == current["tier"] && prev["caste_type"] > current["caste_type"]\
			))
				sorted_list.Swap(j-1, j)

			j--

	return sorted_list

/// Returns a list with some more info about all xenos in the hive
/datum/hive_status/proc/get_xeno_info()
	var/list/xenos = list()

	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(should_block_game_interaction(xeno))
			var/area/cur_area = get_area(xeno)
			if(!(cur_area.flags_atom & AREA_ALLOW_XENO_JOIN))
				continue

		var/xeno_name = xeno.name
		// goddamn fucking larvas with their weird ass maturing system
		// its name updates with its icon, unlike other castes which only update the mature/elder, etc. prefix on evolve
		if(istype(xeno, /mob/living/carbon/xenomorph/larva))
			xeno_name = "Larva ([xeno.nicknumber])"
		xenos["[xeno.nicknumber]"] = list(
			"name" = xeno_name,
			"strain" = xeno.get_strain_name(),
			"ref" = "\ref[xeno]"
		)

	return xenos

/datum/hive_status/proc/set_hive_location(obj/effect/alien/resin/special/pylon/core/C)
	if(!C || C == hive_location)
		return
	var/area/A = get_area(C)
	xeno_message(SPAN_XENOANNOUNCE("The Queen has set the hive location as \the [A]."), 3, hivenumber)
	hive_location = C
	hive_ui.update_hive_location()

/// Returns a list of xeno healths and locations
/datum/hive_status/proc/get_xeno_vitals()
	var/list/xenos = list()

	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(should_block_game_interaction(xeno))
			var/area/cur_area = get_area(xeno)
			if(!(cur_area.flags_atom & AREA_ALLOW_XENO_JOIN))
				continue

		if(!(xeno in GLOB.living_xeno_list))
			continue

		var/area/cur_area = get_area(xeno)
		var/area_name = "Unknown"
		if(cur_area)
			area_name = cur_area.name

		var/plasma_percent = -1
		if(xeno.plasma_max != 0)
			plasma_percent = round((xeno.plasma_stored / xeno.plasma_max) * 100, 1)

		xenos["[xeno.nicknumber]"] = list(
			"health" = round((xeno.health / xeno.maxHealth) * 100, 1),
			"plasma" = plasma_percent,
			"area" = area_name,
			"is_ssd" = (!xeno.client)
		)

	return xenos


/// Returns an assoc list of open slots and guaranteed slots left
/datum/hive_status/proc/get_tier_slots()
	var/list/slots = list(
		TIER_3 = list(
			OPEN_SLOTS = 0,
			GUARANTEED_SLOTS = list(),
		),
		TIER_2 = list(
			OPEN_SLOTS = 0,
			GUARANTEED_SLOTS = list(),
		),
	)

	var/used_tier_2_slots = length(tier_2_xenos)
	var/used_tier_3_slots = length(tier_3_xenos)

	for(var/caste_path in free_slots)
		var/slots_free = free_slots[caste_path]
		var/slots_used = used_slots[caste_path]
		var/datum/caste_datum/current_caste = caste_path
		if(slots_used)
			// Don't count any free slots in use
			switch(initial(current_caste.tier))
				if(2)
					used_tier_2_slots -= min(slots_used, slots_free)
				if(3)
					used_tier_3_slots -= min(slots_used, slots_free)
		if(slots_free <= slots_used)
			continue
		// Display any free slots available
		switch(initial(current_caste.tier))
			if(2)
				slots[TIER_2][GUARANTEED_SLOTS][initial(current_caste.caste_type)] = slots_free - slots_used
			if(3)
				slots[TIER_3][GUARANTEED_SLOTS][initial(current_caste.caste_type)] = slots_free - slots_used

	var/burrowed_factor = min(stored_larva, sqrt(4*stored_larva))
	var/effective_total = floor(burrowed_factor)
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(xeno.counts_for_slots)
			effective_total++

	// Tier 3 slots are always 20% of the total xenos in the hive
	slots[TIER_3][OPEN_SLOTS] = max(0, ceil(0.20*effective_total/tier_slot_divisor) - used_tier_3_slots)
	// Tier 2 slots are between 30% and 50% of the hive, depending
	// on how many T3s there are.
	slots[TIER_2][OPEN_SLOTS] = max(0, ceil(0.5*effective_total/tier_slot_divisor) - used_tier_2_slots - used_tier_3_slots)

	return slots

/datum/hive_status/proc/debug_tier_slots()
	var/used_tier_2_slots = length(tier_2_xenos)
	var/used_tier_3_slots = length(tier_3_xenos)

	for(var/caste_path in free_slots)
		var/slots_free = free_slots[caste_path]
		var/slots_used = used_slots[caste_path]
		var/datum/caste_datum/current_caste = caste_path
		if(slots_used)
			// Don't count any free slots in use
			switch(initial(current_caste.tier))
				if(2)
					used_tier_2_slots -= min(slots_used, slots_free)
				if(3)
					used_tier_3_slots -= min(slots_used, slots_free)
		if(slots_free <= slots_used)
			continue

	var/burrowed_factor = min(stored_larva, sqrt(4*stored_larva))
	var/effective_total = floor(burrowed_factor)
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(xeno.counts_for_slots)
			effective_total++

	message_admins(SPAN_WARNING("DEBUG: BURROW FACT: [burrowed_factor]"))
	message_admins(SPAN_WARNING("DEBUG: EFFECT TOTAL: [effective_total]"))
	message_admins(SPAN_WARNING("DEBUG: DIVISOR: [tier_slot_divisor]"))
	message_admins(SPAN_WARNING("DEBUG: TIER-3: [max(0, ceil(0.20*effective_total/tier_slot_divisor) - used_tier_3_slots)]"))
	message_admins(SPAN_WARNING("DEBUG: TIER-2: [max(0, ceil(0.5*effective_total/tier_slot_divisor) - used_tier_2_slots - used_tier_3_slots)]"))

	return


#undef TIER_3
#undef TIER_2
#undef OPEN_SLOTS
#undef GUARANTEED_SLOTS

/datum/hive_status/proc/can_build_structure(structure_name)
	if(!structure_name || !hive_structures_limit[structure_name])
		return FALSE
	if(get_structure_count(structure_name) >= hive_structures_limit[structure_name])
		return FALSE
	return TRUE

/datum/hive_status/proc/get_structure_count(structure_name)
	return length(hive_structures[structure_name]) + length(hive_constructions[structure_name])

/datum/hive_status/proc/has_structure(structure_name)
	if(!structure_name)
		return FALSE
	if(LAZYLEN(hive_structures[structure_name]))
		return TRUE
	return FALSE

/datum/hive_status/proc/add_construction(obj/effect/alien/resin/construction/S)
	if(!S || !S.template)
		return FALSE
	var/name_ref = initial(S.template.name)
	if(!hive_constructions[name_ref])
		hive_constructions[name_ref] = list()
	if(length(hive_constructions[name_ref]) >= hive_structures_limit[name_ref])
		return FALSE
	hive_constructions[name_ref] += src
	return TRUE

/datum/hive_status/proc/remove_construction(obj/effect/alien/resin/construction/S)
	if(!S || !S.template)
		return FALSE
	var/name_ref = initial(S.template.name)
	hive_constructions[name_ref] -= src
	return TRUE

/datum/hive_status/proc/add_special_structure(obj/effect/alien/resin/special/S)
	if(!S)
		return FALSE
	var/name_ref = initial(S.name)
	if(!hive_structures[name_ref])
		hive_structures[name_ref] = list()
	if(length(hive_structures[name_ref]) >= hive_structures_limit[name_ref])
		return FALSE
	hive_structures[name_ref] += S
	return TRUE

/datum/hive_status/proc/remove_special_structure(obj/effect/alien/resin/special/S)
	if(!S)
		return FALSE
	var/name_ref = initial(S.name)
	hive_structures[name_ref] -= S
	return TRUE

/datum/hive_status/proc/has_special_structure(name_ref)
	if(!name_ref || !LAZYLEN(hive_structures[name_ref]))
		return 0
	return length(hive_structures[name_ref])

/datum/hive_status/proc/abandon_on_hijack()
	var/area/hijacked_dropship = get_area(living_xeno_queen)
	if(!hijacked_dropship)
		return FALSE
	var/shipside_humans_weighted_count = 0
	var/xenos_count = 0
	for(var/name_ref in hive_structures)
		for(var/obj/effect/alien/resin/special/S in hive_structures[name_ref])
			if(get_area(S) == hijacked_dropship)
				continue
			S.hijack_delete = TRUE
			hive_structures[name_ref] -= S
			qdel(S)
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(get_area(xeno) != hijacked_dropship && xeno.loc && is_ground_level(xeno.loc.z) && !should_block_game_interaction(xeno))
			if(isfacehugger(xeno) || islesserdrone(xeno))
				to_chat(xeno, SPAN_XENOANNOUNCE("The Queen has left without you, you quickly find a hiding place to enter hibernation as you lose touch with the hive mind."))
				qdel(xeno)
				continue
			if(xeno.hunter_data.hunted && !isqueen(xeno))
				to_chat(xeno, SPAN_XENOANNOUNCE("The Queen has left without you, separating you from her hive! You must defend yourself from the headhunter before you can enter hibernation..."))
				xeno.set_hive_and_update(XENO_HIVE_FORSAKEN)
			else
				to_chat(xeno, SPAN_XENOANNOUNCE("The Queen has left without you, you quickly find a hiding place to enter hibernation as you lose touch with the hive mind."))
				if(xeno.hauled_mob?.resolve())
					xeno.release_haul(xeno.hauled_mob.resolve())
				qdel(xeno)
			stored_larva++
			continue
		if(xeno.tier >= 1)
			xenos_count++
	for(var/mob/living/potential_host as anything in GLOB.alive_mob_list)
		if(!is_ground_level(potential_host.z) || get_area(potential_host) == hijacked_dropship)
			continue
		var/obj/item/clothing/mask/facehugger/hugger = locate() in potential_host
		if(hugger && hugger.hivenumber == hivenumber)
			hugger.hivenumber = XENO_HIVE_FORSAKEN
		if(!(potential_host.status_flags & XENO_HOST))
			continue
		for(var/obj/item/alien_embryo/embryo in potential_host)
			if(embryo.hivenumber != hivenumber)
				continue
			embryo.hivenumber = XENO_HIVE_FORSAKEN
		potential_host.update_med_icon()
	for(var/mob/living/carbon/human/current_human as anything in GLOB.alive_human_list)
		if(!ishuman_strict(current_human))
			continue
		if(should_block_game_interaction(current_human))
			continue
		var/datum/job/job = GLOB.RoleAuthority.roles_for_mode[current_human.job]
		if(!job)
			continue
		var/turf/turf = get_turf(current_human)
		if(is_mainship_level(turf?.z))
			shipside_humans_weighted_count += job.role_weight
	hijack_burrowed_surge = TRUE
	hijack_burrowed_left = max(ceil(shipside_humans_weighted_count * 0.5) - xenos_count, 5)
	hivecore_cooldown = FALSE
	xeno_message(SPAN_XENOBOLDNOTICE("The weeds have recovered! A new hive core can be built!"),3,hivenumber)

	// No buffs in hijack
	for(var/datum/hivebuff/buff in active_hivebuffs)
		buff._on_cease()

/datum/hive_status/proc/bless_on_hijack()
	xeno_maptext("My Children, the time has come to assault the Metal Hive. Evolve now into castes best suited for the task!", "Queen Mother") // NOTE: sends a maptext to all xenos globally, hence not in below loop

	// Grant transmute
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(xeno.caste.tier < 1 || xeno.caste.tier > 3)
			continue

		if(get_action(xeno, /datum/action/xeno_action/onclick/transmute))
			continue

		var/datum/action/xeno_action/onclick/transmute/transmute_action = new()
		transmute_action.give_to(xeno)

	// Reset ovi & make combat effective queen
	if(living_xeno_queen)
		var/datum/action/xeno_action/onclick/grow_ovipositor/ovi_ability = get_action(living_xeno_queen, /datum/action/xeno_action/onclick/grow_ovipositor)
		ovi_ability?.reduce_cooldown(ovi_ability.xeno_cooldown)
		if(!living_xeno_queen.queen_aged)
			living_xeno_queen.make_combat_effective()

	// Buff evilution temporarily
	var/original_evilution = evolution_bonus
	override_evilution(XENO_HIJACK_EVILUTION_BUFF, TRUE)
	addtimer(CALLBACK(src, PROC_REF(override_evilution), original_evilution, FALSE), XENO_HIJACK_EVILUTION_TIME)

/datum/hive_status/proc/free_respawn(client/C)
	stored_larva++
	if(!hive_location || !hive_location.spawn_burrowed_larva(C.mob))
		stored_larva--
	else
		hive_ui.update_burrowed_larva()

/datum/hive_status/proc/respawn_on_turf(client/xeno_client, turf/spawning_turf)
	var/mob/living/carbon/xenomorph/larva/new_xeno = spawn_hivenumber_larva(spawning_turf, hivenumber)
	if(isnull(new_xeno))
		return FALSE

	if(!SSticker.mode.transfer_xeno(xeno_client.mob, new_xeno))
		qdel(new_xeno)
		return FALSE

	new_xeno.visible_message(SPAN_XENODANGER("A larva suddenly emerges from a dead husk!"),
	SPAN_XENOANNOUNCE("The hive has no core! You manage to emerge from your old husk as a larva!"))
	msg_admin_niche("[key_name(new_xeno)] respawned at \a [spawning_turf]. [ADMIN_JMP(spawning_turf)]")
	to_chat(new_xeno, SPAN_XENOANNOUNCE("Remember you should not be leaving the safety of the hive unless under threat, and should be keeping yourself safe until you evolve!"))
	playsound(new_xeno, 'sound/effects/xeno_newlarva.ogg', 50, 1)
	if(new_xeno.client?.prefs?.toggles_flashing & FLASH_POOLSPAWN)
		window_flash(new_xeno.client)

	hive_ui.update_burrowed_larva()

/datum/hive_status/proc/do_buried_larva_spawn(mob/xeno_candidate)
	var/spawning_area
	if(hive_location)
		spawning_area = hive_location
	else if(living_xeno_queen)
		spawning_area = living_xeno_queen
	else
		for(var/mob/living/carbon/xenomorpheus as anything in totalXenos)
			spawning_area = xenomorpheus
			if(islarva(xenomorpheus) || isxeno_builder(xenomorpheus)) //next to xenos that should be in a safe spot
				break
	if(!spawning_area)
		spawning_area = pick(GLOB.xeno_spawns) // ITS DEADPOP BOYS
	var/list/turf_list
	for(var/turf/open/open_turf in orange(3, spawning_area))
		if(istype(open_turf, /turf/open/space))
			continue
		LAZYADD(turf_list, open_turf)
	// just on the off-chance
	if(!LAZYLEN(turf_list))
		return FALSE
	var/turf/open/spawning_turf = pick(turf_list)

	var/mob/living/carbon/xenomorph/larva/new_xeno = spawn_hivenumber_larva(spawning_turf, hivenumber)
	if(isnull(new_xeno))
		return FALSE

	if(!SSticker.mode.transfer_xeno(xeno_candidate, new_xeno))
		qdel(new_xeno)
		return FALSE
	new_xeno.visible_message(SPAN_XENODANGER("A larva suddenly burrows out of \the [spawning_turf]!"),
	SPAN_XENODANGER("You burrow out of \the [spawning_turf] and awaken from your slumber. For the Hive!"))
	msg_admin_niche("[key_name(new_xeno)] burrowed out from \a [spawning_turf]. [ADMIN_JMP(spawning_turf)]")
	playsound(new_xeno, 'sound/effects/xeno_newlarva.ogg', 50, 1)
	to_chat(new_xeno, SPAN_XENOANNOUNCE("You are a xenomorph larva awakened from slumber!"))
	to_chat(new_xeno, SPAN_XENOANNOUNCE("Remember you should not be leaving the safety of the hive unless under threat, and should be keeping yourself safe until you evolve!"))
	if(new_xeno.client)
		if(new_xeno.client?.prefs?.toggles_flashing & FLASH_POOLSPAWN)
			window_flash(new_xeno.client)

	stored_larva--
	hive_ui.update_burrowed_larva()

/mob/living/proc/ally_of_hivenumber(hivenumber)
	var/datum/hive_status/indexed_hive = GLOB.hive_datum[hivenumber]
	if(!indexed_hive)
		return FALSE

	return indexed_hive.is_ally(src)

/datum/hive_status/proc/is_ally(mob/living/living_mob)
	if(isxeno(living_mob))
		var/mob/living/carbon/xenomorph/zenomorf = living_mob
		if(zenomorf.hivenumber == hivenumber)
			return !zenomorf.banished

	if(!living_mob.faction)
		return FALSE

	return faction_is_ally(living_mob.faction)

/datum/hive_status/proc/faction_is_ally(faction, ignore_queen_check = FALSE)
	if(faction == internal_faction)
		return TRUE
	if(!ignore_queen_check && !living_xeno_queen)
		return FALSE

	return allies[faction]

/datum/hive_status/proc/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	if(HAS_TRAIT(src, TRAIT_NO_HIVE_DELAY))
		return FALSE
	return TRUE

/datum/hive_status/proc/update_hugger_limit()
	var/countable_xeno_iterator = 0
	for(var/mob/living/carbon/xenomorph/cycled_xeno as anything in totalXenos)
		if(cycled_xeno.counts_for_slots)
			countable_xeno_iterator++

	playable_hugger_limit = max(floor(countable_xeno_iterator / playable_hugger_max_divisor), playable_hugger_minimum)

/datum/hive_status/proc/can_spawn_as_hugger(mob/dead/observer/user)
	if(!GLOB.hive_datum || ! GLOB.hive_datum[hivenumber])
		return FALSE

	if(jobban_isbanned(user, JOB_XENOMORPH)) // User is jobbanned
		to_chat(user, SPAN_WARNING("You are banned from playing aliens and cannot spawn as a xenomorph."))
		return FALSE

	if(world.time < hugger_timelock)
		to_chat(user, SPAN_WARNING("The hive cannot support facehuggers yet..."))
		return FALSE

	if(!user.bypass_time_of_death_checks_hugger)
		var/mob/living/carbon/human/original_human = user.mind?.original
		if(istype(original_human) && !original_human.undefibbable && !original_human.chestburst && HAS_TRAIT_FROM(original_human, TRAIT_NESTED, TRAIT_SOURCE_BUCKLE))
			to_chat(user, SPAN_WARNING("You cannot become a facehugger until you are no longer alive in a nest."))
			return FALSE

		if(world.time - user.client?.player_details.larva_pool_time < XENO_JOIN_DEAD_TIME)
			var/time_left = floor((user.client.player_details.larva_pool_time + XENO_JOIN_DEAD_TIME - world.time) / 10)
			to_chat(user, SPAN_WARNING("You ghosted too recently. You cannot become a facehugger until [XENO_JOIN_DEAD_TIME / 600] minutes have passed ([time_left] seconds remaining)."))
			return FALSE

		if(world.time - user.timeofdeath < JOIN_AS_FACEHUGGER_DELAY)
			var/time_left = floor((user.timeofdeath + JOIN_AS_FACEHUGGER_DELAY - world.time) / 10)
			to_chat(user, SPAN_WARNING("You ghosted too recently. You cannot become a facehugger until [JOIN_AS_FACEHUGGER_DELAY / 600] minutes have passed ([time_left] seconds remaining)."))
			return FALSE

	if(length(totalXenos) <= 0)
		//This is to prevent people from joining as Forsaken Huggers on the pred ship
		to_chat(user, SPAN_WARNING("The hive has fallen, you can't join it!"))
		return FALSE

	for(var/mob_name in banished_ckeys)
		if(banished_ckeys[mob_name] == user.ckey)
			to_chat(user, SPAN_WARNING("You are banished from the [name], you may not rejoin unless the Queen re-admits you or dies."))
			return FALSE

	update_hugger_limit()

	var/current_hugger_count = 0
	for(var/mob/mob as anything in totalXenos)
		if(isfacehugger(mob))
			current_hugger_count++
	if(playable_hugger_limit <= current_hugger_count)
		to_chat(user, SPAN_WARNING("\The [GLOB.hive_datum[hivenumber]] cannot support more facehuggers! Limit: <b>[current_hugger_count]/[playable_hugger_limit]</b>"))
		return FALSE

	if(tgui_alert(user, "Are you sure you want to become a facehugger?", "Confirmation", list("Yes", "No")) != "Yes")
		return FALSE

	if(!user.client)
		return FALSE

	return TRUE

/datum/hive_status/proc/get_current_playable_facehugger_count()
	var/count = 0
	for(var/mob/mob as anything in totalXenos)
		if(isfacehugger(mob))
			count++
	return count

/datum/hive_status/proc/spawn_as_hugger(mob/dead/observer/user, atom/A)
	var/mob/living/carbon/xenomorph/facehugger/hugger = new /mob/living/carbon/xenomorph/facehugger(A.loc, null, hivenumber)
	user.mind.transfer_to(hugger, TRUE)
	hugger.visible_message(SPAN_XENODANGER("A facehugger suddenly emerges out of \the [A]!"), SPAN_XENODANGER("You emerge out of \the [A] and awaken from your slumber. For the Hive!"))
	playsound(hugger, 'sound/effects/xeno_newlarva.ogg', 25, TRUE)
	hugger.generate_name()
	hugger.timeofdeath = user.timeofdeath // Keep old death time
	msg_admin_niche("[key_name(hugger)] has joined as a facehugger at ([A.x],[A.y],[A.z]).")

/datum/hive_status/proc/update_lesser_drone_limit()
	var/countable_xeno_iterator = 0
	for(var/mob/living/carbon/xenomorph/cycled_xeno as anything in totalXenos)
		if(cycled_xeno.counts_for_slots)
			countable_xeno_iterator++

	lesser_drone_limit = max(floor(countable_xeno_iterator / playable_lesser_drones_max_divisor), lesser_drone_minimum)

/datum/hive_status/proc/can_spawn_as_lesser_drone(mob/dead/observer/user, obj/effect/alien/resin/special/pylon/spawning_pylon)
	if(!GLOB.hive_datum || ! GLOB.hive_datum[hivenumber])
		return FALSE

	if(jobban_isbanned(user, JOB_XENOMORPH)) // User is jobbanned
		to_chat(user, SPAN_WARNING("You are banned from playing aliens and cannot spawn as a xenomorph."))
		return FALSE

	for(var/mob_name in banished_ckeys)
		if(banished_ckeys[mob_name] == user.ckey)
			to_chat(user, SPAN_WARNING("You are banished from \the [src], you may not rejoin unless the Queen re-admits you or dies."))
			return FALSE

	var/mob/living/carbon/human/original_human = user.mind?.original
	if(istype(original_human) && !original_human.undefibbable && !original_human.chestburst && HAS_TRAIT_FROM(original_human, TRAIT_NESTED, TRAIT_SOURCE_BUCKLE))
		to_chat(user, SPAN_WARNING("You cannot become a lesser drone until you are no longer alive in a nest."))
		return FALSE

	if(world.time - user.client?.player_details.larva_pool_time < XENO_JOIN_DEAD_TIME)
		var/time_left = floor((user.client.player_details.larva_pool_time + XENO_JOIN_DEAD_TIME - world.time) / 10)
		to_chat(user, SPAN_WARNING("You ghosted too recently. You cannot become a lesser drone until [XENO_JOIN_DEAD_TIME / 600] minutes have passed ([time_left] seconds remaining)."))
		return FALSE

	if(world.time - user.timeofdeath < JOIN_AS_LESSER_DRONE_DELAY)
		var/time_left = floor((user.timeofdeath + JOIN_AS_LESSER_DRONE_DELAY - world.time) / 10)
		to_chat(user, SPAN_WARNING("You ghosted too recently. You cannot become a lesser drone until [JOIN_AS_LESSER_DRONE_DELAY / 10] seconds have passed ([time_left] seconds remaining)."))
		return FALSE

	if(length(totalXenos) <= 0)
		to_chat(user, SPAN_WARNING("The hive has fallen, you can't join it!"))
		return FALSE

	if(!living_xeno_queen && !allow_no_queen_actions)
		to_chat(user, SPAN_WARNING("The selected hive does not have a Queen!"))
		return FALSE

	if(spawning_pylon.lesser_drone_spawns < 1)
		to_chat(user, SPAN_WARNING("The selected core or pylon does not have enough power for a lesser drone!"))
		return FALSE

	update_lesser_drone_limit()

	var/current_lesser_drone_count = 0
	for(var/mob/mob as anything in totalXenos)
		if(islesserdrone(mob))
			current_lesser_drone_count++

	if(lesser_drone_limit <= current_lesser_drone_count)
		to_chat(user, SPAN_WARNING("[GLOB.hive_datum[hivenumber]] cannot support more lesser drones! Limit: <b>[current_lesser_drone_count]/[lesser_drone_limit]</b>"))
		return FALSE

	if(!user.client)
		return FALSE

	return TRUE

/// Get amount of real xenos, don't count lessers/huggers
/datum/hive_status/proc/get_real_total_xeno_count()
	var/count = 0
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(xeno.counts_for_slots)
			count++
	return count

///Called by /obj/item/alien_embryo when a host is bursting to determine extra larva per burst
/datum/hive_status/proc/increase_larva_after_burst(is_nested)
	var/extra_per_burst = CONFIG_GET(number/extra_larva_per_burst)
	partial_larva += extra_per_burst
	if(is_nested)
		var/extra_per_nested_burst = CONFIG_GET(number/extra_larva_per_nested_burst)
		partial_larva += extra_per_nested_burst
	convert_partial_larva_to_full_larva()

///Called after times when partial larva are added to process them to stored larva
/datum/hive_status/proc/convert_partial_larva_to_full_larva()
	for(var/i = 1 to partial_larva)
		partial_larva--
		stored_larva++

/datum/hive_status/corrupted
	name = FACTION_XENOMORPH_CORRUPTED
	reporting_id = "corrupted"
	hivenumber = XENO_HIVE_CORRUPTED
	prefix = "Corrupted "
	color = "#80ff80"
	ui_color ="#4d994d"
	latejoin_burrowed = FALSE

	need_round_end_check = TRUE

	var/list/defectors = list()
	var/list/datum/weakref/personal_allies = list()

/datum/hive_status/corrupted/add_xeno(mob/living/carbon/xenomorph/xeno)
	. = ..()
	xeno.add_language(LANGUAGE_ENGLISH)
	LAZYORASSOC(xeno.language_flags, LANGUAGE_ENGLISH, LANGUAGE_HEAR_ONLY)

/datum/hive_status/corrupted/remove_xeno(mob/living/carbon/xenomorph/xeno, hard)
	. = ..()
	xeno.remove_language(LANGUAGE_ENGLISH)
	LAZYBITREMOVEASSOC(xeno.language_flags, LANGUAGE_ENGLISH, LANGUAGE_HEAR_ONLY)

/datum/hive_status/corrupted/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	if(!faction_is_ally(FACTION_MARINE, TRUE))
		return TRUE
	return FALSE

/datum/hive_status/corrupted/setup_banned_allies()
	banned_allies = list(FACTION_XENOMORPH_TUTORIAL, FACTION_XENOMORPH_HELLHOUNDS)

/datum/hive_status/alpha
	name = FACTION_XENOMORPH_ALPHA
	reporting_id = "alpha"
	hivenumber = XENO_HIVE_ALPHA
	prefix = "Alpha "
	color = "#ff4040"
	ui_color = "#992626"
	latejoin_burrowed = FALSE

	dynamic_evolution = FALSE

/datum/hive_status/bravo
	name = FACTION_XENOMORPH_BRAVO
	reporting_id = "bravo"
	hivenumber = XENO_HIVE_BRAVO
	prefix = "Bravo "
	color = "#ffff80"
	ui_color = "#99994d"
	latejoin_burrowed = FALSE

	dynamic_evolution = FALSE

/datum/hive_status/charlie
	name = FACTION_XENOMORPH_CHARLIE
	reporting_id = "charlie"
	hivenumber = XENO_HIVE_CHARLIE
	prefix = "Charlie "
	color = "#bb40ff"
	ui_color = "#702699"
	latejoin_burrowed = FALSE

	dynamic_evolution = FALSE

/datum/hive_status/delta
	name = FACTION_XENOMORPH_DELTA
	reporting_id = "delta"
	hivenumber = XENO_HIVE_DELTA
	prefix = "Delta "
	color = "#8080ff"
	ui_color = "#4d4d99"
	latejoin_burrowed = FALSE

	dynamic_evolution = FALSE

/datum/hive_status/kseries
	name = "K-Series Hive"
	reporting_id = "k-series"
	hivenumber = XENO_HIVE_K_SERIES
	prefix = "K-Series "
	color = "#ffff80"
	ui_color = "#99994d"
	latejoin_burrowed = FALSE

	dynamic_evolution = FALSE

/datum/hive_status/feral
	name = FACTION_XENOMORPH_FERAL
	reporting_id = "feral"
	hivenumber = XENO_HIVE_FERAL
	prefix = "Feral "
	color = "#828296"
	ui_color = "#828296"

	hive_flags = parent_type::hive_flags & ~(XENO_CONSTRUCTION_ALLOW_ALL|XENO_DECONSTRUCTION_ALLOW_ALL)
	dynamic_evolution = FALSE
	allow_no_queen_actions = TRUE
	allow_no_queen_evo = TRUE
	allow_queen_evolve = FALSE
	latejoin_burrowed = FALSE
	tacmap_requires_queen = FALSE
	tacmap_live_requires_queen_ovi = FALSE

/datum/hive_status/forsaken
	name = FACTION_XENOMORPH_FORSAKEN
	reporting_id = "forsaken"
	hivenumber = XENO_HIVE_FORSAKEN
	prefix = "Forsaken "
	color = "#cc8ec4"
	ui_color = "#cc8ec4"

	dynamic_evolution = FALSE
	allow_no_queen_actions = TRUE
	allow_no_queen_evo = TRUE
	allow_queen_evolve = FALSE
	latejoin_burrowed = FALSE
	see_humans_on_tacmap = TRUE
	tacmap_requires_queen = FALSE
	tacmap_live_requires_queen_ovi = FALSE
	evolution_locked = TRUE

	need_round_end_check = TRUE

	hive_stat_modifier_multiplier = list(
		"damage" = XENO_HIVE_STATMOD_MULT_NONE,
		"health" = XENO_HIVE_STATMOD_MULT_MED,
		"armor" = XENO_HIVE_STATMOD_MULT_NONE,
		"explosivearmor" = XENO_HIVE_STATMOD_MULT_NONE,
		"plasmapool" = XENO_HIVE_STATMOD_MULT_NONE,
		"plasmagain" = XENO_HIVE_STATMOD_MULT_LOW,
		"speed" = XENO_HIVE_STATMOD_MULT_NONE,
		"evasion" = XENO_HIVE_STATMOD_MULT_NONE,
	)
	hive_stat_modifier_flat = list(
		"damage" = XENO_HIVE_STATMOD_FLAT_10,
		"health" = XENO_HIVE_STATMOD_FLAT_NONE,
		"armor" = XENO_HIVE_STATMOD_FLAT_15,
		"explosivearmor" = XENO_HIVE_STATMOD_FLAT_30,
		"plasmapool" = XENO_HIVE_STATMOD_FLAT_NONE,
		"plasmagain" = XENO_HIVE_STATMOD_FLAT_NONE,
		"speed" = -XENO_HIVE_STATMOD_FLAT_LOWMED_SPEED,
		"evasion" = XENO_HIVE_STATMOD_FLAT_NONE,
	)

/datum/hive_status/forsaken/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	return FALSE

/datum/hive_status/tutorial
	name = FACTION_XENOMORPH_TUTORIAL
	reporting_id = "tutorial"
	hivenumber = XENO_HIVE_TUTORIAL
	prefix = "Inquisitive "
	latejoin_burrowed = FALSE

	dynamic_evolution = FALSE
	allow_queen_evolve = TRUE
	evolution_without_ovipositor = FALSE
	allow_no_queen_actions = TRUE

	///Can have many tutorials going at once.
	hive_structures_limit = list(
		XENO_STRUCTURE_CORE = 999,
		XENO_STRUCTURE_CLUSTER = 999,
		XENO_STRUCTURE_EGGMORPH = 999,
		XENO_STRUCTURE_RECOVERY = 999,
	)

/datum/hive_status/tutorial/setup_banned_allies()
	banned_allies = list("All")

/datum/hive_status/tutorial/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	return FALSE

/datum/hive_status/yautja
	name = FACTION_XENOMORPH_HELLHOUNDS
	reporting_id = "hellhounds"
	hivenumber = XENO_HIVE_YAUTJA
	internal_faction = FACTION_YAUTJA

	ui_color = "#135029"
	dynamic_evolution = FALSE
	allow_no_queen_actions = TRUE
	allow_no_queen_evo = TRUE
	allow_queen_evolve = FALSE
	latejoin_burrowed = FALSE
	tacmap_requires_queen = FALSE
	tacmap_live_requires_queen_ovi = FALSE

	need_round_end_check = TRUE

/datum/hive_status/yautja/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	return FALSE

/datum/hive_status/yautja_bad
	name = FACTION_XENOMORPH_BADBLOOD
	reporting_id = "enthralled"
	hivenumber = XENO_HIVE_YAUTJA_BADBLOOD
	internal_faction = FACTION_YAUTJA_BADBLOOD

	prefix = "Enthralled "

	color = "#cccc00"
	ui_color = "#135029"
	dynamic_evolution = FALSE
	allow_no_queen_actions = TRUE
	allow_no_queen_evo = FALSE
	evolution_rate = 0
	allow_queen_evolve = FALSE
	latejoin_burrowed = FALSE

	need_round_end_check = TRUE

	blacklisted_castes = list(
		XENO_CASTE_DRONE,
		XENO_CASTE_QUEEN,
		XENO_CASTE_BURROWER,
		XENO_CASTE_CARRIER,
		XENO_CASTE_HIVELORD,
	)

	hive_stat_modifier_multiplier = list(
		"damage" = XENO_HIVE_STATMOD_MULT_NONE,
		"health" = XENO_HIVE_STATMOD_MULT_MED,
		"armor" = XENO_HIVE_STATMOD_MULT_NONE,
		"explosivearmor" = XENO_HIVE_STATMOD_MULT_NONE,
		"plasmapool" = XENO_HIVE_STATMOD_MULT_NONE,
		"plasmagain" = XENO_HIVE_STATMOD_MULT_LOW,
		"speed" = XENO_HIVE_STATMOD_MULT_NONE,
		"evasion" = XENO_HIVE_STATMOD_MULT_NONE,
	)
	hive_stat_modifier_flat = list(
		"damage" = XENO_HIVE_STATMOD_FLAT_10,
		"health" = XENO_HIVE_STATMOD_FLAT_NONE,
		"armor" = XENO_HIVE_STATMOD_FLAT_15,
		"explosivearmor" = XENO_HIVE_STATMOD_FLAT_30,
		"plasmapool" = XENO_HIVE_STATMOD_FLAT_NONE,
		"plasmagain" = XENO_HIVE_STATMOD_FLAT_NONE,
		"speed" = -XENO_HIVE_STATMOD_FLAT_LOWMED_SPEED,
		"evasion" = XENO_HIVE_STATMOD_FLAT_NONE,
	)

/datum/hive_status/yautja_bad/add_xeno(mob/living/carbon/xenomorph/xeno)
	. = ..()
	xeno.handle_enthrall()

/datum/hive_status/yautja_bad/remove_xeno(mob/living/carbon/xenomorph/xeno, hard)
	. = ..()
	xeno.handle_dethrall()

/datum/hive_status/yautja_bad/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	return FALSE

/datum/hive_status/hunted
	name = FACTION_XENOMORPH_HUNTED
	reporting_id = "hunted"
	hivenumber = XENO_HIVE_HUNTED
	prefix = "Hunted "

	ui_color = "#135029"
	dynamic_evolution = FALSE
	allow_no_queen_actions = TRUE
	allow_no_queen_evo = TRUE
	allow_queen_evolve = FALSE
	latejoin_burrowed = FALSE
	tacmap_requires_queen = TRUE // No tacmap
	tacmap_live_requires_queen_ovi = TRUE // No tacmap!

	need_round_end_check = TRUE

	blacklisted_castes = list(
		XENO_CASTE_DRONE,
		XENO_CASTE_QUEEN,
		XENO_CASTE_BURROWER,
		XENO_CASTE_CARRIER,
		XENO_CASTE_HIVELORD,
	)

/datum/hive_status/hunted/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	return FALSE

/datum/hive_status/mutated
	name = FACTION_XENOMORPH_MUTATED
	reporting_id = "mutated"
	hivenumber = XENO_HIVE_MUTATED
	prefix = "Mutated "
	color = "#6abd99"
	ui_color = "#6abd99"

	hive_inherited_traits = list(TRAIT_XENONID, TRAIT_NO_COLOR)
	latejoin_burrowed = FALSE

/datum/hive_status/corrupted/tamed
	name = FACTION_XENOMORPH_TAMED
	reporting_id = "tamed"
	hivenumber = XENO_HIVE_TAMED
	prefix = "Tamed "
	color = "#80ff80"

	dynamic_evolution = FALSE
	allow_no_queen_actions = TRUE
	allow_no_queen_evo = TRUE
	allow_queen_evolve = FALSE
	latejoin_burrowed = FALSE
	tacmap_live_requires_queen_ovi = FALSE

	var/mob/living/carbon/human/leader
	var/list/allied_factions

// Tamed allies are handled differently.
/datum/hive_status/corrupted/tamed/setup_banned_allies()
	banned_allies = list("All")

/datum/hive_status/corrupted/tamed/New()
	. = ..()
	hive_structures_limit[XENO_STRUCTURE_EGGMORPH] = 0

/datum/hive_status/corrupted/tamed/proc/make_leader(mob/living/carbon/human/H)
	if(!istype(H))
		return

	if(leader)
		UnregisterSignal(leader, COMSIG_PARENT_QDELETING)

	leader = H
	RegisterSignal(leader, COMSIG_PARENT_QDELETING, PROC_REF(handle_qdelete))

/datum/hive_status/corrupted/tamed/proc/handle_qdelete(mob/living/carbon/human/H)
	SIGNAL_HANDLER

	if(H == leader)
		leader = null

	var/list/faction_groups = H.faction_group
	if(faction_groups)
		allied_factions = faction_groups.Copy()
		if(!(H.faction in allied_factions))
			allied_factions += H.faction

/datum/hive_status/corrupted/tamed/add_xeno(mob/living/carbon/xenomorph/X)
	. = ..()
	X.faction_group = allied_factions

/datum/hive_status/corrupted/tamed/remove_xeno(mob/living/carbon/xenomorph/X, hard)
	. = ..()
	X.faction_group = list(X.faction)

/datum/hive_status/corrupted/tamed/is_ally(mob/living/carbon/C)
	if(leader)
		if(C.faction in leader.faction_group)
			return TRUE

		if(C.faction == leader.faction)
			return TRUE
	else
		if(C.faction in allied_factions)
			return TRUE

	return ..()

/datum/hive_status/corrupted/renegade
	name = FACTION_XENOMORPH_RENEGADE
	reporting_id = "renegade"
	hivenumber = XENO_HIVE_RENEGADE
	prefix = "Renegade "
	color = "#ffae00"
	ui_color ="#ad732c"

	dynamic_evolution = FALSE
	allow_queen_evolve = FALSE
	allow_no_queen_evo = TRUE
	latejoin_burrowed = FALSE

/datum/hive_status/corrupted/renegade/New()
	. = ..()
	hive_structures_limit[XENO_STRUCTURE_EGGMORPH] = 0
	for(var/faction in FACTION_LIST_HUMANOID) //renegades allied to all humanoids, but it mostly affects structures. Their ability to attack humanoids and other xenos (including of the same hive) depends on iff settings
		allies[faction] = TRUE

/datum/hive_status/corrupted/renegade/setup_banned_allies()
	banned_allies = FACTION_LIST_XENOMORPH

/datum/hive_status/corrupted/renegade/can_spawn_as_hugger(mob/dead/observer/user)
	to_chat(user, SPAN_WARNING("The [name] cannot support facehuggers."))
	return FALSE

/datum/hive_status/corrupted/renegade/proc/iff_protection_check(mob/living/carbon/xenomorph/xeno, mob/living/carbon/attempt_harm_mob)
	if(xeno == attempt_harm_mob)
		return TRUE //you cannot hurt yourself...
	if(!xeno.iff_tag)
		return FALSE //can attack anyone if you don't have iff tag
	if(isxeno(attempt_harm_mob))
		var/mob/living/carbon/xenomorph/target_xeno = attempt_harm_mob
		if(!target_xeno.iff_tag)
			return FALSE //can attack any xeno who don't have iff tag
		for(var/faction in xeno.iff_tag.faction_groups)
			if(faction in target_xeno.iff_tag.faction_groups)
				return TRUE //cannot attack xenos with same iff setting
		return FALSE
	for(var/faction in xeno.iff_tag.faction_groups)
		if(faction in attempt_harm_mob.faction_group)
			return TRUE //cannot attack mob if iff is set to at least one of its factions
	return FALSE

/datum/hive_status/corrupted/renegade/faction_is_ally(faction, ignore_queen_check = TRUE)
	return ..()

/datum/hive_status/proc/break_all_alliances()
	var/broken_alliances = FALSE
	for(var/faction in allies)
		if(!allies[faction])
			continue
		change_stance(faction, FALSE)
		broken_alliances = TRUE
	return broken_alliances

/datum/hive_status/proc/on_queen_death() //on queen's death
	if(allow_no_queen_actions || living_xeno_queen)
		return

	if(break_all_alliances())
		xeno_message(SPAN_XENOANNOUNCE("With the death of the Queen, all alliances have been broken."), 3, hivenumber)

/datum/hive_status/proc/change_stance(faction, should_ally)
	if(faction == name)
		return
	if(!allow_banned_allies && should_ally && (("All" in banned_allies) || (faction in banned_allies)))
		return
	if(allies[faction] == should_ally)
		return
	allies[faction] = should_ally

	if(living_xeno_queen)
		if(allies[faction])
			xeno_message(SPAN_XENOANNOUNCE("Our Queen set up an alliance with [faction]!"), 3, hivenumber)
		else
			xeno_message(SPAN_XENOANNOUNCE("Our Queen broke the alliance with [faction]!"), 3, hivenumber)

	for(var/number in GLOB.hive_datum)
		var/datum/hive_status/target_hive = GLOB.hive_datum[number]
		if(target_hive.name != faction)
			continue
		if(!target_hive.living_xeno_queen && !target_hive.allow_no_queen_actions)
			return
		if(allies[faction])
			xeno_message(SPAN_XENOANNOUNCE("We sense that [name] [living_xeno_queen ? "Queen " : ""]set up an alliance with us!"), 3, target_hive.hivenumber)
			return

		xeno_message(SPAN_XENOANNOUNCE("We sense that [name] [living_xeno_queen ? "Queen " : ""]broke the alliance with us!"), 3, target_hive.hivenumber)
		if(target_hive.allies[name]) //autobreak alliance on betrayal
			target_hive.change_stance(name, FALSE)

/datum/hive_status/corrupted/change_stance(faction, should_ally)
	. = ..()
	if(allies[faction])
		return
	if(!(faction in FACTION_LIST_HUMANOID))
		return

	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos) // handle defecting xenos on betrayal
		if(!xeno.iff_tag)
			continue
		if(!(faction in xeno.iff_tag.faction_groups))
			continue
		if(xeno in defectors)
			continue
		if(xeno.caste_type == XENO_CASTE_QUEEN)
			continue
		INVOKE_ASYNC(src, PROC_REF(give_defection_choice), xeno, faction)
	addtimer(CALLBACK(src, PROC_REF(handle_defectors), faction), 11 SECONDS)

/datum/hive_status/corrupted/proc/give_defection_choice(mob/living/carbon/xenomorph/xeno, faction)
	if(tgui_alert(xeno, "Our Queen has broken the alliance with \the [faction]. The device inside our carapace begins to suppress our connection with the Hive. Do we remove it and follow the Queen?", "Alliance broken!", list("Obey the Queen", "Obey the talls"), 10 SECONDS) == "Obey the talls")
		if(!xeno.iff_tag)
			to_chat(xeno, SPAN_XENOWARNING("It's too late now. The device is gone and our service to the Queen continues."))
			return
		defectors += xeno
		xeno.set_hive_and_update(XENO_HIVE_RENEGADE)
		to_chat(xeno, SPAN_XENOANNOUNCE("You lost the connection with your Hive. Now you have no Queen, only your masters.")) //No longer a hivemind. You're an individual now. First person pronouns!
		to_chat(xeno, SPAN_NOTICE("Your instincts have changed. You are compelled to protect [english_list(xeno.iff_tag.faction_groups, "no one")]."))
		return
	xeno.visible_message(SPAN_XENOWARNING("[xeno] rips out [xeno.iff_tag]!"), SPAN_XENOWARNING("We rip out [xeno.iff_tag]! For the Hive!"))
	xeno.adjustBruteLoss(50)
	xeno.updatehealth()
	xeno.iff_tag.forceMove(get_turf(xeno))
	xeno.iff_tag = null

/datum/hive_status/corrupted/proc/handle_defectors(faction)
	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		if(!xeno.iff_tag)
			continue
		if(xeno in defectors)
			continue
		if(!(faction in xeno.iff_tag.faction_groups))
			continue
		xeno.visible_message(SPAN_XENOWARNING("[xeno] rips out [xeno.iff_tag]!"), SPAN_XENOWARNING("We rip out [xeno.iff_tag]! For the hive!"))
		xeno.adjustBruteLoss(50)
		xeno.updatehealth()
		xeno.iff_tag.forceMove(get_turf(xeno))
		xeno.iff_tag = null
	if(!length(defectors))
		return

	xeno_message(SPAN_XENOANNOUNCE("We sense that [english_list(defectors)] turned their backs against their sisters and the Queen in favor of their slavemasters!"), 3, hivenumber)
	if(faction == FACTION_MARINE && ares_can_interface())
		marine_announcement("The advanced IFF Xenomorph tagging technology has detected hostile intentions and successfully suppressed the psychic link of [length(defectors)] lifeform\s. The collaborative lifeforms are given designation Renegades. Full cooperation is to be expected.", MAIN_AI_SYSTEM)
	defectors.Cut()

/datum/hive_status/corrupted/proc/add_personal_ally(mob/living/ally)
	personal_allies += WEAKREF(ally)
	ally.status_flags |= CORRUPTED_ALLY
	ally.med_hud_set_status()
	xeno_message(SPAN_XENOANNOUNCE("Our Queen proclaimed [ally] our ally! We must not harm them."), 3, hivenumber)

/datum/hive_status/corrupted/proc/remove_personal_ally(datum/weakref/ally_ref)
	personal_allies -= ally_ref
	var/mob/living/ally = ally_ref.resolve()
	if(ally)
		ally.status_flags &= ~CORRUPTED_ALLY
		ally.med_hud_set_status()
	xeno_message(SPAN_XENOANNOUNCE("Our Queen has declared that [ally] is no longer our ally!"), 3, hivenumber)

/datum/hive_status/corrupted/proc/clear_personal_allies(death = FALSE)
	for(var/datum/weakref/ally_ref in personal_allies)
		var/mob/living/ally = ally_ref.resolve()
		if(!ally)
			continue
		ally.status_flags &= ~CORRUPTED_ALLY
		ally.med_hud_set_status()
	personal_allies.Cut()
	if(!death)
		xeno_message(SPAN_XENOANNOUNCE("Our Queen has broken all personal alliances with the talls! Favoritism is no more."), 3, hivenumber)
		return
	xeno_message(SPAN_XENOWARNING("With the death of the Queen, her friends no longer matter to us."), 3, hivenumber)

/datum/hive_status/corrupted/is_ally(mob/living/living_mob)
	if(living_mob.status_flags & CORRUPTED_ALLY)
		return TRUE
	return ..()

/datum/hive_status/proc/override_evilution(evil, override)
	if(SSxevolution)
		SSxevolution.override_power(hivenumber, evil, override)

/datum/hive_status/corrupted/on_queen_death()
	..()
	if(!length(personal_allies))
		return
	clear_personal_allies(TRUE)


/// Get a list of hivebuffs which can be bought now.
/datum/hive_status/proc/get_available_hivebuffs(admin)
	var/list/potential_hivebuffs = subtypesof(/datum/hivebuff)

	// First check if we any pylons which are capable of supporting hivebuffs
	if(!LAZYLEN(active_endgame_pylons) && !admin)
		return

	for(var/datum/hivebuff/possible_hivebuff as anything in potential_hivebuffs)
		if(possible_hivebuff == /datum/hivebuff/hive_surge)
			var/datum/game_mode/colonialmarines/forward_base/mode = SSticker.mode
			if(!istype(mode) || hivenumber != XENO_HIVE_NORMAL || !mode.hive_pylons_charged)
				potential_hivebuffs -= possible_hivebuff
				continue
		// Round isn't old enough yet
		if(ROUND_TIME < initial(possible_hivebuff.roundtime_to_enable) && !admin)
			potential_hivebuffs -= possible_hivebuff
			continue

		// If there are enough pylons
		if(initial(possible_hivebuff.number_of_required_pylons) > LAZYLEN(active_endgame_pylons) && !admin)
			potential_hivebuffs -= possible_hivebuff
			continue

		// Prevent the same lineage of buff in active hivebuffs (e.g. no minor and major health allowed)
		var/already_active = FALSE
		for(var/datum/hivebuff/buff as anything in active_hivebuffs)
			if(istype(buff, possible_hivebuff))
				already_active = TRUE
				break
			if(ispath(possible_hivebuff, buff.type))
				already_active = TRUE
				break
		if(already_active)
			potential_hivebuffs -= possible_hivebuff
			continue

		//If this buff isn't combineable, check if any other active hivebuffs aren't combineable
		if(!initial(possible_hivebuff.is_combineable))
			var/found_conflict = FALSE
			for(var/datum/hivebuff/active_hivebuff in active_hivebuffs)
				if(!active_hivebuff.is_combineable)
					found_conflict = TRUE
					break
			if(found_conflict)
				potential_hivebuffs -= possible_hivebuff
				continue

		// If the buff is not reusable check against used hivebuffs.
		if(!initial(possible_hivebuff.is_reusable) && !admin)
			if(locate(possible_hivebuff) in used_hivebuffs)
				potential_hivebuffs -= possible_hivebuff
				continue

		// If the buff is admin only
		if(possible_hivebuff.is_admin_exclusive && !admin)
			potential_hivebuffs -= possible_hivebuff
			continue

	return potential_hivebuffs

/datum/hive_status/proc/attempt_apply_hivebuff(datum/hivebuff/hivebuff_type, mob/living/carbon/xenomorph/purchasing_player, obj/effect/alien/resin/special/pylon/endgame/purchased_pylon)
	var/datum/hivebuff/new_buff = new hivebuff_type(src)
	if(!new_buff._on_engage(purchasing_player, purchased_pylon))
		qdel(new_buff)
		return FALSE
	return TRUE

/datum/hive_status/proc/attempt_apply_hivebuff_admin(datum/hivebuff/hivebuff_type, mob/purchasing_admin, obj/effect/alien/resin/special/pylon/endgame/purchased_pylon)
	var/datum/hivebuff/new_buff = new hivebuff_type(src)
	new_buff.engage_flavourmessage = replacetext(new_buff.engage_flavourmessage, "The Queen", "Queen Mother")
	if(!new_buff._on_engage_admin(purchasing_admin, purchased_pylon))
		qdel(new_buff)
		return FALSE
	return TRUE

/// Call this to perform antidelay checks for this hive when a person dies or is nested (force to ignore checking person)
/datum/hive_status/proc/check_antidelay(mob/living/carbon/human/person, force)
	var/is_forward_base = istype(SSticker.mode, /datum/game_mode/colonialmarines/forward_base)
	if(!force && !is_forward_base && !ishuman_strict(person))
		return

	var/turf/person_loc = get_turf(person)
	if(!force && SSinterior.in_interior(person_loc))
		var/datum/interior/current_interior = SSinterior.get_interior_by_coords(person_loc.x, person_loc.y, person_loc.z)
		if(current_interior?.exterior)
			person_loc = current_interior.exterior.loc

	var/survive_mode = MODE_HAS_FLAG(MODE_SURVIVE)
	var/relevant_z = force || is_mainship_level(person_loc.z) || (survive_mode && is_ground_level(person_loc.z))
	if(is_forward_base)
		relevant_z = force || is_ground_level(person_loc.z) || is_reserved_level(person_loc.z)
	if((SSticker.mode?.is_in_endgame || survive_mode || is_forward_base) && SSticker.current_state != GAME_STATE_FINISHED && relevant_z)
		var/mob/last_living_human
		var/human_count = 0

		for(var/mob/living/carbon/human/cur_human as anything in GLOB.alive_human_list)
			if(is_forward_base)
				var/turf/human_turf = get_turf(cur_human)
				if(!is_ground_level(human_turf?.z) && !is_reserved_level(human_turf?.z))
					continue
				if(SSticker.mode.is_holding(cur_human))
					continue
			else if(!survive_mode)
				if(!is_mainship_level(cur_human.z)) // This doesn't detect lockers or vans
					continue
			else
				if(!is_ground_level(cur_human.z)) // This doesn't detect lockers or vans
					continue
			if(!is_forward_base && HAS_TRAIT(cur_human, TRAIT_NESTED))
				continue
			if(!is_forward_base && !ishuman_strict(cur_human))
				continue
			human_count++
			if(last_living_human && see_humans_on_tacmap)
				last_living_human = null
				break
			last_living_human = cur_human

		if(!see_humans_on_tacmap && human_count < (get_real_total_xeno_count() * HIJACK_RATIO_FOR_TACMAP))
			xeno_announcement("There is only a handful of tallhosts left, they are now visible on our hive mind map.", XENO_HIVE_NORMAL, SPAN_ANNOUNCEMENT_HEADER_BLUE("[QUEEN_MOTHER_ANNOUNCE]"))
			see_humans_on_tacmap = TRUE
			tacmap_requires_queen = FALSE
			tacmap_live_requires_queen_ovi = FALSE
			SEND_SIGNAL(src, COMSIG_XENO_REVEAL_TACMAP)

		if(last_living_human && human_count == 1)
			if((GLOB.last_qm_callout + 2 MINUTES) < world.time)
				GLOB.last_qm_callout = world.time
				// Tell the xenos where the human is.
				xeno_announcement("I sense the last tallhost hiding in [get_area_name(last_living_human)].", XENO_HIVE_NORMAL, SPAN_ANNOUNCEMENT_HEADER_BLUE("[QUEEN_MOTHER_ANNOUNCE]"))
				// Tell the human he is the last guy.
				if(last_living_human.client)
					to_chat(last_living_human, SPAN_ANNOUNCEMENT_HEADER_BLUE("Panic creeps up your spine. You realize that you are the last survivor."))
				//tell the ghosts
				notify_ghosts(header = "Last Human", message = "There is only one person left: [last_living_human.real_name]!", source = last_living_human, action = NOTIFY_ORBIT)
			//disable delaycloaks
			var/mob/living/carbon/human/delayer = last_living_human
			if(istype(delayer.back, /obj/item/storage/backpack/marine/satchel/scout_cloak))
				var/obj/item/storage/backpack/marine/satchel/scout_cloak/delayer_cloak = delayer.back
				if(delayer_cloak.camo_active)
					if(is_forward_base)
						delayer_cloak.cloak_cooldown = 0
					delayer_cloak.deactivate_camouflage(delayer)
				if((delayer_cloak.cloak_cooldown - world.time) < 30 MINUTES)
					to_chat(delayer, SPAN_WARNING("Your [delayer_cloak] fizzles out and breaks!"))
				delayer_cloak.cloak_cooldown = world.time + 1 HOURS //fuck you
			if(istype(delayer.wear_suit, /obj/item/clothing/suit/storage/marine/ghillie))
				var/obj/item/clothing/suit/storage/marine/ghillie/delayer_armour = delayer.wear_suit
				if(delayer_armour.camo_active)
					delayer_armour.deactivate_camouflage(delayer)
				if(delayer_armour.can_camo)
					delayer_armour.can_camo = FALSE //fuck you
					to_chat(delayer, SPAN_WARNING("Your [delayer_armour]'s camo system breaks!"))

//Xeno Resin Mark Shit, the very best place for it too :0)
//Defines at the bottom of this list here will show up at the top in the mark menu
/datum/xeno_mark_define
	var/name = "xeno_declare"
	var/icon_state = "empty"
	var/desc = "Xenos make psychic markers with this meaning as positional lasting communication to eachother."

/datum/xeno_mark_define/fortify
	name = "Fortify"
	desc = "Fortify this area!"
	icon_state = "fortify"

/datum/xeno_mark_define/weeds
	name = "Need Weeds"
	desc = "Need weeds here!"
	icon_state = "weed"

/datum/xeno_mark_define/nest
	name = "Nest"
	desc = "Nest enemies here!"
	icon_state = "nest"

/datum/xeno_mark_define/hosts
	name = "Hosts"
	desc = "Hosts here!"
	icon_state = "hosts"

/datum/xeno_mark_define/aide
	name = "Aide"
	desc = "Aide here!"
	icon_state = "aide"

/datum/xeno_mark_define/defend
	name = "Defend"
	desc = "Defend the hive here!"
	icon_state = "defend"

/datum/xeno_mark_define/danger
	name = "Danger Warning"
	desc = "Caution, danger here!"
	icon_state = "danger"

/datum/xeno_mark_define/rally
	name = "Rally"
	desc = "Group up here!"
	icon_state = "rally"

/datum/xeno_mark_define/hold
	name = "Hold"
	desc = "Hold this area!"
	icon_state = "hold"

/datum/xeno_mark_define/ambush
	name = "Ambush"
	desc = "Ambush the enemy here!"
	icon_state = "ambush"
/datum/xeno_mark_define/attack
	name = "Attack"
	desc = "Attack the enemy here!"
	icon_state = "attack"

/datum/hive_status/pathogen
	name = FACTION_PATHOGEN
	reporting_id = "pathogen"
	hivenumber = XENO_HIVE_PATHOGEN
	prefix = ""
	color = "#bdc9c4"
	ui_color = "#bdc9c4"

	hive_inherited_traits = list(TRAIT_NO_COLOR)
	latejoin_burrowed = FALSE
	allow_no_queen_actions = TRUE
	allow_queen_evolve = FALSE
	allow_no_queen_evo = TRUE
	queen_leader_limit = 5

	hive_flags = XENO_SLASH_ALLOW_ALL|XENO_CONSTRUCTION_ALLOW_ALL|XENO_DECONSTRUCTION_ALLOW_ALL

	larva_gestation_multiplier = 1.2

	hive_orders = "Kill everyone and everything."

	free_slots = list(
		PATHOGEN_CREATURE_NEOMORPH = 2,
		PATHOGEN_CREATURE_CONDITOR = 2,
	)

	restricted_castes = list(
		PATHOGEN_CREATURE_ARCHON = 1,
		PATHOGEN_CREATURE_HARBINGER = 2,
	)
	blacklisted_castes = ALL_XENO_CASTES

	tier_slot_divisor = 1.5 // Experimental change.

	hive_structures_limit = list(
		PATHOGEN_STRUCTURE_CORE = 1,
		PATHOGEN_STRUCTURE_COCOON = 6,
		PATHOGEN_STRUCTURE_CLUSTER = 8,
		PATHOGEN_STRUCTURE_PYLON = 2,
		PATHOGEN_STRUCTURE_RECOVERY = 6,
		PATHOGEN_STRUCTURE_SPORECASTER = 3,
		PATHOGEN_STRUCTURE_FOGGER = 3,
	)

	hive_structure_types = list(
		PATHOGEN_STRUCTURE_CORE = /datum/construction_template/xenomorph/pathogen_core,
		PATHOGEN_STRUCTURE_CLUSTER = /datum/construction_template/xenomorph/pathogen_cluster,
		PATHOGEN_STRUCTURE_RECOVERY = /datum/construction_template/xenomorph/patho_recovery,
		PATHOGEN_STRUCTURE_SPORECASTER = /datum/construction_template/xenomorph/sporecaster,
		PATHOGEN_STRUCTURE_FOGGER = /datum/construction_template/xenomorph/fogger,
	)

	var/max_poppers = 2
	var/matriarch_enabled = FALSE
	/// Ckey of the player who rolled Queen, so they don't need admin approval.
	var/last_overmind

/datum/hive_status/pathogen/setup_banned_allies()
	banned_allies = list("All")

/datum/hive_status/pathogen/post_setup()
	addtimer(CALLBACK(src, PROC_REF(allow_matriarch), GLOB.king_acquisition_time))

/datum/hive_status/pathogen/proc/allow_matriarch()
	if(matriarch_enabled)
		return FALSE

	xeno_message(SPAN_PATHOGEN_ANNOUNCE("The Confluence is now strong enough to support the Matriarch"), hivenumber = XENO_HIVE_PATHOGEN)
	xeno_maptext("The Confluence can now support the Matriarch", "Matriarch", XENO_HIVE_PATHOGEN)

	matriarch_enabled = TRUE
	for(var/mob/current_mob as anything in GLOB.mob_list)
		if(!is_ground_level(current_mob.z))
			continue

		if(!current_mob.client)
			continue

		playsound_client(current_mob.client, 'sound/pathogen_creatures/pathogen_matriarch_screech_distant.ogg', current_mob.loc, 70, "minor")

		if(ishuman(current_mob))
			to_chat(current_mob, SPAN_HIGHDANGER("You hear a distant screech and feel your insides freeze up... something new is with you in this colony."))

		if(issynth(current_mob))
			to_chat(current_mob, SPAN_HIGHDANGER("You hear the distant call of an unknown bioform, unlike anything you've ever heard before. You begin to analyze and decrypt the strange vocalization."))
			current_mob.add_language(LANGUAGE_PATHOGEN)

	addtimer(CALLBACK(src, PROC_REF(build_matrarch_cocoon)), 3 MINUTES)
	return TRUE

/datum/hive_status/pathogen/proc/build_matrarch_cocoon()
	if(!matriarch_enabled || has_hatchery)
		return FALSE
	if(length(active_endgame_pylons) < 2)
		addtimer(CALLBACK(src, PROC_REF(build_matrarch_cocoon)), 5 MINUTES)
		if(living_xeno_queen)
			to_chat(living_xeno_queen, SPAN_PATHOGEN_ANNOUNCE("The Matriarch cocoon is unable to grow due to insufficient pylons. It will attempt to grow again in 5 minutes."))
		return FALSE
	if(!hive_location)
		addtimer(CALLBACK(src, PROC_REF(build_matrarch_cocoon)), 5 MINUTES)
		if(living_xeno_queen)
			to_chat(living_xeno_queen, SPAN_PATHOGEN_ANNOUNCE("The Matriarch cocoon is unable to grow due to there being no blight core. It will attempt to grow again in 5 minutes."))
		return FALSE

	var/turf/spawn_turf
	for(var/turf/potential_turf in orange(5, hive_location))
		var/failed = FALSE
		for(var/x_offset in -1 to 1)
			for(var/y_offset in -1 to 1)
				var/turf/turf_to_check = locate(potential_turf.x + x_offset, potential_turf.y + y_offset, potential_turf.z)
				if(turf_to_check.density)
					failed = TRUE
					break
				if(!turf_to_check.is_weedable)
					failed = TRUE
					break
				var/area/target_area = get_area(turf_to_check)
				if(target_area.flags_area & AREA_NOBURROW)
					failed = TRUE
					break
				for(var/obj/structure/struct in turf_to_check)
					if(struct.density)
						failed = TRUE
						break
				for(var/obj/effect/alien/resin/special/struct in turf_to_check)
					if(istype(struct, /obj/effect/alien/resin/special/popper_cocoon))
						qdel(struct)
						break
					failed = TRUE
					break
		if(!failed)
			spawn_turf = potential_turf
			break

	if(!spawn_turf)
		xeno_message(SPAN_PATHOGEN_ANNOUNCE("Unable to find viable spawn point for the Matriarch cocoon."), hivenumber = XENO_HIVE_PATHOGEN)
		addtimer(CALLBACK(src, PROC_REF(build_matrarch_cocoon)), 2 MINUTES)
		if(living_xeno_queen)
			to_chat(living_xeno_queen, SPAN_PATHOGEN_ANNOUNCE("The Matriarch cocoon is unable to grow due to there not being enough space. It will attempt to grow again in 2 minutes."))
		return FALSE

	for(var/obj/effect/alien/resin/special/pylon/pylon as anything in active_endgame_pylons)
		pylon.protection_level = TURF_PROTECTION_OB
		pylon.update_icon()

	new /obj/effect/alien/resin/matriarch_cocoon(spawn_turf, XENO_HIVE_PATHOGEN)
	return TRUE

/datum/hive_status/pathogen/bless_on_hijack()
	return

/datum/hive_status/pathogen/get_xeno_counts()
	// Every caste is manually defined here so you get
	var/list/xeno_counts = list(
		list(PATHOGEN_CREATURE_BURSTER = 0, PATHOGEN_CREATURE_ARCHON = 0),
		list(PATHOGEN_CREATURE_NEOPHYTE = 0, PATHOGEN_CREATURE_SPRINTER = 0),
		list(PATHOGEN_CREATURE_NEOMORPH = 0, PATHOGEN_CREATURE_BLIGHT = 0),
		list(PATHOGEN_CREATURE_CONDITOR = 0, PATHOGEN_CREATURE_BRUTE = 0, PATHOGEN_CREATURE_VENATOR = 0, PATHOGEN_CREATURE_HARBINGER = 0),
	)

	for(var/mob/living/carbon/xenomorph/xeno as anything in totalXenos)
		//don't show xenos in the thunderdome when admins test stuff.
		if(should_block_game_interaction(xeno))
			var/area/cur_area = get_area(xeno)
			if(!(cur_area.flags_atom & AREA_ALLOW_XENO_JOIN))
				continue

		if(xeno.caste && xeno.counts_for_slots)
			xeno_counts[xeno.caste.tier+1][xeno.caste.caste_type]++

	return xeno_counts

/datum/hive_status/pathogen/set_hive_location(obj/effect/alien/resin/special/pylon/core/C)
	if(!C || C == hive_location)
		return
	var/area/A = get_area(C)
	xeno_message(SPAN_XENOANNOUNCE("The confluence location has been set as \the [A]."), 3, hivenumber)
	hive_location = C
	hive_ui.update_hive_location()

/datum/hive_status/pathogen/can_delay_round_end(mob/living/carbon/xenomorph/xeno)
	if(HAS_TRAIT(src, TRAIT_NO_HIVE_DELAY))
		return FALSE

	var/danger_mobs = 0
	for(var/mob/living/carbon/xenomorph/mob in totalXenos)
		if(ispopper(mob) || !mob.counts_for_roundend)
			continue
		if(mob == living_xeno_queen)
			continue
		danger_mobs++

	if(!danger_mobs)
		return FALSE

	return TRUE

/datum/hive_status/pathogen/get_available_hivebuffs(admin)
	var/list/potential_hivebuffs = subtypesof(/datum/hivebuff)

	// First check if we any pylons which are capable of supporting hivebuffs
	if(!LAZYLEN(active_endgame_pylons))
		return

	for(var/datum/hivebuff/possible_hivebuff as anything in potential_hivebuffs)
		// Round isn't old enough yet
		if(ROUND_TIME < initial(possible_hivebuff.roundtime_to_enable))
			potential_hivebuffs -= possible_hivebuff
			continue

		if(initial(possible_hivebuff.number_of_required_pylons) > LAZYLEN(active_endgame_pylons))
			potential_hivebuffs -= possible_hivebuff
			continue

		if(possible_hivebuff.pathogen_forbidden)
			potential_hivebuffs -= possible_hivebuff
			continue

		// Prevent the same lineage of buff in active hivebuffs (e.g. no minor and major health allowed)
		var/already_active = FALSE
		for(var/datum/hivebuff/buff as anything in active_hivebuffs)
			if(istype(buff, possible_hivebuff))
				already_active = TRUE
				break
			if(ispath(possible_hivebuff, buff.type))
				already_active = TRUE
				break
		if(already_active)
			potential_hivebuffs -= possible_hivebuff
			continue

		//If this buff isn't combineable, check if any other active hivebuffs aren't combineable
		if(!initial(possible_hivebuff.is_combineable))
			var/found_conflict = FALSE
			for(var/datum/hivebuff/active_hivebuff in active_hivebuffs)
				if(!active_hivebuff.is_combineable)
					found_conflict = TRUE
					break
			if(found_conflict)
				potential_hivebuffs -= possible_hivebuff
				continue

		// If the buff is not reusable check against used hivebuffs.
		if(!initial(possible_hivebuff.is_reusable))
			if(locate(possible_hivebuff) in used_hivebuffs)
				potential_hivebuffs -= possible_hivebuff
				continue

	return potential_hivebuffs

/datum/hive_status/pathogen/respawn_on_turf(client/xeno_client, turf/spawning_turf)
	var/mob/living/carbon/xenomorph/larva/new_xeno = spawn_hivenumber_larva(spawning_turf, hivenumber)
	if(isnull(new_xeno))
		return FALSE

	if(!SSticker.mode.transfer_xeno(xeno_client.mob, new_xeno))
		qdel(new_xeno)
		return FALSE

	new_xeno.visible_message(SPAN_XENODANGER("A bloodburster suddenly emerges from a dead husk!"),
	SPAN_XENOANNOUNCE("The confluence has no core! You manage to emerge from your old husk as a bloodburster!"))
	msg_admin_niche("[key_name(new_xeno)] respawned at \a [spawning_turf]. [ADMIN_JMP(spawning_turf)]")
	to_chat(new_xeno, SPAN_XENOANNOUNCE("Remember you should not be leaving the safety of the confluence unless under threat, and should be keeping yourself safe until you evolve!"))
	playsound(new_xeno, 'sound/effects/xeno_newlarva.ogg', 50, 1)
	if(new_xeno.client?.prefs?.toggles_flashing & FLASH_POOLSPAWN)
		window_flash(new_xeno.client)

	hive_ui.update_burrowed_larva()

/datum/hive_status/pathogen/do_buried_larva_spawn(mob/xeno_candidate)
	var/spawning_area
	if(hive_location)
		spawning_area = hive_location
	else if(living_xeno_queen)
		spawning_area = living_xeno_queen
	else
		for(var/mob/living/carbon/xenomorpheus as anything in totalXenos)
			if(isbloodburster(xenomorpheus) || isxeno_builder(xenomorpheus)) //next to xenos that should be in a safe spot
				spawning_area = xenomorpheus
	if(!spawning_area)
		spawning_area = pick(totalXenos) // FUCK IT JUST GO ANYWHERE
	var/list/turf_list
	for(var/turf/open/open_turf in orange(3, spawning_area))
		if(istype(open_turf, /turf/open/space))
			continue
		LAZYADD(turf_list, open_turf)
	// just on the off-chance
	if(!LAZYLEN(turf_list))
		return FALSE
	var/turf/open/spawning_turf = pick(turf_list)

	var/mob/living/carbon/xenomorph/larva/new_xeno = spawn_hivenumber_larva(spawning_turf, hivenumber)
	if(isnull(new_xeno))
		return FALSE

	if(!SSticker.mode.transfer_xeno(xeno_candidate, new_xeno))
		qdel(new_xeno)
		return FALSE
	new_xeno.visible_message(SPAN_XENODANGER("A bloodburster suddenly burrows out of \the [spawning_turf]!"),
	SPAN_XENODANGER("You burrow out of \the [spawning_turf] and awaken from your slumber. For the Confluence!"))
	msg_admin_niche("[key_name(new_xeno)] burrowed out from \a [spawning_turf]. [ADMIN_JMP(spawning_turf)]")
	playsound(new_xeno, 'sound/effects/xeno_newlarva.ogg', 50, 1)
	to_chat(new_xeno, SPAN_XENOANNOUNCE("You are a pathogen bloodburster awakened from slumber!"))
	to_chat(new_xeno, SPAN_XENOANNOUNCE("Remember you should not be leaving the safety of the confluence unless under threat, and should be keeping yourself safe until you evolve!"))
	if(new_xeno.client)
		if(new_xeno.client?.prefs?.toggles_flashing & FLASH_POOLSPAWN)
			window_flash(new_xeno.client)

	stored_larva--
	hive_ui.update_burrowed_larva()

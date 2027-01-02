/* HUD DATUMS */

//GLOBAL HUD LIST: (note no assertion ensures all huds are unique so be sure you never reuse the same index)
// flatten_numeric_alist(alist) is used to ensure the define matches the index and they're sequential defines
GLOBAL_LIST_INIT_TYPED(huds, /datum/mob_hud, flatten_numeric_alist(alist(
	MOB_HUD_SECURITY_BASIC = new /datum/mob_hud/security/basic(),
	MOB_HUD_SECURITY_ADVANCED = new /datum/mob_hud/security/advanced(),
	MOB_HUD_MEDICAL_BASIC = new /datum/mob_hud/medical/basic(),
	MOB_HUD_MEDICAL_ADVANCED = new /datum/mob_hud/medical/advanced(),
	MOB_HUD_MEDICAL_OBSERVER = new /datum/mob_hud/medical/observer(),
	MOB_HUD_XENO_INFECTION = new /datum/mob_hud/xeno_infection(),
	MOB_HUD_XENO_STATUS = new /datum/mob_hud/xeno(),
	MOB_HUD_XENO_HIVE_NORMAL = new /datum/mob_hud/xeno/xeno_hive_normal(),
	MOB_HUD_XENO_HIVE_CORRUPTED = new /datum/mob_hud/xeno/xeno_hive_corrupted(),
	MOB_HUD_XENO_HIVE_ALPHA = new /datum/mob_hud/xeno/xeno_hive_alpha(),
	MOB_HUD_XENO_HIVE_BRAVO = new /datum/mob_hud/xeno/xeno_hive_bravo(),
	MOB_HUD_XENO_HIVE_CHARLIE = new /datum/mob_hud/xeno/xeno_hive_charlie(),
	MOB_HUD_XENO_HIVE_DELTA = new /datum/mob_hud/xeno/xeno_hive_delta(),
	MOB_HUD_XENO_HIVE_K_SERIES = new /datum/mob_hud/xeno/xeno_hive_k_series(),
	MOB_HUD_XENO_HIVE_FERAL = new /datum/mob_hud/xeno/xeno_hive_feral(),
	MOB_HUD_XENO_HIVE_TAMED = new /datum/mob_hud/xeno/xeno_hive_tamed(),
	MOB_HUD_XENO_HIVE_MUTATED = new /datum/mob_hud/xeno/xeno_hive_mutated(),
	MOB_HUD_XENO_HIVE_FORSAKEN = new /datum/mob_hud/xeno/xeno_hive_forsaken(),
	MOB_HUD_XENO_HIVE_YAUTJA = new /datum/mob_hud/xeno/xeno_hive_yautja(),
	MOB_HUD_XENO_HIVE_HUNTED = new /datum/mob_hud/xeno/xeno_hive_hunted(),
	MOB_HUD_XENO_HIVE_RENEGADE = new /datum/mob_hud/xeno/xeno_hive_renegade(),
	MOB_HUD_XENO_HIVE_TUTORIAL = new /datum/mob_hud/xeno/xeno_hive_tutorial(),
	MOB_HUD_XENO_HOSTILE = new /datum/mob_hud/xeno_hostile(),
	MOB_HUD_FACTION_MARINE = new /datum/mob_hud/faction(),
	MOB_HUD_FACTION_OBSERVER = new /datum/mob_hud/faction/observer(),
	MOB_HUD_FACTION_UPP = new /datum/mob_hud/faction/upp(),
	MOB_HUD_FACTION_WY = new /datum/mob_hud/faction/wy(),
	MOB_HUD_FACTION_HC = new /datum/mob_hud/faction/hyperdyne(),
	MOB_HUD_FACTION_TWE = new /datum/mob_hud/faction/twe(),
	MOB_HUD_FACTION_IASF = new /datum/mob_hud/faction/iasf(),
	MOB_HUD_FACTION_CLF = new /datum/mob_hud/faction/clf(),
	MOB_HUD_FACTION_PMC = new /datum/mob_hud/faction/pmc(),
	MOB_HUD_FACTION_CMB = new /datum/mob_hud/faction/cmb(),
	MOB_HUD_FACTION_NSPA = new /datum/mob_hud/faction/nspa(),
	MOB_HUD_FACTION_PAP = new /datum/mob_hud/faction/pap(),
	MOB_HUD_FACTION_WO = new /datum/mob_hud/faction/wo(),
	MOB_HUD_HUNTER = new /datum/mob_hud/hunter_hud(),
	MOB_HUD_HUNTER_CLAN = new /datum/mob_hud/hunter_clan(),
	MOB_HUD_EXECUTE = new /datum/mob_hud/execute_hud(),
	MOB_HUD_NEW_PLAYER = new /datum/mob_hud/new_player(),
	MOB_HUD_SPYCAMS = new /datum/mob_hud/spy_cams(),
	MOB_HUD_DROPSHIP = new /datum/mob_hud/dropship(),
	)))

/datum/mob_hud
	var/list/mob/hudmobs = list() //list of all mobs which display this hud
	var/list/mob/hudusers = list() //list with all mobs who can see the hud
	var/list/hud_icons = list() //these will be the indices for the atom's hud_list
								// which is the list of the images maintenenced by this HUD
								// Actually managing those images is left up to clients.

/// Stop displaying a HUD to a specific person (e.g. took off medical glasses)
/datum/mob_hud/proc/remove_hud_from(mob/user, source)
	if(length(hudusers[user]) && (source in hudusers[user]))
		hudusers[user] -= source
	if(length(hudusers[user]))
		return FALSE
	for(var/mob/target in hudmobs)
		remove_from_single_hud(user, target)

	hudusers -= user
	return TRUE

/// Stop rendering a HUD on a target ("unenroll" them so to speak)
/datum/mob_hud/proc/remove_from_hud(mob/target)
	for(var/mob/user in hudusers)
		remove_from_single_hud(user, target)
	hudmobs -= target

/// Removes target from user's client's images.
/datum/mob_hud/proc/remove_from_single_hud(mob/user, mob/target)
	if(!user.client)
		return
	for(var/i in hud_icons)
		user.client.images -= target.hud_list[i]
		if(target.clone)
			user.client.images -= target.clone.hud_list[i]

/// Allow user to view a HUD (e.g. putting on medical glasses)
/datum/mob_hud/proc/add_hud_to(mob/user, source)
	hudusers |= user
	if(hudusers[user])
		hudusers[user] |= list(source)
	else
		hudusers[user] += list(source)

	for(var/mob/target in hudmobs)
		add_to_single_hud(user, target)

/// Refreshes the HUD, adding user and sources if missing and then calls to add the HUD
/datum/mob_hud/proc/refresh_hud(mob/user, list/source)
	hudusers |= user
	if(hudusers[user])
		hudusers[user] |= source
	else
		hudusers[user] += source

	for(var/mob/target in hudmobs)
		add_to_single_hud(user, target)

/// "Enroll" a target into the HUD. (let others see the HUD on target)
/datum/mob_hud/proc/add_to_hud(mob/target)
	hudmobs |= target
	for(var/mob/user in hudusers)
		add_to_single_hud(user, target)

// This is sufficient to ship a HUD rendered on target to user for
// all time. essentially, OR-ing the images with the client
// makes the client able to 'see' them whenever they're offscreen
// somewhat confusingly
/datum/mob_hud/proc/add_to_single_hud(mob/user, mob/target)
	if(!user.client)
		return
	for(var/i in hud_icons)
		if(i in target.hud_list)
			user.client.images |= target.hud_list[i]
			if(target.clone)
				user.client.images |= target.clone.hud_list[i]




// MOB HUD TYPES //////////////////////////////////:


//Medical

/datum/mob_hud/medical
	hud_icons = list(HEALTH_HUD, STATUS_HUD)

//med hud used by silicons, only shows humans with a uniform with sensor mode activated.
/datum/mob_hud/medical/basic

/datum/mob_hud/medical/basic/proc/check_sensors(mob/living/carbon/human/H)
	if(!istype(H))
		return FALSE

	var/obj/item/clothing/under/U = H.w_uniform
	if(!istype(U))
		return FALSE

	if(H.species && HAS_TRAIT(H, TRAIT_FOREIGN_BIO))
		return FALSE

	if(U.sensor_mode <= SENSOR_MODE_DAMAGE || U.has_sensor == UNIFORM_NO_SENSORS)
		return FALSE

	return TRUE

/datum/mob_hud/medical/basic/add_to_single_hud(mob/user, mob/target)
	if(check_sensors(target))
		..()

/datum/mob_hud/medical/basic/proc/update_suit_sensors(mob/living/carbon/human/H)
	if(check_sensors(H))
		add_to_hud(H)
	else
		remove_from_hud(H)


//med hud used by medical hud glasses
/datum/mob_hud/medical/advanced

/datum/mob_hud/medical/advanced/add_to_single_hud(mob/user, mob/living/carbon/human/target)
	if(istype(target))
		if(target.species && HAS_TRAIT(target, TRAIT_FOREIGN_BIO)) //so you can't tell a pred's health with hud glasses.
			return
	..()

//medical hud used by ghosts
/datum/mob_hud/medical/observer
	hud_icons = list(HEALTH_HUD, STATUS_HUD_OOC, STATUS_HUD_XENO_CULTIST)


//infection status that appears on humans, viewed by xenos only and observers.
/datum/mob_hud/xeno_infection
	hud_icons = list(STATUS_HUD_XENO_INFECTION, STATUS_HUD_XENO_CULTIST)



/datum/mob_hud/new_player
	hud_icons = list(NEW_PLAYER_HUD)

//Xeno status hud, for xenos
/datum/mob_hud/xeno
	hud_icons = list(HEALTH_HUD_XENO, PLASMA_HUD, SPECIAL_HUD, PHEROMONE_HUD, QUEEN_OVERWATCH_HUD, ARMOR_HUD_XENO, XENO_STATUS_HUD, XENO_BANISHED_HUD, HUNTER_HUD)

/datum/mob_hud/xeno/add_hud_to(mob/user, source)
	. = ..()
	user.update_xeno_antiair_markers(TRUE)

/datum/mob_hud/xeno/refresh_hud(mob/user, list/source)
	. = ..()
	user.update_xeno_antiair_markers(TRUE)

/datum/mob_hud/xeno/remove_hud_from(mob/user, source)
	var/was_viewing = (user in hudusers)
	. = ..()
	if(. && was_viewing)
		for(var/datum/mob_hud/xeno/hud in GLOB.huds)
			if(user in hud.hudusers)
				return .
		user.update_xeno_antiair_markers(FALSE)

/mob/proc/update_xeno_antiair_markers(show)
	if(!client)
		return
	for(var/datum/antiair_field/xeno/field in GLOB.antiair_fields)
		field.set_xeno_markers(src, show)

/datum/mob_hud/xeno/xeno_hive_normal
/datum/mob_hud/xeno/xeno_hive_corrupted
/datum/mob_hud/xeno/xeno_hive_alpha
/datum/mob_hud/xeno/xeno_hive_bravo
/datum/mob_hud/xeno/xeno_hive_charlie
/datum/mob_hud/xeno/xeno_hive_delta
/datum/mob_hud/xeno/xeno_hive_feral
/datum/mob_hud/xeno/xeno_hive_tamed
/datum/mob_hud/xeno/xeno_hive_mutated
/datum/mob_hud/xeno/xeno_hive_forsaken
/datum/mob_hud/xeno/xeno_hive_yautja
/datum/mob_hud/xeno/xeno_hive_hunted
/datum/mob_hud/xeno/xeno_hive_k_series
/datum/mob_hud/xeno/xeno_hive_renegade
/datum/mob_hud/xeno/xeno_hive_tutorial

/datum/mob_hud/xeno_hostile
	hud_icons = list(XENO_HOSTILE_ACID, XENO_HOSTILE_SLOW, XENO_HOSTILE_TAG, XENO_HOSTILE_TAG_SPREAD, XENO_HOSTILE_FREEZE)

/datum/mob_hud/execute_hud
	hud_icons = list(XENO_EXECUTE)

/datum/mob_hud/hunter_clan
	hud_icons = list(HUNTER_CLAN)

/datum/mob_hud/hunter_hud
	hud_icons = list(HUNTER_HUD)

//Security

/datum/mob_hud/security

/datum/mob_hud/security/basic
	hud_icons = list(ID_HUD)

/datum/mob_hud/security/advanced
	hud_icons = list(ID_HUD, WANTED_HUD)

//Factions
/datum/mob_hud/faction
	hud_icons = list(FACTION_HUD, ORDER_HUD, HOLOCARD_HUD)
	var/faction_to_check = FACTION_MARINE

/datum/mob_hud/faction/add_to_single_hud(mob/user, mob/target)
	var/faction = target.faction
	if(faction == faction_to_check || isobserver(user) || isyautja(user))
		..()

/datum/mob_hud/faction/upp
	faction_to_check = FACTION_UPP

/datum/mob_hud/faction/wy
	faction_to_check = FACTION_WY

/datum/mob_hud/faction/hyperdyne
	faction_to_check = FACTION_HYPERDYNE

/datum/mob_hud/faction/twe
	faction_to_check = FACTION_TWE

/datum/mob_hud/faction/iasf
	faction_to_check = FACTION_IASF

/datum/mob_hud/faction/clf
	faction_to_check = FACTION_CLF

/datum/mob_hud/faction/pmc
	faction_to_check = FACTION_PMC

/datum/mob_hud/faction/wo
	faction_to_check = FACTION_WY_DEATHSQUAD

/datum/mob_hud/faction/nspa
	faction_to_check = FACTION_NSPA

/datum/mob_hud/faction/pap
	faction_to_check = FACTION_PAP

/datum/mob_hud/faction/cmb
	faction_to_check = FACTION_MARSHAL

/datum/mob_hud/faction/observer
	hud_icons = list(FACTION_HUD, ORDER_HUD, HUNTER_CLAN, HOLOCARD_HUD)

/datum/mob_hud/spy_cams
	hud_icons = list(SPYCAM_HUD)

/datum/mob_hud/dropship
	hud_icons = list(CAS_PROFILING_HUD)
	var/list/registered_dropship_areas
	/// Shared by all pilots so overlapping fields have a single tint and perimeter.
	var/list/antiair_markers
	/// Turf to shared marker, used for local border updates without searching the image list.
	var/list/antiair_by_turf

/datum/mob_hud/dropship/proc/can_see_reticles(mob/user)
	if(!user?.client || !length(hudusers[user]))
		return FALSE
	if(!istype(user, /mob/living))
		return FALSE
	var/mob/living/living_user = user
	return living_user.is_in_dropship_hud_area()

/datum/mob_hud/dropship/add_hud_to(mob/user, source)
	register_viewer_signals(user)
	. = ..()
	refresh_antiair_markers(user)

/datum/mob_hud/dropship/refresh_hud(mob/user, list/source)
	register_viewer_signals(user)
	. = ..()
	refresh_antiair_markers(user)

/datum/mob_hud/dropship/remove_hud_from(mob/user, source)
	. = ..()
	if(.)
		UnregisterSignal(user, COMSIG_ATOM_AFTER_SHUTTLE_MOVE)
		refresh_antiair_markers(user)

/datum/mob_hud/dropship/proc/register_viewer_signals(mob/user)
	if(user in hudusers)
		return
	register_dropship_area_signals()
	RegisterSignal(user, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, PROC_REF(refresh_antiair_markers))

/// Shuttle passengers move before their dropship area, so recheck visibility once the move finishes.
/datum/mob_hud/dropship/proc/refresh_antiair_markers(mob/user)
	SIGNAL_HANDLER
	if(!user.client || !length(antiair_markers))
		return
	if(can_see_reticles(user))
		user.client.images |= antiair_markers
	else
		user.client.images -= antiair_markers

/datum/mob_hud/dropship/proc/register_dropship_area_signals()
	if(length(registered_dropship_areas))
		return
	registered_dropship_areas = list()
	var/static/list/dropship_area_typecache = typecacheof(list(/area/shuttle/drop1, /area/shuttle/drop2, /area/shuttle/multiz/drop_omaha, /area/shuttle/multiz/drop_midway))
	for(var/area/checked_area as anything in GLOB.all_areas)
		if(!is_type_in_typecache(checked_area, dropship_area_typecache))
			continue
		registered_dropship_areas += checked_area
		RegisterSignal(checked_area, list(COMSIG_AREA_MOB_ENTERED, COMSIG_AREA_MOB_EXITED), PROC_REF(on_dropship_area_changed))

/datum/mob_hud/dropship/proc/on_dropship_area_changed(datum/source, mob/living/changed_mob)
	SIGNAL_HANDLER
	if(!istype(changed_mob))
		return
	changed_mob.refresh_dropship_hud()

/// Return the currently visible IFF icon without granting the viewer the dropship HUD.
/datum/mob_hud/dropship/proc/get_iff_image(mob/living/target)
	if(target.is_in_dropship_hud_area())
		return null
	if(ishuman(target) && target.faction == FACTION_MARINE)
		var/state = target.stat == DEAD ? DROPSHIP_OVERLAY_FRIENDLY_DEAD : DROPSHIP_OVERLAY_FRIENDLY
		var/image/friendly = target.hud_list?[state]
		if(friendly?.icon_state && friendly.icon_state != "hudblank")
			return friendly
	if(isxeno(target))
		var/static/list/xeno_states = list(DROPSHIP_OVERLAY_ENEMY_LIGHT, DROPSHIP_OVERLAY_ENEMY_MEDIUM, DROPSHIP_OVERLAY_ENEMY_HEAVY, DROPSHIP_OVERLAY_ENEMY_DEAD)
		for(var/state in xeno_states)
			var/image/hostile = target.hud_list?[state]
			if(hostile?.icon_state && hostile.icon_state != "hudblank")
				return hostile
	return null

/datum/mob_hud/dropship/add_to_single_hud(mob/user, mob/living/carbon/xenomorph/target)
	var/client/user_client = user.client
	if(!user_client || user == target)
		return
	var/static/list/allowed_areas = list(/area/shuttle/drop1, /area/shuttle/drop2, /area/shuttle/multiz/drop_omaha, /area/shuttle/multiz/drop_midway)
	if(!is_type_in_list(get_area(user), allowed_areas))
		return
	// Do not show overlays if the target is also in a dropship area
	if(is_type_in_list(get_area(target), allowed_areas))
		return
	// Marines: always add both overlays
	if(ishuman(target) && target.faction == FACTION_MARINE)
		if(DROPSHIP_OVERLAY_FRIENDLY in target.hud_list)
			user_client.images |= target.hud_list[DROPSHIP_OVERLAY_FRIENDLY]
		if(DROPSHIP_OVERLAY_FRIENDLY_DEAD in target.hud_list)
			user_client.images |= target.hud_list[DROPSHIP_OVERLAY_FRIENDLY_DEAD]
		return
	// Xenos: always add all overlays
	if(isxeno(target))
		var/static/list/xeno_states = list(DROPSHIP_OVERLAY_ENEMY_LIGHT, DROPSHIP_OVERLAY_ENEMY_MEDIUM, DROPSHIP_OVERLAY_ENEMY_HEAVY, DROPSHIP_OVERLAY_ENEMY_DEAD)
		for(var/state in xeno_states)
			if(state in target.hud_list)
				user_client.images |= target.hud_list[state]
		return

/datum/mob_hud/dropship/remove_from_single_hud(mob/user, mob/target)
	var/client/user_client = user.client
	if(!user_client || user == target)
		return
	// Marines: remove both overlays (including dead)
	if(ishuman(target) && target.faction == FACTION_MARINE)
		if(DROPSHIP_OVERLAY_FRIENDLY in target.hud_list)
			user_client.images -= target.hud_list[DROPSHIP_OVERLAY_FRIENDLY]
		if(DROPSHIP_OVERLAY_FRIENDLY_DEAD in target.hud_list)
			user_client.images -= target.hud_list[DROPSHIP_OVERLAY_FRIENDLY_DEAD]
		return
	// Xenos: remove all overlays (including dead)
	if(isxeno(target))
		var/static/list/enemy_states = list(DROPSHIP_OVERLAY_ENEMY_LIGHT, DROPSHIP_OVERLAY_ENEMY_MEDIUM, DROPSHIP_OVERLAY_ENEMY_HEAVY, DROPSHIP_OVERLAY_ENEMY_DEAD)
		for(var/state in enemy_states)
			if(state in target.hud_list)
				user_client.images -= target.hud_list[state]
		return
///////// MOB PROCS //////////////////////////////:


/mob/proc/add_to_all_mob_huds()
	return

/mob/hologram/queen/add_to_all_mob_huds()
	handle_xeno_hive_hud(hivenumber)
	var/datum/mob_hud/hud = GLOB.huds[MOB_HUD_XENO_STATUS]
	hud.add_to_hud(src)

/mob/living/carbon/human/add_to_all_mob_huds()
	init_dropship_hud_overlays()
	for(var/datum/mob_hud/hud in GLOB.huds)
		if(istype(hud, /datum/mob_hud/xeno)) //this one is xeno only
			continue
		if(istype(hud, /datum/mob_hud/faction))
			// Only add to a faction hud if we are that faction
			var/datum/mob_hud/faction/faction_hud = hud
			if(faction_hud.faction_to_check != faction)
				continue
		hud.add_to_hud(src)
	hud_set_new_player()

/mob/living/carbon/xenomorph/add_to_all_mob_huds()
	init_dropship_hud_overlays()
	handle_xeno_hive_hud(hivenumber)
	var/datum/mob_hud/hud = GLOB.huds[MOB_HUD_XENO_STATUS]
	hud.add_to_hud(src)
	if(GLOB.huds[MOB_HUD_DROPSHIP])
		GLOB.huds[MOB_HUD_DROPSHIP].add_to_hud(src)


/mob/proc/remove_from_all_mob_huds()
	return

/mob/hologram/queen/remove_from_all_mob_huds()
	for(var/datum/mob_hud/hud in GLOB.huds)
		if(istype(hud, /datum/mob_hud/xeno))
			continue
		hud.remove_from_hud(src)

/mob/living/carbon/human/remove_from_all_mob_huds()
	for(var/datum/mob_hud/hud in GLOB.huds)
		if(istype(hud, /datum/mob_hud/xeno))
			continue
		hud.remove_from_hud(src)

/mob/living/carbon/xenomorph/remove_from_all_mob_huds()
	for(var/datum/mob_hud/hud in GLOB.huds)
		if(istype(hud, /datum/mob_hud/xeno))
			hud.remove_from_hud(src)
			hud.remove_hud_from(src, src)
		else if(istype(hud, /datum/mob_hud/xeno_infection))
			hud.remove_hud_from(src, src)
		else if (istype(hud, /datum/mob_hud/dropship))
			hud.remove_from_hud(src)
			hud.remove_hud_from(src, src)
	if(xeno_hostile_hud)
		xeno_hostile_hud = FALSE
		var/datum/mob_hud/hostile_hud = GLOB.huds[MOB_HUD_XENO_HOSTILE]
		hostile_hud.remove_hud_from(src, src)

	if(execute_hud)
		execute_hud = FALSE
		var/datum/mob_hud/execute = GLOB.huds[MOB_HUD_EXECUTE]
		execute.remove_hud_from(src, src)

/mob/proc/refresh_huds(mob/source_mob)
	var/mob/M = source_mob ? source_mob : src
	for(var/datum/mob_hud/hud in GLOB.huds)
		if(M in hud.hudusers)
			hud.refresh_hud(src, hud.hudusers[M])


/mob/proc/handle_xeno_hive_hud(hive_choice, choose_verb = FALSE)
	var/datum/mob_hud/hud
	switch(hive_choice)
		if(XENO_HIVE_NORMAL)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_NORMAL]
		if(XENO_HIVE_CORRUPTED)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_CORRUPTED]
		if(XENO_HIVE_ALPHA)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_ALPHA]
		if(XENO_HIVE_BRAVO)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_BRAVO]
		if(XENO_HIVE_CHARLIE)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_CHARLIE]
		if(XENO_HIVE_DELTA)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_DELTA]
		if(XENO_HIVE_K_SERIES)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_K_SERIES]
		if(XENO_HIVE_FERAL)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_FERAL]
		if(XENO_HIVE_TAMED)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_TAMED]
		if(XENO_HIVE_MUTATED)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_MUTATED]
		if(XENO_HIVE_FORSAKEN)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_FORSAKEN]
		if(XENO_HIVE_YAUTJA)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_YAUTJA]
		if(XENO_HIVE_HUNTED)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_HUNTED]
		if(XENO_HIVE_RENEGADE)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_RENEGADE]
		if(XENO_HIVE_TUTORIAL)
			hud = GLOB.huds[MOB_HUD_XENO_HIVE_TUTORIAL]
	if(!hive_choice)
		CRASH("The hive_choice '[hive_choice]' is not defined. Please define a new hive HUD.")
	hud.add_hud_to(src, src)
	if(!choose_verb)
		hud.add_to_hud(src)

//Medical HUDs

//called when a human changes suit sensors
/mob/living/carbon/human/proc/update_suit_sensors()
	var/datum/mob_hud/medical/basic/B = GLOB.huds[MOB_HUD_MEDICAL_BASIC]
	B.update_suit_sensors(src)

//called when a human changes health
/mob/proc/med_hud_set_health()
	return
/mob/proc/med_hud_set_armor()
	return

/mob/living/carbon/xenomorph/med_hud_set_health()
	if(QDELETED(src))
		return

	if(!(HEALTH_HUD_XENO in hud_list))
		CRASH("hud_list lacks HEALTH_HUD_XENO despite not being deleted in med_hud_set_health()")

	var/image/holder = hud_list[HEALTH_HUD_XENO]

	var/health_hud_type = "xenohealth"
	if(stat == DEAD)
		holder.icon_state = "[health_hud_type]0"
	else
		var/amount = health > 0 ? round(health * 100 / maxHealth, 10) : CEILING(health, 10)
		if(health < 0)
			var/warding_health = health_threshold_dead != 0 ? warding_aura * 20 : 0
			amount = round((health / (health_threshold_dead - warding_health)) * -100, 10)
		else
			amount = CEILING((health / maxHealth) * 100, 10)
		if(!amount)
			amount = -1 //don't want the 'zero health' icon when we are crit
		holder.icon_state = "[health_hud_type][amount]"

/mob/living/carbon/xenomorph/proc/overlay_shields()
	var/image/holder = hud_list[HEALTH_HUD_XENO]
	holder.overlays.Cut()
	var/total_shield_hp
	for (var/datum/xeno_shield/XS in xeno_shields)
		total_shield_hp += XS.amount

	var/percentage_shield = round(100*XENO_SHIELD_HUD_SCALE_FACTOR*total_shield_hp/maxHealth, 10)
	percentage_shield = min(100, percentage_shield)

	if(percentage_shield > 1)
		holder.overlays += image('icons/mob/hud/hud.dmi', "xenoshield[percentage_shield]")
	else
		holder.overlays += image('icons/mob/hud/hud.dmi', "xenoshield0")

/mob/living/carbon/xenomorph/med_hud_set_armor()
	if(GLOB.xeno_general.armor_ignore_integrity)
		return FALSE

	var/image/holder = hud_list[ARMOR_HUD_XENO]
	if(stat == DEAD || armor_deflection <=0)
		holder.icon_state = "xenoarmor0"
	else
		var/amount = round(armor_integrity*100/armor_integrity_max, 10)
		if(!amount)
			amount = 1 //don't want the 'zero health' icon when we still have 4% of our health
		holder.icon_state = "xenoarmor[amount]"

/mob/living/carbon/human/med_hud_set_health()
	var/image/holder = hud_list[HEALTH_HUD]
	if(stat == DEAD || status_flags & FAKEDEATH)
		holder.icon_state = "hudhealth-100"
	else
		var/percentage = round(health*100/species.total_health, 10)
		if(percentage > -1)
			holder.icon_state = "hudhealth[percentage]"
		else if(percentage > -49)
			holder.icon_state = "hudhealth-0"
		else if(percentage > -99)
			holder.icon_state = "hudhealth-50"
		else
			holder.icon_state = "hudhealth-100"
		holder.overlays.Cut()
		var/neuro_found = FALSE
		for (var/datum/effects/sentinel_neuro_stacks/sns in effects_list)
			if (!QDELETED(sns))
				neuro_found = TRUE
				break

		if (neuro_found)
			holder.overlays += image('icons/mob/hud/intoxicated.dmi',"intoxicated")



/mob/proc/med_hud_set_status() //called when mob stat changes, or get a virus/xeno host, etc
	return

/mob/living/carbon/xenomorph/med_hud_set_status()
	hud_set_plasma()
	hud_set_pheromone()

/mob/hologram/queen/med_hud_set_status()
	var/image/holder = hud_list[XENO_STATUS_HUD]
	holder.icon_state = "hudeye"
	holder.color = color

/mob/living/carbon/human/med_hud_set_status()
	var/image/holder = hud_list[STATUS_HUD]
	holder.overlays.Cut()
	var/image/holder2 = hud_list[STATUS_HUD_OOC]
	holder2.overlays.Cut()
	var/image/holder3 = hud_list[STATUS_HUD_XENO_INFECTION]
	var/image/holder4 = hud_list[STATUS_HUD_XENO_CULTIST]

	holder2.color = null
	holder3.color = null
	holder4.color = null

	holder2.alpha = alpha
	holder3.alpha = alpha

	holder4.icon_state = "hudblank"

	if(species && species.flags & IS_SYNTHETIC)
		holder3.icon_state = "hudsynth" // xenos have less awareness of synth status
		if(HAS_TRAIT(src, TRAIT_INFILTRATOR_SYNTH))
			return FALSE
		if(stat != DEAD)
			holder.icon_state = "hudsynth"
			holder2.icon_state = "hudsynth"
		else
			if(!client)
				var/mob/dead/observer/G = get_ghost(FALSE, TRUE)
				if(!G)
					holder.icon_state = "hudsynthdnr"
					holder2.icon_state = "hudsynthdnr"
				else if(!G.client)
					holder.overlays += image('icons/mob/hud/hud.dmi', "hudnosynthclient")
					holder2.overlays += image('icons/mob/hud/hud.dmi', "hudnosynthclient")
			else
				holder.icon_state = "hudsynthdead"
				holder2.icon_state = "hudsynthdead"
			return
	else
		var/revive_enabled = stat == DEAD && check_tod() && is_revivable()
		if(stat == DEAD)
			revive_enabled = check_tod() && is_revivable()

		var/holder2_set = 0
		if(hivenumber)
			holder4.icon_state = "hudalien"

			if(GLOB.hive_datum[hivenumber])
				var/datum/hive_status/hive = GLOB.hive_datum[hivenumber]

				if(hive)
					if(hive.color)
						holder4.color = hive.color
					if(hive.leading_cult_sl == src)
						holder4.icon_state = "hudalien_leader"

		if(status_flags & XENO_HOST)
			holder2.icon_state = "hudxeno"//Observer and admin HUD only
			holder2_set = 1
			var/obj/item/alien_embryo/E = locate(/obj/item/alien_embryo) in src
			if(E)
				holder3.icon_state = "infected[E.stage]"
				var/datum/hive_status/hive = GLOB.hive_datum[E.hivenumber]

				if(hive && hive.color)
					holder3.color = hive.color
					holder2.color = hive.color

				if(stat == DEAD || status_flags & FAKEDEATH)
					holder2.alpha = 100
					holder3.alpha = 100

		if(status_flags & CORRUPTED_ALLY)
			holder4.color = "#80ff80"
			holder4.icon_state = "hudalien_ally"

		if(stat == DEAD || status_flags & FAKEDEATH)
			if(revive_enabled)
				if(!client && !(status_flags & FAKESOUL))
					var/mob/dead/observer/G = get_ghost(FALSE, TRUE)
					if(!G)
						holder.icon_state = "huddeaddnr"
						if(!holder2_set)
							holder2.icon_state = "huddeaddnr"
							holder3.icon_state = "huddead"
							holder2_set = 1
						return
					else if(!G.client)
						holder.overlays += image('icons/mob/hud/hud.dmi', "hudnoclient")
						holder2.overlays += image('icons/mob/hud/hud.dmi', "hudnoclient")
				if(world.time > timeofdeath + revive_grace_period - 1 MINUTES)
					holder.icon_state = "huddeadalmost"
					if(!holder2_set)
						holder2.icon_state = "huddeadalmost"
						holder3.icon_state = "huddead"
						holder2_set = 1
				else if(world.time > timeofdeath + revive_grace_period - 2.5 MINUTES)
					holder.icon_state = "huddeadclose"
					if(!holder2_set)
						holder2.icon_state = "huddeadclose"
						holder3.icon_state = "huddead"
						holder2_set = 1
				else
					holder.icon_state = "huddeaddefib"
					if(!holder2_set)
						holder2.icon_state = "huddeaddefib"
						holder3.icon_state = "huddead"
						holder2_set = 1
			else
				if(is_heart_broken()) // broken heart icon
					holder.icon_state = "huddeadheart"
					if(!holder2_set)
						holder2.icon_state = "huddeadheart"
						holder3.icon_state = "huddead"
						holder2_set = 1
					return

				holder.icon_state = HAS_TRAIT(src, TRAIT_HARDCORE) || MODE_HAS_MODIFIER(/datum/gamemode_modifier/permadeath) ? "hudhcdead" : "huddead"
				if(!holder2_set)
					holder2.icon_state = holder.icon_state
					holder3.icon_state = "huddead"
					holder2_set = 1

			return


		for(var/datum/disease/D in viruses)
			if(!D.hidden[SCANNER])
				holder.icon_state = "hudill"
				if(!holder2_set)
					holder2.icon_state = "hudill"
				return
		holder.icon_state = "hudhealthy"
		if(!holder2_set)
			holder2.icon_state = "hudhealthy"
			holder3.icon_state = ""

//xeno status HUD

/mob/living/carbon/xenomorph/proc/hud_set_marks()
	if(!client)
		return
	for(var/obj/effect/alien/resin/marker/i in hive.resin_marks)
		client.images |= i.seenMeaning

/mob/living/carbon/xenomorph/proc/hud_set_design_marks()
	if(!client)
		return
	for(var/obj/effect/alien/resin/design/des in hive.designer_marks)
		if(des.chosenMark)
			client.images |= des.chosenMark

/mob/living/carbon/xenomorph/proc/hud_set_plasma()
	var/image/holder = hud_list[PLASMA_HUD]
	if(stat == DEAD || plasma_max == 0)
		holder.icon_state = "plasma0"
	else
		var/amount = round(get_plasma_percentage(), 10)
		holder.icon_state = "plasma[amount]"


/mob/living/carbon/xenomorph/proc/hud_set_pheromone()
	var/image/holder = hud_list[PHEROMONE_HUD]
	holder.overlays.Cut()
	holder.icon_state = "hudblank"
	if(stat != DEAD)
		var/tempname = ""
		if(frenzy_aura)
			tempname += "frenzy"
		if(warding_aura)
			tempname += "warding"
		if(recovery_aura)
			tempname += "recovery"
		if(tempname)
			holder.icon_state = "hud[tempname]"

		var/has_frenzy_aura = FALSE
		var/has_recovery_aura = FALSE
		var/has_warding_aura = FALSE
		switch(current_aura)
			if(XENO_PHERO_FRENZY)
				has_frenzy_aura = TRUE
			if(XENO_PHERO_RECOVERY)
				has_recovery_aura = TRUE
			if(XENO_PHERO_WARDING)
				has_warding_aura = TRUE
			if("all")
				has_frenzy_aura = TRUE
				has_recovery_aura = TRUE
				has_warding_aura = TRUE
		switch(leader_current_aura)
			if(XENO_PHERO_FRENZY)
				has_frenzy_aura = TRUE
			if(XENO_PHERO_RECOVERY)
				has_recovery_aura = TRUE
			if(XENO_PHERO_WARDING)
				has_warding_aura = TRUE
			if("all")
				has_frenzy_aura = TRUE
				has_recovery_aura = TRUE
				has_warding_aura = TRUE

		if (has_frenzy_aura)
			holder.overlays += image('icons/mob/hud/hud.dmi',src, "hudaurafrenzy")
		if(has_recovery_aura)
			holder.overlays += image('icons/mob/hud/hud.dmi',src, "hudaurarecovery")
		if(has_warding_aura)
			holder.overlays += image('icons/mob/hud/hud.dmi',src, "hudaurawarding")

	hud_list[PHEROMONE_HUD] = holder


/mob/living/carbon/xenomorph/proc/hud_set_queen_overwatch()
	var/image/holder = hud_list[QUEEN_OVERWATCH_HUD]
	holder.overlays.Cut()
	holder.icon_state = "hudblank"
	if (stat != DEAD && hivenumber && hivenumber <= GLOB.hive_datum)
		var/datum/hive_status/hive = GLOB.hive_datum[hivenumber]
		var/mob/living/carbon/xenomorph/queen/Q = hive.living_xeno_queen
		if (Q && Q.observed_xeno == src)
			holder.icon_state = "queen_overwatch"
	hud_list[QUEEN_OVERWATCH_HUD] = holder

/mob/living/carbon/xenomorph/proc/hud_update_banished()
	var/image/holder = hud_list[XENO_BANISHED_HUD]
	holder.overlays.Cut()
	holder.icon_state = "hudblank"
	if (stat != DEAD && banished)
		holder.icon_state = "xeno_banished"
	hud_list[XENO_BANISHED_HUD] = holder

/mob/living/carbon/xenomorph/proc/hud_update()
	var/image/holder = hud_list[XENO_STATUS_HUD]
	holder.overlays.Cut()
	if (stat == DEAD)
		return
	if (IS_XENO_LEADER(src))
		var/image/I = image('icons/mob/hud/hud.dmi',src, "hudxenoleader")
		holder.overlays += I
	if (age)
		var/image/J = image('icons/mob/hud/hud.dmi',src, "hudxenoupgrade[age]")
		holder.overlays += J
	if(hive && hivenumber != XENO_HIVE_NORMAL)
		var/image/J = image('icons/mob/hud/hud.dmi', src, "hudalien_xeno")
		J.color = hive.color
		holder.overlays += J

//Sec HUDs

/mob/living/carbon/proc/sec_hud_set_ID()
	return

/mob/living/carbon/human/sec_hud_set_ID()
	var/image/holder = hud_list[ID_HUD]
	holder.icon_state = "hudsec_unknown"
	if(wear_id)
		var/obj/item/card/id/I = wear_id.GetID()
		if(I)
			holder.icon_state = "hudsec_[ckey(I.GetJobName())]"

/mob/living/carbon/human/proc/sec_hud_set_security_status()
	var/image/holder = hud_list[WANTED_HUD]
	holder.icon_state = "hudblank"
	criminal = FALSE
	var/perpref = null
	if(wear_id)
		var/obj/item/card/id/I = wear_id.GetID()
		if(I)
			perpref = I.registered_ref

	if(!GLOB.data_core)
		return

	for(var/datum/data/record/E in GLOB.data_core.general)
		if(E.fields["ref"] == perpref)
			for(var/datum/data/record/R in GLOB.data_core.security)
				if((R.fields["id"] == E.fields["id"]) && (R.fields["criminal"] == "*Arrest*"))
					holder.icon_state = "hudsec_wanted"
					criminal = TRUE
					break
				else if((R.fields["id"] == E.fields["id"]) && (R.fields["criminal"] == "Incarcerated"))
					holder.icon_state = "hudsec_prisoner"
					criminal = TRUE
					break
				else if((R.fields["id"] == E.fields["id"]) && (R.fields["criminal"] == "Released"))
					holder.icon_state = "hudsec_released"
					criminal = FALSE
					break
				else if((R.fields["id"] == E.fields["id"]) && (R.fields["criminal"] == "Suspect"))
					holder.icon_state = "hudsec_suspect"
					break
				else if((R.fields["id"] == E.fields["id"]) && (R.fields["criminal"] == "NJP"))
					holder.icon_state = "hudsec_njp"
					break
//Squad HUD

/mob/proc/hud_set_squad()
	return

/mob/living/carbon/human/hud_set_squad()
	var/datum/faction/F = get_faction(faction)
	var/image/holder = hud_list[F.hud_type]
	holder.icon_state = "hudblank"
	holder.overlays.Cut()

	if(mob_flags & MUTINY_MUTINEER)
		holder.overlays += image('icons/mob/hud/human_status.dmi', src, "hudmutineer", pixel_y = 12)
	else if(mob_flags & MUTINY_LOYALIST)
		holder.overlays += image('icons/mob/hud/human_status.dmi', src, "hudloyalist", pixel_y = 12)
	else if(mob_flags & MUTINY_NONCOMBAT)
		holder.overlays += image('icons/mob/hud/human_status.dmi', src, "hudnoncombat", pixel_y = 9)

	hud_set_new_player()
	F.modify_hud_holder(holder, src)

/mob/living/carbon/human/yautja/hud_set_squad()
	set waitfor = FALSE

	var/image/holder = hud_list[HUNTER_CLAN]
	var/new_icon_state = "predhud"
	if(faction == FACTION_YAUTJA_BADBLOOD)
		new_icon_state = "badbloodhud"
	else if(faction == FACTION_MILITARY_CASTE)
		if(client?.check_whitelist_status(WHITELIST_YAUTJA))
			new_icon_state = "soldierhud_wl"
		else
			new_icon_state = "soldierhud"
		if(job == JOB_MCASTE_ENFORCER)
			if(client?.check_whitelist_status(WHITELIST_YAUTJA))
				new_icon_state = "enforcerhud_wl"
			else
				new_icon_state = "enforcerhud"
		holder.icon_state = new_icon_state
		return // we don't mess with colors or whitelist status checks
	else if(client?.check_whitelist_status(WHITELIST_YAUTJA_LEADER))
		new_icon_state = "leaderhud"
	else if(client?.check_whitelist_status(WHITELIST_YAUTJA_COUNCIL))
		new_icon_state = "councilhud"

	holder.icon_state = new_icon_state

	if(client && client.clan_info && client.clan_info.clan_id)
		var/datum/entity/clan/player_clan = GET_CLAN(client.clan_info.clan_id)
		player_clan.sync()

		if(faction != FACTION_YAUTJA_BADBLOOD)
			holder.color = player_clan.color

	hud_list[HUNTER_CLAN] = holder



/mob/proc/hud_set_hunter()
	return


GLOBAL_DATUM_INIT(hud_icon_hunter_gear, /image, image('icons/mob/hud/hud_yautja.dmi', src, "hunter_gear"))
GLOBAL_DATUM_INIT(hud_icon_hunter_hunted, /image, image('icons/mob/hud/hud_yautja.dmi', src, "hunter_hunted"))
GLOBAL_DATUM_INIT(hud_icon_hunter_dishonored, /image, image('icons/mob/hud/hud_yautja.dmi', src, "hunter_dishonored"))
GLOBAL_DATUM_INIT(hud_icon_hunter_honored, /image, image('icons/mob/hud/hud_yautja.dmi', src, "hunter_honored"))
GLOBAL_DATUM_INIT(hud_icon_hunter_thralled, /image, image('icons/mob/hud/hud_yautja.dmi', src, "hunter_thralled"))
GLOBAL_DATUM_INIT(hud_icon_hunter_blooded, /image, image('icons/mob/hud/hud_yautja.dmi', src, "hunter_thrall_blooded"))
GLOBAL_DATUM_INIT(hud_icon_hunter_youngblood, /image, image('icons/mob/hud/hud_yautja.dmi', src, "predhud"))

/mob/living/carbon/hud_set_hunter()
	var/image/holder = hud_list[HUNTER_HUD]
	holder.icon_state = "hudblank"
	holder.overlays.Cut()
	if(hunter_data.hunted)
		holder.overlays += GLOB.hud_icon_hunter_hunted

	if(hunter_data.dishonored)
		holder.overlays += GLOB.hud_icon_hunter_dishonored
	else if(hunter_data.honored)
		holder.overlays += GLOB.hud_icon_hunter_honored

	if(hunter_data.thralled)
		holder.overlays += GLOB.hud_icon_hunter_thralled
	else if(hunter_data.gear)
		holder.overlays += GLOB.hud_icon_hunter_gear

	if(hunter_data.blooded)
		holder.overlays += GLOB.hud_icon_hunter_blooded

	if(hunter_data.youngblood_marked)
		holder.overlays += GLOB.hud_icon_hunter_youngblood

	hud_list[HUNTER_HUD] = holder

/mob/living/carbon/xenomorph/hud_set_hunter()
	var/image/holder = hud_list[HUNTER_HUD]
	holder.icon_state = "hudblank"
	holder.overlays.Cut()
	holder.pixel_x = -18
	if(hunter_data.hunted)
		holder.overlays += GLOB.hud_icon_hunter_hunted

	if(hunter_data.dishonored)
		holder.overlays += GLOB.hud_icon_hunter_dishonored
	else if(hunter_data.honored)
		holder.overlays += GLOB.hud_icon_hunter_honored

	hud_list[HUNTER_HUD] = holder


/mob/proc/hud_set_order()
	return

GLOBAL_DATUM_INIT(hud_icon_hudmove, /image, image('icons/mob/hud/human_status.dmi', src, "hudmove"))
GLOBAL_DATUM_INIT(hud_icon_hudhold, /image, image('icons/mob/hud/human_status.dmi', src, "hudhold"))
GLOBAL_DATUM_INIT(hud_icon_hudfocus, /image, image('icons/mob/hud/human_status.dmi', src, "hudfocus"))
// ORDER HUD
/mob/living/carbon/human/hud_set_order()
	var/image/holder = hud_list[ORDER_HUD]
	holder.icon_state = "hudblank"
	holder.overlays.Cut()
	if(mobility_aura)
		holder.overlays += GLOB.hud_icon_hudmove
	if(protection_aura)
		holder.overlays += GLOB.hud_icon_hudhold
	if(marksman_aura)
		holder.overlays += GLOB.hud_icon_hudfocus
	hud_list[ORDER_HUD] = holder

/mob/proc/hud_set_holocard()
	return

// HOLOCARD HUD
/mob/living/carbon/human/hud_set_holocard()
	var/image/holder = hud_list[HOLOCARD_HUD]
	holder.icon_state = holo_card_color ? "holo_card_[holo_card_color]" : "hudblank"
	SEND_SIGNAL(src, COMSIG_HUMAN_TRIAGE_CARD_UPDATED)

// Vampire Execute HUD
/mob/living/carbon/human/proc/update_execute_hud()
	var/image/execute_holder = hud_list[XENO_EXECUTE]

	execute_holder.icon_state = "hudblank"
	execute_holder.overlays.Cut()

	if(stat == UNCONSCIOUS || (stat != DEAD && HAS_TRAIT(src, TRAIT_KNOCKEDOUT)))
		execute_holder.overlays += image('icons/mob/hud/hud.dmi', src, "prae_tag")

// Xeno "hostile" HUD
/mob/living/carbon/human/proc/update_xeno_hostile_hud()
	var/image/acid_holder = hud_list[XENO_HOSTILE_ACID]
	var/image/slow_holder = hud_list[XENO_HOSTILE_SLOW]
	var/image/tag_holder = hud_list[XENO_HOSTILE_TAG]
	var/image/tag_spread_holder = hud_list[XENO_HOSTILE_TAG_SPREAD]
	var/image/freeze_holder = hud_list[XENO_HOSTILE_FREEZE]

	acid_holder.icon_state = "hudblank"
	slow_holder.icon_state = "hudblank"
	tag_holder.icon_state = "hudblank"
	tag_spread_holder.icon_state = "hudblank"
	freeze_holder.icon_state = "hudblank"

	acid_holder.overlays.Cut()
	slow_holder.overlays.Cut()
	tag_holder.overlays.Cut()
	tag_spread_holder.overlays.Cut()
	freeze_holder.overlays.Cut()

	var/acid_found = FALSE
	var/acid_count = 0
	for (var/datum/effects/prae_acid_stacks/PAS in effects_list)
		if (!QDELETED(PAS))
			acid_count = PAS.stack_count
			acid_found = TRUE
			break

	if (acid_found && acid_count > 0)
		acid_holder.overlays += image('icons/mob/hud/hud.dmi',"acid_stacks[acid_count]")

	var/neuro_found = FALSE
	var/neuro_count = 0
	for (var/datum/effects/sentinel_neuro_stacks/sns in effects_list)
		if (!QDELETED(sns))
			neuro_count = sns.stack_count
			neuro_found = TRUE
			break

	if (neuro_found)
		acid_holder.overlays += image('icons/mob/hud/intoxicated.dmi',"intoxicated")
		acid_holder.overlays += image('icons/mob/hud/intoxicated.dmi',"intoxicated_amount[neuro_count]")

	var/slow_found = FALSE
	for (var/datum/effects/xeno_slow/XS in effects_list)
		if (!QDELETED(XS))
			slow_found = TRUE
			break

	if (slow_found)
		slow_holder.overlays += image('icons/mob/hud/hud.dmi', "xeno_slow")

	var/tag_found = FALSE
	for(var/datum/effects/dancer_tag/normal/normal_tag in effects_list)
		if(!QDELETED(normal_tag))
			tag_found = TRUE
			break

	if(tag_found)
		tag_holder.overlays += image('icons/mob/hud/hud.dmi', src, "prae_tag")

	var/spread_tag_found = FALSE
	for(var/datum/effects/dancer_tag/spread/spread_tag in effects_list)
		if(!QDELETED(spread_tag))
			spread_tag_found = TRUE
			break

	if(spread_tag_found)
		tag_spread_holder.overlays += image('icons/mob/hud/hud.dmi', src, "prae_tag_yellow")

	var/freeze_found = HAS_TRAIT(src, TRAIT_IMMOBILIZED) && body_position == STANDING_UP && !buckled // Eligible targets are unable to move but can stand and aren't buckled (eg nested) - This is to convey that they are temporarily unable to move
	if (freeze_found)
		freeze_holder.overlays += image('icons/mob/hud/hud.dmi', src, "xeno_freeze")



/mob/proc/hud_set_new_player()
	return

GLOBAL_DATUM_INIT(hud_icon_new_player_1, /image, image('icons/mob/hud/hud.dmi', src, "new_player_marker_1"))
GLOBAL_DATUM_INIT(hud_icon_new_player_2, /image, image('icons/mob/hud/hud.dmi', src, "new_player_marker_2"))
GLOBAL_DATUM_INIT(hud_icon_new_player_3, /image, image('icons/mob/hud/hud.dmi', src, "new_player_marker_3"))


/mob/living/carbon/human/hud_set_new_player()
	if(!client || !job)
		return FALSE
	var/image/holder = hud_list[NEW_PLAYER_HUD]
	holder.icon_state = "hudblank"
	holder.overlays.Cut()
	holder.pixel_y = 8
	var/total_time = client.get_total_human_playtime()
	var/playtime = get_job_playtime(client, job)
	var/marker = GLOB.hud_icon_new_player_3

	var/low_time = FALSE
	if(total_time < JOB_PLAYTIME_TIER_2)
		marker = GLOB.hud_icon_new_player_2
		low_time = TRUE

	if(playtime <= JOB_PLAYTIME_TIER_1)
		if(low_time)
			marker = GLOB.hud_icon_new_player_1
	else if(!low_time)
		return FALSE

	holder.overlays += marker
	hud_list[NEW_PLAYER_HUD] = holder
	return TRUE

/mob/living/carbon/human/proc/init_dropship_hud_overlays()
	if(!(DROPSHIP_OVERLAY_FRIENDLY in hud_list))
		hud_list[DROPSHIP_OVERLAY_FRIENDLY] = image('icons/mob/hud/hud.dmi', src, "friendly")
	if(!(DROPSHIP_OVERLAY_FRIENDLY_DEAD in hud_list))
		hud_list[DROPSHIP_OVERLAY_FRIENDLY_DEAD] = image('icons/mob/hud/hud.dmi', src, "friendly_dead")
	hud_list[DROPSHIP_OVERLAY_FRIENDLY].icon_state = "hudblank"
	hud_list[DROPSHIP_OVERLAY_FRIENDLY_DEAD].icon_state = "hudblank"
	if(stat == DEAD)
		hud_list[DROPSHIP_OVERLAY_FRIENDLY_DEAD].icon_state = "friendly_dead"
	else
		hud_list[DROPSHIP_OVERLAY_FRIENDLY].icon_state = "friendly"

/mob/living/carbon/xenomorph/proc/init_dropship_hud_overlays()
	var/static/list/overlay_states = list(DROPSHIP_OVERLAY_ENEMY_LIGHT, DROPSHIP_OVERLAY_ENEMY_MEDIUM, DROPSHIP_OVERLAY_ENEMY_HEAVY, DROPSHIP_OVERLAY_ENEMY_DEAD)
	for(var/state in overlay_states)
		var/image/overlay = hud_list[state]
		if(!overlay)
			overlay = image('icons/mob/hud/hud.dmi', src, state)
			// Center the same icon for both the eyepiece and camera.
			overlay.pixel_x = 16
			switch(caste_type)
				if(XENO_CASTE_LURKER, XENO_CASTE_SENTINEL, XENO_CASTE_DRONE)
					overlay.pixel_x = 12
				if(XENO_CASTE_QUEEN)
					overlay.pixel_x = 29
				if(XENO_CASTE_CRUSHER)
					overlay.pixel_y = 3
			hud_list[state] = overlay
		overlay.icon_state = "hudblank"
	if(stat == DEAD && src.tier > 0)
		hud_list[DROPSHIP_OVERLAY_ENEMY_DEAD].icon_state = "enemy_dead"
	else
		var/icon_state = null
		if(istype(src, /mob/living/carbon/xenomorph/queen) || src.tier >= 3)
			icon_state = DROPSHIP_OVERLAY_ENEMY_HEAVY
		else if(src.tier == 2)
			icon_state = DROPSHIP_OVERLAY_ENEMY_MEDIUM
		else if(src.tier == 1)
			icon_state = DROPSHIP_OVERLAY_ENEMY_LIGHT
		if(icon_state)
			hud_list[icon_state].icon_state = icon_state

/mob/living/proc/is_in_dropship_hud_area(atom/location = src)
	var/static/list/allowed_areas = list(/area/shuttle/drop1, /area/shuttle/drop2, /area/shuttle/multiz/drop_omaha, /area/shuttle/multiz/drop_midway)
	return is_type_in_list(get_area(location), allowed_areas)

/mob/living/proc/refresh_dropship_hud()
	if(!GLOB.huds[MOB_HUD_DROPSHIP])
		return
	var/datum/mob_hud/dropship/dropship_hud = GLOB.huds[MOB_HUD_DROPSHIP]
	for(var/mob/user as anything in dropship_hud.hudusers)
		dropship_hud.remove_from_single_hud(user, src)
		dropship_hud.add_to_single_hud(user, src)
	if(src in dropship_hud.hudusers)
		dropship_hud.refresh_antiair_markers(src)
		for(var/mob/target as anything in dropship_hud.hudmobs)
			dropship_hud.remove_from_single_hud(src, target)
			dropship_hud.add_to_single_hud(src, target)
		for(var/obj/effect/overlay/temp/dropship_reticle/reticle as anything in GLOB.dropship_reticles)
			reticle.update_visibility_for_mob(src)

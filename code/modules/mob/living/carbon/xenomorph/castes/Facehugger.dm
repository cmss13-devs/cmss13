/datum/caste_datum/facehugger
	caste_type = XENO_CASTE_FACEHUGGER
	can_crawl_on_walk = TRUE
	drop_pounce_stun_duration = XENO_WALL_CLING_POUNCE_SHORT_STUN_DURATION
	drop_pounce_sound = 'sound/voice/alien_roar_larva2.ogg'
	playstyle = "Infect hosts to grow the hive. Leap from close range to latch on, or climb onto a host who is lying down or nested. If the host bursts, you may be offered the larva if the host's player chooses not to take control of it. You lose health off weeds, so use cover and keep trips short."
	can_tackle = FALSE
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/onclick/xenohide,
		/datum/action/xeno_action/activable/pounce/facehugger,
	)
	tier = 0
	plasma_gain = XENO_PLASMA_GAIN_TIER_1
	plasma_max = XENO_NO_PLASMA
	melee_damage_lower = 5
	melee_damage_upper = 5
	max_health = XENO_HEALTH_LARVA
	caste_desc = "A small parasite that implants hosts with the hive's young."
	speed = XENO_SPEED_TIER_8

	available_strains = list(/datum/xeno_strain/watcher)
	behavior_delegate_type = /datum/behavior_delegate/facehugger_base

	evolution_allowed = FALSE
	can_be_revived = FALSE

	minimap_icon = "facehugger"

/mob/living/carbon/xenomorph/facehugger
	AUTOWIKI_SKIP(TRUE)

	name = XENO_CASTE_FACEHUGGER
	desc = "A small, many legged parasite that scuttles about. Disgusting!"
	caste_type = XENO_CASTE_FACEHUGGER
	speak_emote = list("hisses")
	icon_state = "Facehugger"
	icon_size = 48
	pixel_x = -8
	pixel_y = -6
	old_x = -8
	old_y = -6
	xenonid_pixel_x = -1
	xenonid_pixel_y = 0
	layer = MOB_LAYER
	mob_flags = NOBIOSCAN
	see_in_dark = 8
	tier = 0  //Facehuggers don't count towards Pop limits
	acid_blood_damage = 5
	health_threshold_dead = 0
	crit_grace_time = 0
	gib_chance = 75
	mob_size = MOB_SIZE_SMALL
	death_fontsize = 2
	life_value = 0
	default_honor_value = 0
	show_only_numbers = TRUE
	counts_for_slots = FALSE
	counts_for_roundend = FALSE
	refunds_larva_if_banished = FALSE
	can_hivemind_speak = FALSE

	inherent_verbs = list(
		/mob/living/carbon/xenomorph/proc/vent_crawl,
	)

	water_config = /datum/water_overlay_config/xeno/small/facehugger

	icon_xeno = 'icons/mob/xenos/castes/tier_0/facehugger.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_0/xenonid_crab.dmi'

	weed_food_icon = 'icons/mob/xenos/weeds_48x48.dmi'
	weed_food_states = list("Facehugger_1","Facehugger_2","Facehugger_3")
	weed_food_states_flipped = list("Facehugger_1","Facehugger_2","Facehugger_3")

	/// The lifetime hugs from this hugger
	var/total_facehugs = 0
	/// How many hugs the hugger needs to age
	var/next_facehug_goal = FACEHUG_TIER_1
	/// Whether a hug was performed successfully
	var/hug_successful = FALSE
	var/last_roar_time = 0

/mob/living/carbon/xenomorph/facehugger/Initialize(mapload, mob/living/carbon/xenomorph/old_xeno, hivenumber)
	GLOB.xeno_ghost_role_mobs += src
	return ..()

/mob/living/carbon/xenomorph/facehugger/Destroy()
	GLOB.xeno_ghost_role_mobs -= src
	return ..()

/mob/living/carbon/xenomorph/facehugger/handle_death(cause, gibbed)
	playsound(loc, 'sound/voice/alien_facehugger_dies.ogg', 25, TRUE)

/mob/living/carbon/xenomorph/facehugger/Login()
	var/last_ckey_inhabited = persistent_ckey
	. = ..()
	if(ckey == last_ckey_inhabited)
		return

	AddComponent(\
		/datum/component/temporary_mute,\
		"We aren't old enough to vocalize anything yet.",\
		"We aren't old enough to communicate like this yet.",\
		"We feel old enough to be able to vocalize now.",\
		3 MINUTES,\
	)

/mob/living/carbon/xenomorph/facehugger/warn_away_timer()
	return // Ghostizing will just convert to regular hugger

/mob/living/carbon/xenomorph/facehugger/initialize_pass_flags(datum/pass_flags_container/PF)
	..()
	if (PF)
		PF.flags_pass = PASS_MOB_THRU|PASS_FLAGS_CRAWLER
		PF.flags_can_pass_all = PASS_ALL|PASS_OVER_THROW_ITEM

/mob/living/carbon/xenomorph/facehugger/Logout()
	. = ..()

	if(stat == DEAD)
		return

	if(QDELETED(src))
		return

	if(!aghosted && !client && !disconnect_gib_timer)
		gib()

/mob/living/carbon/xenomorph/facehugger/update_icons()
	. = ..()
	if(HAS_TRAIT(src, TRAIT_LAUNCHED))
		icon_state = "[get_strain_icon()] [caste.caste_type] Thrown"

/mob/living/carbon/xenomorph/facehugger/start_pulling(atom/movable/AM)
	return

/mob/living/carbon/xenomorph/facehugger/pull_response(mob/puller)
	return TRUE

/mob/living/carbon/xenomorph/facehugger/UnarmedAttack(atom/A, proximity, click_parameters, tile_attack, ignores_resin = FALSE)
	a_intent = INTENT_HELP //Forces help intent for all interactions.
	if(!caste)
		return FALSE

	if(body_position == LYING_DOWN) //No attacks while laying down
		return FALSE // Yoooo replace this by a mobility_flag for attacks or something

	if(istype(A, /obj/effect/alien/resin/special/eggmorph))
		var/obj/effect/alien/resin/special/eggmorph/morpher = A
		if(time_of_birth + 3 SECONDS > world.time)
			return
		if(morpher.linked_hive.hivenumber != hivenumber)
			to_chat(src, SPAN_XENOWARNING("This isn't our hive's eggmorpher!"))
			return
		if(morpher.stored_huggers >= morpher.huggers_max_amount)
			to_chat(src, SPAN_XENOWARNING("\The [morpher] is already full of children."))
			return
		visible_message(SPAN_WARNING("\The [src] climbs back into \the [morpher]."), SPAN_XENONOTICE("We climb into \the [morpher]."))
		morpher.stored_huggers++
		qdel(src)
		return

	if(ishuman(A))
		var/mob/living/carbon/human/human = A
		if((human.body_position != LYING_DOWN) && (!HAS_TRAIT(human, TRAIT_NESTED)))
			to_chat(src, SPAN_WARNING("We can't reach \the [human], they need to be lying down or nested."))
			return
		if(!can_hug(human, hivenumber))
			to_chat(src, SPAN_WARNING("We can't infect \the [human]..."))
			return
		if(on_fire)
			to_chat(src, SPAN_WARNING("You're on fire! Extinguish yourself before trying to infect \the [human]."))
			return
		var/hug_dir = get_dir(src, human)
		for(var/atom/movable/atom in get_turf(src))
			if(atom != src && atom.density && atom.BlockedExitDirs(src, hug_dir))
				to_chat(src, SPAN_WARNING("[atom] prevents us from infecting [human]!"))
				return
		for(var/atom/movable/atom in get_turf(human))
			if(atom != human && atom.density && atom.BlockedPassDirs(src, hug_dir))
				to_chat(src, SPAN_WARNING("[atom] prevents us from infecting [human]!"))
				return
		visible_message(SPAN_WARNING("\The [src] starts climbing onto \the [human]'s face..."), SPAN_XENONOTICE("We start climbing onto \the [human]'s face..."))
		if(!do_after(src, FACEHUGGER_CLIMB_DURATION, INTERRUPT_ALL, BUSY_ICON_HOSTILE, human, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
			return
		if(QDELETED(src) || stat != CONSCIOUS || on_fire)
			return
		if((human.body_position != LYING_DOWN) && (!HAS_TRAIT(human, TRAIT_NESTED)))
			to_chat(src, SPAN_WARNING("We can't reach \the [human], they need to be lying down or nested."))
			return
		if(!can_hug(human, hivenumber))
			to_chat(src, SPAN_WARNING("We can't infect \the [human]..."))
			return
		hug_dir = get_dir(src, human)
		for(var/atom/movable/atom in get_turf(src))
			if(atom != src && atom.density && atom.BlockedExitDirs(src, hug_dir))
				to_chat(src, SPAN_WARNING("[atom] prevents us from infecting [human]!"))
				return
		for(var/atom/movable/atom in get_turf(human))
			if(atom != human && atom.density && atom.BlockedPassDirs(src, hug_dir))
				to_chat(src, SPAN_WARNING("[atom] prevents us from infecting [human]!"))
				return
		handle_hug(human)
		return

	A.attack_larva(src)
	xeno_attack_delay(src) //Adds some lag to the 'attack'

/mob/living/carbon/xenomorph/facehugger/proc/handle_hug(mob/living/carbon/human/human)
	var/obj/item/clothing/mask/facehugger/hugger = new /obj/item/clothing/mask/facehugger(loc, hivenumber)
	var/did_hug = hugger.attach(human, TRUE, 1, src)
	if(!did_hug)
		qdel(hugger)
		return
	if(client)
		client.player_data?.adjust_stat(PLAYER_STAT_FACEHUGS, STAT_CATEGORY_XENO, 1)
	hug_successful = TRUE
	timeofdeath = world.time
	qdel(src)
	return did_hug

/mob/living/carbon/xenomorph/facehugger/ghostize(can_reenter_corpse = FALSE, aghosted = FALSE, transfer = FALSE)
	if(!aghosted && !can_reenter_corpse && !QDELETED(src) && stat != DEAD && !istype(SSticker.mode, /datum/game_mode/bug_hunt))
		// Become a npc once again
		new /obj/item/clothing/mask/facehugger(loc, hivenumber)
		qdel(src)
		return

	var/mob/dead/observer/ghost = ..()
	ghost?.bypass_time_of_death_checks_hugger = hug_successful
	return ghost

/mob/living/carbon/xenomorph/facehugger/age_xeno()
	if(stat == DEAD || !caste || QDELETED(src) || !client)
		return

	age = XENO_NORMAL

	total_facehugs = get_client_stat(client, PLAYER_STAT_FACEHUGS)
	switch(total_facehugs)
		if(FACEHUG_TIER_1 to FACEHUG_TIER_2)
			age = XENO_MATURE
			next_facehug_goal = FACEHUG_TIER_2
		if(FACEHUG_TIER_2 to FACEHUG_TIER_3)
			age = XENO_ELDER
			next_facehug_goal = FACEHUG_TIER_3
		if(FACEHUG_TIER_3 to FACEHUG_TIER_4)
			age = XENO_ANCIENT
			next_facehug_goal = FACEHUG_TIER_4
		if(FACEHUG_TIER_4 to INFINITY)
			age = XENO_PRIME
			next_facehug_goal = null

	// For people who wish to remain anonymous
	if(!client.prefs.playtime_perks)
		age = XENO_NORMAL

	switch(age)
		if(XENO_NORMAL)
			age_prefix = "Young "
		if(XENO_MATURE)
			age_prefix = "Fledgling "
		if(XENO_ELDER)
			age_prefix = "Veteran "
		if(XENO_ANCIENT)
			age_prefix = "Baneful "
		if(XENO_PRIME)
			age_prefix = "Royal "

	hud_update() //update the age level insignia on our xeno hud.

	//One last shake for the sake of it
	xeno_jitter(25)

/mob/living/carbon/xenomorph/facehugger/handle_screech_act(mob/self, mob/living/carbon/xenomorph/queen/queen)
	return null

/mob/living/carbon/xenomorph/facehugger/handle_queen_screech(mob/living/carbon/xenomorph/queen/queen)
	to_chat(src, SPAN_DANGER("The mighty roar of the queen makes us tremble and fall over!"))
	adjust_effect(6, STUN)
	apply_effect(6, WEAKEN)

/mob/living/carbon/xenomorph/facehugger/add_xeno_shield(added_amount, shield_source, type = /datum/xeno_shield, duration = -1, decay_amount_per_second = 1, add_shield_on = FALSE, max_shield = 200)
	return

/mob/living/carbon/xenomorph/facehugger/emote(act, m_type, message, intentional, force_silence)
	// Custom emote
	if(act == "me")
		return ..()

	switch(stat)
		if(UNCONSCIOUS)
			to_chat(src, SPAN_WARNING("You cannot emote while unconscious!"))
			return FALSE
		if(DEAD)
			to_chat(src, SPAN_WARNING("You cannot emote while dead!"))
			return FALSE
	if(client)
		if(client.prefs.muted & MUTE_IC)
			to_chat(src, SPAN_DANGER("You cannot emote (muted)."))
			return FALSE
		if(!client.attempt_talking())
			return FALSE

	// Otherwise, ""roar""!
	var/current_time = world.time
	if(current_time - last_roar_time < 1 SECONDS)
		to_chat(src, SPAN_WARNING("We must wait before roaring again."))
		return FALSE

	last_roar_time = current_time
	playsound(loc, "alien_roar_larva", 15)
	return TRUE

/mob/living/carbon/xenomorph/facehugger/get_status_tab_items()
	. = ..()
	if(next_facehug_goal)
		. += "Lifetime Hugs: [total_facehugs] / [next_facehug_goal]"
	else
		. += "Lifetime Hugs: [total_facehugs]"

/datum/behavior_delegate/facehugger_base
	name = "Base Facehugger Behavior Delegate"

/datum/behavior_delegate/facehugger_base/on_life()
	if(locate(/obj/effect/alien/weeds) in get_turf(bound_xeno))
		return
	bound_xeno.adjustBruteLoss(2)
	bound_xeno.updatehealth()

/datum/action/xeno_action/activable/pounce/facehugger/use_ability(atom/target_atom)
	for(var/obj/structure/machinery/door/airlock/current_airlock in get_turf(owner))
		if(current_airlock.density) //if its CLOSED YOU'RE SCUTTLING AND CANNOT POUNCE!!!
			to_chat(owner, SPAN_WARNING("We cannot do that while squeezing and scuttling!"))
			return FALSE

	if(HAS_TRAIT(owner, TRAIT_IMMOBILIZED))
		to_chat(owner, SPAN_WARNING("We cannot do that while immobilized!"))
		return FALSE

	return ..()

/datum/action/xeno_action/activable/pounce/facehugger/post_windup_effects(interrupted)
	..()

	var/mob/living/carbon/xenomorph/facehugger = owner
	if(!istype(facehugger) || interrupted)
		return
	facehugger.update_icons()

/datum/action/xeno_action/activable/pounce/facehugger/additional_effects(mob/living/target_living)
	if(!ishuman(target_living))
		return

	var/mob/living/carbon/xenomorph/facehugger/facehugger = owner
	if(!istype(facehugger))
		return

	var/key_name = key_name(facehugger)
	var/did_hug = FALSE
	if(facehugger.pounce_distance <= 1 && can_hug(target_living, facehugger.hivenumber))
		did_hug = facehugger.handle_hug(target_living)
	log_attack("[key_name] [did_hug ? "successfully hugged" : "tried to hug"] [key_name(target_living)] (Pounce Distance: [facehugger.pounce_distance]) at [get_location_in_text(target_living)]")

/datum/action/xeno_action/onclick/toggle_long_range/facehugger/on_zoom_out()
	. = ..()

	var/mob/living/carbon/xenomorph/facehugger/facehugger = owner
	REMOVE_TRAIT(facehugger, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Long-Range Sight"))

/datum/action/xeno_action/onclick/toggle_long_range/facehugger/on_zoom_in()
	. = ..()

	var/mob/living/carbon/xenomorph/facehugger/facehugger = owner
	ADD_TRAIT(facehugger, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Long-Range Sight"))



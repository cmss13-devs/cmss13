//Xenomorph Evolution Code - Colonial Marines - Apophis775 - Last Edit: 11JUN16

//Recoded and consolidated by Abby -- ALL evolutions come from here now. It should work with any caste, anywhere
//All castes need an evolves_to() list in their defines
//Such as evolves_to = list(XENO_CASTE_WARRIOR, XENO_CASTE_SENTINEL, XENO_CASTE_RUNNER, "Badass") etc

/// A list of ckeys that have been de-evolved willingly or forcefully
GLOBAL_LIST_EMPTY(deevolved_ckeys)

/mob/living/carbon/xenomorph/verb/Evolve()
	set name = "Evolve"
	set desc = "Evolve into a higher form."
	set category = "Alien.Essentials"

	do_evolve()

/mob/living/carbon/xenomorph/proc/do_evolve()
	if(!evolve_checks())
		return
	var/mob/living/carbon/human/user = hauled_mob?.resolve()
	if(user)
		to_chat(src, "We must release what we are hauling before evolving!")
		return

	var/list/castes_available = evolution_choices()
	castes_available -= hive.blacklisted_castes

	for(var/caste in castes_available)
		if(GLOB.xeno_datum_list[caste].minimum_evolve_time > ROUND_TIME)
			castes_available -= caste

	if(!length(castes_available))
		to_chat(src, SPAN_WARNING("The Hive is not capable of supporting any castes we can evolve to yet."))
		return

	var/castepick
	if(length(castes_available) == 1)
		castepick = castes_available[1]
	else if((client.prefs && client.prefs.no_radials_preference) || !hive.evolution_menu_images)
		castepick = tgui_input_list(src, "You are growing into a beautiful alien! It is time to choose a caste.", "Evolve", castes_available, 1 MINUTES, theme="hive_status")
	else
		var/list/fancy_caste_list = list()
		for(var/caste in castes_available)
			fancy_caste_list[caste] = hive.evolution_menu_images[caste]

		castepick = show_radial_menu(src, client?.get_eye(), fancy_caste_list)
	if(!(castepick in castes_available))
		return

	var/datum/caste_datum/caste_datum = GLOB.xeno_datum_list[castepick]
	var/mob/living/carbon/xenomorph/xeno_type = GLOB.RoleAuthority.get_caste_by_text(castepick)
	if(!caste_datum || !xeno_type)
		CRASH("[castepick] is not a valid caste!")
	if(!caste_datum.show_preview(src, xeno_type, "Evolve"))
		return
	if(QDELETED(src) || !client || !hive || evolving)
		return
	if(hauled_mob?.resolve())
		to_chat(src, SPAN_WARNING("We must release what we are hauling before evolving!"))
		return
	if(!(castepick in evolution_choices()))
		to_chat(src, SPAN_WARNING("This caste is no longer available to us."))
		return

	if(SEND_SIGNAL(src, COMSIG_XENO_TRY_EVOLVE, castepick) & COMPONENT_OVERRIDE_EVOLVE)
		return // Message will be handled by component

	if(castepick in hive.blacklisted_castes)
		to_chat(src, SPAN_WARNING("The Hive cannot support this caste!"))
		return

	if(caste_datum.minimum_evolve_time > ROUND_TIME)
		to_chat(src, SPAN_WARNING("The Hive cannot support this caste yet! ([floor((caste_datum.minimum_evolve_time - ROUND_TIME) / 10)] seconds remaining)"))
		return

	if(hive.restricted_castes && (castepick in hive.restricted_castes))
		var/max_num = hive.restricted_castes[castepick]
		if(hive.get_caste_count(castepick) >= max_num)
			to_chat(src, SPAN_WARNING("The Hive has reached capacity for this caste!"))
			return

	if(!evolve_checks())
		return

	if(!hive.living_xeno_queen && castepick != XENO_CASTE_QUEEN && !islarva(src) && !hive.allow_no_queen_evo)
		if(hive.xeno_queen_timer > world.time)
			to_chat(src, SPAN_WARNING("The Hive is shaken by the death of the last Queen. We can't find the strength to evolve."))
		else
			to_chat(src, SPAN_XENONOTICE("The hive currently has no Queen! We can't find the strength to evolve."))
		return

	if(castepick == XENO_CASTE_QUEEN) //Special case for dealing with queenae
		if(SSticker.mode && hive.xeno_queen_timer > world.time)
			to_chat(src, SPAN_WARNING("We must wait about [DisplayTimeText(hive.xeno_queen_timer - world.time, 1)] for the hive to recover from the previous Queen's death."))
			return

		var/required_plasma = min(500, plasma_max)
		if(plasma_stored >= required_plasma)
			if(hive.living_xeno_queen)
				to_chat(src, SPAN_WARNING("There already is a living Queen."))
				return
		else
			to_chat(src, SPAN_WARNING("We require more plasma! Currently at: [plasma_stored] / [required_plasma]."))
			return

	if(Check_WO())
		if(castepick != XENO_CASTE_QUEEN) //Prevent evolutions into T2s and T3s in WO
			to_chat(src, SPAN_WARNING ("The Hive can only support evolving into Queens!"))
			return
		on_mob_jump()
		forceMove(get_turf(pick(GLOB.queen_spawns)))
	else if(hardcore)
		to_chat(src, SPAN_WARNING("Nuh-uhh."))
		return

	if(evolution_threshold && castepick != XENO_CASTE_QUEEN) //Does the caste have an evolution timer? Then check it
		if(evolution_stored < evolution_threshold)
			to_chat(src, SPAN_WARNING("We must wait before evolving. Currently at: [evolution_stored] / [evolution_threshold]."))
			return

	// Used for restricting benos to evolve to drone/queen when they're the only potential queen
	var/potential_queens = hive.get_potential_queen_count()

	if(!can_evolve(castepick, potential_queens))
		return
	to_chat(src, SPAN_XENONOTICE("It looks like the hive can support our evolution to [SPAN_BOLD(castepick)]!"))

	visible_message(SPAN_XENONOTICE("[src] begins to twist and contort."),
	SPAN_XENONOTICE("We begin to twist and contort."))
	xeno_jitter(25)
	evolving = TRUE
	var/level_to_switch_to = get_vision_level()

	if(!do_after(src, 2.5 SECONDS, INTERRUPT_INCAPACITATED|INTERRUPT_CHANGED_LYING, BUSY_ICON_HOSTILE)) // Can evolve while moving, resist or rest to cancel it.
		to_chat(src, SPAN_WARNING("We quiver, but nothing happens. Our evolution has ceased for now..."))
		evolving = FALSE
		return

	evolving = FALSE

	if(!isturf(loc)) //qdel'd or moved into something
		return
	if(castepick == XENO_CASTE_QUEEN) //Do another check after the tick.
		if(jobban_isbanned(src, XENO_CASTE_QUEEN))
			to_chat(src, SPAN_WARNING("You are jobbanned from the Queen role."))
			return
		if(hive.living_xeno_queen)
			to_chat(src, SPAN_WARNING("There already is a Queen."))
			return
		if(!hive.allow_queen_evolve)
			to_chat(src, SPAN_WARNING("We can't find the strength to evolve into a Queen."))
			return
	else if(!can_evolve(castepick, potential_queens))
		return

	// subtract the threshold, keep the stored amount
	evolution_stored -= evolution_threshold

	//From there, the new xeno exists, hopefully
	var/mob/living/carbon/xenomorph/new_xeno = new xeno_type(get_turf(src), src)
	new_xeno.creation_time = creation_time

	if(!istype(new_xeno))
		//Something went horribly wrong!
		to_chat(src, SPAN_WARNING("Something went terribly wrong here. Your new xeno is null! Tell a coder immediately!"))
		stack_trace("Xeno evolution failed: [src] attempted to evolve into \'[castepick]\'")
		if(new_xeno)
			qdel(new_xeno)
		return

	var/area/xeno_area = get_area(new_xeno)
	if(!should_block_game_interaction(new_xeno) || (xeno_area.flags_atom & AREA_ALLOW_XENO_JOIN))
		switch(new_xeno.tier) //They have evolved, add them to the slot count IF they are in regular game space
			if(2)
				hive.tier_2_xenos |= new_xeno
			if(3)
				hive.tier_3_xenos |= new_xeno

	log_game("EVOLVE: [key_name(src)] evolved into [new_xeno]. (Location: [AREACOORD(loc)])")
	if(mind)
		mind.transfer_to(new_xeno)
	else
		new_xeno.key = key
		if(new_xeno.client)
			new_xeno.client.change_view(GLOB.world_view_size)

	//Regenerate the new mob's name now that our player is inside
	new_xeno.generate_name()
	if(new_xeno.client)
		new_xeno.set_lighting_alpha(level_to_switch_to)
	if(new_xeno.health - getBruteLoss(src) - getFireLoss(src) > 0) //Cmon, don't kill the new one! Shouldn't be possible though
		new_xeno.bruteloss = bruteloss //Transfers the damage over.
		new_xeno.fireloss = fireloss //Transfers the damage over.
		new_xeno.updatehealth()

	if(plasma_max == 0)
		new_xeno.plasma_stored = new_xeno.plasma_max
	else
		new_xeno.plasma_stored = new_xeno.plasma_max*(plasma_stored/plasma_max) //preserve the ratio of plasma

	new_xeno.built_structures = built_structures.Copy()

	built_structures = null

	new_xeno.visible_message(SPAN_XENODANGER("A [new_xeno.caste.caste_type] emerges from the husk of [src]."),
	SPAN_XENODANGER("We emerge in a greater form from the husk of our old body. For the hive!"))

	if(hive.living_xeno_queen && hive.living_xeno_queen.observed_xeno == src)
		hive.living_xeno_queen.overwatch(new_xeno)

	transfer_observers_to(new_xeno)
	new_xeno._status_traits = _status_traits

	// Transfer building nodes to new creature if possible
	transfer_build_nodes(new_xeno)

	// Freshly evolved xenos emerge standing.
	// This resets density and resting status traits.
	set_body_position(STANDING_UP)

	qdel(src)
	new_xeno.xeno_jitter(25)

	if (new_xeno.client)
		new_xeno.client.mouse_pointer_icon = initial(new_xeno.client.mouse_pointer_icon)

	if(new_xeno.mind && GLOB.round_statistics)
		GLOB.round_statistics.track_new_participant(new_xeno.faction, 0) //so an evolved xeno doesn't count as two.
	SSround_recording.recorder.track_player(new_xeno)

	// We prevent de-evolved people from being tracked for the rest of the round relating to T1s in order to prevent people
	// Intentionally de/re-evolving to mess with the stats gathered. We don't track t2/3 because it's a legit strategy to open
	// With a t1 into drone before de-evoing later to go t1 into another caste once survs are dead/capped
	if(new_xeno.ckey && !((new_xeno.caste.caste_type in XENO_T1_CASTES) && (new_xeno.ckey in GLOB.deevolved_ckeys) && !(new_xeno.datum_flags & DF_VAR_EDITED)))
		var/caste_cleaned_key = lowertext(replacetext(castepick, " ", "_"))
		if(!SSticker.mode?.round_stats.castes_evolved[caste_cleaned_key])
			SSticker.mode?.round_stats.castes_evolved[caste_cleaned_key] = 1
		else
			SSticker.mode?.round_stats.castes_evolved[caste_cleaned_key] += 1

	SEND_SIGNAL(src, COMSIG_XENO_EVOLVE_TO_NEW_CASTE, new_xeno)

/mob/living/carbon/xenomorph/proc/evolution_choices()
	var/list/castes_available = caste.evolves_to.Copy()

	// Also offer queen to any tier 1 that can evolve at all if there isn't a queen
	if(tier == 1 && hive.allow_queen_evolve && !hive.living_xeno_queen)
		castes_available |= XENO_CASTE_QUEEN

	// Allow drones to evo into any T2 before first drop / fog drop on Forward Base.
	if(caste_type == XENO_CASTE_DRONE && SSticker.mode.allow_early_drone_evolution())
		castes_available = caste.early_evolves_to.Copy()
	return castes_available

/mob/living/carbon/xenomorph/proc/evolve_checks()
	if(!check_state(TRUE))
		return FALSE

	if(hivenumber == XENO_HIVE_YAUTJA_BADBLOOD)
		to_chat(src, SPAN_WARNING("Our connection to the hive was broken! We cannot evolve!"))
		return FALSE

	if(is_ventcrawling)
		to_chat(src, SPAN_WARNING("This place is too constraining to evolve."))
		return FALSE

	if(!isturf(loc))
		to_chat(src, SPAN_WARNING("We can't evolve here."))
		return FALSE

	if(HAS_TRAIT(src, TRAIT_HIVEMIND_INTERFERENCE))
		to_chat(src, SPAN_WARNING("Our link to the hive is being suppressed...we should wait a bit."))
		return FALSE

	if(lock_evolve || (hive.evolution_locked && !islarva(src)))
		if(banished)
			to_chat(src, SPAN_WARNING("We are banished and cannot reach the hivemind."))
		else
			to_chat(src, SPAN_WARNING("We can't evolve."))
		return FALSE

	if(jobban_isbanned(src, JOB_XENOMORPH))//~who so genius to do this is?
		to_chat(src, SPAN_WARNING("You are jobbanned from aliens and cannot evolve. How did you even become an alien?"))
		return FALSE

	if(handcuffed || legcuffed)
		to_chat(src, SPAN_WARNING("The restraints are too restricting to allow us to evolve."))
		return FALSE

	if(isnull(caste.evolves_to) || !length(caste.evolves_to))
		to_chat(src, SPAN_WARNING("We are already the apex of form and function. Go forth and spread the hive!"))
		return FALSE

	if(health < maxHealth)
		to_chat(src, SPAN_WARNING("We must be at full health to evolve."))
		return FALSE

	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY) || HAS_TRAIT(src, TRAIT_ABILITY_CREST) || HAS_TRAIT(src, TRAIT_ABILITY_INVIS) || HAS_TRAIT(src, TRAIT_ABILITY_ENCLOSED_PLATES) || HAS_TRAIT(src, TRAIT_ABILITY_REFLECTIVE_PLATES))
		to_chat(src, SPAN_WARNING("We cannot evolve while in this stance."))
		return FALSE

	if(ROUND_TIME < XENO_ROUNDSTART_BOOSTED_EVO_TIME)
		if(caste_type == XENO_CASTE_LARVA || caste_type == XENO_CASTE_PREDALIEN_LARVA)
			var/area/area = get_area(src)
			if(area.unoviable_timer)
				to_chat(src, SPAN_WARNING("The hive hasn't developed enough yet for you to evolve this far from safe areas!"))
				return FALSE
			var/turf/evoturf = get_turf(src)
			if(!locate(/obj/effect/alien/weeds) in evoturf)
				to_chat(src, SPAN_WARNING("The hive hasn't developed enough yet for you to evolve off weeds!"))
				return FALSE

	return TRUE

// Intentionally a proc variant of a verb so its not just automatically given to xenos
/mob/living/carbon/xenomorph/proc/verb_transmute()
	set name = "Transmute"
	set desc = "Transmute into a different caste of the same tier."
	set category = "Alien"
	set hidden = TRUE

	if(!check_state())
		return
	if(is_ventcrawling)
		to_chat(src, SPAN_XENOWARNING("We can't transmute here."))
		return
	if(!isturf(loc))
		to_chat(src, SPAN_XENOWARNING("We can't transmute here."))
		return
	if(HAS_TRAIT(src, TRAIT_HIVEMIND_INTERFERENCE))
		to_chat(src, SPAN_WARNING("Our link to the hive is being suppressed...we should wait a bit."))
		return FALSE
	if(health < maxHealth)
		to_chat(src, SPAN_XENOWARNING("We are too weak to transmute, we must regain our health first."))
		return
	if(tier == 0 || tier == 4)
		to_chat(src, SPAN_XENOWARNING("We can't transmute."))
		return
	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY) || HAS_TRAIT(src, TRAIT_ABILITY_CREST) || HAS_TRAIT(src, TRAIT_ABILITY_INVIS) || HAS_TRAIT(src, TRAIT_ABILITY_ENCLOSED_PLATES) || HAS_TRAIT(src, TRAIT_ABILITY_REFLECTIVE_PLATES))
		to_chat(src, SPAN_XENOWARNING("We can't transmute while in this stance."))
		return
	if(lock_evolve)
		if(banished)
			to_chat(src, SPAN_WARNING("We are banished and cannot reach the hivemind."))
		else
			to_chat(src, SPAN_WARNING("We can't transmute."))
		return FALSE

	var/newcaste
	var/list/options = list()
	var/static/list/option_images = list()

	if(hivenumber == XENO_HIVE_PATHOGEN)
		if(tier == 1)
			options = PATHOGEN_T1_CASTES
		else if (tier == 2)
			options = PATHOGEN_T2_CASTES
		else if (tier == 3)
			options = PATHOGEN_T3_CASTES
	else
		if(tier == 1)
			options = XENO_T1_CASTES
		else if (tier == 2)
			options = XENO_T2_CASTES
		else if (tier == 3)
			options = XENO_T3_CASTES

	if(!option_images["[tier]"])
		option_images["[tier]"] = collect_xeno_images(options)

	if(!client.prefs.no_radial_labels_preference)
		newcaste = show_radial_menu(src, src, option_images["[tier]"])
	else
		newcaste = tgui_input_list(src, "Choose a caste you want to transmute to.", "Transmute", options, theme="hive_status")

	if(!newcaste)
		return

	if(!can_transmute(newcaste))
		return

	if(hive.restricted_castes && (newcaste in hive.restricted_castes))
		var/max_num = hive.restricted_castes[newcaste]
		if(hive.get_caste_count(newcaste) >= max_num)
			to_chat(src, SPAN_WARNING("The Hive has reached capacity for this caste!"))
			return

	if(newcaste == caste_type)
		to_chat(src, SPAN_WARNING("We cannot transmute into the caste we already are."))
		return

	transmute(newcaste, "We transmute into a new form.")

// The queen de-evo, but on yourself.
/mob/living/carbon/xenomorph/verb/Deevolve()
	set name = "De-Evolve"
	set desc = "De-evolve into a lesser form."
	set category = "Alien.Essentials"

	if(!can_deevolve())
		return

	var/newcaste
	if(length(caste.deevolves_to) == 1)
		newcaste = caste.deevolves_to[1]
	else if(length(caste.deevolves_to) > 1)
		newcaste = tgui_input_list(src, "Choose a caste you want to de-evolve to.", "De-evolve", caste.deevolves_to, 1 MINUTES, theme="hive_status")

	if(!(newcaste in caste.deevolves_to))
		return

	var/datum/caste_datum/destination = GLOB.xeno_datum_list[newcaste]
	var/datum/xeno_strain/current_strain = strain
	if(!destination?.show_preview(src, GLOB.RoleAuthority.get_caste_by_text(newcaste), "De-Evolve", "After de-evolving, you must wait before returning to your current caste."))
		return
	if(QDELETED(src) || !client || strain != current_strain || !(newcaste in caste.deevolves_to) || !can_deevolve())
		return

	SEND_SIGNAL(src, COMSIG_XENO_DEEVOLVE)

	var/old_name = key_name(src)
	var/mob/living/carbon/xenomorph/new_xeno = transmute(newcaste)
	if(new_xeno)
		log_game("EVOLVE: [old_name] de-evolved into [new_xeno]. (Location: [AREACOORD(new_xeno.loc)])")

	if(new_xeno?.ckey)
		GLOB.deevolved_ckeys += new_xeno.ckey

/mob/living/carbon/xenomorph/proc/can_deevolve()
	if(!check_state())
		return FALSE
	if(is_ventcrawling)
		to_chat(src, SPAN_XENOWARNING("We can't de-evolve here."))
		return FALSE
	if(!isturf(loc))
		to_chat(src, SPAN_XENOWARNING("We can't de-evolve here."))
		return FALSE
	if(health < maxHealth)
		to_chat(src, SPAN_XENOWARNING("We are too weak to de-evolve, we must regain our health first."))
		return FALSE
	if(!organ && caste.organ_type)
		to_chat(src, SPAN_XENOWARNING("We must wait for our organs to regenerate."))
		return FALSE

	if(HAS_TRAIT(src, TRAIT_HIVEMIND_INTERFERENCE))
		to_chat(src, SPAN_WARNING("Our link to the hive is being suppressed...we should wait a bit."))
		return FALSE
	if(length(caste.deevolves_to) < 1)
		to_chat(src, SPAN_XENOWARNING("We can't de-evolve any further."))
		return FALSE
	if(lock_evolve || hive.evolution_locked)
		if(banished)
			to_chat(src, SPAN_WARNING("You are banished and cannot reach the hivemind."))
		else
			to_chat(src, SPAN_WARNING("We can't de-evolve."))
		return FALSE

	if(hardcore)
		to_chat(src, SPAN_WARNING("We can't de-evolve."))
		return FALSE

	var/alleged_queens = hive.get_potential_queen_count()
	if(hive.allow_queen_evolve && !hive.living_xeno_queen && alleged_queens < 2 && isdrone(src))
		to_chat(src, SPAN_XENONOTICE("The hive currently has no sister able to become Queen! The survival of the hive requires you to be a Drone!"))
		return FALSE
	return TRUE

/mob/living/carbon/xenomorph/proc/transmute(newcaste, message="We regress into our previous form.")
	var/level_to_switch_to = get_vision_level()
	var/xeno_type = GLOB.RoleAuthority.get_caste_by_text(newcaste)
	var/mob/living/carbon/xenomorph/new_xeno = new xeno_type(get_turf(src), src)
	new_xeno.creation_time = creation_time

	if(!istype(new_xeno))
		//Something went horribly wrong
		to_chat(src, SPAN_WARNING("Something went terribly wrong here. Your new xeno is null! Tell a coder immediately!"))
		if(new_xeno)
			qdel(new_xeno)
		return FALSE

	new_xeno.built_structures = built_structures.Copy()
	built_structures = null
	new_xeno.lock_evolve = lock_evolve

	if(mind)
		mind.transfer_to(new_xeno)
	else
		new_xeno.key = key
		if(new_xeno.client)
			new_xeno.client.change_view(GLOB.world_view_size)
			new_xeno.client.set_pixel_x(0)
			new_xeno.client.set_pixel_y(0)

	//Regenerate the new mob's name now that our player is inside
	if(newcaste == XENO_CASTE_LARVA)
		var/mob/living/carbon/xenomorph/larva/new_larva = new_xeno
		new_larva.larva_state = LARVA_STATE_NORMAL
		new_larva.update_icons()
	new_xeno.generate_name()
	if(new_xeno.client)
		new_xeno.set_lighting_alpha(level_to_switch_to)

	// If the player has lost the Deevolve verb before, don't allow them to do it again
	if(!(/mob/living/carbon/xenomorph/verb/Deevolve in verbs))
		remove_verb(new_xeno, /mob/living/carbon/xenomorph/verb/Deevolve)

	new_xeno.visible_message(SPAN_XENODANGER("A [new_xeno.caste.caste_type] emerges from the husk of \the [src]."),
	SPAN_XENODANGER(message))

	transfer_build_nodes(new_xeno)
	transfer_observers_to(new_xeno)
	new_xeno._status_traits = src._status_traits

	if(GLOB.round_statistics && !new_xeno.statistic_exempt)
		GLOB.round_statistics.track_new_participant(faction, 0) //so an evolved xeno doesn't count as two.
	SSround_recording.recorder.stop_tracking(src)
	SSround_recording.recorder.track_player(new_xeno)

	qdel(src)

	return new_xeno

// Transfer building nodes to the new xenomorph. Used in transmute() and Evolve() (why are they different..?)
// If the new xenomorph can't build (drone -> burrower) they're just deleted.
/mob/living/carbon/xenomorph/proc/transfer_build_nodes(mob/living/carbon/xenomorph/new_xeno)
	// Do we have the ability to build?
	if(locate(/datum/action/xeno_action/activable/secrete_resin) in new_xeno.actions)
		new_xeno.current_building_nodes = current_building_nodes
		// Were there any nodes to begin with?
		if(new_xeno.current_building_nodes)
			// Transfer each node's 'planter' to the new xenomorph, and recreate the client holder image for the new mob.
			for(var/obj/effect/alien/resin/building_node/node in new_xeno.current_building_nodes)
				// If the new xeno can't build the old construction type or a variant thereof, delete node.
				if(!node.check_construction_type(new_xeno))
					qdel(node)
					continue
				node.planter = new_xeno
				node.create_node_image(new_xeno)
		// Wipe away the old list completely.
		current_building_nodes = null
	// We don't, delete everything in the list.
	else
		QDEL_LIST(current_building_nodes)

/mob/living/carbon/xenomorph/proc/can_evolve(castepick, potential_queens)
	var/slots = hive.get_tier_slots()
	if(tier == 1 && !slots[TIER_2][OPEN_SLOTS] && !slots[TIER_2][GUARANTEED_SLOTS][castepick] && castepick != XENO_CASTE_QUEEN)
		to_chat(src, SPAN_WARNING("The hive cannot support another Tier 2, wait for either more aliens to be born or someone to die."))
		return FALSE
	else if(tier == 2 && !slots[TIER_3][OPEN_SLOTS] && !slots[TIER_3][GUARANTEED_SLOTS][castepick] && castepick != XENO_CASTE_QUEEN)
		to_chat(src, SPAN_WARNING("The hive cannot support another Tier 3, wait for either more aliens to be born or someone to die."))
		return FALSE

	return TRUE

//checks if transmuting T2 is guaranteed slot holder and prevents them from going over general T2 slot cap
/mob/living/carbon/xenomorph/proc/can_transmute(caste_pick)
	if(caste_type == caste_pick)
		to_chat(src, SPAN_WARNING("We are already [caste_pick]!"))
		return FALSE

	var/slots = hive.get_tier_slots()
	/*
		Find how many player's current caste xenos there are and compare with number of guaranteed slots per that caste.
		If current caste number is less or equal the guaranteed slots number, it means they are taking the guaranteed free slot and we need to check if there are general/guaranteed slots open for the caste player picked
		If current caste number is more than guaranteed slots number, it means that xeno takes up a regular slot and we don't need a check. It can transform into anything.
		if it's not in the free_slots list(null), it means it takes regular slot and can transform into anything.*/
	if(tier == 2 && (hive.get_caste_count(caste_type) <= hive.free_slots[caste.type]) && !slots[TIER_2][OPEN_SLOTS] && !slots[TIER_2][GUARANTEED_SLOTS][caste_pick])
		to_chat(src, SPAN_WARNING("We cannot support another Tier 2 of this caste, wait for more sisters to be born or someone to die."))
		return FALSE

	return TRUE

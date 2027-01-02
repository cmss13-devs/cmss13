//This file was auto-corrected by findeclaration.exe on 25.5.2012 20:42:32

/mob/living/carbon/human/Life(delta_time)
	if(monkeyizing)
		return
	if(!loc) //Fixing a null error that occurs when the mob isn't found in the world -- TLE
		return

	if(undefibbable && stat == DEAD || spawned_corpse)
		GLOB.data_core.manifest_modify(real_name, WEAKREF(src), null, null, "Deceased")
		SShuman.processable_human_list -= src
		if(hardcore)
			qdel(src) //We just delete the corpse on WO to keep things simple and lag-free
		return

	..()

	blinded = FALSE
	fire_alert = 0 //Reset this here, because both breathe() and handle_environment() have a chance to set it.

	//Apparently, the person who wrote this code designed it so that
	//blinded get reset each cycle and then get activated later in the
	//code. Very ugly. I don't care. Moving this stuff here so its easy
	//to find it.

	//TODO: separate this out
	//update the current life tick, can be used to e.g. only do something every 4 ticks
	life_tick++

	if(stat == DEAD && species.name == SPECIES_ZOMBIE)
		handle_chemicals_in_body(delta_time)
		return

	//No need to update all of these procs if the guy is dead.
	if(!in_stasis)
		if(stat != DEAD)
			if(life_tick % 3 == 0) //First, resolve location and get a breath
				breathe() //Only try to take a breath every 3 ticks, unless suffocating

			//Chemicals in the body
			handle_chemicals_in_body(delta_time)

			//Organs and blood
			handle_organs(delta_time)
			handle_blood()

			//Random events (vomiting etc)
			if(!stat && getToxLoss() >= 45 && nutrition > 20)
				vomit()

			if(on_fire)
				species.handle_on_fire(src)

			//effects of being grabbed aggressively by another mob
			if(pulledby && pulledby.grab_level)
				handle_grabbed()

			handle_pain()

			handle_eyelid_blinking()

			//In case we want them to do something unique every life cycle, like twitch or moan, or whatever.
			species.handle_unique_behavior(src)

		else //Dead
			if(!undefibbable)
				handle_necro_chemicals_in_body(delta_time) //Specifically for chemicals that still work while dead.
				var/hardcore = HAS_TRAIT(src, TRAIT_HARDCORE) || MODE_HAS_MODIFIER(/datum/gamemode_modifier/permadeath)
				if(life_tick > 5 && timeofdeath && (timeofdeath < 5 || hardcore || world.time - timeofdeath > revive_grace_period) && !issynth(src)) //We are dead beyond revival, or we're junk mobs spawned like the clowns on the clown shuttle
					set_undefibbable()
					med_hud_set_status()

	else if(stat != DEAD)
		handle_stasis_bag()


	stabilize_body_temperature() //Body temperature adjusts itself (self-regulation) (even when dead)

	//Handle temperature/pressure differences between body and environment
	handle_environment() //Optimized a good bit.

	updatehealth()

	//Status updates, death etc.
	handle_regular_status_updates() //Optimized a bit

	handle_regular_hud_updates()

	if(!client && !mind && species)
		species.handle_npc(src)

/mob/living/carbon/human/set_stat(new_stat)
	. = ..()
	if(stat == DEAD)
		if(headbite_grace_timer)
			deltimer(headbite_grace_timer)
			headbite_grace_timer = null
		headbite_grace_damage = 0
	// Temporarily force triggering HUD updates so they apply immediately rather than on Life tick.
	// Remove this once effects have been ported to trait signals (blinded, dazed, etc)
	if(stat != .)
		update_execute_hud()
		handle_regular_hud_updates()
		if(species?.flags & HAS_EYELIDS)	// Close eyes when going unconscious (e.g. damage KO); reopen on waking unless voluntarily closed
			if(stat == UNCONSCIOUS)
				if(eyelid_timer)
					deltimer(eyelid_timer)
					eyelid_timer = null
				if(eyelids_status != EYELID_CLOSED_VOLUNTARILY && eyelids_status != EYELID_CLOSED)
					apply_eyelid_state(EYELID_CLOSED)
			else if(. == UNCONSCIOUS && stat == CONSCIOUS)
				if(eyelids_status != EYELID_CLOSED_VOLUNTARILY)
					apply_eyelid_state(EYELID_OPEN)
					next_blink_at = world.time + 1 SECONDS

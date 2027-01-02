#define DELETE_TIME 1800

/// Doesn't count tier 0
GLOBAL_VAR_INIT(total_dead_xenos, 0)

#define LAST_XENO_HEAL_COOLDOWN "last_xeno_heal_cooldown"

/mob/living/carbon/xenomorph/death(cause, gibbed)
	var/msg = "lets out a waning guttural screech, green blood bubbling from its maw."
	. = ..(cause, gibbed, msg)
	if(!.)
		return //If they're already dead, it will return.

	GLOB.living_xeno_list -= src

	overlays -= acid_overlay

	// Dead xenomorphs have reduced blood
	// Acts a source of xeno chems, but temporary and limited.
	blood_volume = BLOOD_VOLUME_DEAD_XENO

	if(organ_regen_timer != TIMER_ID_NULL)
		deltimer(organ_regen_timer)
		organ_regen_timer = TIMER_ID_NULL

	if(is_zoomed)
		zoom_out()

	if(SSticker?.mode?.hardcore)
		ghostize()

	if(hauled_mob)
		release_haul(stuns=FALSE)

	set_light_range(0)

	if(pulledby)
		pulledby.stop_pulling()

	if(!gibbed)
		if(hud_used && hud_used.healths)
			hud_used.healths.icon_state = "health_dead"
		if(hud_used && hud_used.alien_plasma_display)
			hud_used.alien_plasma_display.icon_state = "power_display_empty"
		update_icons()

	// Update dropship HUD overlays to show dead state
	init_dropship_hud_overlays()

	if(!should_block_game_interaction(src)) //so xeno players don't get death messages from admin tests
		if(!(datum_flags & DF_VAR_EDITED) && istype(SSticker.mode, /datum/game_mode/colonialmarines))
			var/datum/entity/xeno_death/death_log = DB_ENTITY(/datum/entity/xeno_death)
			death_log.load_data(src, cause)
			if(!(caste.caste_type in XENO_T0_CASTES))
				GLOB.total_dead_xenos++

		if(observed_xeno)
			overwatch(observed_xeno, TRUE)

		handle_death()

		var/area/my_area = get_area(src)
		if(hive && (hive.living_xeno_queen || hive.allow_no_queen_actions))
			if(!HAS_TRAIT(src, TRAIT_TEMPORARILY_MUTED) && !hardcore)
				xeno_message("Hive: [src] has <b>died</b>[my_area ? " at [sanitize_area(my_area.name)]" : ""]! [banished ? "They were banished from the hive." : ""]", death_fontsize, hivenumber)

	if(hive && IS_XENO_LEADER(src)) //Strip them from the Xeno leader list, if they are indexed in here
		hive.remove_hive_leader(src)
		if(hive.living_xeno_queen)
			to_chat(hive.living_xeno_queen, SPAN_XENONOTICE("A leader has fallen!")) //alert queens so they can choose another leader

	hud_update() //updates the overwatch hud to remove the upgrade chevrons, gold star, etc
	SSminimaps.remove_marker(src)

	if(behavior_delegate)
		behavior_delegate.handle_death(src)

	// Banished xeno provide a burrowed larva on death to compensate
	// Pre-drop xenos refund half a larva on death.
	if(banished && refunds_larva_if_banished)
		GLOB.hive_datum[hivenumber].stored_larva++
		GLOB.hive_datum[hivenumber].hive_ui.update_burrowed_larva()
	else if(!SSobjectives.first_drop_complete && SSticker.mode.refund_early_xeno_death && refunds_larva_if_banished)
		GLOB.hive_datum[hivenumber].stored_death += 0.5;	//I'd rather not hardcode this value but I don't know where they'd want me to put this.


	if(hardcore)
		QDEL_IN(src, 3 SECONDS)
	else if(!gibbed)
		AddComponent(/datum/component/weed_food)

	if(hive)
		hive.remove_xeno(src)
		// Finding the last xeno for anti-delay.
		if(SSticker?.current_state != GAME_STATE_FINISHED && hive.hivenumber == XENO_HIVE_NORMAL && !istype(SSticker?.mode, /datum/game_mode/bug_hunt))
			var/num_xenos = LAZYLEN(hive.totalXenos)
			if(num_xenos == 1)
				var/mob/living/carbon/xenomorph/xeno = LAZYACCESS(hive.totalXenos, 1)

				if((GLOB.last_ares_callout + 2 MINUTES) <= world.time)
					// Tell the marines where the last one is.
					GLOB.last_ares_callout = world.time
					var/name = "[MAIN_AI_SYSTEM] Bioscan Status"
					var/input = "Bioscan complete.\n\nSensors indicate one remaining unknown lifeform signature in [get_area(xeno)]."
					log_ares_bioscan(name, input)
					marine_announcement(input, name, 'sound/AI/bioscan.ogg', logging = ARES_LOG_NONE)

				// Tell the xeno she is the last one, heal her and make her fight to the death
				if(xeno.client)
					to_chat(xeno, SPAN_XENOANNOUNCE("Our carapace rattles with RAGE. We are all that remains of the hive! Go out fighting, kill them all!"))
					if(!TIMER_COOLDOWN_CHECK(xeno, LAST_XENO_HEAL_COOLDOWN))
						xeno.rejuvenate()
						TIMER_COOLDOWN_START(xeno, LAST_XENO_HEAL_COOLDOWN, 10 MINUTES)
					if(!isqueen(xeno))
						xeno.can_heal = FALSE

				// Tell the ghosts she is the last one
				notify_ghosts(header = "Last Xenomorph", message = "There is only one Xenomorph left: [xeno.name].", source = xeno, action = NOTIFY_ORBIT)

				// Survive: Release the queen if not already done
				if(istype(SSticker.mode, /datum/game_mode/survive))
					var/datum/game_mode/survive/game_mode = SSticker.mode
					game_mode.release_the_queen()
			else if(num_xenos <= 4 && istype(SSticker.mode, /datum/game_mode/survive))
				var/datum/game_mode/survive/game_mode = SSticker.mode
				game_mode.release_the_queen()

	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_XENO_DEATH, src, gibbed)
	give_action(src, /datum/action/ghost/xeno)

/// This is called midway in death if !should_block_game_interaction to handle things like caste specific sfx
/// This should generally NOT call parent unless you want the base sfx
/mob/living/carbon/xenomorph/proc/handle_death(cause, gibbed)
	if(hivenumber == XENO_HIVE_PATHOGEN)
		playsound(loc,"pathogen_death", 25, TRUE)
	else
		playsound(loc, pick('sound/voice/alien_death.ogg','sound/voice/alien_death2.ogg'), 25, 1)

/mob/living/carbon/xenomorph/gib(datum/cause_data/cause = create_cause_data("gibbing", src))
	var/no_remains
	if(!caste)
		CRASH("CASTE ERROR: gib() was called without a caste. (name: [name], disposed: [QDELETED(src)], health: [health])")
	if(gibbing)
		CRASH("gib() was called multiple times. (name: [name], disposed: [QDELETED(src)], health: [health])")

	switch(caste.caste_type)
		if(XENO_CASTE_BOILER)
			var/mob/living/carbon/xenomorph/boiler/src_boiler = src
			visible_message(SPAN_DANGER("[src] begins to bulge grotesquely, and explodes in a cloud of corrosive gas!"))
			src_boiler.smoke.set_up(2, 0, get_turf(src), new_cause_data = src_boiler.smoke.cause_data)
			src_boiler.smoke.start()
		if(XENO_CASTE_FACEHUGGER)
			no_remains = TRUE

	if(!no_remains)
		new /obj/effect/decal/remains/xeno(get_turf(src), icon, "gibbed-a-corpse", pixel_x)

	var/turf/death_turf = get_turf(src)
	if(!should_block_game_interaction(src, TRUE) && (is_ground_level(death_turf.z) || is_mainship_level(death_turf.z) || is_reserved_level(death_turf.z)) && !(src in GLOB.xeno_ghost_role_mobs))
		new /mob/dead/mob_marker(death_turf, src)

	check_blood_splash(35, BURN, 65, 2) //Some testing numbers. 35 burn, 65 chance.

	..(cause)

/mob/living/carbon/xenomorph/gib_animation()
	new /obj/effect/overlay/temp/gib_animation/xeno(loc, src, "gibbed-a", icon)

/mob/living/carbon/xenomorph/spawn_gibs()
	xgibs(get_turf(src))

/mob/living/carbon/xenomorph/dust_animation()
	new /obj/effect/overlay/temp/dust_animation(loc, src, "dust-a")

/mob/living/carbon/xenomorph/revive()
	SEND_SIGNAL(src, COMSIG_XENO_REVIVED)
	..()

#undef LAST_XENO_HEAL_COOLDOWN

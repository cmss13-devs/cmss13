/mob/living/carbon/xenomorph/Move(NewLoc, direct)
	bodyblock_pushed = FALSE
	. = ..()
	if(!.)
		bodyblock_pushed = FALSE
	else if(bodyblock_pushed && client?.moving)
		// The client has already copied the mob's base delay for this step. Only this step costs extra.
		client.move_delay = bodyblock_movement_delay(client.move_delay)
		client.update_current_move_speed()
	var/mob/user = hauled_mob?.resolve()
	if(user)
		user.forceMove(loc)

/mob/living/carbon/xenomorph/forceMove(atom/destination)
	. = ..()
	var/mob/user = hauled_mob?.resolve()
	if(user)
		if(!isturf(destination))
			user.forceMove(src)
		else
			user.forceMove(loc)

/// A successful drop pounce keeps the landing slowdown but avoids the daze
/mob/living/carbon/xenomorph/proc/apply_fall_effects(height, stun_modifier)
	var/large = mob_size >= MOB_SIZE_BIG
	var/stepped_off = move_intentionally && a_intent == INTENT_HARM && !HAS_TRAIT(src, TRAIT_LAUNCHED)
	var/controlled_drop = !large && height == 1 && (wall_cling?.voluntary_drop || stepped_off)
	var/severity = height * stun_modifier
	if(!wall_cling_pounce && !controlled_drop)
		var/duration = severity * (large ? 1.5 : 0.5)
		KnockDown(duration)
		Stun(duration)
	if(!large)
		Superslow(severity)
	Slow(severity * (large ? 3.5 : 2))
	if(!wall_cling_pounce)
		Daze(severity * (large ? 2.5 : 1.5))

/mob/living/carbon/xenomorph/onZImpact(turf/impact_turf, height)
	var/mob/living/carbon/human/hauled_human = hauled_mob?.resolve()
	if(hauled_human && hauled_human.loc == impact_turf)
		hauled_human.animate_z_fall()
	var/mob/living/carbon/human/victim
	if(wall_cling?.voluntary_drop && loc == impact_turf)
		for(var/mob/living/carbon/human/candidate in impact_turf)
			if(istype(candidate.species, /datum/species/human) && candidate.stat != DEAD && !HAS_TRAIT(candidate, TRAIT_HAULED))
				victim = candidate
				break
	wall_cling_pounce = !!victim
	. = ..()
	wall_cling_pounce = FALSE
	if(victim && loc == impact_turf && victim.loc == impact_turf)
		new /obj/effect/overlay/temp/xeno_dash_smoke(impact_turf)
		play_pounce_sound(caste.drop_pounce_sound)
		visible_message(SPAN_DANGER("[src] pounces onto [victim] from above!"), SPAN_XENODANGER("We pounce onto [victim] from above!"))
		victim.take_overall_armored_damage(XENO_WALL_CLING_POUNCE_DAMAGE, ARMOR_MELEE, BRUTE, limb_damage_chance = 100)
		var/duration = caste.drop_pounce_stun_duration / GLOBAL_STATUS_MULTIPLIER
		victim.KnockDown(duration)
		victim.Stun(duration)
		Root(XENO_WALL_CLING_POUNCE_ROOT_DURATION / GLOBAL_STATUS_MULTIPLIER)


/proc/create_shrapnel(turf/epicenter, shrapnel_number = 10, shrapnel_direction, shrapnel_spread = 45, datum/ammo/shrapnel_type = /datum/ammo/bullet/shrapnel, datum/cause_data/cause_data, ignore_source_mob = FALSE, on_hit_coefficient = 0.15, use_shrapnel_angle = FALSE, bonus_damage, ignore_direct_hits = FALSE)
	if(shrapnel_direction < 0)
		return // Don't do anything if explicitly directionless

	epicenter = get_turf(epicenter)

	if(!epicenter)
		return

	if(shrapnel_number <= 0)
		return

	var/initial_angle = 0
	var/angle_increment = 0

	if(use_shrapnel_angle && shrapnel_spread < 360)
		initial_angle = shrapnel_direction - shrapnel_spread
		angle_increment = shrapnel_spread * 2 / shrapnel_number
	else if(shrapnel_direction)
		initial_angle = dir2angle(shrapnel_direction) - shrapnel_spread
		angle_increment = shrapnel_spread * 2 / shrapnel_number
	else
		angle_increment = 360 / shrapnel_number
	var/angle_randomization = angle_increment / 2

	var/mob/living/mob_standing_on_turf
	var/mob/living/mob_lying_on_turf

	var/cause_was_grenade = istype(cause_data?.resolve_cause(), /obj/item/explosive/grenade)
	var/cause_was_airburst = istype(cause_data?.resolve_cause(), /obj/item/explosive/grenade/high_explosive/airburst)

	for(var/mob/living/target_mob in epicenter) //find a mob at the epicenter. Non-prone mobs take priority
		if(cause_was_grenade && !cause_was_airburst)
			if(target_mob.resting && target_mob.stat == CONSCIOUS && target_mob.a_intent == INTENT_DISARM) //we got a body-blocking hero in here, explosion() smothering handles shrapnel
				return
		if(target_mob.density && !mob_standing_on_turf)
			mob_standing_on_turf = target_mob
		else if(!mob_lying_on_turf)
			mob_lying_on_turf = target_mob

	var/mob/source_mob = cause_data?.resolve_mob()
	var/mob/living/direct_hit_target

	if(mob_standing_on_turf)
		if(!(ignore_source_mob && (mob_standing_on_turf == source_mob))) //if a non-prone mob is on the same turf as the shrapnel explosion, some of the shrapnel hits him
			direct_hit_target = mob_standing_on_turf

	else if(mob_lying_on_turf)
		if(!(ignore_source_mob && (mob_lying_on_turf == source_mob)))
			direct_hit_target = mob_lying_on_turf

	var/atom/source = epicenter

	if(mob_standing_on_turf && isturf(mob_standing_on_turf.loc))
		source = mob_standing_on_turf //we designate any mob standing on the turf as the "source" so that they don't simply get hit by every projectile

	var/hit_prob = 100 * on_hit_coefficient
	var/direct_hits = 0

	if(direct_hit_target && (ignore_direct_hits == FALSE))
		for(var/i = 0; i < shrapnel_number; i++)
			if(prob(hit_prob))
				direct_hits++

	var/datum/ammo/shrapnel_ammo = new shrapnel_type

	if(bonus_damage)
		shrapnel_ammo.damage += bonus_damage

	for(var/i = 0; i < direct_hits; i++)
		if(QDELETED(direct_hit_target))
			break
		var/obj/projectile/shrapnel_proj = new(epicenter, cause_data)
		shrapnel_proj.generate_bullet(shrapnel_ammo)
		shrapnel_proj.ammo.on_hit_mob(direct_hit_target, shrapnel_proj)
		shrapnel_proj.original = direct_hit_target
		shrapnel_proj.handle_mob(direct_hit_target)

	var/projectiles_to_fire = shrapnel_number - direct_hits
	var/current_angle = initial_angle

	for(var/i = 0; i < projectiles_to_fire; i++)
		var/obj/projectile/shrapnel_proj = new(epicenter, cause_data)
		shrapnel_proj.generate_bullet(shrapnel_ammo)
		var/angle = current_angle + rand(-angle_randomization, angle_randomization)
		current_angle += angle_increment
		var/atom/target = get_angle_target_turf(epicenter, angle, 20)
		shrapnel_proj.projectile_flags |= PROJECTILE_SHRAPNEL
		shrapnel_proj.fire_at(target, source_mob, source, shrapnel_proj.ammo.max_range, shrapnel_proj.ammo.shell_speed, null)

/datum/xeno_strain/oppressor
	// Dread it, run from it, destiny still arrives... or should I say, I do
	name = PRAETORIAN_OPPRESSOR
	summary = "Trade movement speed and slash damage for explosive resistance. Stay back and pull enemies into reach with Abduct to punish out of position targets. Punch abducted targets to root them, and separate them further with Tail Lash."
	description = "We abandon all of our acid-based abilities, our dash, some speed, and a bit of our slash damage for some resistance against small explosives, slashes that deal extra damage to prone targets, and several powerful abilities. Our Abduct ability pulls up to three non-prone enemies towards us, slows them, and has varying effects depending on how many victims we pull. Our Dislocate ability deals armor-piercing damage, extra damage to slowed enemies, and reduces all ability cooldowns by 5 seconds if it lands. We exchange our tail stab for Tail Seize, which has a shorter windup, extra range, and grabs and slows enemies. Finally, Tail Lash, after a windup, knocks back and slows anything in a 2x3 cone in front of us."
	flavor_description = "My reach is endless, this one will pull down the heavens."
	icon_state_prefix = "Oppressor"
	damage_mod = -XENO_DAMAGE_MOD_SMALL
	explosive_armor_mod = XENO_EXPOSIVEARMOR_MOD_SMALL
	speed_mod = XENO_SPEED_SLOWMOD_TIER_5

	actions_to_remove = list(
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/xeno_spit,
		/datum/action/xeno_action/activable/pounce/base_prae_dash,
		/datum/action/xeno_action/activable/prae_acid_ball,
		/datum/action/xeno_action/activable/spray_acid/base_prae_spray_acid,
		/datum/action/xeno_action/activable/corrosive_acid,
		/datum/action/xeno_action/activable/xeno_spit/praetorian,
	)
	actions_to_add = list(
		/datum/action/xeno_action/activable/tail_stab/tail_seize,
		/datum/action/xeno_action/activable/prae_abduct,
		/datum/action/xeno_action/activable/oppressor_punch,
		/datum/action/xeno_action/activable/tail_lash, // no way they even got the Lash in here bro
		/datum/action/xeno_action/activable/sticky_grenade,
	)

	behavior_delegate_type = /datum/behavior_delegate/oppressor_praetorian

/datum/xeno_strain/oppressor/apply_strain(mob/living/carbon/xenomorph/praetorian/prae)
	..() // stat modifiers
	prae.small_explosives_stun = FALSE
	prae.claw_type = CLAW_TYPE_SHARP

/datum/behavior_delegate/oppressor_praetorian
	name = "Oppressor Praetorian Behavior Delegate"
	var/tearing_damage = 15
	var/acid_stacks = 0

// This is called after death, so we use it to level up on kills
/datum/behavior_delegate/oppressor_praetorian/ranged_attack_additional_effects_self(mob/target_mob)
	. = ..()

	if(!ismob(target_mob))
		return

	if(target_mob.stat != DEAD)
		return

	if(HAS_TRAIT(target_mob, TRAIT_STICKY_FARMED))
		return
	ADD_TRAIT(target_mob, TRAIT_STICKY_FARMED, TRAIT_SOURCE_ABILITY("Sticky"))
	RegisterSignal(target_mob, COMSIG_MOB_STAT_SET_ALIVE, PROC_REF(un_farm))

	// +2 stacks on a kill
	acid_stacks += 2
	to_chat(bound_xeno, SPAN_XENOBOLDNOTICE("We grow stronger as our sticky ball kills another opponent! We are currently at [acid_stacks] total stacks."))
	var/datum/action/xeno_action/activable/sticky_grenade/nade_action = get_action(bound_xeno, /datum/action/xeno_action/activable/sticky_grenade)
	nade_action.update_stacks_maptext(src)

/datum/behavior_delegate/oppressor_praetorian/proc/un_farm(mob/target_mob)
	REMOVE_TRAIT(target_mob, TRAIT_STICKY_FARMED, TRAIT_SOURCE_ABILITY("Sticky"))

/datum/behavior_delegate/oppressor_praetorian/append_to_stat()
	. = list()
	. += "Damage on grounded: [tearing_damage]."
	. += "Acid stacks: [acid_stacks]."

/datum/behavior_delegate/oppressor_praetorian/melee_attack_additional_effects_target(mob/living/carbon/target_carbon)
	if(target_carbon.stat == DEAD)
		return

	// impaired in some capacity
	if(!(target_carbon.mobility_flags & MOBILITY_STAND) || !(target_carbon.mobility_flags & MOBILITY_MOVE) || target_carbon.slowed)
		target_carbon.apply_armoured_damage(get_xeno_damage_slash(target_carbon, tearing_damage), ARMOR_MELEE, BRUTE, bound_xeno.zone_selected ? bound_xeno.zone_selected : "chest")
		target_carbon.visible_message(SPAN_DANGER("[bound_xeno] tears into [target_carbon]!"))
		playsound(bound_xeno, 'sound/weapons/alien_tail_attack.ogg', 25, TRUE)


/datum/action/xeno_action/activable/tail_stab/tail_seize/use_ability(atom/targetted_atom)
	var/mob/living/carbon/xenomorph/stabbing_xeno = owner

	if(world.time <= stabbing_xeno.next_move)
		return FALSE

	XENO_ACTION_CHECK_USE_PLASMA(stabbing_xeno)

	stabbing_xeno.visible_message(SPAN_XENODANGER("\The [stabbing_xeno] uncoils and wildly throws out its tail!"), SPAN_XENODANGER("We uncoil our tail wildly in front of us!"))

	var/obj/projectile/hook_projectile = new /obj/projectile(stabbing_xeno.loc, create_cause_data(initial(stabbing_xeno.caste_type), stabbing_xeno))

	var/datum/ammo/ammoDatum = GLOB.ammo_list[/datum/ammo/xeno/oppressor_tail]

	hook_projectile.generate_bullet(ammoDatum, bullet_generator = stabbing_xeno)
	hook_projectile.bound_beam = hook_projectile.beam(stabbing_xeno, "oppressor_tail", 'icons/effects/beam.dmi', 1 SECONDS, 5)

	hook_projectile.fire_at(targetted_atom, stabbing_xeno, stabbing_xeno, ammoDatum.max_range, ammoDatum.shell_speed)
	playsound(stabbing_xeno, 'sound/effects/oppressor_tail.ogg', 40, FALSE)

	apply_cooldown()
	xeno_attack_delay(stabbing_xeno)
	return ..()

/datum/action/xeno_action/activable/prae_abduct/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/abduct_user = owner

	if(!target_atom || target_atom.layer >= FLY_LAYER || !isturf(abduct_user.loc))
		return

	if(abduct_user.action_busy)
		return

	XENO_ACTION_CHECK(abduct_user)

	// Build our turflist
	var/list/turf/turflist = list()
	var/list/telegraph_atom_list = list()
	var/facing = get_dir(abduct_user, target_atom)
	var/turf/turf = abduct_user.loc
	var/turf/temp = abduct_user.loc
	for(var/distance in 0 to max_distance)
		temp = get_step(turf, facing)
		if(facing in GLOB.diagonals) // check if it goes through corners
			var/reverse_face = GLOB.reverse_dir[facing]
			var/turf/back_left = get_step(temp, turn(reverse_face, 45))
			var/turf/back_right = get_step(temp, turn(reverse_face, -45))
			if((!back_left || back_left.density) && (!back_right || back_right.density))
				break
		if(!temp || temp.density || temp.opacity)
			break

		var/blocked = FALSE
		var/allow_one_more_step = FALSE
		for(var/obj/structure in temp)
			if(istype(structure, /obj/effect/particle_effect/smoke))
				continue
			if(!structure.density && !structure.opacity)
				continue
			if(istype(structure, /obj/structure/girder))
				blocked = TRUE
				continue
			if(istype(structure, /obj/structure/window/reinforced))
				var/obj/structure/window/reinforced/pane_glass = structure
				var/pane_facing = pane_glass.dir
				if(pane_facing == turn(facing, 180))
					blocked = TRUE
				else if(pane_facing == facing)
					allow_one_more_step = TRUE
				continue
			if(istype(structure, /obj/structure/surface/table))
				var/obj/structure/surface/table/flip_table = structure
				var/table_facing = flip_table.dir
				if(flip_table.flipped)
					if(table_facing == turn(facing, 180))
						blocked = TRUE
					else if(table_facing == facing)
						allow_one_more_step = TRUE
				continue
			if(istype(structure, /obj/structure/barricade))
				var/obj/structure/barricade/cade = structure
				var/cade_facing = cade.dir
				if(cade_facing & turn(facing, 180))
					blocked = TRUE
				else if(cade_facing == facing)
					allow_one_more_step = TRUE
				continue
			if(structure.pass_flags.flags_can_pass_all & PASS_HIGH_OVER)
				continue
			blocked = TRUE
		if(blocked)
			break

		turf = temp

		if(turf in turflist)
			break

		turflist += turf
		facing = get_dir(turf, target_atom)
		telegraph_atom_list += new /obj/effect/xenomorph/xeno_telegraph/attack/brown/abduct_hook(turf, windup)

		if(allow_one_more_step)
			break

	if(!length(turflist))
		to_chat(abduct_user, SPAN_XENOWARNING("We don't have any room to do our abduction!"))
		return

	abduct_user.visible_message(SPAN_XENODANGER("\The [abduct_user]'s segmented tail starts coiling..."), SPAN_XENODANGER("We begin coiling our tail, aiming towards \the [target_atom]..."))
	abduct_user.emote("roar")

	ADD_TRAIT(abduct_user, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Abduct"))
	start_duration_display(windup)
	if(!do_after(abduct_user, windup, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE, numticks = 1))
		end_duration_display(windup)
		to_chat(abduct_user, SPAN_XENOWARNING("We relax our tail."))
		apply_cooldown()

		for(var/obj/effect/xenomorph/xeno_telegraph/xenotelegraph in telegraph_atom_list)
			telegraph_atom_list -= xenotelegraph
			qdel(xenotelegraph)

		REMOVE_TRAIT(abduct_user, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Abduct"))

		return

	XENO_ACTION_CHECK_USE_PLASMA(abduct_user)

	REMOVE_TRAIT(abduct_user, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Abduct"))

	playsound(get_turf(abduct_user), 'sound/effects/bang.ogg', 25, 0)
	abduct_user.visible_message(SPAN_XENODANGER("\The [abduct_user] suddenly uncoils its tail, firing it towards [target_atom]!"), SPAN_XENODANGER("We uncoil our tail, sending it out towards \the [target_atom]!"))

	var/list/targets = list()
	for(var/turf/target_turf in turflist)
		for(var/mob/living/carbon/target in target_turf)
			if(!isxeno_human(target) || abduct_user.can_not_harm(target) || target.is_dead() || target.is_mob_incapacitated(TRUE) || target.mob_size >= MOB_SIZE_BIG)
				continue
			targets += target

	var/num_of_targets = LAZYLEN(targets)
	var/captured_message = null
	switch(num_of_targets)
		if(1)
			captured_message = "slowed one target"
		if(2)
			captured_message = "rooted two targets"
		if(3 to INFINITY)
			captured_message = "stunned [num_of_targets] targets"

	if(captured_message)
		abduct_user.balloon_alert(abduct_user, captured_message, text_color = "#51a16c")

	apply_cooldown()

	var/turf/throw_target_turf = turflist[1]
	for(var/mob/living/carbon/target in targets)
		abduct_user.visible_message(SPAN_XENODANGER("\The [abduct_user]'s hooked tail coils itself around [target]!"), SPAN_XENODANGER("Our hooked tail coils itself around [target]!"))

		target.apply_effect(0.2, WEAKEN)

		switch(num_of_targets)
			if(1)
				new /datum/effects/xeno_slow(target, abduct_user, null, null, 2.5 SECONDS)
				target.apply_effect(1, SLOW)
			if(2)
				ADD_TRAIT(target, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Abduct"))
				if(ishuman(target))
					var/mob/living/carbon/human/target_human = target
					target_human.update_xeno_hostile_hud()
				addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(unroot_human), target, TRAIT_SOURCE_ABILITY("Abduct")), get_xeno_stun_duration(target, 2.5 SECONDS))
				to_chat(target, SPAN_XENOHIGHDANGER("[abduct_user] has pinned you to the ground! You cannot move!"))

				target.set_effect(2, DAZE)
			else
				target.apply_effect(get_xeno_stun_duration(target, 1.3), WEAKEN)
				to_chat(target, SPAN_XENOHIGHDANGER("You are slammed into the other victims of [abduct_user]!"))

		shake_camera(target, 10, 1)

		var/obj/effect/beam/tail_beam = abduct_user.beam(target, "oppressor_tail", 'icons/effects/beam.dmi', 0.5 SECONDS, 8)
		var/image/tail_image = image('icons/effects/status_effects.dmi', "hooked")
		target.overlays += tail_image

		var/target_dist = turflist.Find(target.loc)
		var/list/turf/target_route = list()

		if(target_dist)
			target_route = turflist.Copy(1, target_dist+1)
			target_route = reverselist(target_route)

		target.throw_atom(throw_target_turf, target_dist, SPEED_VERY_FAST, route = target_route)
		qdel(tail_beam) // hook beam catches target, throws them back, is deleted (throw_atom has sleeps), then hook beam catches another target, repeat
		addtimer(CALLBACK(src, /datum/action/xeno_action/activable/prae_abduct/proc/remove_tail_overlay, target, tail_image), 0.5 SECONDS) //needed so it can actually be seen as it gets deleted too quickly otherwise.

	return ..()

/datum/action/xeno_action/activable/prae_abduct/proc/remove_tail_overlay(mob/living/carbon/human/overlayed_human, image/tail_image)
	overlayed_human.overlays -= tail_image

/datum/action/xeno_action/activable/oppressor_punch/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/oppressor_user = owner

	if(!isxeno_human(target_atom) || oppressor_user.can_not_harm(target_atom))
		return

	var/mob/living/carbon/target_carbon = target_atom

	if(!oppressor_user.Adjacent(target_carbon))
		return

	if(target_carbon.stat == DEAD)
		return

	var/obj/limb/target_limb = target_carbon.get_limb(check_zone(oppressor_user.zone_selected))

	if(ishuman(target_carbon) && (!target_limb || (target_limb.status & LIMB_DESTROYED)))
		target_limb = target_carbon.get_limb("chest")

	XENO_ACTION_CHECK_USE_PLASMA(oppressor_user)

	target_carbon.last_damage_data = create_cause_data(oppressor_user.caste_type, oppressor_user)

	oppressor_user.visible_message(SPAN_XENOWARNING("\The [oppressor_user] hits [target_carbon] in the [target_limb? target_limb.display_name : "chest"] with a devastatingly powerful punch!"),
	SPAN_XENOWARNING("We hit [target_carbon] in the [target_limb ? target_limb.display_name : "chest"] with a devastatingly powerful punch!"))
	var/hitsound = pick('sound/weapons/punch1.ogg','sound/weapons/punch2.ogg','sound/weapons/punch3.ogg','sound/weapons/punch4.ogg')
	playsound(target_carbon,hitsound, 50, 1)

	oppressor_user.face_atom(target_carbon)
	oppressor_user.animation_attack_on(target_carbon)
	oppressor_user.flick_attack_overlay(target_carbon, "punch")

	if(locate(/datum/effects/xeno_stick) in target_carbon.effects_list)
		target_carbon.visible_message(SPAN_DANGER("[target_carbon] goes flying from the punch!"), SPAN_DANGER("You go flying from the immense punch!"))
		target_carbon.apply_armoured_damage(get_xeno_damage_slash(target_carbon, base_damage), ARMOR_MELEE, BRUTE, target_limb? target_limb.name : "chest")
		target_carbon.throw_atom(get_edge_target_turf(oppressor_user, oppressor_user.dir), rand(3,4), SPEED_FAST)

	else if(!(target_carbon.mobility_flags & MOBILITY_MOVE) || !(target_carbon.mobility_flags & MOBILITY_STAND) || target_carbon.slowed)
		target_carbon.apply_damage(get_xeno_damage_slash(target_carbon, base_damage), BRUTE, target_limb? target_limb.name : "chest")
		ADD_TRAIT(target_carbon, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Oppressor Punch"))

		if(ishuman(target_carbon))
			var/mob/living/carbon/human/human_to_update = target_carbon
			human_to_update.update_xeno_hostile_hud()

		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(unroot_human), target_carbon, TRAIT_SOURCE_ABILITY("Oppressor Punch")), get_xeno_stun_duration(target_carbon, 1.2 SECONDS))
		to_chat(target_carbon, SPAN_XENOHIGHDANGER("[oppressor_user] has pinned you to the ground! You cannot move!"))
	else
		target_carbon.apply_armoured_damage(get_xeno_damage_slash(target_carbon, base_damage), ARMOR_MELEE, BRUTE, target_limb? target_limb.name : "chest")
		step_away(target_carbon, oppressor_user, 2)


	shake_camera(target_carbon, 2, 1)
	var/datum/action/xeno_action/activable/prae_abduct/abduct_action = get_action(oppressor_user, /datum/action/xeno_action/activable/prae_abduct)
	var/datum/action/xeno_action/activable/tail_lash/tail_lash_action = get_action(oppressor_user, /datum/action/xeno_action/activable/tail_lash)
	if(abduct_action && !abduct_action.action_cooldown_check())
		abduct_action.reduce_cooldown(5 SECONDS)
	if(tail_lash_action && !tail_lash_action.action_cooldown_check())
		tail_lash_action.reduce_cooldown(5 SECONDS)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/activable/tail_lash/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/lash_user = owner

	if(!istype(lash_user) || !target_atom)
		return

	if(target_atom.layer >= FLY_LAYER || !isturf(lash_user.loc))
		return

	XENO_ACTION_CHECK(lash_user)

	// Transient turf list
	var/list/target_turfs = list()
	var/list/temp_turfs = list()
	var/list/telegraph_atom_list = list()

	// Code to get a 2x3 area of turfs
	var/turf/root = get_turf(lash_user)
	var/facing = Get_Compass_Dir(lash_user, target_atom)
	var/turf/infront = get_step(root, facing)
	var/turf/left = get_step(root, turn(facing, 90))
	var/turf/right = get_step(root, turn(facing, -90))
	var/turf/infront_left = get_step(root, turn(facing, 45))
	var/turf/infront_right = get_step(root, turn(facing, -45))
	temp_turfs += infront
	if(!(!infront || infront.density) && !(!left || left.density))
		temp_turfs += infront_left
	if(!(!infront || infront.density) && !(!right || right.density))
		temp_turfs += infront_right

	for(var/turf/turfs_to_check as anything in temp_turfs)
		if(!istype(turfs_to_check))
			continue

		if(turfs_to_check.density)
			continue

		target_turfs += turfs_to_check
		telegraph_atom_list += new /obj/effect/xenomorph/xeno_telegraph/attack/brown/lash(turfs_to_check, windup)

		var/turf/next_turf = get_step(turfs_to_check, facing)
		if(!istype(next_turf) || next_turf.density)
			continue

		target_turfs += next_turf
		telegraph_atom_list += new /obj/effect/xenomorph/xeno_telegraph/attack/brown/lash(next_turf, windup)

	if(!length(target_turfs))
		to_chat(lash_user, SPAN_XENOWARNING("We don't have any room to do our tail lash!"))
		return

	// Root any stucks in the telegraph
	for(var/turf/targets_in_turf in target_turfs)
		for(var/mob/living/carbon/possible_targets in targets_in_turf)
			if(locate(/datum/effects/xeno_stick) in possible_targets.effects_list)
				ADD_TRAIT(possible_targets, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Stuck"))
				if(ishuman(possible_targets))
					var/mob/living/carbon/human/target_human = possible_targets
					target_human.update_xeno_hostile_hud()
				addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(unroot_human), possible_targets, TRAIT_SOURCE_ABILITY("Stuck")), get_xeno_stun_duration(possible_targets, 0.5 SECONDS))

	if(!do_after(lash_user, windup, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE))
		to_chat(lash_user, SPAN_XENOWARNING("We cancel our tail lash."))

		for(var/obj/effect/xenomorph/xeno_telegraph/tail_telegraph in telegraph_atom_list)
			telegraph_atom_list -= tail_telegraph
			qdel(tail_telegraph)
		return

	XENO_ACTION_CHECK_USE_PLASMA(lash_user)

	apply_cooldown()

	lash_user.visible_message(SPAN_XENODANGER("[lash_user] lashes its tail furiously, hitting everything in front of it!"), SPAN_XENODANGER("We lash our tail furiously, hitting everything in front of us!"))
	lash_user.spin_circle()
	lash_user.emote("tail")

	for(var/turf/targets_in_turf in target_turfs)
		for(var/mob/living/carbon/possible_targets in targets_in_turf)
			if(possible_targets.stat == DEAD)
				continue

			if(!isxeno_human(possible_targets) || lash_user.can_not_harm(possible_targets))
				continue

			if(possible_targets.mob_size >= MOB_SIZE_BIG)
				continue

			lash_user.throw_carbon(possible_targets, facing, fling_dist)

			possible_targets.apply_effect(get_xeno_stun_duration(possible_targets, 0.5), WEAKEN)
			new /datum/effects/xeno_slow(possible_targets, lash_user, ttl = get_xeno_stun_duration(possible_targets, 2.5 SECONDS))

	return ..()

/datum/action/xeno_action/activable/sticky_grenade/use_ability(atom/target_atom)
	. = ..()
	var/mob/living/carbon/xenomorph/oppressor_user = owner
	var/datum/behavior_delegate/oppressor_praetorian/OD = oppressor_user.behavior_delegate

	XENO_ACTION_CHECK(oppressor_user)

	if(!isxeno_human(target_atom) || oppressor_user.can_not_harm(target_atom))
		for(var/mob/living/carbon/turfcarbon in get_turf(target_atom))
			// This won't make multiples get stickied due to the action check above
			use_ability(turfcarbon)
		return // Only checking if xeno or human is a PLAGUE on this codebase but I don't care for this TM

	var/mob/living/carbon/target_carbon = target_atom

	if(target_carbon.stat == DEAD)
		return

	if((!locate(/datum/effects/xeno_slow) in target_atom.effects_list) && !(target_carbon.is_mob_incapacitated(TRUE)) && !HAS_TRAIT(target_carbon, TRAIT_IMMOBILIZED) && !(target_carbon.body_position == LYING_DOWN))
		to_chat(oppressor_user, SPAN_XENODANGER("[target_carbon] is moving too fast for us to stick! We need to hit a slowed or stunned target, be it from our abilities or others'!"))
		target_atom.balloon_alert(oppressor_user, "target not slowed!")
		apply_cooldown(0.05)
		return

	if(get_dist(oppressor_user, target_carbon) > stick_range)
		to_chat(oppressor_user, SPAN_XENODANGER("[target_carbon] is too far from us! It needs to be within [stick_range] meters!"))
		target_atom.balloon_alert(oppressor_user, "target too far!")
		apply_cooldown(0.1)
		return

	var/obj/limb/target_limb = target_carbon.get_limb(check_zone(oppressor_user.zone_selected))

	if(ishuman(target_carbon) && (!target_limb || (target_limb.status & LIMB_DESTROYED)))
		target_limb = target_carbon.get_limb("chest")

	XENO_ACTION_CHECK_USE_PLASMA(oppressor_user)

	playsound(target_carbon, 'sound/effects/blobattack.ogg', 40, vary = TRUE)
	playsound(oppressor_user, "throwing", get_dist(oppressor_user, target_carbon) * 15, vary = TRUE, sound_range = 4)

	oppressor_user.face_atom(target_carbon)
	oppressor_user.animation_attack_on(target_carbon)

	var/effective_stacks = (OD.acid_stacks * dmg_per_stack > max_stack_damage) ? max_stack_damage : (OD.acid_stacks * dmg_per_stack)
	new /datum/effects/xeno_stick(target_carbon, oppressor_user, ttl = fuse_time, acid_stacks = effective_stacks)

	// Mark as buffed (stronger against stuck bozo)
	var/datum/action/xeno_action/activable/oppressor_punch/buffed_punch = get_action(oppressor_user, /datum/action/xeno_action/activable/oppressor_punch)
	buffed_punch.display_buffed = TRUE
	var/datum/action/xeno_action/activable/tail_lash/buffed_lash = get_action(oppressor_user, /datum/action/xeno_action/activable/tail_lash)
	buffed_lash.display_buffed = TRUE

	// Unmark on detonation
	addtimer(VARSET_CALLBACK(buffed_punch, display_buffed, FALSE), fuse_time, TIMER_UNIQUE|TIMER_OVERRIDE)
	addtimer(VARSET_CALLBACK(buffed_lash, display_buffed, FALSE), fuse_time, TIMER_UNIQUE|TIMER_OVERRIDE)

	target_carbon.visible_message(SPAN_HIGHDANGER("[target_carbon] is hit with a sticky acid grenade!"), SPAN_HIGHDANGER("You're stuck with an acid grenade!"))
	OD.acid_stacks++
	to_chat(oppressor_user, SPAN_XENOBOLDNOTICE("Our sticky ball's strength increases. We are currently at [OD.acid_stacks] total stacks."))
	update_stacks_maptext(OD)

/datum/action/xeno_action/activable/sticky_grenade/proc/update_stacks_maptext(datum/behavior_delegate/oppressor_praetorian/OD)
	LAZYREMOVE(button.overlays, maptext_stacks)
	maptext_stacks = image(layer = button.layer + 0.1)
	maptext_stacks.maptext = SMALL_FONTS_COLOR(6, "[OD.acid_stacks]", "#fffb00")
	maptext_stacks.maptext_x = 21
	maptext_stacks.maptext_y = 18
	LAZYADD(button.overlays, maptext_stacks)

	apply_cooldown()


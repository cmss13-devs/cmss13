/mob/living/carbon/human/var/cpr_cooldown
/mob/living/carbon/human/var/cpr_attempt_timer
/mob/living/carbon/human/attack_hand(mob/living/carbon/human/attacking_mob)
	if(..())
		return TRUE

	if(HAS_TRAIT(attacking_mob, TRAIT_HAULED))
		return

	SEND_SIGNAL(attacking_mob, COMSIG_LIVING_ATTACKHAND_HUMAN, src)

	if((attacking_mob != src) && check_shields(attacking_mob.name, get_dir(src, attacking_mob), custom_response = TRUE))
		visible_message(SPAN_DANGER("<B>[attacking_mob] attempted to touch [src]!</B>"), null, null, 5)
		return FALSE

	switch(attacking_mob.a_intent)
		if(INTENT_HELP)

			if(on_fire && attacking_mob != src)
				adjust_fire_stacks(-10, min_stacks = 0)
				playsound(src.loc, 'sound/weapons/thudswoosh.ogg', 25, 1, 7)
				attacking_mob.visible_message(SPAN_DANGER("[attacking_mob] tries to put out the fire on [src]!"),
					SPAN_WARNING("You try to put out the fire on [src]!"), null, 5)
				if(fire_stacks <= 0)
					attacking_mob.visible_message(SPAN_DANGER("[attacking_mob] has successfully extinguished the fire on [src]!"),
						SPAN_NOTICE("You extinguished the fire on [src]."), null, 5)
				return 1

			// If unconscious with oxygen damage, do CPR. If dead, we do CPR
			if(!(stat == UNCONSCIOUS && getOxyLoss() > 0) && !(stat == DEAD))
				help_shake_act(attacking_mob)
				return 1

			if(ishuman(attacking_mob) && stat == DEAD && attacking_mob.zone_selected == "eyes")
				if(eyelids_status == EYELID_OPEN)
					apply_eyelid_state(EYELID_CLOSED)
					attacking_mob.visible_message(SPAN_NOTICE("[attacking_mob] respectfully closes the lifeless eyes of [src]."), SPAN_NOTICE("You respectfully close the lifeless eyes of [src]."), null, 7)
					return 1

			if(species.flags & IS_SYNTHETIC)
				to_chat(attacking_mob, SPAN_DANGER("Your hands compress the metal chest uselessly..."))
				return 0

			if(cpr_attempt_timer >= world.time)
				to_chat(attacking_mob, SPAN_NOTICE("<B>CPR is already being performed on [src]!</B>"))
				return 0

			//CPR
			if(attacking_mob.action_busy)
				return 1

			attacking_mob.visible_message(SPAN_NOTICE("<b>[attacking_mob]</b> starts performing <b>CPR</b> on <b>[src]</b>."),
				SPAN_HELPFUL("You start <b>performing CPR</b> on <b>[src]</b>."))

			cpr_attempt_timer = world.time + HUMAN_STRIP_DELAY * attacking_mob.get_skill_duration_multiplier(SKILL_MEDICAL)
			if(do_after(attacking_mob, HUMAN_STRIP_DELAY * attacking_mob.get_skill_duration_multiplier(SKILL_MEDICAL), INTERRUPT_ALL, BUSY_ICON_GENERIC, src, INTERRUPT_MOVED, BUSY_ICON_MEDICAL))
				if(stat != DEAD)
					var/suff = min(getOxyLoss(), 10) //Pre-merge level, less healing, more prevention of dying.
					apply_damage(-suff, OXY)
					src.affected_message(attacking_mob,
						SPAN_HELPFUL("You feel a <b>breath of fresh air</b> enter your lungs. It feels good."),
						SPAN_HELPFUL("You <b>perform CPR</b> on <b>[src]</b>. Repeat at least every <b>7 seconds</b>."),
						SPAN_NOTICE("<b>[attacking_mob]</b> performs <b>CPR</b> on <b>[src]</b>."))
				if(is_revivable() && stat == DEAD)
					if(cpr_cooldown < world.time)
						revive_grace_period += 7 SECONDS
						attacking_mob.visible_message(SPAN_NOTICE("<b>[attacking_mob]</b> performs <b>CPR</b> on <b>[src]</b>."),
							SPAN_HELPFUL("You perform <b>CPR</b> on <b>[src]</b>."))
						balloon_alert(attacking_mob, "you perform cpr")
					else
						attacking_mob.visible_message(SPAN_NOTICE("<b>[attacking_mob]</b> fails to perform CPR on <b>[src]</b>."),
							SPAN_HELPFUL("You <b>fail</b> to perform <b>CPR</b> on <b>[src]</b>. Incorrect rhythm. Do it <b>slower</b>."))
						balloon_alert(attacking_mob, "incorrect rhythm, do it slower")
					cpr_cooldown = world.time + 7 SECONDS
			cpr_attempt_timer = 0
			return 1

		if(INTENT_GRAB)
			if(attacking_mob == src)
				check_for_injuries(src)
				return 1

			if(anchored)
				return 0

			if(w_uniform)
				w_uniform.add_fingerprint(attacking_mob)

			attacking_mob.start_pulling(src)
			return 1

		if(INTENT_HARM)
			// See if they can attack, and which attacks to use.
			var/datum/unarmed_attack/attack = attacking_mob.species.unarmed
			if(!attack.is_usable(attacking_mob))
				attack = attacking_mob.species.secondary_unarmed
				return

			last_damage_data = create_cause_data("fisticuffs", attacking_mob)
			attacking_mob.attack_log += text("\[[time_stamp()]\] <font color='red'>[pick(attack.attack_verb)]ed [key_name(src)]</font>")
			attack_log += text("\[[time_stamp()]\] <font color='orange'>Has been [pick(attack.attack_verb)]ed by [key_name(attacking_mob)]</font>")
			msg_admin_attack("[key_name(attacking_mob)] [pick(attack.attack_verb)]ed [key_name(src)] in [get_area(src)] ([src.loc.x],[src.loc.y],[src.loc.z]).", src.loc.x, src.loc.y, src.loc.z)

			attacking_mob.animation_attack_on(src)
			attacking_mob.flick_attack_overlay(src, "punch")

			var/extra_cqc_dmg = 0 //soft maximum of 5, this damage is added onto the final value depending on how much cqc skill you have
			if(attacking_mob.skills)
				extra_cqc_dmg = attacking_mob.skills?.get_skill_level(SKILL_CQC)
			var/raw_damage = 0 //final value, gets absorbed by the armor and then deals the leftover to the mob

			var/obj/limb/affecting = get_limb(rand_zone(attacking_mob.zone_selected, 70))
			var/armor = getarmor(affecting, ARMOR_MELEE)

			playsound(loc, attack.attack_sound, 25, 1)

			visible_message(SPAN_DANGER("[attacking_mob] [pick(attack.attack_verb)]ed [src]!"), null, null, 5)

			raw_damage = attack.damage + extra_cqc_dmg
			var/final_damage = armor_damage_reduction(GLOB.marine_melee, raw_damage, armor, FALSE) // no penetration from punches
			apply_damage(final_damage, BRUTE, affecting, sharp=attack.sharp, edge = attack.edge)

		if(INTENT_DISARM)
			if(attacking_mob == src)
				check_for_injuries(src)
				return 1

			attacking_mob.attack_log += text("\[[time_stamp()]\] <font color='red'>Disarmed [key_name(src)]</font>")
			src.attack_log += text("\[[time_stamp()]\] <font color='orange'>Has been disarmed by [key_name(attacking_mob)]</font>")

			attacking_mob.animation_attack_on(src)
			attacking_mob.flick_attack_overlay(src, "disarm")

			msg_admin_attack("[key_name(attacking_mob)] disarmed [key_name(src)] in [get_area(src)] ([src.loc.x],[src.loc.y],[src.loc.z]).", src.loc.x, src.loc.y, src.loc.z)

			if(w_uniform)
				w_uniform.add_fingerprint(attacking_mob)

			//Accidental gun discharge
			if(!skillcheck(attacking_mob, SKILL_CQC, SKILL_CQC_SKILLED))
				if (isgun(r_hand) || isgun(l_hand))
					var/obj/item/weapon/gun/held_weapon = null
					var/chance = 0

					if (isgun(l_hand))
						held_weapon = l_hand
						chance = hand ? 40 : 20

					if (isgun(r_hand))
						held_weapon = r_hand
						chance = !hand ? 40 : 20

					if (prob(chance))
						visible_message(SPAN_DANGER("[attacking_mob] accidentally discharges [src]'s [held_weapon.name] during the struggle!"), SPAN_DANGER("[attacking_mob] accidentally discharges your [held_weapon.name] during the struggle!"), null, 5)
						var/list/turfs = list()
						for(var/turf/turfs_to_discharge in view())
							turfs += turfs_to_discharge
						var/turf/target = pick(turfs)
						count_niche_stat(STATISTICS_NICHE_DISCHARGE)
						held_weapon.Fire(target, src)

						attack_log += "\[[time_stamp()]\] <b>[key_name(src)]</b> accidentally discharged <b>[held_weapon.name]</b> in [get_area(src)] triggered by <b>[key_name(attacking_mob)]</b>."
						attacking_mob.attack_log += "\[[time_stamp()]\] <b>[key_name(src)]</b> accidentally fired <b>[held_weapon.name]</b> in [get_area(src)] triggered by <b>[key_name(attacking_mob)]</b>."
						msg_admin_ff("[key_name(src)][ADMIN_JMP(src)] [ADMIN_PM(src)] accidentally discharged <b>[held_weapon.name]</b> in [get_area(src)] ([src.loc.x],[src.loc.y],[src.loc.z]) triggered by <b>[key_name(attacking_mob)][ADMIN_JMP(attacking_mob)] [ADMIN_PM(attacking_mob)]</b>.", TRUE, loc.z)

			var/disarm_chance = rand(1, 100)
			var/attacker_skill_level = attacking_mob.skills ? attacking_mob.skills.get_skill_level(SKILL_CQC) : SKILL_CQC_MAX // No skills, so assume max
			var/defender_skill_level = skills ? skills.get_skill_level(SKILL_CQC) : SKILL_CQC_MAX // No skills, so assume max
			disarm_chance -= 5 * attacker_skill_level
			disarm_chance += 5 * defender_skill_level

			if(disarm_chance <= 25)
				var/strength = 2 + max((attacker_skill_level - defender_skill_level), 0)
				KnockDown(strength)
				Stun(strength)
				playsound(loc, 'sound/weapons/thudswoosh.ogg', 25, 1, 7)
				var/shove_text = attacker_skill_level > 1 ? "tackled" : pick("pushed", "shoved")
				visible_message(SPAN_DANGER("<B>[attacking_mob] has [shove_text] [src]!</B>"), null, null, 5)
				return

			if(disarm_chance <= 60)
				//BubbleWrap: Disarming breaks a pull
				if(pulling)
					visible_message(SPAN_DANGER("<b>[attacking_mob] has broken [src]'s grip on [pulling]!</B>"), null, null, 5)
					stop_pulling()
				else
					drop_held_item()
					visible_message(SPAN_DANGER("<B>[attacking_mob] has disarmed [src]!</B>"), null, null, 5)
				playsound(loc, 'sound/weapons/punchmiss.ogg', 25, 1, 7)
				return

			playsound(loc, 'sound/weapons/punchmiss.ogg', 25, 1, 7)
			visible_message(SPAN_DANGER("<B>[attacking_mob] attempted to disarm [src]!</B>"), null, null, 5)

/mob/living/carbon/human/proc/afterattack(atom/target as mob|obj|turf|area, mob/living/user as mob|obj, inrange, params)
	return

/mob/living/carbon/human/help_shake_act(mob/living/carbon/mob)
	//Target is us
	if(src == mob)
		check_for_injuries(src)
		return

	//Target is not us
	var/t_him = "it"
	switch(gender)
		if(MALE)
			t_him = "him"
		if(FEMALE)
			t_him = "her"
		if(PLURAL)
			t_him = "them"

	if(w_uniform)
		w_uniform.add_fingerprint(mob)

	if(napping_level)
		mob.visible_message(SPAN_NOTICE("[mob] shakes [src] awake!"), SPAN_NOTICE("You shake [src] awake!"), null, 4)
		to_chat(src, SPAN_NOTICE("[mob] shakes you awake!"))
		wake_from_nap(rapid_blink = TRUE)
		playsound(loc, 'sound/weapons/thudswoosh.ogg', 25, 1, 7)
		return

	var/shaken_friend = FALSE

	if(HAS_TRAIT(src, TRAIT_FLOORED) || HAS_TRAIT(src, TRAIT_KNOCKEDOUT) || body_position == LYING_DOWN || sleeping)
		if(client)
			sleeping = max(0,src.sleeping-5)
		if(!sleeping)
			if(is_dizzy)
				to_chat(mob, SPAN_WARNING("[src] looks dizzy. Maybe you should let [t_him] rest a bit longer."))
			else
				set_resting(FALSE)
		shaken_friend = TRUE
		mob.visible_message(SPAN_NOTICE("[mob] shakes [src], trying to wake [t_him] up!"),
			SPAN_NOTICE("You shake [src], trying to wake [t_him] up!"), null, 4)
	else if(HAS_TRAIT(src, TRAIT_INCAPACITATED))
		mob.visible_message(SPAN_NOTICE("[mob] shakes [src], trying to shake [t_him] out of his stupor!"),
			SPAN_NOTICE("You shake [src], trying to shake [t_him] out of his stupor!"), null, 4)
		shaken_friend = TRUE
	else
		var/mob/living/carbon/human/human = mob
		if(istype(human))
			human.species.hug(human, src, human.zone_selected)
		else
			mob.visible_message(SPAN_NOTICE("[mob] pats [src] on the back to make [t_him] feel better!"),
				SPAN_NOTICE("You pat [src] on the back to make [t_him] feel better!"), null, 4)
			playsound(src.loc, 'sound/weapons/thudswoosh.ogg', 25, 1, 5)
		return

	if(shaken_friend)
		SEND_SIGNAL(mob, COMSIG_HUMAN_HELPING_UP)

	adjust_effect(-6, PARALYZE)
	adjust_effect(-6, STUN)
	adjust_effect(-6, WEAKEN)

	playsound(loc, 'sound/weapons/thudswoosh.ogg', 25, 1, 7)

/mob/living/carbon/human/proc/check_for_injuries(mob/living/carbon/human/checker)
	if(!checker)
		return

	if(checker != src || checker.stat != CONSCIOUS)
		to_chat(checker, boxed_message(SPAN_NOTICE("You can't see anything right now.")))
		return

	if(checker == src) // this probably would be better off in a separate, universal proc so itll be easier for everyone involved i think
		var/pronoun = "itself"
		switch(gender)
			if(MALE)
				pronoun = "himself"
			if(FEMALE)
				pronoun = "herself"
			if(PLURAL)
				pronoun = "themself"
		if(checker.sdisabilities & DISABILITY_BLIND || checker.blinded)
			balloon_alert(checker, "checking for injuries...")
			if(do_after(checker, 5 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
				visible_message(SPAN_NOTICE("[src] takes some time to carefully pat down [pronoun] to feel for injuries."),
					SPAN_NOTICE("You carefully pat yourself down to check for injuries."), null, 3)
		else
			visible_message(SPAN_NOTICE("[src] examines [pronoun] for injuries."),
				SPAN_NOTICE("You check yourself for injuries."), null, 3)
	else
		if(checker.sdisabilities & DISABILITY_BLIND || checker.blinded)
			balloon_alert(checker, "checking injuries...")
			if(do_after(checker, 5 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
				visible_message(SPAN_NOTICE("[checker] takes some time to carefully pat down [src] to feel for injuries."),
					SPAN_NOTICE("You carefully pat [src] down to check for injuries."), null, 3)
		else
			visible_message(SPAN_NOTICE("[checker] examines [src] for injuries."),
				SPAN_NOTICE("You check [src] for injuries."), null, 3)

	var/list/limb_message = list()
	for(var/obj/limb/org as anything in limbs)
		var/list/status = list()
		var/brutedamage = org.brute_dam
		var/burndamage = org.burn_dam
		if(org.status & LIMB_DESTROYED)
			status += "MISSING!"
		else if(org.status & (LIMB_ROBOT|LIMB_SYNTHSKIN))
			switch(brutedamage)
				if(1 to 10)
					status += "scratched"
				if(10 to 20)
					status += "chipped"
				if(20 to 30)
					status += "dented"
				if(30 to 40)
					status += "sparking"
				if(40 to 50)
					status += "mangled"
				if(50 to 60)
					status += "corroded"
				if(60 to INFINITY)
					status += "disintegrating"

			switch(burndamage)
				if(1 to 10)
					status += "discolored"
				if(10 to 20)
					status += "singed"
				if(20 to 30)
					status += "scorched"
				if(30 to 40)
					status += "smoking"
				if(40 to 50)
					status += "charred"
				if(50 to 60)
					status += "melted"
				if(60 to INFINITY)
					status += "carbonized"
		else
			if(org.status & LIMB_MUTATED)
				status += "weirdly shaped"
			if(halloss > 0)
				status += "tingling"
			switch(brutedamage)
				if(1 to 10)
					status += "tender"
				if(10 to 20)
					status += "bruised"
				if(20 to 30)
					status += "wounded"
				if(30 to 40)
					status += "battered"
				if(40 to 50)
					status += "mangled"
				if(50 to 60)
					status += "mutilated"
				if(60 to INFINITY)
					status += "gored to the bones"

			switch(burndamage)
				if(1 to 10)
					status += "inflamed"
				if(10 to 20)
					status += "blistered"  //second degree burns here
				if(20 to 30)
					status += "peeling away"
				if(30 to 40)
					status += "crusted over" //Third degree burn
				if(40 to 50)
					status += "burnt past fatty tissue"
				if(50 to 60)
					status += "burnt past muscle tissue"
				if(60 to INFINITY)
					status += "charred flesh and bones" //fourth degree fuck

		if(org.get_incision_depth()) //Unindented because robotic and severed limbs may also have surgeries performed upon them.
			status += "cut open"

		for(var/datum/effects/bleeding/external/E in org.bleeding_effects_list)
			status += "bleeding"
			break

		var/limb_surgeries = org.get_active_limb_surgeries()
		if(limb_surgeries)
			status += "undergoing [limb_surgeries]"

		if(!length(status))
			status += "OK"

		var/postscript
		if(checker == src) // obviously it wont come off as obvious to other people, unless its dislocated or w/e
			if(org.status & LIMB_UNCALIBRATED_PROSTHETIC)
				postscript += " [SPAN_BOLD("(NONFUNCTIONAL)")]"
			if(org.status & LIMB_BROKEN)
				postscript += " [SPAN_BOLD("(BROKEN)")]"

		if(org.status & LIMB_SPLINTED_INDESTRUCTIBLE)
			postscript += " [SPAN_BOLD("(<a href='byond://?src=\ref[src];remove_splint=[org.name]'><span class='corp_label_red'>NANOSPLINTED</a>)")]"
		else if(org.status & LIMB_SPLINTED)
			postscript += " [SPAN_BOLD("(<a href='byond://?src=\ref[src];remove_splint=[org.name]'><span class='corp_label_red'>SPLINTED</a>)")]"

		if(org.status & LIMB_THIRD_DEGREE_BURNS)
			postscript += " [SPAN_BOLD("(SEVERE BURNS)")]"
		if(org.status & LIMB_ESCHAR)
			postscript += " [SPAN_BOLD("(ESCHAR)")]"


		if(postscript)
			limb_message += "\t [checker == src ? "My" : "[src]'s"] [org.display_name] is [SPAN_WARNING("[english_list(status, final_comma_text = ",")].[postscript]")]"
		else
			limb_message += "\t [checker == src ? "My" : "[src]'s"] [org.display_name] is [status[1] == "OK" ? SPAN_NOTICE("OK.") : SPAN_WARNING("[english_list(status, final_comma_text = ",")].")]"
	limb_message += "\t \n<span class = 'deptradio'>Medical actions: <a href='byond://?src=\ref[src];check_status=1'>\[Check Status\]</a>\n"
	to_chat(checker, boxed_message(limb_message.Join("<br>")))

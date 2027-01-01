//Procedures in this file: larva removal surgery
//////////////////////////////////////////////////////////////////
// LARVA SURGERY //
//////////////////////////////////////////////////////////////////

/datum/surgery/chestburster_removal
	name = "Experimental Xenomorph Parasite Removal"
	priority = SURGERY_PRIORITY_MAXIMUM
	possible_locs = list("chest")
	invasiveness = list(SURGERY_DEPTH_DEEP)
	pain_reduction_required = PAIN_REDUCTION_FULL
	required_surgery_skill = SKILL_SURGERY_ASSISTANT
	steps = list(
		/datum/surgery_step/cut_larval_pseudoroots,
		/datum/surgery_step/remove_larva,
	)

/datum/surgery/chestburster_removal/can_start(mob/user, mob/living/carbon/patient, obj/limb/patient_limb, obj/item/tool)
	if(!locate(/obj/structure/machinery/optable) in get_turf(patient))
		return FALSE

	return locate(/obj/item/alien_embryo) in patient

//------------------------------------

/datum/surgery_step/cut_larval_pseudoroots
	name = "Cut Larval Pseudoroots"
	desc = "sever the larva's pseudoroots"
	//Similar to INCISION, but including the PICT also. Using the PICT prevents acid spray.
	tools = list(
		/obj/item/tool/surgery/scalpel = SURGERY_TOOL_MULT_IDEAL,
		/obj/item/tool/surgery/scalpel/pict_system = SURGERY_TOOL_MULT_IDEAL,
		/obj/item/attachable/bayonet = SURGERY_TOOL_MULT_SUBSTITUTE,
		/obj/item/tool/kitchen/knife = SURGERY_TOOL_MULT_SUBSTITUTE,
		/obj/item/weapon/throwing_knife = SURGERY_TOOL_MULT_AWFUL,
		/obj/item/shard = SURGERY_TOOL_MULT_AWFUL,
	)
	time = 5 SECONDS
	preop_sound = 'sound/surgery/scalpel1.ogg'
	success_sound = 'sound/surgery/scalpel2.ogg'
	failure_sound = 'sound/effects/acid_sizzle2.ogg'

/datum/surgery_step/cut_larval_pseudoroots/proc/larva_blood_spray(mob/living/carbon/human/user, mob/living/carbon/human/patient) //Mostly check_blood_splash().
	var/i = 0 //Tally up our victims.
	var/splash_chance
	for(var/mob/living/carbon/human/victim in orange(1, patient)) //Loop through all nearby victims, excepting patient.
		var/distance = get_dist(patient, victim)
		splash_chance = 80 - (i * 5)
		if(victim.loc == patient.loc)
			splash_chance += 30 //Same tile? BURN
		splash_chance += distance * -15
		if(victim.species && victim.species.name == "Yautja")
			splash_chance -= 70 //Preds know to avoid the splashback.
		if(splash_chance > 0 && prob(splash_chance)) //Success!
			i++
			victim.visible_message(SPAN_DANGER("[victim] is scalded with hissing green blood!"),
			SPAN_DANGER("You are splattered with sizzling blood! IT BURNS!"))
			if(prob(60) && !victim.stat && victim.pain.feels_pain)
				INVOKE_ASYNC(victim, TYPE_PROC_REF(/mob, emote), "scream") //Topkek
			victim.take_limb_damage(0, 12) //Sizzledam! This automatically burns a random existing body part.
			victim.add_blood(BLOOD_COLOR_XENO, BLOOD_BODY)
			playsound(victim, "acid_sizzle", 25, TRUE)
			animation_flash_color(victim, "#FF0000") //pain hit flicker

/datum/surgery_step/cut_larval_pseudoroots/preop(mob/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	user.affected_message(target,
		SPAN_NOTICE("You start carefully cutting the larva's pseudoroots away from [target]'s vital organs with [tool]."),
		SPAN_NOTICE("[user] starts to carefully cut the tubes connecting the alien larva to your vital organs with [tool]."),
		SPAN_NOTICE("[user] starts to carefully cut the tubes connecting the alien larva to [target]'s vital organs with [tool]."))

	target.custom_pain("The larva is flailing and struggling in your [surgery.affected_limb.display_name]! It hurts so much!", 1)
	log_interact(user, target, "[key_name(user)] began cutting the roots of a larva in [key_name(target)]'s [surgery.affected_limb.display_name] with [tool], attempting to begin [surgery].")

/datum/surgery_step/cut_larval_pseudoroots/success(mob/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	var/h_his = "their" //[surgery.affected_limb.cavity] doesn't have a gender.
	switch(target.gender)
		if(MALE)
			h_his = "his"
		if(FEMALE)
			h_his = "her"
		if(PLURAL)
			h_his = "their"

	if(tool_type == /obj/item/tool/surgery/scalpel/pict_system)
		user.affected_message(target,
			SPAN_NOTICE("You sever the last of the pseudoroots with [tool] without spilling any of the larva's acidic blood."),
			SPAN_NOTICE("[user] severs the last of the pseudoroots with [tool] without spilling any of the larva's acidic blood."),
			SPAN_NOTICE("[user] severs the last of the pseudoroots with [tool] without spilling any of the larva's acidic blood."))
	else
		user.affected_message(target,
			SPAN_WARNING("As you sever the larva's pseudoroots, acid sprays into the air and lands in [target]'s [surgery.affected_limb.cavity], where it pools and sizzles across [h_his] organs!"),
			SPAN_WARNING("As [user] severs the larva's pseudoroots, acid sprays into the air and lands in your [surgery.affected_limb.cavity], where it pools and sizzles across your organs!"),
			SPAN_WARNING("As [user] severs the larva's pseudoroots, acid sprays into the air and lands in [target]'s [surgery.affected_limb.cavity], where it pools and sizzles over [h_his] exposed organs."))

		if(target.stat == CONSCIOUS)
			to_chat(target, SPAN_HIGHDANGER("Your organs are melting!"))
			if(target.pain.reduction_pain >= surgery.pain_reduction_required) //if patient is under the proper anesthesia
				target.emote("pain")
			else
				target.emote("scream") //MY ORGANS! AAAA!

		play_failure_sound(user, target, target_zone, tool, surgery)
		larva_blood_spray(user, target)
		target.add_blood(BLOOD_COLOR_XENO, BLOOD_BODY)
		user.add_blood(BLOOD_COLOR_XENO, BLOOD_BODY)
		user.add_blood(BLOOD_COLOR_XENO, BLOOD_HANDS)
		target.apply_damage(15, BURN, target_zone)

		/*10-30 dam across 1-3 organs. This may shred one organ, but will most likely scatter a decent amount of damage across several.
		Xeno acid can melt steel beams, and y'all just spilled it in his thoracic cavity.
		You're also right there with the ribs cracked to fix it, so you can use the 3-9 seconds you spend on that to think about using the PICT next time.*/
		for(var/i in 1 to rand(2,6))
			var/datum/internal_organ/organ = pick(surgery.affected_limb.internal_organs)
			organ.take_damage(5, i == 1)

	log_interact(user, target, "[key_name(user)] cut the roots of a larva in [key_name(target)]'s [surgery.affected_limb.display_name] with [tool], starting [surgery].")

/datum/surgery_step/cut_larval_pseudoroots/failure(mob/living/carbon/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	var/h_his = "their" //[surgery.affected_limb.cavity] doesn't have a gender.
	switch(target.gender)
		if(MALE)
			h_his = "his"
		if(FEMALE)
			h_his = "her"
		if(PLURAL)
			h_his = "their"

	user.affected_message(target,
		SPAN_WARNING("Your hand slips and you accidentally slice into the larva! Acid sprays into the air and lands in [target]'s [surgery.affected_limb.cavity], where it pools and sizzles across [h_his] organs!"),
		SPAN_WARNING("[user]'s hand slips and accidentally slices into the larva! Acid sprays into the air and lands in your [surgery.affected_limb.cavity], where it pools and sizzles across your organs!"),
		SPAN_WARNING("[user]'s hand slips and accidentally slices into the larva! Acid sprays into the air and lands in [target]'s [surgery.affected_limb.cavity], where it pools and sizzles over [h_his] organs."))

	if(target.stat == CONSCIOUS)
		to_chat(target, SPAN_HIGHDANGER("Your organs are melting!"))
		if(target.pain.reduction_pain >= surgery.pain_reduction_required) //if patient is under the proper anesthesia
			target.emote("pain")
		else
			target.emote("scream")

	for(var/i in 1 to rand(2,6)) //Look what you've done.
		var/datum/internal_organ/organ = pick(surgery.affected_limb.internal_organs)
		organ.take_damage(5, i == 1)

	larva_blood_spray(user, target)
	target.add_blood(BLOOD_COLOR_XENO, BLOOD_BODY)
	user.add_blood(BLOOD_COLOR_XENO, BLOOD_BODY)
	user.add_blood(BLOOD_COLOR_XENO, BLOOD_HANDS)
	target.apply_damage(15, BURN, target_zone)

	to_chat(user, SPAN_HIGHDANGER("Acid scalds your [user.hand ? "left" : "right"] hand!"))
	var/hand_zone = user.hand ? "l_hand" : "r_hand"
	user.apply_damage(15, BURN, hand_zone) //You WILL be more careful next time.
	user.emote("pain")

	log_interact(user, target, "[key_name(user)] failed to cut the roots of a larva in [key_name(target)]'s [surgery.affected_limb.display_name] with [tool], aborting [surgery].")
	return FALSE

//------------------------------------

/datum/surgery_step/remove_larva
	name = "Remove Larva"
	desc = "extract the xenomorph larva"
	accept_hand = TRUE
	/*Using the hands to forcefully rip out the larva will be faster at the cost of damaging both the doctor and the patient, with the addition of organ damage.
	Unlike before, the hemostat is now the best tool for removing removing the larva, as opposed to wirecutters and the fork.*/
	tools = list(
		/obj/item/tool/surgery/hemostat = 1.5 * SURGERY_TOOL_MULT_IDEAL,
		/obj/item/tool/wirecutters = 1.5 * SURGERY_TOOL_MULT_SUBOPTIMAL,
		/obj/item/tool/kitchen/utensil/fork = 1.5 * SURGERY_TOOL_MULT_SUBSTITUTE,
		)
	time = 6 SECONDS
	preop_sound = 'sound/surgery/hemostat1.ogg'
	success_sound = 'sound/surgery/organ2.ogg'
	failure_sound = 'sound/effects/acid_sizzle2.ogg'

/datum/surgery_step/remove_larva/preop(mob/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	var/h_his = "their" //[tool] doesn't have a gender.
	switch(user.gender)
		if(MALE)
			h_his = "his"
		if(FEMALE)
			h_his = "her"
		if(PLURAL)
			h_his = "their"

	if(tool)
		user.affected_message(target,
			SPAN_NOTICE("You try to extract the writhing larva from [target]'s chest with [tool]."),
			SPAN_NOTICE("[user] tries to extract the writhing larva from your chest with [tool]."),
			SPAN_NOTICE("[user] tries to extract the larva from [target]'s chest with [tool]."))
	else
		user.affected_message(target,
			SPAN_NOTICE("You try to forcefully rip the writhing larva from [target]'s chest with your [user.hand ? "left" : "right"] hand."),
			SPAN_NOTICE("[user] tries to forcefully rip the writhing larva from your chest with [h_his] [user.hand ? "left" : "right"] hand."),
			SPAN_NOTICE("[user] tries to forcefully rip the writhing larva from [target]'s chest with [h_his] [user.hand ? "left" : "right"] hand."))

	if(target.stat == CONSCIOUS)
		to_chat(target, SPAN_WARNING("The pressure caused by the larva flailing in your chest is immense! You don't think you can take it!"))
		target.emote("scream")

	log_interact(user, target, "[key_name(user)] started to remove an embryo from [key_name(target)]'s ribcage.")

/datum/surgery_step/remove_larva/success(mob/living/carbon/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	var/h_his = "their" //[impacted_organ.name] doesn't have a gender.
	switch(target.gender)
		if(MALE)
			h_his = "his"
		if(FEMALE)
			h_his = "her"
		if(PLURAL)
			h_his = "their"

	var/d_his = "their" //[impacted_organ.name] doesn't have a gender.
	switch(user.gender)
		if(MALE)
			d_his = "his"
		if(FEMALE)
			d_his = "her"
		if(PLURAL)
			d_his = "their"

	var/obj/item/alien_embryo/embryo = locate() in target
	if(embryo)
		if(tool)
			user.affected_message(target,
				SPAN_WARNING("You pull a wriggling parasite out of [target]'s ribcage!"),
				SPAN_WARNING("[user] pulls a wriggling parasite out of your ribcage!"),
				SPAN_WARNING("[user] pulls a wriggling parasite out of [target]'s ribcage!"))
		else
			var/datum/internal_organ/impacted_organ = pick(surgery.affected_limb.internal_organs)
			impacted_organ.take_damage(5, FALSE)

			user.affected_message(target,
				SPAN_WARNING("Your burn your [user.hand ? "left" : "right"] hand and [target]'s [impacted_organ.name] with acid as you forcefully rip a wriggling parasite from [h_his] ribcage!"),
				SPAN_WARNING("Your [impacted_organ.name] and [user]'s [user.hand ? "left" : "right"] hand are burned by acid as \he rips a wriggling parasite from your ribcage!"),
				SPAN_WARNING("[user] burns \his [user.hand ? "left" : "right"] hand and [target]'s [impacted_organ.name] with acid while forcefully ripping a wriggling parasite out from [h_his] ribcage!"))

			if(target.stat == CONSCIOUS)
				to_chat(target, SPAN_HIGHDANGER("Your [impacted_organ.name] burns like hell in your [surgery.affected_limb.cavity]!"))
				if(target.pain.reduction_pain >= surgery.pain_reduction_required) //if patient is under the proper anesthesia
					target.emote("pain")
				else
					target.emote("scream")

			target.apply_damage(15, BURN, target_zone)
			play_failure_sound(user, target, target_zone, tool, surgery)

			to_chat(user, SPAN_HIGHDANGER("Acid scalds your [user.hand ? "left" : "right"] hand!"))
			var/hand_zone = user.hand ? "l_hand" : "r_hand"
			user.add_blood(BLOOD_COLOR_XENO, BLOOD_HANDS)
			user.apply_damage(15, BURN, hand_zone)
			user.emote("pain")

		user.count_niche_stat(STATISTICS_NICHE_SURGERY_LARVA)
		var/mob/living/carbon/xenomorph/larva/larva = locate() in target //the larva was fully grown, ready to burst.
		var/mob/living/carbon/xenomorph/bloodburster/burster = locate() in target
		if(larva)
			larva.forceMove(target.loc)
			qdel(embryo)
			user.affected_message(target,
				SPAN_HIGHDANGER("You removed the larva just in time, but it is fully grown and alive!"),
				SPAN_HIGHDANGER("[user] removed the larva just in time, but it is fully grown and alive!"),
				SPAN_HIGHDANGER("[user] removed the larva just in time, but it is fully grown and alive!"))

		else if(burster)
			burster.forceMove(target.loc)
			qdel(embryo)
			user.affected_message(target,
				SPAN_HIGHDANGER("You removed the bloodburster just in time, but it is fully grown and alive!"),
				SPAN_HIGHDANGER("[user] removed the bloodburster just in time, but it is fully grown and alive!"),
				SPAN_HIGHDANGER("[user] removed the bloodburster just in time, but it is fully grown and alive!"))
		else
			embryo.forceMove(target.loc)
			target.status_flags &= ~XENO_HOST

		target.pain.recalculate_pain()
		SEND_SIGNAL(user, COMSIG_HUMAN_REMOVED_A_LARVA)
		log_interact(user, target, "[key_name(user)] removed an embryo from [key_name(target)]'s ribcage with [tool ? "[tool]" : "[d_his] [user.hand ? "left" : "right"] hand"], ending [surgery].")

/datum/surgery_step/remove_larva/failure(mob/living/carbon/user, mob/living/carbon/human/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	var/h_his = "their"
	switch(target.gender)
		if(MALE)
			h_his = "his"
		if(FEMALE)
			h_his = "her"
		if(PLURAL)
			h_his = "their"

	var/d_his = "their" 
	switch(user.gender)
		if(MALE)
			d_his = "his"
		if(FEMALE)
			d_his = "her"
		if(PLURAL)
			d_his = "their"
	var/datum/internal_organ/impacted_organ = pick(surgery.affected_limb.internal_organs)
	user.affected_message(target,
		SPAN_WARNING("Your [user.hand ? "left" : "right"] hand slips, bruising [target]'s [impacted_organ.name] and wounding the larva, who spills acid over your [user.hand ? "left" : "right"] hand and into the surgical site!"),
		SPAN_WARNING("[user]'s [user.hand ? "left" : "right"] hand slips, bruising your [impacted_organ.name] and wounding the larva, who spills acid over [h_his] [user.hand ? "left" : "right"] hand and into the surgical site!"),
		SPAN_WARNING("[user]'s [user.hand ? "left" : "right"] hand slips, bruising [target]'s [impacted_organ.name] and wounding the larva, who spills acid over the doctor's [user.hand ? "left" : "right"] hand and into the surgical site!"))

	if(target.stat == CONSCIOUS)
		to_chat(target, SPAN_HIGHDANGER("Your [impacted_organ.name] burns like hell in your [surgery.affected_limb.cavity]!"))
		if(target.pain.reduction_pain >= surgery.pain_reduction_required) //if patient is under the proper anesthesia
			target.emote("pain")
		else
			target.emote("scream")

	user.add_blood(BLOOD_COLOR_XENO, BLOOD_HANDS)
	impacted_organ.take_damage(5,0)
	target.apply_damage(15, BURN, target_zone)

	to_chat(user, SPAN_HIGHDANGER("Acid scalds your [user.hand ? "left" : "right"] hand!"))
	var/hand_zone = user.hand ? "l_hand" : "r_hand"
	user.apply_damage(15, BURN, hand_zone)
	user.emote("pain")

	log_interact(user, target, "[key_name(user)] failed to remove an embryo from [key_name(target)]'s ribcage with [tool ? "[tool]" : "[d_his] [user.hand ? "left" : "right"] hand"].")
	return FALSE

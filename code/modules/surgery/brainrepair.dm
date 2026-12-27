//Procedures in this file: brain damage surgery.
//////////////////////////////////////////////////////////////////
// BRAIN DAMAGE FIXING //
//////////////////////////////////////////////////////////////////

/datum/surgery/brain_repair
	name = "Brain Repair Surgery"
	possible_locs = list("head")
	invasiveness = list(SURGERY_DEPTH_DEEP)
	required_surgery_skill = SKILL_SURGERY_ASSISTANT
	pain_reduction_required = PAIN_REDUCTION_MEDIUM //Brain doesn't actually have much in the way of nerve endings.
	steps = list(/datum/surgery_step/remove_bone_chips)
	var/dmg_min = 0
	var/dmg_max = BONECHIPS_MAX_DAMAGE

/datum/surgery/brain_repair/can_start(mob/user, mob/living/carbon/human/patient, obj/limb/patient_limb, obj/item/tool)
	var/datum/internal_organ/brain/patient_brain = patient.internal_organs_by_name["brain"]
	if(!patient_brain || patient_brain.robotic == ORGAN_ROBOT)
		return FALSE
	if(dmg_max && patient_brain.damage > dmg_max) //need to fix the hematoma first
		return FALSE
	if(patient.disabilities & (NERVOUS|DISABILITY_MUTE|DISABILITY_DEAF)) //if people want to start out with disabilities and change their mind later they don't need brain damage to remove them.
		return TRUE
	else if(patient_brain.damage <= dmg_min)
		return FALSE
	return TRUE

/datum/surgery/brain_repair/heavy //Serious brain damage requires a serious surgery.
	dmg_min = BONECHIPS_MAX_DAMAGE
	dmg_max = FALSE
	steps = list(
		/datum/surgery_step/treat_hematoma,
		/datum/surgery_step/remove_bone_chips,
	)

//------------------------------------

/datum/surgery_step/remove_bone_chips
	name = "Remove Embedded Bone Chips"
	desc = "remove broken bone fragments from the skull"
	tools = SURGERY_TOOLS_PINCH
	time = 5 SECONDS
	preop_sound = 'sound/surgery/hemostat1.ogg'
	success_sound = 'sound/surgery/hemostat2.ogg'
	failure_sound = 'sound/surgery/organ1.ogg'

/datum/surgery_step/remove_bone_chips/preop(mob/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	user.affected_message(target,
		SPAN_NOTICE("You begin picking chips of bone out of [target]'s skull with [tool]."),
		SPAN_NOTICE("[user] begins picking chips of bone out of your skull with [tool]."),
		SPAN_NOTICE("[user] begins picking chips of bone out of [target]'s skull with [tool]."))

	target.custom_pain("You feel [user] picking around your brain. It does not hurt, but it feels alarming: like something that should never be touched!", 1)
	log_interact(user, target, "[key_name(user)] started taking bone chips out of [key_name(target)]'s skull with [tool], possibly beginning [surgery].")

/datum/surgery_step/remove_bone_chips/success(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	if(target.disabilities & NERVOUS) //rattlerattlerattlerattlerattle AAAAA MAKE IT STOP!
		user.affected_message(target,
			SPAN_NOTICE("You pull out some extra, tiny, loose pieces of bone that were rattling around in [target]'s skull."),
			SPAN_NOTICE("After you insisted something was still there, [user] pulls out some extra, tiny, loose pieces of bone that were rattling around in your skull."),
			SPAN_NOTICE("[user] pulls out some extra, tiny, loose pieces of bone that were rattling around in [target]'s skull."))
	if(target.sdisabilities & DISABILITY_MUTE) //My self esteem emphatically dramatically improved since I was dumb!
		user.affected_message(target,
			SPAN_NOTICE("You finish extracting fragments of bone that were piercing [target]'s Broca's and Wernicke's area."),
			SPAN_NOTICE("[user] finishes extracting fragments of bone that were piercing your Broca's and Wernicke's area and prevented you from speaking."),
			SPAN_NOTICE("[user] finishes extracting fragments of bone that were piercing [target]'s Broca's and Wernicke's area."))
	if(target.sdisabilities & DISABILITY_DEAF) //Wait, I can hear, now?
		user.affected_message(target,
			SPAN_NOTICE("You finish extracting fragments of bone that were piercing [target]'s auditory cortex."),
			SPAN_NOTICE("[user] finishes extracting fragments of bone that were piercing your auditory cortex and causing your severe tinnitus."),
			SPAN_NOTICE("[user] finishes extracting fragments of bone that were piercing [target]'s' auditory cortex."))
	user.affected_message(target,
		SPAN_NOTICE("You finish extracting sharp pieces of bone that were piercing [target]'s brain."),
		SPAN_NOTICE("[user] finishes extracting sharp pieces of bone that were piercing your brain."),
		SPAN_NOTICE("[user] finishes extracting sharp pieces of bone that were piercing [target]'s brain."))

	user.count_niche_stat(STATISTICS_NICHE_SURGERY_BRAIN)

	var/datum/internal_organ/brain/patient_brain = target.internal_organs_by_name["brain"]
	if(patient_brain)
		patient_brain.heal_damage(patient_brain.damage)

	if(target.stat == CONSCIOUS)
		to_chat(target, SPAN_NOTICE("The rattling and piercing feelings in your brain cease. Your mind and ears feel more clear."))

	new /obj/item/shard/shrapnel/bone_chips/human(user.loc) //sneakily spawn bone chips

	target.disabilities &= ~NERVOUS
	target.sdisabilities &= ~DISABILITY_DEAF
	target.sdisabilities &= ~DISABILITY_MUTE
	target.jitteriness = 0
	target.update_surgery_overlays()
	target.pain.recalculate_pain()

	log_interact(user, target, "[key_name(user)] finished taking bone chips out of [key_name(target)]'s brain with [tool], finishing [surgery].")

/datum/surgery_step/remove_bone_chips/failure(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	user.affected_message(target,
		SPAN_WARNING("Your hand slips, tearing a blood vessel in [target]'s [surgery.affected_limb.display_name] with [tool], causing internal bleeding! Blood gushes all over and fills the surgical site!"),
		SPAN_WARNING("[user]'s hand slips, tearing a blood vessel in your [surgery.affected_limb.display_name] with [tool], causing internal bleeding! Blood gushes all over and fills the surgical site!"),
		SPAN_WARNING("[user]'s hand slips, tearing a blood vessel in [target]'s [surgery.affected_limb.display_name] with [tool], causing internal bleeding! Blood gushes all over and fills the surgical site!"))

	log_interact(user, target, "[key_name(user)] failed to take the bone chips out of [key_name(target)]'s brain with [tool], possibly aborting [surgery].")

	target.custom_pain("You feel something rip in your [surgery.affected_limb.display_name]!", 1)
	if(target.stat == CONSCIOUS)
		to_chat(user, SPAN_WARNING("Blood is gushing out of your [surgery.affected_limb.display_name]! It looks horrifying!"))
		if(target.pain.reduction_pain < surgery.pain_reduction_required)//if patient is not under the proper anesthesia
			target.emote("pain")

	user.add_blood(target.get_blood_color(), BLOOD_HANDS) //messy
	user.add_blood(target.get_blood_color(), BLOOD_BODY) //splish splosh
	var/datum/wound/internal_bleeding/int_bleeding = new (0)
	surgery.affected_limb.add_bleeding(int_bleeding, TRUE)
	surgery.affected_limb.wounds += int_bleeding
	surgery.affected_limb.incision_int_bleeding_flag_check()
	target.update_surgery_overlays()
	target.apply_damage(5, BRUTE, target_zone)
	surgery.affected_limb.add_bleeding(null, FALSE, 15)
	return FALSE

//------------------------------------

/datum/surgery_step/treat_hematoma
	name = "Treat Hematoma"
	desc = "mend the hematoma"
	tools = SURGERY_TOOLS_MEND_BLOODVESSEL
	time = 5 SECONDS
	//preop_sound is handled in surgery_step/proc/use_custom_preop_sound in surgery_steps.dm
	success_sound = 'sound/surgery/hemostat2.ogg'
	failure_sound = 'sound/surgery/organ2.ogg'

/datum/surgery_step/treat_hematoma/preop(mob/user, mob/living/carbon/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	user.affected_message(target,
		SPAN_NOTICE("You begin mending the hematoma in [target]'s brain with [tool]."),
		SPAN_NOTICE("[user] begins to mend the hematoma in your brain with [tool]."),
		SPAN_NOTICE("[user] begins to mend the hematoma in [target]'s brain with [tool]."))

	target.custom_pain("You can feel [user] messing around with the swelling in your brain, making it pulse painfully!", 1)
	log_interact(user, target, "[key_name(user)] started mending a hematoma in [key_name(target)]'s brain with [tool].")

/datum/surgery_step/treat_hematoma/success(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	user.affected_message(target,
		SPAN_NOTICE("You finish mending the hematoma in [target]'s brain."),
		SPAN_NOTICE("[user] finishes mending the hematoma in your brain."),
		SPAN_NOTICE("[user] finishes mending the hematoma in [target]'s brain."))

	log_interact(user, target, "[key_name(user)] finished mending a hematoma in [key_name(target)]'s brain with [tool], beginning [surgery].")

	var/datum/internal_organ/brain/patient_brain = target.internal_organs_by_name["brain"]
	if(patient_brain && patient_brain.damage >= BONECHIPS_MAX_DAMAGE) // severe brain damage won't be fixed by curing the hematoma
		patient_brain.heal_damage(patient_brain.damage - BONECHIPS_MAX_DAMAGE) //there's still chips in there, doc
		if(target.stat == CONSCIOUS)
			to_chat(target, SPAN_NOTICE("The agonizing pressure in your skull releases, but you still feel something rattling in there!"))

	else if(target.stat == CONSCIOUS)
		to_chat(target, SPAN_NOTICE("The agonizing pressure in your skull releases."))

	target.update_surgery_overlays()
	target.pain.recalculate_pain()

/datum/surgery_step/treat_hematoma/failure(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool, tool_type, datum/surgery/surgery)
	var/datum/internal_organ/brain/patient_brain = target.internal_organs_by_name["brain"]
	user.affected_message(target,
		SPAN_WARNING("Your hand slips, bruising [target]'s brain with [tool]!"),
		SPAN_WARNING("[user]'s hand slips, bruising your brain with [tool]!"),
		SPAN_WARNING("[user]'s hand slips, bruising [target]'s brain with [tool]!"))

	patient_brain.take_damage(10, FALSE)
	target.update_surgery_overlays()
	log_interact(user, target, "[key_name(user)] failed to mend the hematoma in [key_name(target)]'s brain with [tool], aborting [surgery].")

	return FALSE

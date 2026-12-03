/datum/component/queen_delimb
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	var/slash_count = 1
	// Who the KILLER is
	var/mob/living/de_limber

/datum/component/queen_delimb/Initialize(mob/living/delimber)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

	de_limber = delimber
	apply_effects()
	addtimer(CALLBACK(src, PROC_REF(expire)), 4 SECONDS, TIMER_UNIQUE|TIMER_OVERRIDE)

/datum/component/queen_delimb/InheritComponent(datum/component/queen_delimb/component_var, i_am_original, mob/living/delimber)
	de_limber = delimber
	slash_count++
	apply_effects()
	addtimer(CALLBACK(src, PROC_REF(expire)), 4 SECONDS, TIMER_UNIQUE|TIMER_OVERRIDE)

/datum/component/queen_delimb/proc/apply_effects()
	var/mob/living/carbon/human/target = parent

	if(slash_count >= 3)
		var/obj/limb/target_limb
		// Random limb is chopped off instead if they're aiming at a core limb
		// This can fail if the picked limb is one already lopped off. I don'tcare
		if(de_limber.zone_selected in CORE_LIMBS)
			target_limb = target.get_limb(pick(EXTREMITY_LIMBS))
		else
			target_limb = target.get_limb(de_limber.zone_selected)
		target_limb.droplimb(TRUE, FALSE, "vicious dismemberment", FALSE)
		slash_count = 0

/datum/component/queen_delimb/proc/expire()
	qdel(src)

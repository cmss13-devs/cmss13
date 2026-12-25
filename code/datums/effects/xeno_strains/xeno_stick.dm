// A slowing effect that can be applied to humans or Xenos.
// Very simple: just updates the 'slowed' var for its duration

// As to why this is an effect and I'm not just updating the 'slowed' var wherever necessary:
// for a lot of MOBA xenos things, you need to check the originator of a status effect
// not just that one is applied
// or else you'd get crushers combo-ing off of effects applied by a lurker
// applies to HUDs as well

/datum/effects/xeno_stick
	effect_name = "stick"
	duration = null
	flags = DEL_ON_DEATH | INF_DURATION
	var/bonus_damage = 15 // Innate
	var/image/acid_overlay
	var/mob/living/carbon/xenomorph/ball_shooter

/datum/effects/xeno_stick/New(atom/atom, mob/from = null, last_dmg_source = null, ttl = 3.5 SECONDS, acid_stacks)
	. = ..(atom, from, last_dmg_source)

	bonus_damage += acid_stacks
	ball_shooter = from

	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), ttl)

	acid_overlay = image(image('icons/obj/items/weapons/grenade.dmi', "neuro_nade_active"))

	atom.overlays += acid_overlay

/datum/effects/xeno_stick/validate_atom(atom/atom)
	if (!ishuman(atom) && !isxeno(atom))
		return FALSE

	. = ..()

/datum/effects/xeno_stick/process_mob()
	. = ..()
	if(!.)
		return FALSE

	var/mob/living/carbon/affected_mob = affected_atom
	affected_mob.adjust_effect(1.1, SLOW) // Walking explosive
	return TRUE

/datum/effects/xeno_stick/Destroy()

	affected_atom.overlays -= acid_overlay
	var/obj/item/explosive/grenade/xeno_acid_grenade/instant/grenade = new (get_turf(affected_atom), bonus_damage, ball_shooter)
	. = ..()

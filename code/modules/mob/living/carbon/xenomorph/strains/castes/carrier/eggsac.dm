/datum/xeno_strain/eggsac
	name = CARRIER_EGGSAC
	summary = "Carry up to twelve eggs and place them farther away. Spend plasma to produce eggs and support nearby sisters with stronger pheromones."
	description = "In exchange for our ability to store huggers and place traps, we gain strong pheromones, and the ability to lay eggs by using our plasma stores. In addition, we can now carry twelve eggs at once and can place eggs one pace further than normal. \n\nWe can also place a small number of fragile eggs on normal weeds. These eggs have a lifetime of five minutes while we remain within 14 tiles, or one minute if we leave this range."
	flavor_description = "An egg is always an adventure; the next one may be different."
	icon_state_prefix = "Eggsac"
	phero_mod = XENO_PHERO_MOD_LARGE // praetorian level pheromones

	actions_to_remove = list(
		/datum/action/xeno_action/activable/throw_hugger,
		/datum/action/xeno_action/onclick/place_trap,
		/datum/action/xeno_action/activable/retrieve_egg, // readding it so it gets at the end of the ability list
		/datum/action/xeno_action/onclick/set_hugger_reserve,
	)
	actions_to_add = list(
		/datum/action/xeno_action/active_toggle/generate_egg,
		/datum/action/xeno_action/activable/retrieve_egg, // readding it so it gets at the end of the ability list
	)

	behavior_delegate_type = /datum/behavior_delegate/carrier_eggsac

/datum/xeno_strain/eggsac/apply_strain(mob/living/carbon/xenomorph/carrier/carrier)
	..() // stat modifiers
	carrier.plasma_types = list(PLASMA_EGG)
<<<<<<< HEAD
	carrier.recalculate_plasma()
	carrier.recalculate_pheromones()
=======
>>>>>>> 9fb3473bc301f4af755c5a779177c0592b723208

	if(carrier.huggers_cur)
		playsound(carrier.loc, 'sound/voice/alien_facehugger_dies.ogg', 25, TRUE)
	carrier.huggers_cur = 0
	carrier.huggers_max = 0
	carrier.update_hugger_overlays()
	carrier.eggs_max = 12
	carrier.egg_planting_range = 2
	carrier.update_eggsac_overlays()

#define EGGSAC_OFF_WEED_EGGCAP 4
#define EGGSAC_EGG_SUSTAIN_DISTANCE 14

/datum/behavior_delegate/carrier_eggsac
	name = "Eggsac Carrier Behavior Delegate"
	///List of /obj/effect/alien/egg/carrier_egg sustained by the carrier on normal weeds
	var/list/eggs_sustained = list()
	///Total number of eggs which can be sustained defined as EGGSAC_OFF_WEED_EGGCAP
	var/egg_sustain_cap = EGGSAC_OFF_WEED_EGGCAP
	///Distance from the egg that the carrier can go before it stops sustaining it
	var/sustain_distance = EGGSAC_EGG_SUSTAIN_DISTANCE

/datum/behavior_delegate/carrier_eggsac/append_to_stat()
	. = list()
	. += "Eggs sustained: [length(eggs_sustained)] / [egg_sustain_cap]"

/datum/behavior_delegate/carrier_eggsac/on_update_icons()
	var/mob/living/carbon/xenomorph/carrier/bound_carrier = bound_xeno
	bound_carrier.update_eggsac_overlays()

/datum/behavior_delegate/carrier_eggsac/on_life()
	if(length(eggs_sustained) > egg_sustain_cap)
		var/obj/effect/alien/egg/carrier_egg/my_egg = eggs_sustained[1]
		if(my_egg)
			remove_egg_owner(my_egg)
			my_egg.start_unstoppable_decay()
			to_chat(bound_xeno, SPAN_XENOWARNING("We can only sustain [egg_sustain_cap] eggs off hive weeds! Our oldest placed egg is decaying rapidly."))

	for(var/obj/effect/alien/egg/carrier_egg/my_egg as anything in eggs_sustained)
		//Get the distance from us to our sustained egg
		if(get_dist(bound_xeno, my_egg) <= sustain_distance)
			my_egg.last_refreshed = world.time
		else
			my_egg.check_decay()

///Remove owner of egg
/datum/behavior_delegate/carrier_eggsac/proc/remove_egg_owner(obj/effect/alien/egg/carrier_egg/egg)
	if(!egg.owner || egg.owner != bound_xeno)
		return
	eggs_sustained -= egg
	egg.owner = null

/datum/behavior_delegate/carrier_eggsac/handle_death(mob/M)
	for(var/obj/effect/alien/egg/carrier_egg/my_egg as anything in eggs_sustained)
		remove_egg_owner(my_egg)
		my_egg.start_unstoppable_decay()

	M.visible_message(SPAN_XENOWARNING("[M] throes as its eggsac bursts into a mess of acid!"))
	playsound(M.loc, 'sound/effects/alien_egg_burst.ogg', 25, TRUE)

///Remove all references to src in eggs_sustained
/datum/behavior_delegate/carrier_eggsac/Destroy()
	for(var/obj/effect/alien/egg/carrier_egg/my_egg as anything in eggs_sustained)
		my_egg.owner = null
	return ..()

/datum/action/xeno_action/active_toggle/generate_egg
	ability_stats_type = /datum/xeno_ability_stats/generate_egg
	ability_description = "Use plasma to produce eggs for the hive."
	name = "Generate Eggs (50)"
	action_icon_state = "lay_egg"
	action_type = XENO_ACTION_CLICK
	plasma_cost = 50
	plasma_use_per_tick = 15

	action_start_message = "We start forming eggs."
	action_end_message = "We don't have enough plasma to support forming eggs."
	var/egg_generation_progress = 0

	ability_primacy = XENO_PRIMARY_ACTION_3

XENO_ABILITY_STATS(generate_egg, datum/action/xeno_action/active_toggle/generate_egg)
	return list(
		XENO_STAT_VALUE("Upkeep while producing", XENO_ABILITY_VALUE(ability, plasma_use_per_tick), "plasma", " plasma per life tick."),
	)

/datum/action/xeno_action/active_toggle/generate_egg/should_use_plasma()
	. = FALSE
	var/mob/living/carbon/xenomorph/carrier/xeno = owner
	if(!xeno)
		return
	if(xeno.eggs_cur < xeno.eggs_max)
		return TRUE

/datum/action/xeno_action/active_toggle/generate_egg/life_tick()
	. = ..()
	if(.)
		var/mob/living/carbon/xenomorph/carrier/xeno = owner
		if(!xeno)
			return
		if(xeno.eggs_cur < xeno.eggs_max)
			egg_generation_progress++
			if(egg_generation_progress >= 15)
				egg_generation_progress = 0
				xeno.eggs_cur++
				to_chat(xeno, SPAN_XENONOTICE("We generate an egg. Now sheltering: [xeno.eggs_cur] / [xeno.eggs_max]."))
				xeno.behavior_delegate?.on_update_icons()

#undef EGGSAC_OFF_WEED_EGGCAP
#undef EGGSAC_EGG_SUSTAIN_DISTANCE


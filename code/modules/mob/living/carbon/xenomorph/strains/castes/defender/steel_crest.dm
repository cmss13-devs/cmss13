/datum/xeno_strain/steel_crest
	name = DEFENDER_STEELCREST
	summary = "Stay mobile while fortified. Your headbutt hits harder and pushes farther, but your slashes deal slightly less damage."
	description = "We trade our tail sweep and a small amount of our slash damage for slightly increased headbutt knockback and damage and the ability to slowly move and headbutt while fortified. Along with this, we gain a unique ability called Soak, which we use to accumulate damage and use it to recover a slight amount of health and refresh our tail slam."
	flavor_description = "This one, like my will, is indomitable. It will become my steel crest against all that defy me."
	icon_state_prefix = "Steelcrest"
	damage_mod = -XENO_DAMAGE_MOD_VERY_SMALL

	actions_to_remove = list(
		/datum/action/xeno_action/activable/headbutt,
		/datum/action/xeno_action/activable/fortify,
		/datum/action/xeno_action/onclick/tail_sweep,
	)
	actions_to_add = list(
		/datum/action/xeno_action/activable/headbutt/steel_crest,
		/datum/action/xeno_action/onclick/soak,
		/datum/action/xeno_action/activable/fortify/steel_crest,
	)

	behavior_delegate_type = /datum/behavior_delegate/defender_steelcrest

/datum/xeno_strain/steel_crest/apply_strain(mob/living/carbon/xenomorph/defender/defender)
	..()
	defender.damage_modifier -= XENO_DAMAGE_MOD_VERY_SMALL
	defender.recalculate_stats()

/datum/behavior_delegate/defender_steelcrest
	name = "Defender Steelcrest Behavior Delegate"

	// Used by append_to_start()
	var/front_armor = 0
	var/armor_buff = 0
	var/speed_debuff = 0
	var/fortify_armor = 0
	var/fortify_speed = 0

/datum/behavior_delegate/defender_steelcrest/append_to_stat()
	ats_steelcrest()
	. = list()
	. += "Walking Speed: -[(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_CREST) ? (speed_debuff * 100) : 0) + (HAS_TRAIT(bound_xeno, TRAIT_ABILITY_FORTIFY) ? (fortify_speed * 100) : 0)]%"
	. += "Armor Increase: +[(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_CREST) ? armor_buff : 0) + (HAS_TRAIT(bound_xeno, TRAIT_ABILITY_FORTIFY) ? fortify_armor : 0)]"
	. += "Front Armor: +[HAS_TRAIT(bound_xeno, TRAIT_ABILITY_FORTIFY) ? front_armor : 0]"
	. += "Explosion Stun: [bound_xeno.small_explosives_stun ? "Yes" : "No"]"

/datum/behavior_delegate/defender_steelcrest/proc/ats_steelcrest()
	var/datum/action/xeno_action/activable/fortify/steel_crest/ability_action = get_action(bound_xeno, /datum/action/xeno_action/activable/fortify/steel_crest)
	front_armor = ability_action.frontal_armor
	fortify_armor = ability_action.armor_buff
	fortify_speed = ability_action.walk_speed

	var/datum/action/xeno_action/onclick/toggle_crest/crest_action = get_action(bound_xeno, /datum/action/xeno_action/onclick/toggle_crest)
	armor_buff = crest_action.armor_buff
	speed_debuff = crest_action.speed_debuff

/datum/behavior_delegate/defender_steelcrest/on_update_icons()
	if(bound_xeno.stat == DEAD)
		return

	if(!HAS_TRAIT(bound_xeno, TRAIT_INCAPACITATED) && !HAS_TRAIT(bound_xeno, TRAIT_FLOORED))
		if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_FORTIFY) && bound_xeno.health > 0)
			bound_xeno.icon_state = "[bound_xeno.get_strain_icon()] Defender Fortify"
			return TRUE

		if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_CREST) && bound_xeno.health > 0)
			bound_xeno.icon_state = "[bound_xeno.get_strain_icon()] Defender Crest"
			return TRUE

	else
		bound_xeno.icon_state = "[bound_xeno.get_strain_icon()] Defender Knocked Down"

// Steel crest override
/datum/action/xeno_action/activable/fortify/steel_crest/apply_modifiers(mob/living/carbon/xenomorph/xeno, fortify_state)
	if(fortify_state)
		xeno.armor_deflection_buff += armor_buff
		xeno.armor_explosive_buff += explosion_res
		xeno.ability_speed_modifier += walk_speed
		xeno.damage_modifier -= XENO_DAMAGE_MOD_SMALL
	else
		xeno.armor_deflection_buff -= armor_buff
		xeno.armor_explosive_buff -= explosion_res
		xeno.ability_speed_modifier -= walk_speed
		xeno.damage_modifier += XENO_DAMAGE_MOD_SMALL


/datum/action/xeno_action/onclick/soak/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/steelcrest = owner

	XENO_ACTION_CHECK_USE_PLASMA(steelcrest)

	RegisterSignal(steelcrest, COMSIG_MOB_TAKE_DAMAGE, PROC_REF(damage_accumulate))
	addtimer(CALLBACK(src, PROC_REF(stop_accumulating)), 6 SECONDS)
	start_duration_display(6 SECONDS)

	steelcrest.balloon_alert(steelcrest, "begins to tank incoming damage!")

	to_chat(steelcrest, SPAN_XENONOTICE("We begin to tank incoming damage!"))

	steelcrest.add_filter("steelcrest_enraging", 1, list("type" = "outline", "color" = "#421313", "size" = 1))

	apply_cooldown()
	return ..()


/datum/action/xeno_action/onclick/soak/proc/damage_accumulate(owner, damage_data, damage_type)
	SIGNAL_HANDLER

	damage_accumulated += damage_data["damage"]

	if(damage_accumulated >= damage_threshold)
		addtimer(CALLBACK(src, PROC_REF(enraged), owner))
		UnregisterSignal(owner, COMSIG_MOB_TAKE_DAMAGE) // Two Unregistersignal because if the enrage proc doesn't happen, then it needs to stop counting

/datum/action/xeno_action/onclick/soak/proc/stop_accumulating()
	UnregisterSignal(owner, COMSIG_MOB_TAKE_DAMAGE)

	end_duration_display()
	damage_accumulated = 0
	to_chat(owner, SPAN_XENONOTICE("We stop taking incoming damage."))
	owner.remove_filter("steelcrest_enraging")

/datum/action/xeno_action/onclick/soak/proc/enraged()

	end_duration_display()
	owner.remove_filter("steelcrest_enraging")
	owner.add_filter("steelcrest_enraged", 1, list("type" = "outline", "color" = "#ad1313", "size" = 1))
	owner.visible_message(SPAN_XENOWARNING("[owner] gets enraged and their carapace start to rapidly mend!"), SPAN_XENOWARNING("We feel enraged after taking in oncoming damage! Our tail slam's cooldown is reset and our carapace start to rapidly mend!"))
	owner.flick_heal_overlay(3 SECONDS, "#00B800")

	var/mob/living/carbon/xenomorph/enraged_mob = owner
	enraged_mob.gain_health(75) // pretty reasonable amount of health recovered

	// Check actions list for tail slam and reset it's cooldown if it's there
	var/datum/action/xeno_action/activable/tail_stab/slam/slam_action = locate() in owner.actions

	if(slam_action && !slam_action.action_cooldown_check())
		slam_action.end_cooldown()

	addtimer(CALLBACK(src, PROC_REF(remove_enrage), owner), 3 SECONDS)


/datum/action/xeno_action/onclick/soak/proc/remove_enrage()
	owner.remove_filter("steelcrest_enraged")


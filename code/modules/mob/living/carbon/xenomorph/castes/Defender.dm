/datum/caste_datum/defender
	caste_type = XENO_CASTE_DEFENDER
	playstyle = "Lower your crest to gain armor and resist knockback while moving slowly. Fortify to hold ground, then leave the stance to headbutt targets away or sweep enemies off your flanks."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab/slam,
		/datum/action/xeno_action/onclick/toggle_crest,
		/datum/action/xeno_action/activable/headbutt,
		/datum/action/xeno_action/onclick/tail_sweep,
		/datum/action/xeno_action/activable/fortify,
	)
	caste_desc = "A sturdy front line combatant."
	tier = 1

	melee_damage_lower = XENO_DAMAGE_TIER_2
	melee_damage_upper = XENO_DAMAGE_TIER_3
	melee_vehicle_damage = XENO_DAMAGE_TIER_3
	max_health = XENO_HEALTH_TIER_6
	plasma_gain = XENO_PLASMA_GAIN_TIER_9
	plasma_max = XENO_PLASMA_TIER_1
	xeno_explosion_resistance = XENO_EXPLOSIVE_ARMOR_TIER_7
	armor_deflection = XENO_ARMOR_TIER_4
	evasion = XENO_EVASION_NONE
	speed = XENO_SPEED_TIER_6

	evolves_to = list(XENO_CASTE_WARRIOR)
	deevolves_to = list(XENO_CASTE_LARVA)
	can_vent_crawl = 0

	available_strains = list(/datum/xeno_strain/steel_crest)
	behavior_delegate_type = /datum/behavior_delegate/defender_base

	tackle_min = 2
	tackle_max = 4

	minimum_evolve_time = 4 MINUTES

	minimap_icon = "defender"
	organ_type = /obj/item/organ/xeno/defender

/mob/living/carbon/xenomorph/defender
	caste_type = XENO_CASTE_DEFENDER
	name = XENO_CASTE_DEFENDER
	desc = "A alien with an armored crest."
	icon = 'icons/mob/xenos/castes/tier_1/defender.dmi'
	icon_size = 64
	icon_state = "Defender Walking"
	pixel_x = -16
	old_x = -16
	tier = 1


	icon_xeno = 'icons/mob/xenos/castes/tier_1/defender.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_1/defender.dmi'

	weed_food_icon = 'icons/mob/xenos/weeds_64x64.dmi'
	weed_food_states = list("Defender_1","Defender_2","Defender_3")
	weed_food_states_flipped = list("Defender_1","Defender_2","Defender_3")

	skull = /obj/item/skull/defender
	pelt = /obj/item/pelt/defender

/obj/item/organ/xeno/defender
	name = "defender heart"
	icon_state = "heart_t1"
	item_state = "heart_t1"
	research_value = 1000

	xeno_organ_flags = XENO_ORGAN_WEAK|XENO_ORGAN_HARDENED


/mob/living/carbon/xenomorph/defender/handle_special_state()
	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY))
		return TRUE
	if(HAS_TRAIT(src, TRAIT_ABILITY_CREST))
		return TRUE
	return FALSE

/mob/living/carbon/xenomorph/defender/handle_special_wound_states(severity)
	. = ..()
	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY))
		return "Defender_fortify_[severity]"
	if(HAS_TRAIT(src, TRAIT_ABILITY_CREST))
		return "Defender_crest_[severity]"

/mob/living/carbon/xenomorph/defender/handle_special_backpack_states()
	. = ..()
	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY))
		return " Fortify"
	if(HAS_TRAIT(src, TRAIT_ABILITY_CREST))
		return " Crest"

/mob/living/carbon/xenomorph/defender/ex_act()
	. = ..()
	if(HAS_TRAIT(src, TRAIT_INCAPACITATED) && HAS_TRAIT(src, TRAIT_FLOORED))
		if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY))
			var/datum/action/xeno_action/activable/fortify/fortify_used = get_action(src, /datum/action/xeno_action/activable/fortify)
			fortify_used.stop_fortify()

/mob/living/carbon/xenomorph/defender/death()
	var/datum/action/xeno_action/activable/fortify/fortify_used = get_action(src, /datum/action/xeno_action/activable/fortify)
	if(HAS_TRAIT(src, TRAIT_ABILITY_FORTIFY))
		fortify_used.stop_fortify()

	var/datum/action/xeno_action/onclick/toggle_crest/crest_used = get_action(src, /datum/action/xeno_action/onclick/toggle_crest)
	if(HAS_TRAIT(src, TRAIT_ABILITY_CREST))
		crest_used.stop_crest()

	return ..()


/datum/behavior_delegate/defender_base
	name = "Base Defender Behavior Delegate"

	// Used by append_to_start()
	var/front_armor = 0
	var/armor_buff = 0
	var/speed_debuff = 0
	var/fortify_armor = 0

/datum/behavior_delegate/defender_base/append_to_stat()
	ats_defender()
	. = list()
	. += "Walking Speed: -[HAS_TRAIT(bound_xeno, TRAIT_ABILITY_CREST) ? (speed_debuff * 100) : 0]%"
	. += "Armor Increase: +[(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_CREST) ? armor_buff : 0) + (HAS_TRAIT(bound_xeno, TRAIT_ABILITY_FORTIFY) ? fortify_armor : 0)]"
	. += "Front Armor: +[HAS_TRAIT(bound_xeno, TRAIT_ABILITY_FORTIFY) ? front_armor : 0]"
	. += "Explosion Stun: [bound_xeno.small_explosives_stun ? "Yes" : "No"]"

/datum/behavior_delegate/defender_base/proc/ats_defender()
	var/datum/action/xeno_action/activable/fortify/ability_action = get_action(bound_xeno, /datum/action/xeno_action/activable/fortify)
	front_armor = ability_action.frontal_armor
	fortify_armor = ability_action.armor_buff

	var/datum/action/xeno_action/onclick/toggle_crest/crest_action = get_action(bound_xeno, /datum/action/xeno_action/onclick/toggle_crest)
	armor_buff = crest_action.armor_buff
	speed_debuff = crest_action.speed_debuff

/datum/behavior_delegate/defender_base/on_update_icons()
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


/datum/action/xeno_action/onclick/toggle_crest/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_FORTIFY))
		to_chat(xeno, SPAN_XENOWARNING("We cannot use crest while fortified."))
		return

	XENO_ACTION_CHECK(xeno)

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_CREST))
		stop_crest()
	else
		start_crest()

	return ..()

/datum/action/xeno_action/onclick/toggle_crest/proc/start_crest()
	var/mob/living/carbon/xenomorph/xeno = owner

	var/datum/action/xeno_action/activable/headbutt/defender_headbutt = get_action(xeno, /datum/action/xeno_action/activable/headbutt)

	RegisterSignal(owner, COMSIG_MOB_STATCHANGE, PROC_REF(unconscious_check))
	ADD_TRAIT(xeno, TRAIT_ABILITY_CREST, TRAIT_SOURCE_ABILITY("crest"))
	to_chat(xeno, SPAN_XENOWARNING("We lower our crest."))
	xeno.ability_speed_modifier += speed_debuff
	xeno.armor_deflection_buff += armor_buff
	xeno.mob_size = MOB_SIZE_BIG //knockback immune
	if(xeno.selected_ability != src)
		button.icon_state = "template_active"
	defender_headbutt.display_buffed = TRUE
	xeno.update_icons()
	apply_cooldown()

/datum/action/xeno_action/onclick/toggle_crest/proc/stop_crest()
	var/mob/living/carbon/xenomorph/xeno = owner

	var/datum/action/xeno_action/activable/headbutt/defender_headbutt = get_action(xeno, /datum/action/xeno_action/activable/headbutt)

	UnregisterSignal(owner, COMSIG_MOB_STATCHANGE)
	REMOVE_TRAIT(xeno, TRAIT_ABILITY_CREST, TRAIT_SOURCE_ABILITY("crest"))
	to_chat(xeno, SPAN_XENOWARNING("We raise our crest."))
	xeno.ability_speed_modifier -= speed_debuff
	xeno.armor_deflection_buff -= armor_buff
	xeno.mob_size = MOB_SIZE_XENO //no longer knockback immune
	if(xeno.selected_ability != src)
		button.icon_state = "template_xeno"
	defender_headbutt.display_buffed = FALSE
	xeno.update_icons()
	apply_cooldown()



// Defender Headbutt
/datum/action/xeno_action/activable/headbutt/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/fendy = owner

	if(!isxeno_human(target_atom) || fendy.can_not_harm(target_atom))
		return

	XENO_ACTION_CHECK_USE_PLASMA(fendy)

	if(HAS_TRAIT(fendy, TRAIT_ABILITY_FORTIFY) && !usable_while_fortified)
		to_chat(fendy, SPAN_XENOWARNING("We cannot use headbutt while fortified."))
		return

	var/mob/living/carbon/carbone = target_atom
	if(carbone.stat == DEAD)
		return

	if(HAS_TRAIT(fendy, TRAIT_LAUNCHED))
		return

	var/fortify = HAS_TRAIT(fendy, TRAIT_ABILITY_FORTIFY)
	var/crest_defense = HAS_TRAIT(fendy, TRAIT_ABILITY_CREST)

	var/distance = get_dist(fendy, carbone)

	var/max_distance = 3 - (crest_defense ? 2 : 0)

	if(distance > max_distance)
		return

	if(!check_and_use_plasma_owner())
		return

	if(!crest_defense && distance > 1)
		launch_with_dash_smoke(get_step_towards(carbone, fendy), 3, SPEED_SLOW, fendy, tracking = TRUE)
		if(!fendy.Adjacent(carbone))
			return

	carbone.last_damage_data = create_cause_data(fendy.caste_type, fendy)
	fendy.visible_message(SPAN_XENOWARNING("[fendy] rams [carbone] with its armored crest!"),
	SPAN_XENOWARNING("We ram [carbone] with our armored crest!"))

	if(carbone.stat != DEAD && (!(carbone.status_flags & XENO_HOST) || !HAS_TRAIT(carbone, TRAIT_NESTED)))
		// -10 damage if their crest is down.
		var/damage = base_damage - (crest_defense ? lowered_crest_damage_penalty : 0)
		carbone.apply_armoured_damage(get_xeno_damage_slash(carbone, damage), ARMOR_MELEE, BRUTE, "chest", 5)

	var/facing = get_dir(fendy, carbone)
	var/headbutt_distance = knockback_distance + (crest_defense ? lowered_crest_extra_knockback : 0) + (fortify ? 2 : 0)

	// Hmm today I will kill a marine while looking away from them
	fendy.face_atom(carbone)
	fendy.animation_attack_on(carbone)
	fendy.flick_attack_overlay(carbone, "punch")
	fendy.throw_carbon(carbone, facing, headbutt_distance, SPEED_SLOW, shake_camera = FALSE, immobilize = FALSE)
	playsound(carbone,'sound/weapons/alien_claw_block.ogg', 50, 1)
	apply_cooldown()
	return ..()



// Defender Tail Sweep
/datum/action/xeno_action/onclick/tail_sweep/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return

	XENO_ACTION_CHECK(xeno)

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_FORTIFY))
		to_chat(xeno, SPAN_XENOWARNING("We cannot use tail swipe while fortified."))
		return

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_CREST))
		xeno.balloon_alert(xeno, "our crest is lowered!", text_color = "#7d32bb", delay = 1 SECONDS)
		return

	xeno.visible_message(SPAN_XENOWARNING("[xeno] sweeps its tail in a wide circle!"),
	SPAN_XENOWARNING("We sweep our tail in a wide circle!"))

	XENO_ACTION_CHECK_USE_PLASMA(xeno)

	xeno.spin_circle()
	xeno.emote("tail")

	for(var/mob/living/carbon/human in orange(sweep_range, get_turf(xeno)))
		if(!isxeno_human(human) || xeno.can_not_harm(human))
			continue
		if(human.stat == DEAD)
			continue
		if(HAS_TRAIT(human, TRAIT_NESTED))
			continue
		step_away(human, xeno, sweep_range, 2)
		xeno.flick_attack_overlay(human, "punch")
		human.last_damage_data = create_cause_data(xeno.caste_type, xeno)
		human.apply_armoured_damage(get_xeno_damage_slash(xeno, base_damage), ARMOR_MELEE, BRUTE)
		shake_camera(human, 2, 1)

		if(human.mob_size < MOB_SIZE_BIG)
			human.apply_effect(get_xeno_stun_duration(human, knockdown_duration), WEAKEN)

		to_chat(human, SPAN_XENOWARNING("You are struck by [xeno]'s tail sweep!"))
		playsound(human,'sound/weapons/alien_claw_block.ogg', 50, 1)

	apply_cooldown()
	return ..()



// Defender Fortify
/datum/action/xeno_action/activable/fortify/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_CREST))
		xeno.balloon_alert(xeno, "our crest is lowered!", text_color = "#7d32bb", delay = 1 SECONDS)
		return

	XENO_ACTION_CHECK(xeno)

	playsound(get_turf(xeno), 'sound/effects/stonedoor_openclose.ogg', 30, 1)

	if(HAS_TRAIT(xeno, TRAIT_ABILITY_FORTIFY))
		stop_fortify()
	else
		start_fortify()

	return ..()

/datum/action/xeno_action/activable/fortify/action_activate()
	. = ..()
	..()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(HAS_TRAIT(xeno, TRAIT_ABILITY_FORTIFY) && xeno.selected_ability != src)
		button.icon_state = "template_active"

/datum/action/xeno_action/activable/fortify/action_deselect()
	..()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(HAS_TRAIT(xeno, TRAIT_ABILITY_FORTIFY))
		button.icon_state = "template_active"

/datum/action/xeno_action/activable/fortify/proc/start_fortify()
	var/mob/living/carbon/xenomorph/xeno = owner

	RegisterSignal(owner, COMSIG_MOB_STATCHANGE, PROC_REF(unconscious_check))
	RegisterSignal(xeno, COMSIG_XENO_PRE_CALCULATE_ARMOURED_DAMAGE_PROJECTILE, PROC_REF(check_directional_projectile_armor))

	ADD_TRAIT(xeno, TRAIT_ABILITY_FORTIFY, TRAIT_SOURCE_ABILITY("fortify"))
	to_chat(xeno, SPAN_XENOWARNING("We tuck ourselves into a defensive stance."))
	if(xeno.selected_ability != src)
		button.icon_state = "template_active"

	apply_modifiers(xeno, TRUE)
	xeno.mob_size = MOB_SIZE_IMMOBILE //knockback immune
	xeno.mob_flags &= ~SQUEEZE_UNDER_VEHICLES

	xeno.update_icons()
	apply_cooldown()

/datum/action/xeno_action/activable/fortify/proc/stop_fortify()
	var/mob/living/carbon/xenomorph/xeno = owner

	UnregisterSignal(owner, COMSIG_MOB_STATCHANGE)
	UnregisterSignal(xeno, COMSIG_XENO_PRE_CALCULATE_ARMOURED_DAMAGE_PROJECTILE)

	REMOVE_TRAIT(xeno, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Fortify"))
	REMOVE_TRAIT(xeno, TRAIT_ABILITY_FORTIFY, TRAIT_SOURCE_ABILITY("fortify"))
	to_chat(xeno, SPAN_XENOWARNING("We resume our normal stance."))
	if(xeno.selected_ability != src)
		button.icon_state = "template_xeno"

	apply_modifiers(xeno, FALSE)
	xeno.anchored = FALSE
	xeno.mob_size = MOB_SIZE_XENO //no longer knockback immune
	xeno.mob_flags |= SQUEEZE_UNDER_VEHICLES

	xeno.update_icons()
	apply_cooldown()

/datum/action/xeno_action/activable/fortify/proc/apply_modifiers(mob/living/carbon/xenomorph/xeno, fortify_state = FALSE)
	if(fortify_state)
		xeno.armor_deflection_buff += armor_buff
		xeno.armor_explosive_buff += explosion_res
		ADD_TRAIT(xeno, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Fortify"))
		xeno.anchored = TRUE
		xeno.small_explosives_stun = FALSE
	else
		xeno.armor_deflection_buff -= armor_buff
		xeno.armor_explosive_buff -= explosion_res
		xeno.small_explosives_stun = TRUE

/datum/action/xeno_action/activable/fortify/proc/check_directional_projectile_armor(mob/living/carbon/xenomorph/defendy, list/damagedata)
	SIGNAL_HANDLER
	var/projectile_direction = damagedata["direction"]
	// If the defender is facing the projectile.
	if(defendy.dir & REVERSE_DIR(projectile_direction))
		damagedata["armor"] += frontal_armor

/datum/action/xeno_action/onclick/toggle_crest/proc/unconscious_check()
	SIGNAL_HANDLER

	if(QDELETED(owner))
		return

	stop_crest()

/datum/action/xeno_action/activable/fortify/proc/unconscious_check()
	SIGNAL_HANDLER

	if(QDELETED(owner))
		return

	stop_fortify()

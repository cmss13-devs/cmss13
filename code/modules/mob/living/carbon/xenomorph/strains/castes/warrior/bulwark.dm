/datum/xeno_strain/bulwark
	name = WARRIOR_BULWARK
	summary = "Face incoming fire to make the most of your directional armor. You breach wired barricades more easily but move slower and take more melee damage."
	description = "We give up all of our normal abilities, as well as some damage, speed, and tackle reliability, and we take 50% more melee damage in exchange for plasma, slightly stronger explosive resistance, and directional defenses. We take 50% less damage from wired cades, have a 75% chance to strike enemies behind wired cades, and gain bonus directional armor with no directional-lock slowdown. Our Encasing Plates ability lets us enter a defensive stance that slows our movement and reduces tackle efficiency, but increases directional armor, makes us immune to knockbacks, and allows us to tear openings in walls. Plate Bash dashes up to 3 tiles and strikes a target; while encased, it instead launches the target up to 3 tiles away and knocks them down. Tail Swing trips enemies around us; if used on a grenade instead, it reflects it up to 3 tiles away with a reduced cooldown. Reflective Shield allows us to reflect bullets coming from the front back toward enemies for up to 6 seconds with a 100% reflection chance. While active, it locks our facing direction to the direction it was activated in. We can stop this ability at any time, but its minimum cooldown is 6 seconds, and each additional 1 second of use adds 2 seconds to the cooldown."
	flavor_description = "Where there's a sword, there's a shield."
	icon_state_prefix = "Bulwark"
	explosive_armor_mod = XENO_EXPLOSIVE_ARMOR_TIER_1
	health_mod = XENO_HEALTH_MOD_VERY_LARGE
	armor_mod = XENO_ARMOR_MOD_SMALL
	plasma_mod = XENO_PLASMA_TIER_2 // Normally has 0
	speed_mod = XENO_SPEED_SLOWMOD_TIER_8

	tackle_max_change = 1

	actions_to_remove = list(
		/datum/action/xeno_action/activable/warrior_punch,
		/datum/action/xeno_action/activable/lunge,
		/datum/action/xeno_action/activable/fling,
	)
	actions_to_add = list(
		/datum/action/xeno_action/onclick/toggle_plates, //1st
		/datum/action/xeno_action/activable/plate_bash, //2nd
		/datum/action/xeno_action/onclick/tail_swing, //3rd
		/datum/action/xeno_action/onclick/reflective_shield, //4th
	)

	behavior_delegate_type = /datum/behavior_delegate/warrior_bulwark

/datum/xeno_strain/bulwark/apply_strain(mob/living/carbon/xenomorph/warrior/warrior)
	..() // stat modifiers
	warrior.melee_vulnerability_mult += 1.5
	warrior.weed_food_states = list("Warrior_Bulwark_1","Warrior_Bulwark_2","Warrior_Bulwark_3")
	warrior.weed_food_states_flipped = list("Warrior_Bulwark_1","Warrior_Bulwark_2","Warrior_Bulwark_3")
	warrior.icon_gibbed_anim = "Bulwark gibbed-a"
	warrior.icon_gibbed = "Bulwark gibbed-a-corpse"
	warrior.damage_state_prefix = icon_state_prefix

//
// bulwark config
//

#define BULWARK_FRONTDIR_ARMOR 10
#define BULWARK_SIDEDIR_ARMOR 5
#define BULWARK_GRENADE_SWEEP_THROW 3
#define BULWARK_REFLECTION_CHANCE_FRONT 100
#define BULWARK_REFLECTED_BULLET_DAMAGE 0.5
#define BULWARK_REFLECTED_BULLET_ACCURACY 80

//
// Passive benefits
//

/datum/behavior_delegate/warrior_bulwark
	name = "Bulwark Warrior Behavior Delegate"

	var/frontal_armor = BULWARK_FRONTDIR_ARMOR
	var/sided_armor = BULWARK_SIDEDIR_ARMOR

	// Used by append_to_start()
	var/reflective_timer = -1

/datum/behavior_delegate/warrior_bulwark/append_to_stat()
	ats_bulwark()
	. = list()
	. += "Front Armor: +[frontal_armor]"
	. += "Side Armor: +[sided_armor]"
	if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_ENCLOSED_PLATES))
		. += "Encased Plates: -[XENO_DAMAGE_MOD_BULWARK] Claws Damage."
	if(reflective_timer != -1)
		. += "Reflective Plates Duration: [(BULWARK_REFLECTIVE_TIME - (world.time - reflective_timer)) / 10] seconds."
		return

/datum/behavior_delegate/warrior_bulwark/proc/ats_bulwark()
	var/datum/action/xeno_action/onclick/reflective_shield/ability_used = get_action(bound_xeno, /datum/action/xeno_action/onclick/reflective_shield)
	reflective_timer = ability_used.reflective_start_time

/datum/behavior_delegate/warrior_bulwark/add_to_xeno()
	RegisterSignal(bound_xeno, COMSIG_XENO_PRE_CALCULATE_ARMOURED_DAMAGE_PROJECTILE, PROC_REF(apply_directional_armor))

/datum/behavior_delegate/warrior_bulwark/proc/apply_directional_armor(mob/living/carbon/xenomorph/xeno_player, list/damagedata)
	SIGNAL_HANDLER
	var/projectile_direction = damagedata["direction"]
	if(xeno_player.dir & REVERSE_DIR(projectile_direction))
		damagedata["armor"] += frontal_armor
	else
		for(var/side_direction in get_perpen_dir(xeno_player.dir))
			if(projectile_direction == side_direction)
				damagedata["armor"] += sided_armor
				return

/datum/behavior_delegate/warrior_bulwark/on_update_icons()
	if(bound_xeno.stat == DEAD)
		return

	if(!HAS_TRAIT(bound_xeno, TRAIT_INCAPACITATED) && !HAS_TRAIT(bound_xeno, TRAIT_FLOORED))
		if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_REFLECTIVE_PLATES) && bound_xeno.health > 0)
			bound_xeno.icon_state = "[bound_xeno.get_strain_icon()] Warrior Shield Reflective"
			return TRUE

		if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_ENCLOSED_PLATES) && bound_xeno.health > 0)
			bound_xeno.icon_state = "[bound_xeno.get_strain_icon()] Warrior Shield"
			return TRUE

	else
		bound_xeno.icon_state = "[bound_xeno.get_strain_icon()] Warrior Shield Knocked Down"


/datum/behavior_delegate/warrior_bulwark/melee_attack_additional_effects_target(mob/living/carbon/carbon_target)
	if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_ENCLOSED_PLATES))
		bound_xeno.flick_attack_overlay(carbon_target, "punch") // We shmwack them with plates!

//
// 1st ability
//

/datum/action/xeno_action/onclick/toggle_plates/use_ability()
	var/mob/living/carbon/xenomorph/xeno_player = owner
	if(!istype(xeno_player))
		return

	XENO_ACTION_CHECK(xeno_player)

	var/datum/action/xeno_action/onclick/reflective_shield/ability_used = get_action(xeno_player, /datum/action/xeno_action/onclick/reflective_shield)
	if(HAS_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES))
		if(HAS_TRAIT(xeno_player, TRAIT_ABILITY_REFLECTIVE_PLATES))
			to_chat(xeno_player, SPAN_WARNING("We break our reflective stance!"))
			ability_used.reflective_safe_click_cooldown = -1
			ability_used.remove_reflective_shield()
		disengage_plates()
	else
		engage_plates()

	return ..()

/datum/action/xeno_action/onclick/toggle_plates/proc/engage_plates()
	var/mob/living/carbon/xenomorph/xeno_player = owner
	if(!istype(xeno_player))
		return

	var/datum/behavior_delegate/warrior_bulwark/behavior = xeno_player.behavior_delegate
	if(!istype(behavior))
		return

	RegisterSignal(xeno_player, COMSIG_XENO_ENTER_CRIT, PROC_REF(unconscious_check))
	RegisterSignal(xeno_player, COMSIG_MOB_DEATH, PROC_REF(unconscious_check))

	ADD_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES, TRAIT_SOURCE_ABILITY("enclosed_plates"))
	to_chat(xeno_player, SPAN_XENOWARNING("We raise our plates and form a shield!"))
	xeno_player.ability_speed_modifier += speed_debuff
	xeno_player.mob_size = MOB_SIZE_BIG //knockback immune
	button.icon_state = "template_active"
	behavior.frontal_armor += BULWARK_FRONTDIR_ARMOR
	behavior.sided_armor -= BULWARK_SIDEDIR_ARMOR
	xeno_player.damage_modifier -= XENO_DAMAGE_MOD_BULWARK
	xeno_player.tackle_min_modifier += 2

	xeno_player.recalculate_tackle()
	xeno_player.update_icons()
	apply_cooldown()

/datum/action/xeno_action/onclick/toggle_plates/proc/disengage_plates()
	var/mob/living/carbon/xenomorph/xeno_player = owner
	if(!istype(xeno_player))
		return

	var/datum/behavior_delegate/warrior_bulwark/behavior = xeno_player.behavior_delegate
	if(!istype(behavior))
		return

	UnregisterSignal(xeno_player, COMSIG_XENO_ENTER_CRIT)
	UnregisterSignal(xeno_player, COMSIG_MOB_DEATH)

	REMOVE_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES, TRAIT_SOURCE_ABILITY("enclosed_plates"))
	to_chat(xeno_player, SPAN_XENOWARNING("We lower our plates."))
	xeno_player.ability_speed_modifier -= speed_debuff
	xeno_player.mob_size = MOB_SIZE_XENO //no longer knockback immune
	button.icon_state = "template_xeno"
	behavior.frontal_armor -= BULWARK_FRONTDIR_ARMOR
	behavior.sided_armor += BULWARK_SIDEDIR_ARMOR
	xeno_player.damage_modifier += XENO_DAMAGE_MOD_BULWARK
	xeno_player.tackle_min_modifier -= 2

	xeno_player.recalculate_tackle()
	xeno_player.update_icons()
	apply_cooldown()

//
// 2nd ability
//

/datum/action/xeno_action/activable/plate_bash/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno_player = owner

	if(!isxeno_human(target_atom) || xeno_player.can_not_harm(target_atom))
		return

	if(!xeno_player.check_state())
		return

	if(!action_cooldown_check())
		return

	var/mob/living/carbon/carbon_target = target_atom
	if(carbon_target.stat == DEAD)
		return

	if(HAS_TRAIT(xeno_player, TRAIT_LAUNCHED))
		return

	var/distance = get_dist(xeno_player, carbon_target)
	var/max_distance = 2
	if(distance > max_distance)
		return

	if(!check_and_use_plasma_owner())
		return

	if(!HAS_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES) && distance > 1)
		launch_with_dash_smoke(get_step_towards(carbon_target, xeno_player), 2, SPEED_SLOW, xeno_player, tracking = TRUE)
		if(!xeno_player.Adjacent(carbon_target))
			return

	carbon_target.last_damage_data = create_cause_data(xeno_player.caste_type, xeno_player)
	var/facing = get_dir(xeno_player, carbon_target)

	if(HAS_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES))
		xeno_player.throw_carbon(carbon_target, facing, 3, SPEED_VERY_FAST, shake_camera = TRUE, immobilize = TRUE)
		carbon_target.KnockDown(1)
	else
		xeno_player.throw_carbon(carbon_target, facing, 1, SPEED_SLOW, shake_camera = TRUE, immobilize = FALSE)

	apply_custom_cooldown()

	if(carbon_target.stat != DEAD && (!(carbon_target.status_flags & XENO_HOST) || !HAS_TRAIT(carbon_target, TRAIT_NESTED)))
		carbon_target.apply_armoured_damage(get_xeno_damage_slash(carbon_target, base_damage), ARMOR_MELEE, BRUTE, "chest", 5)

	xeno_player.visible_message(SPAN_XENOWARNING("[xeno_player] dashes at [carbon_target] with its armored plates!"),
	SPAN_XENOWARNING("We dash at [carbon_target] with our armored plates!"))

	xeno_player.face_atom(carbon_target)
	xeno_player.animation_attack_on(carbon_target)
	xeno_player.flick_attack_overlay(carbon_target, "punch")
	playsound(carbon_target,'sound/weapons/alien_claw_block.ogg', 50, 1)

	return ..()

//
// 3rd ability
//

/datum/action/xeno_action/onclick/tail_swing/use_ability()
	var/mob/living/carbon/xenomorph/xeno_player = owner

	var/datum/action/xeno_action/onclick/reflective_shield/ability_used = get_action(xeno_player, /datum/action/xeno_action/onclick/reflective_shield)
	var/datum/action/xeno_action/onclick/toggle_plates/plates_used = get_action(xeno_player, /datum/action/xeno_action/onclick/toggle_plates)

	if(HAS_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES))
		if(HAS_TRAIT(xeno_player, TRAIT_ABILITY_REFLECTIVE_PLATES))
			to_chat(xeno_player, SPAN_WARNING("We break our reflective stance!"))
			ability_used.reflective_safe_click_cooldown = -1
			ability_used.remove_reflective_shield()
		to_chat(xeno_player, SPAN_WARNING("We break our defensive stance!"))
		plates_used.disengage_plates()

	xeno_player.visible_message(SPAN_XENOWARNING("[xeno_player] swings its tail in a wide circle!"),
	SPAN_XENOWARNING("We swing our tail in a wide circle!"))

	XENO_ACTION_CHECK_USE_PLASMA(xeno_player)

	xeno_player.spin_circle()
	playsound(xeno_player,'sound/effects/tail_swing.ogg', 25, 1)

	var/hit_enemy = FALSE
	for(var/mob/living/carbon/carbon_target in orange(swing_range, get_turf(xeno_player)))
		if(!isxeno_human(carbon_target) || xeno_player.can_not_harm(carbon_target))
			continue
		if(carbon_target.stat == DEAD)
			continue
		if(HAS_TRAIT(carbon_target, TRAIT_NESTED))
			continue

		hit_enemy = TRUE
		xeno_player.flick_attack_overlay(carbon_target, "punch")
		carbon_target.last_damage_data = create_cause_data(xeno_player.caste_type, xeno_player)
		carbon_target.apply_armoured_damage(get_xeno_damage_slash(xeno_player, 15), ARMOR_MELEE, BRUTE)
		shake_camera(carbon_target, 2, 1)

		if(carbon_target.mob_size < MOB_SIZE_BIG)
			carbon_target.apply_effect(get_xeno_stun_duration(carbon_target, 1), WEAKEN)

		to_chat(carbon_target, SPAN_XENOWARNING("You are tripped by [xeno_player]'s tail swing!"))
		playsound(carbon_target,'sound/weapons/alien_claw_block.ogg', 50, 1)

	var/hit_grenade = FALSE
	for(var/obj/item/explosive/grenade/grenade in orange(swing_range, get_turf(xeno_player)))
		hit_grenade = TRUE
		var/direction = get_dir(xeno_player, grenade)
		var/turf/target_destination = get_ranged_target_turf(grenade, direction, BULWARK_GRENADE_SWEEP_THROW)
		if(target_destination)
			grenade.throw_atom(target_destination, BULWARK_GRENADE_SWEEP_THROW, SPEED_FAST, grenade)
			playsound(xeno_player,'sound/effects/grenade_hit.ogg', 50, 1)

	if(!hit_enemy && hit_grenade)
		xeno_cooldown *= 0.3

	if(!hit_enemy && !hit_grenade)
		xeno_cooldown *= 0.3

	apply_custom_cooldown()

	return ..()

//
// 4th ability
//

/datum/action/xeno_action/onclick/reflective_shield/use_ability()
	var/mob/living/carbon/xenomorph/warrior/xeno_player = owner

	XENO_ACTION_CHECK(xeno_player)

	if(HAS_TRAIT(xeno_player, TRAIT_ABILITY_REFLECTIVE_PLATES))
		remove_reflective_shield()
		return

	if(!HAS_TRAIT(xeno_player, TRAIT_ABILITY_ENCLOSED_PLATES))
		xeno_player.balloon_alert(xeno_player, "we need to tense up our plates!", text_color = "#7d32bb", delay = 1 SECONDS)
		return

	if(!check_and_use_plasma_owner(80))
		return

	xeno_player.stop_pulling()
	ADD_TRAIT(xeno_player, TRAIT_ABILITY_REFLECTIVE_PLATES, TRAIT_SOURCE_ABILITY("reflective_plates"))
	xeno_player.flags_atom |= DIRLOCK
	xeno_player.update_icons()
	xeno_player.create_shield(BULWARK_REFLECTIVE_TIME, "shield2")
	button.icon_state = "template_active"
	reflective_start_time = world.time
	reflective_safe_click_cooldown = world.time + 1 SECONDS

	to_chat(xeno_player, SPAN_XENOWARNING("We adjust our plates and prepare for incoming frontal attacks!"))
	xeno_player.visible_message(SPAN_XENOWARNING("[xeno_player] locks its stance, focusing on incoming frontal attacks!"))

	if(reflective_shield_timer_id != TIMER_ID_NULL)
		deltimer(reflective_shield_timer_id)

	reflective_shield_timer_id = addtimer(CALLBACK(src, PROC_REF(remove_reflective_shield)), BULWARK_REFLECTIVE_TIME, TIMER_STOPPABLE)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/reflective_shield/proc/remove_reflective_shield()
	var/mob/living/carbon/xenomorph/warrior/xeno_player = owner

	var/datum/action/xeno_action/onclick/reflective_shield/ability_used = get_action(xeno_player, /datum/action/xeno_action/onclick/reflective_shield)
	if(!istype(ability_used))
		return

	if(!HAS_TRAIT(xeno_player, TRAIT_ABILITY_REFLECTIVE_PLATES))
		return

	if(world.time < ability_used.reflective_safe_click_cooldown)
		to_chat(xeno_player, SPAN_XENOWARNING("We need a moment before breaking our reflective stance!"))
		return

	REMOVE_TRAIT(xeno_player, TRAIT_ABILITY_REFLECTIVE_PLATES, TRAIT_SOURCE_ABILITY("reflective_plates"))
	xeno_player.flags_atom &= ~DIRLOCK
	xeno_player.update_icons()
	xeno_player.remove_suit_layer()
	button.icon_state = "template_xeno"
	to_chat(xeno_player, SPAN_XENOWARNING("We adjust our plates and stance back to normal."))

	if(ability_used.reflective_shield_timer_id != TIMER_ID_NULL)
		deltimer(ability_used.reflective_shield_timer_id)
		ability_used.reflective_shield_timer_id = TIMER_ID_NULL

	if(reflective_start_time > 0)
		var/used_ratio = round((world.time - reflective_start_time) / ability_used.duration, 0.1)
		ability_used.reflective_recharge_time = (BULWARK_REFLECTIVE_TIME * used_ratio * ability_used.reflective_refund_multiplier) + 6 SECONDS

	reflective_start_time = -1
	apply_cooldown_override(ability_used.reflective_recharge_time)

/mob/living/carbon/xenomorph/warrior/get_reflection_chance(obj/projectile/bullet)
	if(!HAS_TRAIT(src, TRAIT_ABILITY_REFLECTIVE_PLATES))
		return

	if(body_position == LYING_DOWN || stat == UNCONSCIOUS)
		return //we don't want to reflect bullets when we are laying down/unconscious.

	if(bullet.ammo.flags_ammo_behavior & (AMMO_SNIPER|AMMO_ROCKET|AMMO_XENO|AMMO_NO_DEFLECT|AMMO_SKIPS_ALIENS))
		return //we don't want to reflect sniper bullets, rockets, anti-reflection bullets, xeno bullets and friendly bullets.

	var/projectile_dir = 0

	if(!bullet.firer)
		return

	projectile_dir = bullet.dir

	if(src.dir & REVERSE_DIR(projectile_dir))
		return BULWARK_REFLECTION_CHANCE_FRONT

	for(var/side_dir in get_perpen_dir(src.dir))
		if(projectile_dir == side_dir)
			return 0

	return

//
// Custom Proc(s)
//

/datum/action/xeno_action/proc/apply_custom_cooldown()
	apply_cooldown()
	xeno_cooldown = initial(xeno_cooldown) //We revert cooldown back to original value (after it got applied)

/datum/action/xeno_action/onclick/toggle_plates/proc/unconscious_check()
	SIGNAL_HANDLER

	if(QDELETED(owner))
		return

	disengage_plates()

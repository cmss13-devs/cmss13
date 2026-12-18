/datum/caste_datum/ravager
	caste_type = XENO_CASTE_RAVAGER
	playstyle = "Each slash cuts 3 seconds from Charge's cooldown. Use Empower in a crowd to enhance Charge and Scissor Cut."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/pounce/charge,
		/datum/action/xeno_action/onclick/empower,
		/datum/action/xeno_action/activable/scissor_cut,
	)
	tier = 3

	melee_damage_lower = XENO_DAMAGE_TIER_6
	melee_damage_upper = XENO_DAMAGE_TIER_6
	melee_vehicle_damage = XENO_DAMAGE_TIER_7 //Queen and Ravs have extra multiplier when dealing damage in multitile_interaction.dm
	max_health = XENO_HEALTH_TIER_9
	plasma_gain = XENO_PLASMA_GAIN_TIER_9
	plasma_max = XENO_PLASMA_TIER_3
	xeno_explosion_resistance = XENO_EXPLOSIVE_ARMOR_TIER_8
	armor_deflection = XENO_ARMOR_TIER_2
	evasion = XENO_EVASION_NONE
	speed = XENO_SPEED_TIER_3
	heal_standing = 0.66

	tackle_min = 2
	tackle_max = 5
	tackle_chance = 35
	tacklestrength_min = 4
	tacklestrength_max = 5

	evolution_allowed = FALSE
	deevolves_to = list(XENO_CASTE_LURKER)
	caste_desc = "A brutal, devastating front-line attacker."
	attack_delay = -1

	available_strains = list(
		/datum/xeno_strain/berserker,
		/datum/xeno_strain/hedgehog,
	)
	behavior_delegate_type = /datum/behavior_delegate/ravager_base

	minimum_evolve_time = 15 MINUTES

	organ_type = /obj/item/organ/xeno/ravager

	minimap_icon = "ravager"

/mob/living/carbon/xenomorph/ravager
	caste_type = XENO_CASTE_RAVAGER
	name = XENO_CASTE_RAVAGER
	desc = "A huge, nasty red alien with enormous scythed claws."
	icon = 'icons/mob/xenos/castes/tier_3/ravager.dmi'
	icon_size = 64
	icon_state = "Ravager Walking"
	mob_size = MOB_SIZE_BIG
	drag_delay = 6 //pulling a big dead xeno is hard
	tier = 3
	pixel_x = -16
	old_x = -16
	claw_type = CLAW_TYPE_VERY_SHARP
	fire_immunity = FIRE_IMMUNITY_NO_DAMAGE|FIRE_IMMUNITY_XENO_FRENZY


	icon_xeno = 'icons/mob/xenos/castes/tier_3/ravager.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_3/ravager.dmi'

	weed_food_icon = 'icons/mob/xenos/weeds_64x64.dmi'
	mycelium_food_icon = 'icons/mob/pathogen/pathogen_weeds_64x64.dmi'
	weed_food_states = list("Ravager_1","Ravager_2","Ravager_3")
	weed_food_states_flipped = list("Ravager_1","Ravager_2","Ravager_3")

	skull = /obj/item/skull/ravager
	pelt = /obj/item/pelt/ravager

	water_config = /datum/water_overlay_config/xeno/medium/squatter

/obj/item/organ/xeno/ravager
	name = "ravager heart"
	icon_state = "heart_t3"
	item_state = "heart_t3"
	research_value = 3000

	xeno_organ_flags = XENO_ORGAN_STRONG|XENO_ORGAN_TACHYCARDIA|XENO_ORGAN_HARDENED

/mob/living/carbon/xenomorph/ravager/get_examine_text(mob/user)
	. = ..()
	if(isxeno(user) || isobserver(user))
		. += "[SPAN_DANGER("This one's dangerous claws make it very risky to tackle hosts.")]"

#define RAVAGER_SUPER_EMPOWER_DURATION 5 SECONDS
#define RAVAGER_WEAKER_SUPER_EMPOWER_DURATION 1.5 SECONDS

// Mutator delegate for base ravager
/datum/behavior_delegate/ravager_base
	var/shield_decay_time = 15 SECONDS // Time in deciseconds before our shield decays
	var/slash_charge_cdr = 3 SECONDS // Amount to reduce charge cooldown by per slash
	var/knockdown_amount = 1.6
	var/fling_distance = 3
	var/empower_targets = 0
	var/super_empower_threshold = 3
	var/dmg_buff_per_target = 2
	var/mid_charge = FALSE

	// Used by append_to_start()
	var/empower_check
	var/empower_range = 0
	var/max_empower_targets = 0
	var/super_empower_start_time = -1

/datum/behavior_delegate/ravager_base/melee_attack_modify_damage(original_damage, mob/living/carbon/carbon)
	var/damage_plus
	if(empower_targets)
		damage_plus = dmg_buff_per_target * empower_targets

	return original_damage + damage_plus

/datum/behavior_delegate/ravager_base/melee_attack_additional_effects_self()
	..()

	var/datum/action/xeno_action/activable/pounce/charge/charge_used = get_action(bound_xeno, /datum/action/xeno_action/activable/pounce/charge)
	if(!charge_used.action_cooldown_check())
		charge_used.reduce_cooldown(slash_charge_cdr)

/datum/behavior_delegate/ravager_base/append_to_stat()
	ats_ravager()
	. = list()
	. += "Bonus Slash Damage: [dmg_buff_per_target * empower_targets]"
	. += "Empower Range: [empower_range] Tiles."
	. += "Super Empower Threshold: [empower_targets]/[super_empower_threshold]"
	. += ""
	if(empower_check)
		. += "Charge CD reduction per Slash: [slash_charge_cdr/10] Seconds"
		. += "Super Empower Duration: [((RAVAGER_SUPER_EMPOWER_DURATION + RAVAGER_WEAKER_SUPER_EMPOWER_DURATION) - (world.time - super_empower_start_time)) / 10] Seconds"

/datum/behavior_delegate/ravager_base/proc/ats_ravager()
	var/datum/action/xeno_action/onclick/empower/ability_action = get_action(bound_xeno, /datum/action/xeno_action/onclick/empower)
	max_empower_targets = ability_action.max_targets
	empower_check = (empower_targets >= super_empower_threshold)
	empower_range = ability_action.empower_range

/datum/behavior_delegate/ravager_base/on_life()
	var/datum/xeno_shield/rav_shield
	for(var/datum/xeno_shield/xeno_shield in bound_xeno.xeno_shields)
		if(xeno_shield.shield_source == XENO_SHIELD_SOURCE_RAVAGER)
			rav_shield = xeno_shield
			break

	if(rav_shield && ((rav_shield.last_damage_taken + shield_decay_time) < world.time))
		QDEL_NULL(rav_shield)
		to_chat(bound_xeno, SPAN_XENODANGER("We feel our shield decay!"))
		bound_xeno.overlay_shields()

/datum/behavior_delegate/ravager_base/override_intent(mob/living/carbon/target_carbon)
	. = ..()

	if(!isxeno_human(target_carbon))
		return

	if(HAS_TRAIT(bound_xeno, TRAIT_ABILITY_POUNCE_CHARGE) && target_carbon)
		return INTENT_HARM

	// If the ravager fails RNG, they perform an accidental slash instead!
	if(bound_xeno.a_intent == INTENT_DISARM && prob(25)) // 1/4 chance
		if(bound_xeno.claw_restrained())
			bound_xeno.animation_attack_on(target_carbon)
			bound_xeno.visible_message(SPAN_NOTICE("[bound_xeno] almost slashes [target_carbon]!"),
			SPAN_XENONOTICE("We feel the strongest urge to destroy [target_carbon], but the Queen holds us back!"))
			return XENO_ATTACK_ACTION

		if(bound_xeno.can_not_harm(target_carbon, check_hive_flags=FALSE)) // We manually check hive_flags later
			bound_xeno.animation_attack_on(bound_xeno)
			bound_xeno.visible_message(SPAN_NOTICE("[bound_xeno] nibbles [target_carbon]."),
			SPAN_XENONOTICE("We nibble [bound_xeno]."))
			return XENO_ATTACK_ACTION

		if(bound_xeno.behavior_delegate && bound_xeno.behavior_delegate.handle_slash(bound_xeno))
			return XENO_NO_DELAY_ACTION

		if(target_carbon.stat == DEAD)
			to_chat(bound_xeno, SPAN_WARNING("[target_carbon] is dead. We need another target!"))
			return XENO_NO_DELAY_ACTION

		if(bound_xeno.caste && !bound_xeno.caste.is_intelligent)
			var/embryo_allied = FALSE
			if(target_carbon.status_flags & XENO_HOST)
				for(var/obj/item/alien_embryo/embryo in target_carbon)
					if(HIVE_ALLIED_TO_HIVE(bound_xeno.hivenumber, embryo.hivenumber))
						embryo_allied = TRUE
						break

			if(embryo_allied)
				if(HAS_TRAIT(bound_xeno, TRAIT_NESTED))
					bound_xeno.animation_attack_on(target_carbon)
					bound_xeno.visible_message(SPAN_NOTICE("[bound_xeno] nibbles [target_carbon]."),
					SPAN_XENONOTICE("Lower our claws! [target_carbon] has a sister inside!"))
					return XENO_NO_DELAY_ACTION
				if(!HAS_FLAG(bound_xeno.hive.hive_flags, XENO_SLASH_INFECTED))
					bound_xeno.animation_attack_on(target_carbon)
					bound_xeno.visible_message(SPAN_NOTICE("[bound_xeno] nibbles [target_carbon]."),
					SPAN_XENONOTICE("Lower our claws! [target_carbon] has a sister inside!"))
					return XENO_ATTACK_ACTION
			if(!HAS_FLAG(bound_xeno.hive.hive_flags, XENO_SLASH_NORMAL))
				bound_xeno.animation_attack_on(target_carbon)
				bound_xeno.visible_message(SPAN_NOTICE("[bound_xeno] nibbles [target_carbon]."),
				SPAN_XENONOTICE("Lower our claws! The Queen decreed we can no longer harm hosts!"))
				return XENO_ATTACK_ACTION
		bound_xeno.visible_message(SPAN_DANGER("[bound_xeno] fumbles stupidly for a moment, then slashes [target_carbon]!"),
			SPAN_HIGHDANGER("Our oversized claws and small mind get in the way of restraining [target_carbon] and we slash \him instead..."), message_flags=CHAT_TYPE_XENO_COMBAT)
		return INTENT_HARM


/datum/action/xeno_action/onclick/empower/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/xeno = owner

	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_PRE_EMPOWER))
		XENO_ACTION_CHECK_USE_PLASMA(xeno)

		xeno.visible_message(SPAN_XENODANGER("[xeno] starts empowering!"), SPAN_XENODANGER("We start empowering ourselves!"))
		ADD_TRAIT(xeno, TRAIT_ABILITY_PRE_EMPOWER, TRAIT_SOURCE_ABILITY("pre_empower"))
		button.icon_state = "template_active"
		get_initial_shield()
		addtimer(CALLBACK(src, PROC_REF(timeout)), time_until_timeout)
		apply_cooldown()
		return ..()
	else
		XENO_ACTION_CHECK(xeno)
		actual_empower(xeno)
		return TRUE

/datum/action/xeno_action/onclick/empower/proc/actual_empower(mob/living/carbon/xenomorph/xeno)
	var/datum/behavior_delegate/ravager_base/behavior = xeno.behavior_delegate
	if(!behavior)
		return

	REMOVE_TRAIT(xeno, TRAIT_ABILITY_PRE_EMPOWER, TRAIT_SOURCE_ABILITY("pre_empower"))
	button.icon_state = "template_xeno"
	xeno.visible_message(SPAN_XENOWARNING("[xeno] gets empowered by the surrounding enemies!"), SPAN_XENOWARNING("We feel a rush of power from the surrounding enemies!"))
	xeno.create_empower()

	var/list/mobs_in_range = oviewers(empower_range, xeno)
	// Spook patrol
	xeno.emote("tail")

	var/accumulative_health = 0

	for(var/mob/living/mob in mobs_in_range)
		if(behavior.empower_targets >= max_targets)
			break
		if(mob.stat == DEAD || HAS_TRAIT(mob, TRAIT_NESTED))
			continue
		if(xeno.can_not_harm(mob))
			continue

		behavior.empower_targets++
		accumulative_health += shield_per_human
		var/obj/effect/xenomorph/xeno_telegraph/attack/empower/mark = new(mob, 1 SECONDS)
		mark.show_on_target(mob)
		shake_camera(mob, 2, 1)

	accumulative_health += main_empower_base_shield

	xeno.add_xeno_shield(accumulative_health, XENO_SHIELD_SOURCE_RAVAGER)
	xeno.overlay_shields()
	if(behavior.empower_targets >= behavior.super_empower_threshold) //you go in deep you reap the rewards
		super_empower(xeno, behavior)

/datum/action/xeno_action/onclick/empower/proc/super_empower(mob/living/carbon/xenomorph/xeno, datum/behavior_delegate/ravager_base/behavior)
	xeno.visible_message(SPAN_DANGER("[xeno] glows an eerie red as it empowers further with the strength of [behavior.empower_targets] hostiles!"), SPAN_XENOHIGHDANGER("We begin to glow an eerie red, empowered by the [behavior.empower_targets] enemies!"))
	xeno.emote("roar")

	behavior.super_empower_start_time = world.time

	var/datum/action/xeno_action/activable/pounce/charge/buffed_charge = get_action(xeno, /datum/action/xeno_action/activable/pounce/charge)
	buffed_charge.display_buffed = TRUE

	var/datum/action/xeno_action/activable/scissor_cut/buffed_scissor = get_action(xeno, /datum/action/xeno_action/activable/scissor_cut)
	buffed_scissor.display_buffed = TRUE

	update_button_icon()
	var/color = "#FF0000"
	var/alpha = 70
	color += num2text(alpha, 2, 16)
	xeno.add_filter("empower_rage", 1, list("type" = "outline", "color" = color, "size" = 3))
	ADD_TRAIT(xeno, TRAIT_ABILITY_SUPER_EMPOWER, TRAIT_SOURCE_ABILITY("super_empower"))

	addtimer(CALLBACK(src, PROC_REF(weaken_superbuff), xeno), RAVAGER_SUPER_EMPOWER_DURATION)

/datum/action/xeno_action/onclick/empower/proc/weaken_superbuff(mob/living/carbon/xenomorph/xeno)

	xeno.remove_filter("empower_rage")
	var/color = "#FF0000"
	var/alpha = 35
	color += num2text(alpha, 2, 16)
	xeno.add_filter("empower_rage", 1, list("type" = "outline", "color" = color, "size" = 3))

	addtimer(CALLBACK(src, PROC_REF(remove_superbuff), xeno), RAVAGER_WEAKER_SUPER_EMPOWER_DURATION)

/datum/action/xeno_action/onclick/empower/proc/remove_superbuff(mob/living/carbon/xenomorph/xeno)
	var/datum/behavior_delegate/ravager_base/behavior = xeno.behavior_delegate
	if(!behavior)
		return

	behavior.empower_targets = 0
	behavior.super_empower_start_time = -1

	var/datum/action/xeno_action/activable/pounce/charge/buffed_charge = get_action(xeno, /datum/action/xeno_action/activable/pounce/charge)
	buffed_charge.display_buffed = FALSE

	var/datum/action/xeno_action/activable/scissor_cut/buffed_scissor = get_action(xeno, /datum/action/xeno_action/activable/scissor_cut)
	buffed_scissor.display_buffed = FALSE

	REMOVE_TRAIT(xeno, TRAIT_ABILITY_SUPER_EMPOWER, TRAIT_SOURCE_ABILITY("super_empower"))
	xeno.visible_message(SPAN_DANGER("[xeno]'s glow slowly dims."), SPAN_XENOHIGHDANGER("Our glow fades away, the power leaving our form!"))
	xeno.remove_filter("empower_rage")

/datum/action/xeno_action/onclick/empower/proc/get_initial_shield()
	var/mob/living/carbon/xenomorph/xeno = owner

	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_PRE_EMPOWER))
		return

	xeno.add_xeno_shield(initial_activation_shield, XENO_SHIELD_SOURCE_RAVAGER)
	xeno.overlay_shields()

/datum/action/xeno_action/onclick/empower/proc/timeout()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_PRE_EMPOWER))
		return

	actual_empower(xeno)

/datum/action/xeno_action/onclick/empower/action_cooldown_check()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(cooldown_timer_id == TIMER_ID_NULL)
		return TRUE
	else if(HAS_TRAIT(xeno, TRAIT_ABILITY_PRE_EMPOWER))
		return TRUE
	else
		return FALSE

// Supplemental behavior for our charge
/datum/action/xeno_action/activable/pounce/charge/register_launch_effects(mob/living/carbon/xenomorph/xeno)
	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_SUPER_EMPOWER))
		return ..()
	RegisterSignal(xeno, COMSIG_MOVABLE_MOVED, PROC_REF(show_charge_trail))

/datum/action/xeno_action/activable/pounce/charge/proc/show_charge_trail(mob/living/carbon/xenomorph/xeno, atom/old_loc)
	SIGNAL_HANDLER
	if(!isturf(old_loc) || old_loc == xeno.loc || !xeno.launch_metadata)
		return
	if(!xeno.launch_metadata.dist)
		new /obj/effect/overlay/temp/xeno_dash_smoke/large(old_loc)
	new /obj/effect/overlay/afterimage(old_loc, xeno)

/datum/action/xeno_action/activable/pounce/charge/additional_effects(mob/living/living)
	var/mob/living/carbon/human/human = living
	var/mob/living/carbon/xenomorph/xeno = owner
	var/datum/behavior_delegate/ravager_base/behavior = xeno.behavior_delegate
	if(!behavior)
		return

	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_SUPER_EMPOWER))
		return

	ADD_TRAIT(xeno, TRAIT_ABILITY_POUNCE_CHARGE, TRAIT_SOURCE_ABILITY("pounce_charge"))
	xeno.visible_message(SPAN_XENODANGER("[xeno] uses its shield to bash [human] as it charges at them!"), SPAN_XENODANGER("We use our shield to bash [human] as we charge at them!"))
	human.apply_effect(behavior.knockdown_amount, WEAKEN)
	human.attack_alien(xeno, rand(xeno.melee_damage_lower, xeno.melee_damage_upper), unblockable=TRUE)
	display_buffed = FALSE
	REMOVE_TRAIT(xeno, TRAIT_ABILITY_POUNCE_CHARGE, TRAIT_SOURCE_ABILITY("pounce_charge"))

	var/facing = get_dir(xeno, human)

	xeno.throw_carbon(human, facing, behavior.fling_distance, SPEED_VERY_FAST, shake_camera = FALSE, immobilize = TRUE)

/datum/action/xeno_action/activable/scissor_cut/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/ravager_user = owner

	XENO_ACTION_CHECK(ravager_user)

	// Get line of turfs
	var/list/turf/target_turfs = list()

	var/facing = Get_Compass_Dir(ravager_user, target_atom)
	var/turf/turf = ravager_user.loc
	var/turf/temp = ravager_user.loc
	var/is_empowered = HAS_TRAIT(ravager_user, TRAIT_ABILITY_SUPER_EMPOWER)
	var/telegraph_type = is_empowered ? /obj/effect/xenomorph/xeno_telegraph/attack/scissor_cut/empowered : /obj/effect/xenomorph/xeno_telegraph/attack/scissor_cut

	for(var/step in 1 to cut_range)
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
		for(var/obj/structure/structure_blocker in temp)
			if(istype(structure_blocker, /obj/structure/window/framed))
				var/obj/structure/window/framed/framed_window = structure_blocker
				if(!framed_window.unslashable)
					framed_window.deconstruct(disassembled = FALSE)
			if(istype(structure_blocker, /obj/structure/fence))
				var/obj/structure/fence/fence = structure_blocker
				if(!fence.unslashable)
					fence.health -= 50
					fence.healthcheck()

			if(structure_blocker.opacity)
				blocked = TRUE
				break
		if(blocked)
			break

		turf = temp
		target_turfs += turf
		new telegraph_type(turf, 0.45 SECONDS)

	// Extract our 'optimal' turf, if it exists
	if(length(target_turfs) >= 2)
		ravager_user.animation_attack_on(target_turfs[length(target_turfs)], 15)

	// Hmm today I will kill a marine while looking away from them
	ravager_user.face_atom(target_atom)
	ravager_user.emote("roar")
	ravager_user.visible_message(SPAN_XENODANGER("[ravager_user] sweeps its claws through the area in front of it!"), SPAN_XENODANGER("We sweep our claws through the area in front of us!"))

	// Loop through our turfs, finding any humans there and dealing damage to them
	for(var/turf/target_turf in target_turfs)
		for(var/mob/living/carbon/carbon_target in target_turf)
			if(carbon_target.stat == DEAD)
				continue

			if(HAS_TRAIT(carbon_target, TRAIT_NESTED))
				continue

			if(ravager_user.can_not_harm(carbon_target))
				continue
			ravager_user.flick_attack_overlay(carbon_target, "slash")
			carbon_target.apply_armoured_damage(base_damage, ARMOR_MELEE, BRUTE)
			playsound(get_turf(carbon_target), "alien_claw_flesh", 30, TRUE)

			if(is_empowered)
				new /datum/effects/xeno_slow/superslow(carbon_target, ravager_user, ttl = superslow_duration)
				display_buffed = FALSE

	apply_cooldown()
	return ..()

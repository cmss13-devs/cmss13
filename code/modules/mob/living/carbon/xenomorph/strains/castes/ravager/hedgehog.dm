/datum/xeno_strain/hedgehog
	name = RAVAGER_HEDGEHOG
	summary = "Grow shards over time and when hit. Stored shards improve explosive resistance and fuel your attacks, at the cost of some slash damage."
	description = "We lose our existing abilities and some slash damage in exchange for more explosive resistance and the ability to gain shards. Our resistance scales with our shard count and at 50% grants us immunity to some explosive stuns. We accumulate shards over time and when taking damage and use these shards to power three new abilities: Spike Shield which gives us a temporary shield that spits bone shards around us when damaged; Fire Spikes, which launches spikes at our target to slow them and deal damage when they move; and Spike Shed, which launches all our spikes, grants a temporary speed boost, and disables shard generation for thirty seconds."
	flavor_description = "It will pierce them a million times, show them what it feels like. This one will become my shield."
	icon_state_prefix = "Hedgehog"
	plasma_mod = -(/datum/caste_datum/ravager::plasma_max) // no plasma
	explosive_armor_mod = XENO_EXPOSIVEARMOR_MOD_SMALL
	damage_mod = -XENO_DAMAGE_MOD_SMALL

	actions_to_remove = list(
		/datum/action/xeno_action/onclick/empower,
		/datum/action/xeno_action/activable/pounce/charge,
		/datum/action/xeno_action/activable/scissor_cut,
	)
	actions_to_add = list(
		/datum/action/xeno_action/onclick/spike_shield,
		/datum/action/xeno_action/activable/rav_spikes,
		/datum/action/xeno_action/onclick/spike_shed,
	)

	behavior_delegate_type = /datum/behavior_delegate/ravager_hedgehog

/datum/xeno_strain/hedgehog/apply_strain(mob/living/carbon/xenomorph/ravager/ravager)
	..() // stat modifiers
	ravager.small_explosives_stun = TRUE

/datum/behavior_delegate/ravager_hedgehog
	name = "Hedgehog Ravager Behavior Delegate"

	// Shard config
	resource_name = "Bone shards"
	resource_capacity = 300
	resource_icon_state = "rav_spike"
	resource_description = "Grow shards over time, when hit by projectiles and when slashing. Spend them on spikes or shielding."
	var/shard_gain_onlife = 5
	var/shards_per_projectile = 10
	var/shards_per_slash = 15
	var/armor_buff_per_fifty_shards = 2.50
	var/shard_lock_duration = 15 SECONDS
	var/shard_lock_speed_mod = 0.45

	// Shard state
	var/shards = 0
	var/shards_locked = FALSE //are we locked at 0 shards?

	// Armor buff state
	var/times_armor_buffed = 0

	// Used by append_to_start()
	var/locked_shards_start_time = -1

/datum/behavior_delegate/ravager_hedgehog/append_to_stat()
	. = list()
	. += "Bone Shards: [shards]/[resource_capacity]"
	. += "Explosion Stun: [bound_xeno.small_explosives_stun ? "Yes" : "No"]"
	. += "Shards Armor Bonus: [times_armor_buffed * armor_buff_per_fifty_shards]"
	. += "Walking Speed: +[shards_locked ? (shard_lock_speed_mod * 100) : 0]%"
	if(locked_shards_start_time != -1)
		. += "Shards Cooldown: [(shard_lock_duration - (world.time - locked_shards_start_time)) / 10] Seconds"

/datum/behavior_delegate/ravager_hedgehog/proc/lock_shards()

	if (!bound_xeno)
		return

	to_chat(bound_xeno, SPAN_XENODANGER("We have shed our spikes and cannot gain any more for [shard_lock_duration/10] seconds!"))

	bound_xeno.speed_modifier -= shard_lock_speed_mod
	bound_xeno.recalculate_speed()

	shards = 0
	shards_locked = TRUE
	locked_shards_start_time = world.time
	addtimer(CALLBACK(src, PROC_REF(unlock_shards)), shard_lock_duration)

/datum/behavior_delegate/ravager_hedgehog/proc/unlock_shards()

	if (!bound_xeno)
		return

	to_chat(bound_xeno, SPAN_XENODANGER("We feel our ability to gather shards return!"))

	bound_xeno.speed_modifier += shard_lock_speed_mod
	bound_xeno.recalculate_speed()
	shards_locked = FALSE
	locked_shards_start_time = -1

// Return true if we have enough shards, false otherwise
/datum/behavior_delegate/ravager_hedgehog/proc/check_shards(amount)
	if (!amount)
		return FALSE
	else
		return (shards >= amount)

/datum/behavior_delegate/ravager_hedgehog/proc/use_shards(amount)
	if (!amount)
		return
	shards = max(0, shards - amount)

/datum/behavior_delegate/ravager_hedgehog/on_life()

	if (!shards_locked)
		shards = min(resource_capacity, shards + shard_gain_onlife)

	var/armor_buff_count = shards/50 //0-6
	bound_xeno.armor_modifier -= times_armor_buffed * armor_buff_per_fifty_shards
	bound_xeno.armor_modifier += armor_buff_count * armor_buff_per_fifty_shards
	bound_xeno.recalculate_armor()
	times_armor_buffed = armor_buff_count

	var/image/holder = bound_xeno.hud_list[SPECIAL_HUD]
	holder.overlays.Cut()
	var/percentage_shards = round((shards / resource_capacity) * 100, 10)
	if(percentage_shards)
		holder.overlays += image('icons/mob/hud/hud.dmi', "xenoenergy[percentage_shards]")

	if(percentage_shards >= 50)
		bound_xeno.small_explosives_stun = FALSE
		bound_xeno.add_filter("hedge_unstunnable", 1, list("type" = "outline", "color" = "#421313", "size" = 1))
	else
		bound_xeno.small_explosives_stun = TRUE
		bound_xeno.remove_filter("hedge_unstunnable", 1, list("type" = "outline", "color" = "#421313", "size" = 1))


	return


/datum/behavior_delegate/ravager_hedgehog/handle_death(mob/M)
	var/image/holder = bound_xeno.hud_list[SPECIAL_HUD]
	holder.overlays.Cut()

/datum/behavior_delegate/ravager_hedgehog/on_hitby_projectile()
	if (!shards_locked)
		shards = min(resource_capacity, shards + shards_per_projectile)
	return

/datum/behavior_delegate/ravager_hedgehog/melee_attack_additional_effects_self()
	if (!shards_locked)
		shards = min(resource_capacity, shards + shards_per_slash)
	return


/datum/action/xeno_action/onclick/spike_shield/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/xeno = owner

	if (!action_cooldown_check())
		return

	if (!xeno.check_state())
		return

	var/datum/behavior_delegate/ravager_hedgehog/behavior = xeno.behavior_delegate
	if (!behavior.check_shards(shard_cost))
		to_chat(xeno, SPAN_DANGER("Not enough shards! We need [shard_cost - behavior.shards] more!"))
		return
	behavior.use_shards(shard_cost)

	xeno.visible_message(SPAN_XENODANGER("[xeno] ruffles its bone-shard quills, forming a defensive shell!"), SPAN_XENODANGER("We ruffle our bone-shard quills, forming a defensive shell!"))

	// Add our shield
	var/datum/xeno_shield/hedgehog_shield/shield = xeno.add_xeno_shield(shield_amount, XENO_SHIELD_SOURCE_HEDGE_RAV, /datum/xeno_shield/hedgehog_shield)
	if (shield)
		shield.owner = xeno
		shield.shrapnel_amount = shield_shrapnel_amount
		xeno.overlay_shields()

	xeno.create_shield(shield_duration, "shield2")
	shield_active = TRUE
	button.icon_state = "template_active"
	addtimer(CALLBACK(src, PROC_REF(remove_shield)), shield_duration)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/spike_shield/action_cooldown_check()
	if (shield_active) // If active shield, return FALSE so that this action does not get carried out
		return FALSE
	else if (cooldown_timer_id == TIMER_ID_NULL)
		var/mob/living/carbon/xenomorph/xeno = owner
		var/datum/behavior_delegate/ravager_hedgehog/behavior = xeno.behavior_delegate
		return behavior.check_shards(shard_cost)
	return FALSE

/datum/action/xeno_action/onclick/spike_shield/proc/remove_shield()
	var/mob/living/carbon/xenomorph/xeno = owner

	if (!shield_active)
		return

	shield_active = FALSE
	button.icon_state = "template_xeno"

	for (var/datum/xeno_shield/shield in xeno.xeno_shields)
		if (shield.shield_source == XENO_SHIELD_SOURCE_HEDGE_RAV)
			shield.on_removal()
			qdel(shield)
			break

	to_chat(xeno, SPAN_XENODANGER("We feel our shard shield dissipate!"))
	xeno.overlay_shields()
	return

/datum/action/xeno_action/activable/rav_spikes/use_ability(atom/affected_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	if (!action_cooldown_check())
		return

	if(!affected_atom || affected_atom.layer >= FLY_LAYER || !isturf(xeno.loc) || !xeno.check_state())
		return

	var/datum/behavior_delegate/ravager_hedgehog/behavior = xeno.behavior_delegate
	if (!behavior.check_shards(shard_cost))
		to_chat(xeno, SPAN_DANGER("We need [shard_cost - behavior.shards] more shards!"))
		return
	behavior.use_shards(shard_cost)

	xeno.visible_message(SPAN_XENOWARNING("[xeno] fires their spikes at [affected_atom]!"), SPAN_XENOWARNING("We fire our spikes at [affected_atom]!"))

	var/turf/target = locate(affected_atom.x, affected_atom.y, affected_atom.z)
	var/obj/projectile/projectile = new /obj/projectile(xeno.loc, create_cause_data(initial(xeno.caste_type), xeno))

	var/datum/ammo/ammo_datum = GLOB.ammo_list[ammo_type]

	projectile.generate_bullet(ammo_datum)

	projectile.fire_at(target, xeno, xeno, ammo_datum.max_range, ammo_datum.shell_speed)
	playsound(xeno, 'sound/effects/spike_spray.ogg', 25, 1)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/activable/rav_spikes/action_cooldown_check()
	if(!owner)
		return FALSE
	if (cooldown_timer_id == TIMER_ID_NULL)
		var/mob/living/carbon/xenomorph/xeno = owner
		if(!istype(xeno))
			return FALSE
		var/datum/behavior_delegate/ravager_hedgehog/behavior = xeno.behavior_delegate
		return behavior.check_shards(shard_cost)
	else
		return FALSE

/datum/action/xeno_action/onclick/spike_shed/use_ability(atom/affected_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	if (!action_cooldown_check())
		return

	if (!xeno.check_state())
		return

	var/datum/behavior_delegate/ravager_hedgehog/behavior = xeno.behavior_delegate
	if (!behavior.check_shards(shard_cost))
		to_chat(xeno, SPAN_DANGER("We need [shard_cost - behavior.shards] more shards!"))
		return
	behavior.use_shards(shard_cost)
	behavior.lock_shards()

	xeno.visible_message(SPAN_XENOWARNING("[xeno] sheds their spikes, firing them in all directions!"), SPAN_XENOWARNING("We shed our spikes, firing them in all directions!!"))
	xeno.spin_circle()
	create_shrapnel(get_turf(xeno), shrapnel_amount, null, null, ammo_type, create_cause_data(initial(xeno.caste_type), owner), TRUE)
	playsound(xeno, 'sound/effects/spike_spray.ogg', 25, 1)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/spike_shed/action_cooldown_check()
	if (cooldown_timer_id == TIMER_ID_NULL)
		var/mob/living/carbon/xenomorph/xeno = owner
		var/datum/behavior_delegate/ravager_hedgehog/behavior = xeno.behavior_delegate
		return behavior.check_shards(shard_cost)
	else
		return FALSE

/datum/behavior_delegate/ravager_hedgehog/override_intent(mob/living/carbon/target_carbon)
	. = ..()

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

/datum/caste_datum/boiler
	caste_type = XENO_CASTE_BOILER
	playstyle = "Scout from long range and bombard an area with corrosive or weakening gas. Your selected gas also determines what Acid Shroud releases and what Toxic Tail Stab injects."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab/boiler,
		/datum/action/xeno_action/activable/corrosive_acid/strong,
		/datum/action/xeno_action/activable/xeno_spit/bombard, //1st macro
		/datum/action/xeno_action/onclick/shift_spits/boiler, //2nd macro
		/datum/action/xeno_action/activable/spray_acid/boiler, //3rd macro
		/datum/action/xeno_action/onclick/toggle_long_range/boiler, //4th macro
		/datum/action/xeno_action/onclick/acid_shroud, //5th macro
	)
	tier = 3

	melee_damage_lower = XENO_DAMAGE_TIER_1
	melee_damage_upper = XENO_DAMAGE_TIER_2
	melee_vehicle_damage = XENO_DAMAGE_TIER_6	//being a T3 AND an acid-focused xeno, gets higher damage for self defense
	max_health = XENO_HEALTH_TIER_9
	plasma_gain = XENO_PLASMA_GAIN_TIER_7
	plasma_max = XENO_PLASMA_TIER_4
	xeno_explosion_resistance = XENO_EXPLOSIVE_ARMOR_TIER_2
	armor_deflection = XENO_ARMOR_TIER_1
	evasion = XENO_EVASION_NONE
	speed = XENO_SPEED_TIER_3

	behavior_delegate_type = /datum/behavior_delegate/boiler_base

	evolution_allowed = FALSE
	deevolves_to = list(XENO_CASTE_SPITTER)
	caste_desc = "Gross!"
	acid_level = 3
	caste_luminosity = 2
	spit_types = list(/datum/ammo/xeno/boiler_gas/acid, /datum/ammo/xeno/boiler_gas)
	// 3x fire damage
	fire_vulnerability_mult = FIRE_MULTIPLIER_DEADLY

	tackle_min = 2
	tackle_max = 6
	tackle_chance = 25
	tacklestrength_min = 3
	tacklestrength_max = 4

	minimum_evolve_time = 15 MINUTES

	organ_type = /obj/item/organ/xeno/boiler

	minimap_icon = "boiler"

/mob/living/carbon/xenomorph/boiler
	caste_type = XENO_CASTE_BOILER
	name = XENO_CASTE_BOILER
	desc = "A huge, grotesque xenomorph covered in glowing, oozing acid slime."
	icon = 'icons/mob/xenos/castes/tier_3/boiler.dmi'
	icon_size = 64
	icon_state = "Boiler Walking"
	pixel_x = -16
	old_x = -16
	mob_size = MOB_SIZE_BIG
	tier = 3
	gib_chance = 100
	drag_delay = 6 //pulling a big dead xeno is hard
	tileoffset = 3
	viewsize = 7
	fire_immunity = FIRE_VULNERABILITY

	icon_xeno = 'icons/mob/xenos/castes/tier_3/boiler.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_3/boiler.dmi'

	acid_overlay = icon('icons/mob/xenos/castes/tier_3/boiler.dmi', "Boiler-Spit")

	weed_food_icon = 'icons/mob/xenos/weeds_64x64.dmi'
	mycelium_food_icon = 'icons/mob/pathogen/pathogen_weeds_64x64.dmi'
	weed_food_states = list("Boiler_1","Boiler_2","Boiler_3")
	weed_food_states_flipped = list("Boiler_1","Boiler_2","Boiler_3")

	var/datum/effect_system/smoke_spread/xeno_acid/smoke

	skull = /obj/item/skull/boiler
	pelt = /obj/item/pelt/boiler

/obj/item/organ/xeno/boiler
	name = "boiler heart"
	icon_state = "heart_t3"
	item_state = "heart_t3"
	// high research value because obtaining this is not possible
	// without a corrupted hive
	research_value = 20000

	xeno_organ_flags = XENO_ORGAN_STRONG|XENO_ORGAN_FRAGILE|XENO_ORGAN_ACID

/mob/living/carbon/xenomorph/boiler/Initialize(mapload, mob/living/carbon/xenomorph/oldxeno, h_number)
	. = ..()
	smoke = new /datum/effect_system/smoke_spread/xeno_acid
	smoke.attach(src)
	smoke.cause_data = create_cause_data(initial(caste_type), src)
	see_in_dark = 20

/mob/living/carbon/xenomorph/boiler/Destroy()
	if(smoke)
		qdel(smoke)
		smoke = null
	. = ..()

// No special behavior for boilers
/datum/behavior_delegate/boiler_base
	name = "Base Boiler Behavior Delegate"

	var/neuro_tail = FALSE

/datum/behavior_delegate/boiler_base/append_to_stat()
	. = list()
	. += "Tail Type: [neuro_tail ? "Neurotoxin" : "Acidic"]"

/datum/action/xeno_action/activable/xeno_spit/bombard/use_ability(atom/affected_atom)
	. = ..()
	if(!.)
		return FALSE
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!action_cooldown_check()) // activate c/d only if we already spit
		for(var/action_type in action_types_to_cd)
			var/datum/action/xeno_action/xeno_action = get_action(xeno, action_type)
			if(!istype(xeno_action))
				continue

			xeno_action.apply_cooldown_override(cooldown_duration)


/datum/action/xeno_action/onclick/acid_shroud/use_ability(atom/affected_atom)
	var/datum/effect_system/smoke_spread/xeno_acid/spicy_gas
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!isxeno(owner))
		return

	XENO_ACTION_CHECK(xeno)

	if(sound_play)
		playsound(xeno,"acid_strike", 35, 1)
		sound_play = FALSE
		addtimer(VARSET_CALLBACK(src, sound_play, TRUE), 2 SECONDS)

	if(!do_after(xeno, xeno.ammo.spit_windup / 6.5, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_HOSTILE, numticks = 2)) /// 0.7 seconds
		to_chat(xeno, SPAN_XENODANGER("We decide to cancel our gas shroud."))
		return

	playsound(xeno,"acid_sizzle", 50, 1)

	if(xeno.ammo == GLOB.ammo_list[/datum/ammo/xeno/boiler_gas/acid])
		spicy_gas = new /datum/effect_system/smoke_spread/xeno_acid
	else if(xeno.ammo == GLOB.ammo_list[/datum/ammo/xeno/boiler_gas])
		spicy_gas = new /datum/effect_system/smoke_spread/xeno_weaken
	else
		CRASH("Globber has unknown ammo [xeno.ammo]! Oh no!")
	var/datum/cause_data/cause_data = create_cause_data("acid shroud gas", owner)
	spicy_gas.set_up(1, 0, get_turf(xeno), null, 6, new_cause_data = cause_data)
	spicy_gas.start()
	to_chat(xeno, SPAN_XENOHIGHDANGER("We dump our acid through our pores, creating a shroud of gas!"))

	for(var/action_type in action_types_to_cd)
		var/datum/action/xeno_action/xeno_action = get_action(xeno, action_type)
		if(!xeno_action)
			continue

		xeno_action.apply_cooldown_override(cooldown_duration)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/shift_spits/boiler/use_ability(atom/affected_atom)
	. = ..()
	var/mob/living/carbon/xenomorph/xeno = owner
	var/datum/behavior_delegate/boiler_base/behavior = xeno.behavior_delegate
	if(!behavior)
		return
	if(xeno.ammo == GLOB.ammo_list[/datum/ammo/xeno/boiler_gas/acid])
		behavior.neuro_tail = FALSE
	else if(xeno.ammo == GLOB.ammo_list[/datum/ammo/xeno/boiler_gas])
		behavior.neuro_tail = TRUE
	apply_cooldown()

/datum/action/xeno_action/activable/tail_stab/boiler/use_ability(atom/affected_atom)
	var/mob/living/carbon/xenomorph/stabbing_xeno = owner
	var/target = ..()
	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		if(stabbing_xeno.ammo == GLOB.ammo_list[/datum/ammo/xeno/boiler_gas/acid])
			carbon_target.reagents.add_reagent("molecularacid", 6)
			carbon_target.reagents.set_source_mob(owner, /datum/reagent/toxin/molecular_acid)
		else if(stabbing_xeno.ammo == GLOB.ammo_list[/datum/ammo/xeno/boiler_gas])
			var/datum/effects/neurotoxin/neuro_effect = locate() in carbon_target.effects_list
			if(!neuro_effect)
				neuro_effect = new(carbon_target, owner)
			neuro_effect.duration += 20
			to_chat(carbon_target,SPAN_HIGHDANGER("You are injected with something from [stabbing_xeno]'s tail stab!"))
		else
			CRASH("Globber has unknown ammo [stabbing_xeno.ammo]! Oh no!")
		return TRUE

#define ACID_COST_BOILER 200 // ACID_COST_LEVEL_3

/mob/living/carbon/xenomorph/boiler/try_fill_trap(obj/effect/alien/resin/trap/target)
	if(!istype(target))
		return FALSE

	if(!acid_level)
		to_chat(src, SPAN_XENONOTICE("We can't secrete any acid into [target]."))
		return FALSE

	var/trap_acid_level = 0
	if(target.trap_type >= RESIN_TRAP_ACID1)
		trap_acid_level = 1 + target.trap_type - RESIN_TRAP_ACID1

	if(trap_acid_level >= acid_level)
		to_chat(src, SPAN_XENONOTICE("It already has good acid in."))
		return FALSE

	if(!check_plasma(ACID_COST_BOILER))
		to_chat(src, SPAN_XENOWARNING("We must produce more plasma before doing this."))
		return FALSE

	to_chat(src, SPAN_XENONOTICE("We begin charging the resin trap with acid gas."))
	xeno_attack_delay(src)
	if(!do_after(src, 3 SECONDS, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE, src))
		return FALSE

	if(target.trap_type >= RESIN_TRAP_ACID1)
		trap_acid_level = 1 + target.trap_type - RESIN_TRAP_ACID1

	if(trap_acid_level >= acid_level)
		return FALSE

	if(!check_plasma(ACID_COST_BOILER))
		return FALSE

	use_plasma(ACID_COST_BOILER)

	if(ammo.type == /datum/ammo/xeno/boiler_gas)
		target.smoke_system = new /datum/effect_system/smoke_spread/xeno_weaken()
	else
		target.smoke_system = new /datum/effect_system/smoke_spread/xeno_acid()
	target.cause_data = create_cause_data("resin gas trap", src)
	target.setup_tripwires()
	target.set_state(RESIN_TRAP_GAS)

	playsound(target, 'sound/effects/refill.ogg', 25, 1)
	visible_message(SPAN_XENOWARNING("[src] pressurises the resin trap with acid gas!"),
	SPAN_XENOWARNING("We pressurise the resin trap with acid gas!"), null, 5)
	return TRUE

#undef ACID_COST_BOILER

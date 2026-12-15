/datum/caste_datum/drone
	caste_type = XENO_CASTE_DRONE
	playstyle = "Spread weeds and shape resin to extend the hive. Transfer plasma to sisters who need it and use pheromones to support them while they work or fight."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/corrosive_acid/weak,
		/datum/action/xeno_action/onclick/emit_pheromones,
		/datum/action/xeno_action/activable/place_construction,
		/datum/action/xeno_action/onclick/plant_weeds, //first macro
		/datum/action/xeno_action/onclick/choose_resin, //second macro
		/datum/action/xeno_action/activable/secrete_resin, //third macro
		/datum/action/xeno_action/activable/transfer_plasma, //fourth macro
		/datum/action/xeno_action/onclick/autoweeding_toggle,
		)
	tier = 1
	melee_damage_lower = XENO_DAMAGE_TIER_1
	melee_damage_upper = XENO_DAMAGE_TIER_2
	melee_vehicle_damage = XENO_DAMAGE_TIER_2
	max_health = XENO_HEALTH_TIER_6
	plasma_gain = XENO_PLASMA_GAIN_TIER_8
	plasma_max = XENO_PLASMA_TIER_10
	xeno_explosion_resistance = XENO_NO_EXPLOSIVE_ARMOR
	armor_deflection = XENO_NO_ARMOR
	evasion = XENO_EVASION_MEDIUM
	speed = XENO_SPEED_TIER_7

	available_strains = list(
		/datum/xeno_strain/gardener,
		/datum/xeno_strain/healer,
	)

	build_time_mult = BUILD_TIME_MULT_BUILDER

	caste_desc = "A builder of hives. Only drones may evolve into Queens."
	evolves_to = list(
		XENO_CASTE_QUEEN,
		XENO_CASTE_BURROWER,
		XENO_CASTE_CARRIER,
		XENO_CASTE_HIVELORD,
		)
	early_evolves_to = list(
		XENO_CASTE_QUEEN,
		XENO_CASTE_BURROWER,
		XENO_CASTE_CARRIER,
		XENO_CASTE_HIVELORD,
		XENO_CASTE_LURKER,
		XENO_CASTE_WARRIOR,
		XENO_CASTE_SPITTER,
		) //list of castes that can be evolved to prior to 20 minutes.
	deevolves_to = list(XENO_CASTE_LARVA)
	can_hold_facehuggers = 1
	can_hold_eggs = CAN_HOLD_TWO_HANDS
	acid_level = 1
	weed_level = WEED_LEVEL_STANDARD

	tackle_min = 2
	tackle_max = 4
	tacklestrength_min = 3
	tacklestrength_max = 4

	aura_strength = XENO_PHERO_STRENGTH_NORMAL

	minimum_evolve_time = 1 MINUTES

	minimap_icon = "drone"

	organ_type = /obj/item/organ/xeno/drone

/datum/caste_datum/drone/New()
	. = ..()

	resin_build_order = GLOB.resin_build_order_drone

/mob/living/carbon/xenomorph/drone
	caste_type = XENO_CASTE_DRONE
	name = XENO_CASTE_DRONE
	desc = "An alien drone."
	icon = 'icons/mob/xenos/castes/tier_1/drone.dmi'
	icon_size = 48
	icon_state = "Drone Walking"
	plasma_types = list(PLASMA_PHEROMONE)
	tier = 1
	pixel_x = -12
	old_x = -12
	xenonid_pixel_x = -8
	inherent_verbs = list(
		/mob/living/carbon/xenomorph/proc/vent_crawl,
		/mob/living/carbon/xenomorph/proc/rename_tunnel,
		/mob/living/carbon/xenomorph/proc/set_hugger_reserve_for_morpher,
		)

	water_config = /datum/water_overlay_config/xeno/small/squatter

	icon_xeno = 'icons/mob/xenos/castes/tier_1/drone.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_1/drone.dmi'
	weed_food_icon = 'icons/mob/xenos/weeds_48x48.dmi'
	weed_food_states = list("Drone_1","Drone_2","Drone_3")
	weed_food_states_flipped = list("Drone_1","Drone_2","Drone_3")
	skull = /obj/item/skull/drone
	pelt = /obj/item/pelt/drone

	/// Only Drones emerging from a Bug Hunt hivecoe can "evolve" into other T1 castes
	COOLDOWN_DECLARE(tier_one_evolution_time)

/mob/living/carbon/xenomorph/drone/Initialize(mapload, mob/living/carbon/xenomorph/old_xeno, hivenumber, tier_one_evolution_time)
	. = ..()
	if(isdrone(old_xeno))
		var/mob/living/carbon/xenomorph/drone/old_drone = old_xeno
		tier_one_evolution_time = old_drone.tier_one_evolution_time
	if(tier_one_evolution_time)
		src.tier_one_evolution_time = tier_one_evolution_time
		var/time_left = COOLDOWN_TIMELEFT(src, tier_one_evolution_time)
		if(time_left)
			addtimer(CALLBACK(src, PROC_REF(evolve_message)), time_left)
		else
			give_action(src, /datum/action/xeno_action/onclick/evolve)
		return

	if(hive && !should_block_game_interaction(src))
		if(!hive.living_xeno_queen && hive.allow_queen_evolve && !get_action(src, /datum/action/xeno_action/onclick/evolve))
			var/datum/action/xeno_action/onclick/evolve/evolve_action = new()
			evolve_action.give_to(src)
		RegisterSignal(hive, COMSIG_HIVE_NEW_QUEEN, PROC_REF(handle_queen))

/mob/living/carbon/xenomorph/drone/evolve_message()
	if(stat == DEAD || world.time < tier_one_evolution_time)
		return
	return ..()

/mob/living/carbon/xenomorph/drone/evolution_choices()
	if(!tier_one_evolution_time)
		return ..()
	if(world.time < tier_one_evolution_time)
		return list()

	var/list/choices = XENO_T1_CASTES
	choices -= XENO_CASTE_DRONE
	if(evolution_stored >= evolution_threshold)
		choices += ..()
	return choices

/mob/living/carbon/xenomorph/drone/proc/can_change_caste()
	var/time_left = COOLDOWN_TIMELEFT(src, tier_one_evolution_time)
	if(time_left)
		to_chat(src, SPAN_XENOWARNING("We must wait [DisplayTimeText(time_left)] before changing caste."))
		return FALSE
	return TRUE

/mob/living/carbon/xenomorph/drone/evolve_checks()
	return can_change_caste() && ..()

/mob/living/carbon/xenomorph/drone/can_deevolve()
	return can_change_caste() && ..()

/mob/living/carbon/xenomorph/drone/can_transmute(caste_pick)
	return can_change_caste() && ..()

/// SIGNAL_HANDLER for COMSIG_HIVE_NEW_QUEEN to handle granting/removing evolve button
/mob/living/carbon/xenomorph/drone/proc/handle_queen(datum/hive_status/hive, mob/living/carbon/xenomorph/queen/new_queen)
	SIGNAL_HANDLER

	var/datum/action/xeno_action/onclick/evolve/evolve_action = get_action(src, /datum/action/xeno_action/onclick/evolve)
	if(new_queen)
		// New queen: Remove evolve action if we still need evo
		if(evolve_action && evolution_stored < evolution_threshold)
			qdel(evolve_action)
		return
	// Queen death: Add evolve action if we don't already have it
	if(evolve_action)
		return
	if(!hive.allow_queen_evolve)
		return
	evolve_action = new()
	evolve_action.give_to(src)

/obj/item/organ/xeno/drone
	name = "drone heart"
	icon_state = "heart_t1"
	item_state = "heart_t1"
	research_value = 800

	xeno_organ_flags = XENO_ORGAN_WEAK|XENO_ORGAN_SUPPORT


/mob/living/carbon/xenomorph/drone/tutorial
	AUTOWIKI_SKIP(TRUE)

/mob/living/carbon/xenomorph/drone/tutorial/gib(datum/cause_data/cause = create_cause_data("gibbing", src))
	death(cause, 1)

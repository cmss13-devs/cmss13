/datum/caste_datum/lesser_drone
	caste_type = XENO_CASTE_LESSER_DRONE
	drop_pounce_stun_duration = XENO_WALL_CLING_POUNCE_SHORT_STUN_DURATION
	drop_pounce_sound = 'sound/voice/alien_pounce2.ogg'
	playstyle = "Support the hive by building resin, moving eggs and spreading weeds near existing hive nodes. Straying away from weeds will damage you over time, but resting will stop that damage. This fragile builder cannot evolve."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/corrosive_acid/weak,
		/datum/action/xeno_action/onclick/emit_pheromones,
		/datum/action/xeno_action/onclick/plant_weeds/lesser, //first macro
		/datum/action/xeno_action/onclick/choose_resin, //second macro
		/datum/action/xeno_action/activable/secrete_resin, //third macro
		)
	tier = 1
	melee_damage_lower = XENO_DAMAGE_TIER_1
	melee_damage_upper = XENO_DAMAGE_TIER_1
	melee_vehicle_damage = XENO_DAMAGE_TIER_1
	max_health = XENO_HEALTH_LESSER_DRONE
	plasma_gain = XENO_PLASMA_GAIN_TIER_7
	plasma_max = XENO_PLASMA_TIER_3
	xeno_explosion_resistance = XENO_NO_EXPLOSIVE_ARMOR
	armor_deflection = XENO_NO_ARMOR
	evasion = XENO_EVASION_LOW
	speed = XENO_SPEED_TIER_6

	evolution_allowed = FALSE
	can_be_revived = FALSE

	build_time_mult = BUILD_TIME_MULT_LESSER_DRONE
	behavior_delegate_type = /datum/behavior_delegate/lesser_drone_base

	caste_desc = "A builder of smaller hives. It depends on weeds for survival."
	can_hold_facehuggers = TRUE
	can_hold_eggs = CAN_HOLD_TWO_HANDS
	acid_level = 1
	weed_level = WEED_LEVEL_STANDARD

	tackle_min = 4
	tackle_max = 5

	organ_type = null

	aura_strength = XENO_PHERO_STRENGTH_WEAK

	minimap_icon = "lesser_drone"

/datum/caste_datum/lesser_drone/New()
	. = ..()

	resin_build_order = GLOB.resin_build_order_lesser_drone

/mob/living/carbon/xenomorph/lesser_drone
	caste_type = XENO_CASTE_LESSER_DRONE
	name = XENO_CASTE_LESSER_DRONE
	desc = "An alien drone. Looks... smaller."
	icon = 'icons/mob/xenos/castes/tier_0/lesser_drone.dmi'
	icon_size = 32
	icon_state = "Normal Lesser Drone Running"
	xenonid_pixel_x = -9
	tier = 0
	mob_flags = NOBIOSCAN
	mob_size = MOB_SIZE_XENO_VERY_SMALL
	life_value = 0
	default_honor_value = 0
	show_only_numbers = TRUE
	counts_for_slots = FALSE
	counts_for_roundend = FALSE
	refunds_larva_if_banished = FALSE
	health_threshold_dead = 0
	gib_chance = 100
	acid_blood_damage = 15
	inherent_verbs = list(
		/mob/living/carbon/xenomorph/proc/vent_crawl,
		/mob/living/carbon/xenomorph/proc/rename_tunnel,
		/mob/living/carbon/xenomorph/proc/set_hugger_reserve_for_morpher,
	)

	water_config = /datum/water_overlay_config/xeno/squatter

	icon_xeno = 'icons/mob/xenos/castes/tier_0/lesser_drone.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_0/lesser_drone.dmi'

	weed_food_icon = 'icons/mob/xenos/weeds.dmi'
	weed_food_states = list("Lesser_Drone_1","Lesser_Drone_2","Lesser_Drone_3")
	weed_food_states_flipped = list("Lesser_Drone_1","Lesser_Drone_2","Lesser_Drone_3")

/mob/living/carbon/xenomorph/lesser_drone/Initialize(mapload, mob/living/carbon/xenomorph/old_xeno, hivenumber)
	GLOB.xeno_ghost_role_mobs += src
	return ..()

/mob/living/carbon/xenomorph/lesser_drone/Destroy()
	GLOB.xeno_ghost_role_mobs -= src
	return ..()

/mob/living/carbon/xenomorph/lesser_drone/Login()
	var/last_ckey_inhabited = persistent_ckey
	. = ..()
	if(ckey == last_ckey_inhabited)
		return

	AddComponent(\
		/datum/component/temporary_mute,\
		"We aren't old enough to vocalize anything yet.",\
		"We aren't old enough to communicate like this yet.",\
		"We feel old enough to be able to vocalize and speak to the hivemind.",\
		3 MINUTES,\
	)

/mob/living/carbon/xenomorph/lesser_drone/age_xeno()
	if(stat == DEAD || !caste || QDELETED(src) || !client)
		return

	age = XENO_NORMAL
	hud_update()
	xeno_jitter(25)

/mob/living/carbon/xenomorph/lesser_drone/warn_away_timer()
	return // Ghostizing will just gib

/mob/living/carbon/xenomorph/lesser_drone/initialize_pass_flags(datum/pass_flags_container/PF)
	..()
	if (PF)
		PF.flags_pass = PASS_MOB_IS_XENO|PASS_MOB_THRU_XENO
		PF.flags_can_pass_all = PASS_MOB_IS_XENO|PASS_MOB_THRU_XENO

/mob/living/carbon/xenomorph/lesser_drone/ghostize(can_reenter_corpse = FALSE, aghosted = FALSE, transfer = FALSE)
	. = ..()
	if(. && !aghosted && !QDELETED(src))
		gib()

/mob/living/carbon/xenomorph/lesser_drone/handle_ghost_message()
	return

/datum/behavior_delegate/lesser_drone_base
	name = "Base Lesser Drone Behavior Delegate"

/datum/behavior_delegate/lesser_drone_base/on_life()
	if(locate(/obj/effect/alien/weeds) in get_turf(bound_xeno))
		return
	if(bound_xeno.body_position == STANDING_UP)
		bound_xeno.adjustBruteLoss(5)
		bound_xeno.updatehealth()


/datum/action/xeno_action/onclick/plant_weeds/lesser/use_ability(atom/target_atom, autoplanted)
	var/mob/living/carbon/xenomorph/lesser_drone/xeno = owner
	var/obj/effect/alien/weeds/node/mother_node

	for(var/obj/effect/alien/weeds/node/node_to_check in orange(4, owner))
		if(node_to_check.hivenumber == xeno.hivenumber)
			mother_node = node_to_check
			break
	if(!mother_node)
		to_chat(xeno, SPAN_XENOWARNING("We can only plant weed nodes near other weed nodes our hive owns!"))
		return

	. = ..()

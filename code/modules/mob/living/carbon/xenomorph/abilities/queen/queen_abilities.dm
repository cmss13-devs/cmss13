/datum/action/xeno_action/onclick/remove_eggsac
	name = "Remove Eggsac"
	action_icon_state = "grow_ovipositor"
	plasma_cost = 0

/datum/action/xeno_action/onclick/grow_ovipositor
	ability_description = "Anchor yourself to grow an ovipositor and lay eggs for the hive."
	name = "Grow Ovipositor (500)"
	action_icon_state = "grow_ovipositor"
	plasma_cost = 500
	xeno_cooldown = 5 MINUTES
	cooldown_message = "We are ready to grow an ovipositor again."
	no_cooldown_msg = FALSE // Needed for onclick actions

/datum/action/xeno_action/onclick/set_xeno_lead
	name = "Choose/Follow Xenomorph Leaders"
	action_icon_state = "xeno_lead"
	plasma_cost = 0
	xeno_cooldown = 3 SECONDS

/datum/action/xeno_action/activable/queen_heal
	name = "Heal Xenomorph (600)"
	action_icon_state = "heal_xeno"
	plasma_cost = 600
	macro_path = /datum/action/xeno_action/verb/verb_heal_xeno
	ability_primacy = XENO_PRIMARY_ACTION_1
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 8 SECONDS
	cooldown_message = "If we have the stores, we can heal one of our children again."

/datum/action/xeno_action/onclick/screech
	ability_stats_type = /datum/xeno_ability_stats/screech
	ability_description = "Unleash a roar that stuns nearby enemies in sight, knocking down those closest to you and temporarily deafening them. Nearby facehuggers are also affected. Available once mature."
	name = "Screech (250)"
	action_icon_state = "screech"
	macro_path = /datum/action/xeno_action/verb/verb_screech
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 50 SECONDS
	plasma_cost = 250
	cooldown_message = "We feel our throat muscles vibrate. We are ready to screech again."
	no_cooldown_msg = FALSE // Needed for onclick actions
	ability_primacy = XENO_SCREECH

XENO_ABILITY_STATS(screech, datum/action/xeno_action/onclick/screech)
	var/close_range = /datum/caste_datum/queen::screech_close_range
	var/far_range = /datum/caste_datum/queen::screech_range - 1
	var/close_stun = /datum/caste_datum/queen::screech_close_stun * GLOBAL_STATUS_MULTIPLIER * 0.1
	var/far_stun = /datum/caste_datum/queen::screech_far_stun * GLOBAL_STATUS_MULTIPLIER * 0.1
	return list(
		xeno_stat_row("Close stun and knockdown", list(xeno_description_value(close_stun, "crowd_control"), "s within ", xeno_description_value(close_range), " tiles.")),
		xeno_stat_row("Distant stun", list(xeno_description_value(far_stun, "crowd_control"), "s, up to ", xeno_description_value(far_range), " tiles.")),
	)

/datum/action/xeno_action/activable/queen_give_plasma
	name = "Give Plasma (400)"
	action_icon_state = "queen_give_plasma"
	plasma_cost = 400
	macro_path = /datum/action/xeno_action/verb/verb_plasma_xeno
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_2
	xeno_cooldown = 12 SECONDS
	cooldown_message = "If we have the stores, we can can offer plasma to one of our children again."

/datum/action/xeno_action/onclick/queen_word
	ability_description = "Broadcast a message to your hive."
	name = "Word of the Queen (50)"
	action_icon_state = "queen_word"
	plasma_cost = 50
	xeno_cooldown = 10 SECONDS
	macro_path = /mob/living/carbon/xenomorph/proc/hive_message

/datum/action/xeno_action/activable/gut
	ability_description = "Rip open an adjacent victim with your claws."
	name = "Gut (200)"
	action_icon_state = "gut"
	macro_path = /datum/action/xeno_action/verb/verb_gut
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 15 MINUTES
	plasma_cost = 200
	cooldown_message = "We feel our anger return. We are ready to gut again."

/datum/action/xeno_action/activable/expand_weeds
	name = "Expand Weeds (50)"
	action_icon_state = "plant_weeds"
	plasma_cost = 50
	ability_primacy = XENO_PRIMARY_ACTION_3
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 0.5 SECONDS

	var/node_plant_cooldown = 7 SECONDS
	var/node_plant_plasma_cost = 300
	var/turf_build_cooldown = 10 SECONDS

/datum/action/xeno_action/onclick/manage_hive
	ability_description = "Manage membership and permissions within your hive."
	name = "Manage The Hive"
	action_icon_state = "xeno_readmit"
	plasma_cost = 0

/datum/action/xeno_action/onclick/send_thoughts // and prayers
	ability_description = "Send a psychic whisper to issue an order or project psychic radiance."
	name = "Psychic Communication"
	action_icon_state = "psychic_whisper"
	plasma_cost = 0

/datum/action/xeno_action/activable/secrete_resin/remote/queen
	name = "Projected Resin (100)"
	action_icon_state = "secrete_resin"
	plasma_cost = 100
	xeno_cooldown = 0 SECONDS
	xeno_cooldown_interrupt_penalty = 15 SECONDS
	ability_primacy = XENO_PRIMARY_ACTION_5

	care_about_adjacency = FALSE
	build_speed_mod = 1.2

	var/boosted = FALSE

/datum/action/xeno_action/activable/secrete_resin/remote/queen/use_ability(atom/target_atom, mods)
	if(boosted)
		var/area/target_area = get_area(target_atom)
		if(!target_area)
			return

		if(target_area.linked_lz && istype(SSticker.mode, /datum/game_mode/colonialmarines))
			to_chat(owner, SPAN_XENONOTICE("It's too early to spread the hive this far."))
			return

	return ..()

/datum/action/xeno_action/activable/secrete_resin/remote/queen/give_to(mob/L)
	. = ..()
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(apply_queen_build_boost)))
	RegisterSignal(L, COMSIG_XENO_FINISH_BUILDING, PROC_REF(build_from_queue))

/datum/action/xeno_action/activable/secrete_resin/remote/queen/proc/build_from_queue(mob/living/carbon/xenomorph/queen/queen_owner, message = TRUE)
	if(!length(queen_owner.current_building_nodes) || !action_cooldown_check())
		return

	var/obj/effect/alien/resin/building_node/queued_node = queen_owner.current_building_nodes[1]
	if(!queued_node)
		return


	// Build turfs (walls) before objects (doors, and others)
	// This is because 1. Walls are the most important resin construction, 2. Walls are necessary for doors
	if((queued_node.resin_type in typesof(/datum/resin_construction/resin_obj)))
		for(var/obj/effect/alien/resin/building_node/other_node in queen_owner.current_building_nodes)
			if(other_node.resin_type in typesof(/datum/resin_construction/resin_turf))
				queued_node = other_node

	if(queued_node.temp_disable && (length(queen_owner.current_building_nodes) > 1))
		var/index_of_node = queen_owner.current_building_nodes[queued_node]
		queued_node = queen_owner.current_building_nodes[index_of_node + 1]

	// Shove the new node to the back of the list, in case it's a door and we fail to make it later
	LAZYREMOVE(queen_owner.current_building_nodes, queued_node)
	LAZYADD(queen_owner.current_building_nodes, queued_node)

	switch(queued_node.try_fill(queen_owner, build_cost = (plasma_cost != 0)))
		if(SECRETE_RESIN_INTERRUPT)
			apply_interrupt_penalty()
		if(SECRETE_RESIN_SUCCESS)
			return build_from_queue(queen_owner, message)

/datum/action/xeno_action/activable/secrete_resin/remote/queen/life_tick()
	. = ..()
	var/mob/living/carbon/xenomorph/queen/queen_owner = owner
	if(!queen_owner.ovipositor || queen_owner.action_busy)
		return
	build_from_queue(queen_owner, message = FALSE)

/datum/action/xeno_action/activable/secrete_resin/remote/queen/remove_from(mob/living/carbon/xenomorph/xeno)
	..()
	UnregisterSignal(xeno, COMSIG_XENO_FINISH_BUILDING)

// queenos don't need weeds under them to build on ovi
/datum/action/xeno_action/activable/secrete_resin/remote/queen/can_remote_build()
	return TRUE

/datum/action/xeno_action/activable/secrete_resin/remote/queen/proc/apply_queen_build_boost()
	var/boost_duration = 30 MINUTES
	// In the event secrete_resin is given after round start
	if(SSticker.round_start_time)
		boost_duration = (30 MINUTES) - (world.time - SSticker.round_start_time)
	if(boost_duration > 0)
		boosted = TRUE
		xeno_cooldown_interrupt_penalty = 7 SECONDS // still punish the queen when interrupted
		plasma_cost = 0
		build_speed_mod = 1
		thick = TRUE // Allow queen to remotely thicken structures.
		RegisterSignal(owner, COMSIG_XENO_THICK_RESIN_BYPASS, PROC_REF(override_secrete_thick_resin))
		addtimer(CALLBACK(src, PROC_REF(disable_boost)), boost_duration)

/datum/action/xeno_action/activable/secrete_resin/remote/queen/proc/disable_boost()
	xeno_cooldown_interrupt_penalty = 15 SECONDS // lower the penalty as we now have cooldown applied as well
	plasma_cost = 100
	boosted = FALSE
	thick = FALSE
	UnregisterSignal(owner, COMSIG_XENO_THICK_RESIN_BYPASS)

	if(owner)
		to_chat(owner, SPAN_XENOHIGHDANGER("Our boosted building has been disabled!"))

/datum/action/xeno_action/activable/secrete_resin/remote/queen/proc/override_secrete_thick_resin()
	return COMPONENT_THICK_BYPASS

/datum/action/xeno_action/activable/place_queen_beacon
	name = "Place Queen Beacon"
	action_icon_state = "place_queen_beacon"
	plasma_cost = 0
	action_type = XENO_ACTION_CLICK

	charges = 0

	var/datum/hive_status/hive
	var/list/transported_xenos

/datum/action/xeno_action/activable/place_queen_beacon/give_to(mob/living/carbon/xenomorph/queen/Q)
	. = ..()
	hive = Q.hive
	if(!Q.ovipositor)
		hide_from(Q)
	RegisterSignal(Q, COMSIG_QUEEN_MOUNT_OVIPOSITOR, PROC_REF(handle_mount_ovipositor))
	RegisterSignal(Q, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR, PROC_REF(handle_dismount_ovipositor))

/datum/action/xeno_action/activable/place_queen_beacon/remove_from(mob/living/carbon/xenomorph/X)
	. = ..()
	hive = null
	UnregisterSignal(X, list(
		COMSIG_QUEEN_MOUNT_OVIPOSITOR,
		COMSIG_QUEEN_DISMOUNT_OVIPOSITOR,
	))

/datum/action/xeno_action/activable/place_queen_beacon/proc/handle_mount_ovipositor(mob/living/carbon/xenomorph/queen/Q)
	SIGNAL_HANDLER
	unhide_from(Q)

/datum/action/xeno_action/activable/place_queen_beacon/proc/handle_dismount_ovipositor(mob/living/carbon/xenomorph/queen/Q)
	SIGNAL_HANDLER
	hide_from(Q)


/datum/action/xeno_action/activable/blockade
	name = "Place Blockade"
	action_icon_state = "place_blockade"
	plasma_cost = 300
	action_type = XENO_ACTION_CLICK

	var/obj/effect/alien/resin/resin_pillar/pillar_type = /obj/effect/alien/resin/resin_pillar
	var/time_taken = 6 SECONDS
	charges = 0

	var/brittle_time = 45 SECONDS
	var/decay_time = 45 SECONDS

/datum/action/xeno_action/activable/blockade/give_to(mob/living/carbon/xenomorph/queen/Q)
	. = ..()
	if(!Q.ovipositor)
		hide_from(Q)
	RegisterSignal(Q, COMSIG_QUEEN_MOUNT_OVIPOSITOR, PROC_REF(handle_mount_ovipositor))
	RegisterSignal(Q, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR, PROC_REF(handle_dismount_ovipositor))

/datum/action/xeno_action/activable/blockade/remove_from(mob/living/carbon/xenomorph/X)
	. = ..()
	UnregisterSignal(X, list(
		COMSIG_QUEEN_MOUNT_OVIPOSITOR,
		COMSIG_QUEEN_DISMOUNT_OVIPOSITOR,
	))

/datum/action/xeno_action/activable/blockade/proc/handle_mount_ovipositor(mob/living/carbon/xenomorph/queen/Q)
	SIGNAL_HANDLER
	unhide_from(Q)

/datum/action/xeno_action/activable/blockade/proc/handle_dismount_ovipositor(mob/living/carbon/xenomorph/queen/Q)
	SIGNAL_HANDLER
	hide_from(Q)

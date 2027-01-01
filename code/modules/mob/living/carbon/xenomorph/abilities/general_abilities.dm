//// Abilities used by multiple Xenos.
//// README
/*
	When I migrated abilities to these files c. 1/2020, I *tried* to mostly
	move the plasma cost and cooldown stuff to the new xeno_action format.
	however certain abilities (read: acid and resin-related) still deduct
	plasma internally. Bear that in mind. -4khan
*/

/mob/living/carbon/xenomorph/proc/set_selected_ability(datum/action/xeno_action/activable/ability)
	if(selected_ability)
		selected_ability.on_deselect(src)
	if(!ability)
		selected_ability = null
		if(client?.prefs.toggle_right_click_menu)
			client.set_right_click_menu_mode(shift_only = FALSE)
		return
	selected_ability = ability
	selected_ability.on_select(src)
	if(get_ability_mouse_key() == XENO_ABILITY_CLICK_RIGHT)
		client?.set_right_click_menu_mode(shift_only = TRUE)

/datum/action/xeno_action/onclick/plant_weeds
	ability_description = "Plant a node that spreads weeds across nearby ground."
	name = "Plant Weeds (75)"
	action_icon_state = "plant_weeds"
	plasma_cost = 75
	macro_path = /datum/action/xeno_action/verb/verb_plant_weeds
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 1 SECONDS
	ability_primacy = XENO_PRIMARY_ACTION_1

	var/plant_on_semiweedable = FALSE
	var/node_type = /obj/effect/alien/weeds/node

/datum/action/xeno_action/onclick/plant_weeds/predrop
	ability_primacy = XENO_NOT_PRIMARY_ACTION
	plasma_cost = 0

/datum/action/xeno_action/onclick/autoweeding_toggle
	ability_description = "Toggle automatic weed planting as you move."
	name = "Toggle Autoweeding"
	action_icon_state = "autoweed_toggle"
	plasma_cost = 0
	macro_path = /datum/action/xeno_action/verb/verb_toggle_autoweed
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 2 SECONDS
	ability_primacy = XENO_NOT_PRIMARY_ACTION

	var/auto_weeding = FALSE
	var/datum/action/xeno_action/onclick/plant_weeds/linked_planting

	var/step_count = 0
	var/step_delay = 0.3 SECONDS
	var/node_search_range = 4

// Resting
/datum/action/xeno_action/onclick/xeno_resting
	ability_description = "Lie down to rest or stand back up."
	name = "Rest"
	action_icon_state = "resting"
	action_type = XENO_ACTION_CLICK

/datum/action/xeno_action/onclick/xeno_resting/pathogen
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

/datum/action/xeno_action/onclick/xeno_resting/can_use_action()
	var/mob/living/carbon/xenomorph/X = owner
	if(X && !X.buckled && !X.is_mob_incapacitated())
		return TRUE

/datum/action/xeno_action/onclick/xeno_resting/give_to(mob/living/living_mob)
	. = ..()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno.resting)
		button.icon_state = "template_active"

// Shift Spits
/datum/action/xeno_action/onclick/shift_spits
	ability_description = "Switch between available spit types. Acid burns targets, while neurotoxin stuns."
	name = "Toggle Spit Type"
	action_icon_state = "shift_spit_neurotoxin"
	plasma_cost = 0
	macro_path = /datum/action/xeno_action/verb/verb_toggle_gas_type
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_2

/datum/action/xeno_action/onclick/shift_spits/can_use_action()
	var/mob/living/carbon/xenomorph/X = owner
	if(X && !X.buckled && !X.is_mob_incapacitated())
		return TRUE

/datum/action/xeno_action/onclick/shift_spits/conditor
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'
	ability_primacy = XENO_PRIMARY_ACTION_5

// release_haul
/datum/action/xeno_action/onclick/release_haul
	ability_description = "Release the creature you are hauling."
	name = "Release"
	action_icon_state = "release_haul"
	plasma_cost = 0
	macro_path = /datum/action/xeno_action/verb/verb_release_haul
	action_type = XENO_ACTION_CLICK

/datum/action/xeno_action/onclick/release_haul/pathogen
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

// Choose Resin
/datum/action/xeno_action/onclick/choose_resin
	preview_icon_file = 'icons/mob/hud/xeno_building.dmi'
	preview_icon_state = /datum/resin_construction/resin_turf/wall::construction_name
	ability_description = "Select the structure you will build when secreting resin."
	name = "Choose Resin Structure"
	action_icon_state = "retrieve_egg"
	plasma_cost = 0
	macro_path = /datum/action/xeno_action/verb/verb_choose_resin_structure
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_2

/datum/action/xeno_action/onclick/choose_resin/queen_macro //so it doesn't screw other macros up
	ability_primacy = XENO_PRIMARY_ACTION_4 //it's important that hivelord and drone have the same macros because their playstyle is similar, but it's not as important for queen since her playstyle is very different

/datum/action/xeno_action/onclick/choose_resin/predrop
	ability_primacy = XENO_NOT_PRIMARY_ACTION

/datum/action/xeno_action/onclick/choose_resin/pathogen
	name = "Choose Mycelium Structure"
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

/datum/action/xeno_action/onclick/choose_resin/pathogen/not_primary
	ability_primacy = XENO_NOT_PRIMARY_ACTION

/datum/action/xeno_action/onclick/choose_resin/pathogen/overmind_macro //so it doesn't screw other macros up
	ability_primacy = XENO_PRIMARY_ACTION_4

// Secrete Resin
/datum/action/xeno_action/activable/secrete_resin
	ability_description = "Shape your selected resin structure on weeds."
	name = "Secrete Resin"
	action_icon_state = "secrete_resin"
	var/thick = FALSE
	var/make_message = TRUE
	macro_path = /datum/action/xeno_action/verb/verb_secrete_resin
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_3

	/// In addition to the cooldown on building, you also get an increased cooldown after canceling that building or when interrupted.
	var/xeno_cooldown_interrupt_penalty = 1 SECONDS
	/// Something went wrong, for example, you can't build here
	var/xeno_cooldown_fail = 0.1 SECONDS
	/// Placement time increase modifier
	var/build_speed_mod = 1

	plasma_cost = 1

/datum/action/xeno_action/activable/secrete_resin/can_use_action()
	. = ..()
	if(!.)
		return FALSE

	var/mob/living/carbon/xenomorph/X = owner
	if(X)
		return X.selected_resin
	else
		return FALSE

/datum/action/xeno_action/activable/secrete_resin/queen_macro //see above for reasoning
	ability_primacy = XENO_PRIMARY_ACTION_5

/datum/action/xeno_action/activable/secrete_resin/hivelord
	ability_description = "Build a thick resin structure or reinforce existing resin."
	name = "Secrete Thick Resin"
	thick = TRUE

/datum/action/xeno_action/activable/secrete_resin/predrop
	ability_primacy = XENO_TECH_SECRETE_RESIN
	plasma_cost = 0

/datum/action/xeno_action/activable/secrete_resin/pathogen
	name = "Shape Mycelium"
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

/datum/action/xeno_action/activable/secrete_resin/pathogen/archon
	ability_primacy = XENO_PRIMARY_ACTION_4

/datum/action/xeno_action/activable/secrete_resin/pathogen/thick
	name = "Shape Thick Mycelium"
	thick = TRUE

/datum/action/xeno_action/activable/secrete_resin/pathogen/overmind_macro
	ability_primacy = XENO_PRIMARY_ACTION_5

//resin marker
/datum/action/xeno_action/activable/info_marker
	name = "Mark Resin"
	action_icon_state = "mark"
	macro_path = /datum/action/xeno_action/verb/verb_mark_resin
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_NOT_PRIMARY_ACTION
	xeno_cooldown = 10 SECONDS
	var/max_markers = 3

/datum/action/xeno_action/activable/info_marker/update_button_icon(datum/xeno_mark_define/x)
	. = ..()
	if(!x)
		return
	button.overlays.Cut()
	button.overlays += image('icons/mob/hud/actions_xeno.dmi', "mark_[x.icon_state]")

/datum/action/xeno_action/activable/info_marker/queen
	ability_description = "Leave a resin marker to direct the hive to a location."
	max_markers = 5

// Corrosive Acid
/datum/action/xeno_action/activable/corrosive_acid
	ability_stats_type = /datum/xeno_ability_stats/activable_corrosive_acid
	ability_description = "Coat an object or wall in acid to dissolve it over time."
	name = "Corrosive Acid (100)"
	action_icon_state = "corrosive_acid"
	var/acid_plasma_cost = 100
	var/level = 2 //level of the acid strength
	var/acid_type = /obj/effect/xenomorph/acid
	macro_path = /datum/action/xeno_action/verb/verb_corrosive_acid
	ability_primacy = XENO_CORROSIVE_ACID
	action_type = XENO_ACTION_CLICK
	ability_uses_acid_overlay = TRUE

XENO_ABILITY_STATS(activable_corrosive_acid, datum/action/xeno_action/activable/corrosive_acid)
	return list(
		XENO_STAT_PLASMA(acid_plasma_cost, "Base plasma cost"),
	)

/datum/action/xeno_action/activable/corrosive_acid/New()
	update_level()
	. = ..()

/datum/action/xeno_action/activable/corrosive_acid/proc/update_level()
	switch(level)
		if(1)
			name = "Corrosive Acid (75)"
			acid_plasma_cost = 75
			acid_type = /obj/effect/xenomorph/acid/weak
		if(2)
			name = "Corrosive Acid (100)"
			acid_plasma_cost = 100
			acid_type = /obj/effect/xenomorph/acid
		if(3)
			name = "Corrosive Acid (125)"
			acid_plasma_cost = 125
			acid_type = /obj/effect/xenomorph/acid/strong

/datum/action/xeno_action/activable/corrosive_acid/weak
	name = "Corrosive Acid (75)"
	acid_plasma_cost = 75
	level = 1
	acid_type = /obj/effect/xenomorph/acid/weak

/datum/action/xeno_action/activable/corrosive_acid/strong
	name = "Corrosive Acid (125)"
	acid_plasma_cost = 125
	level = 3
	acid_type = /obj/effect/xenomorph/acid/strong

/datum/action/xeno_action/onclick/emit_pheromones
	ability_description = "Choose a pheromone aura to support nearby sisters."
	name = "Emit Pheromones (30)"
	action_icon_state = "emit_pheromones"
	plasma_cost = 30
	macro_path = /datum/action/xeno_action/verb/verb_pheremones
	action_type = XENO_ACTION_CLICK

/datum/action/xeno_action/onclick/emit_pheromones/can_use_action()
	var/mob/living/carbon/xenomorph/X = owner
	if(X && !X.buckled && !X.is_mob_incapacitated() && (!X.current_aura || X.plasma_stored >= plasma_cost))
		return TRUE

/datum/action/xeno_action/onclick/emit_pheromones/pathogen
	name = "Emit Pheremone Spores (30)"
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

// Pounce
// Subtype this to customize behavior, or do it at runtime
/datum/action/xeno_action/activable/pounce
	name = "Pounce"
	action_icon_state = "pounce"
	var/action_text = "pounce"
	macro_path = /datum/action/xeno_action/verb/verb_pounce
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 4 SECONDS
	plasma_cost = 10

	// Config options
	var/distance = 6 // 6 for runners, 4 for ravagers and praes

	var/knockdown = TRUE // Should we knock down the target?
	var/knockdown_duration = 1 // 1 for runners, 3 for lurkers.
										// ONLY USED IF THE POUNCE KNOCKS DOWN

	var/slash = FALSE // Do we slash upon reception?
	var/slash_bonus_damage = 0 // Any bonus damage to apply on the tackle slash, if applicable

	var/freeze_self = TRUE // Should we freeze ourselves after the lunge?
	var/freeze_time = 0.5 SECONDS // 5 for runners, 15 for lurkers
	var/freeze_timer_id = TIMER_ID_NULL // Timer to cancel the end freeze if it can be cancelled earlier
	var/freeze_play_sound = TRUE

	var/windup = FALSE // Is there a do_after before we pounce?
	var/windup_duration = 2 SECONDS // How long to wind up, if applicable
	var/windup_interruptable = TRUE // Can the windup be interrupted?

	var/can_be_shield_blocked = FALSE // Some legacy stuff, self explanatory
	var/should_destroy_objects = FALSE  // Only used for ravager charge
	var/pounce_pass_flags // Pounce flags to customize what pounce can go over/through
	var/throw_speed = SPEED_FAST // Throw speed
	var/tracks_target = TRUE // Does it track the target atom?

	var/list/pounce_callbacks = null // Specific callbacks to invoke when a pounce lands on an atom of a specific type
										// (note that if a collided atom does not match any of the key types, defaults to the appropriate X_launch_collision proc)

/datum/action/xeno_action/activable/pounce/New()
	. = ..()
	initialize_pounce_pass_flags()
	pounce_callbacks = list()
	pounce_callbacks[/mob] = DYNAMIC(/mob/living/carbon/xenomorph/proc/pounced_mob_wrapper)
	pounce_callbacks[/obj] = DYNAMIC(/mob/living/carbon/xenomorph/proc/pounced_obj_wrapper)
	pounce_callbacks[/turf] = DYNAMIC(/mob/living/carbon/xenomorph/proc/pounced_turf_wrapper)

/datum/action/xeno_action/activable/pounce/proc/initialize_pounce_pass_flags()
	pounce_pass_flags = PASS_OVER_THROW_MOB

/**
 * Any additional effects to apply to the target
 * is called if and only if we actually hit a human target
*/
/datum/action/xeno_action/activable/pounce/proc/additional_effects(mob/living/L)
	return

/// Additional effects to apply even if we don't hit anything
/datum/action/xeno_action/activable/pounce/proc/additional_effects_always()
	return

/**
 * Effects to apply *inmediately* before pouncing.
 */
/datum/action/xeno_action/activable/pounce/proc/pre_pounce_effects()
	return

/datum/action/xeno_action/activable/pounce/proc/end_pounce_freeze()
	if(freeze_timer_id == TIMER_ID_NULL)
		return
	var/mob/living/carbon/xenomorph/X = owner
	REMOVE_TRAIT(X, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Pounce"))
	deltimer(freeze_timer_id)
	freeze_timer_id = TIMER_ID_NULL
	to_chat(X, SPAN_XENONOTICE("Slashing frenzies us! We feel free to move immediately!"))

/// Any effects to apply to the xenomorph before the windup occurs
/datum/action/xeno_action/activable/pounce/proc/pre_windup_effects()
	return

/// Any effects to apply to the xenomorph after the windup finishes (or is interrupted)
/datum/action/xeno_action/activable/pounce/proc/post_windup_effects(interrupted)
	SHOULD_CALL_PARENT(TRUE)
	if(!owner)
		return
	owner.flags_atom &= ~DIRLOCK

/datum/action/xeno_action/onclick/toggle_long_range
	ability_description = "Extend your vision to scout distant terrain and targets."
	name = "Toggle Long-Range Sight"
	action_icon_state = "toggle_long_range"
	macro_path = /datum/action/xeno_action/verb/verb_toggle_long_range
	action_type = XENO_ACTION_ACTIVATE
	var/should_delay = FALSE
	var/delay = 2 SECONDS
	var/handles_movement = TRUE

	/// how much you can move before zoom breaks
	var/movement_buffer = 0

	/// if we can move while zoomed, how slowed will we be when zoomed in? Use speed modifier defines.
	var/movement_slowdown = 0

/datum/action/xeno_action/onclick/toggle_long_range/can_use_action()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno && !xeno.is_mob_incapacitated() && !xeno.buckled)
		return TRUE

/datum/action/xeno_action/onclick/toggle_long_range/give_to(mob/living/living_mob)
	. = ..()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno.is_zoomed)
		button.icon_state = "template_active"

/datum/action/xeno_action/onclick/toggle_long_range/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/xeno = owner

	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_SIGHT_IGNORE_REST) && !xeno.check_state())
		return

	if(xeno.observed_xeno)
		return

	if(xeno.is_zoomed)
		xeno.zoom_out() // will call on_zoom_out()
		return
	xeno.visible_message(SPAN_NOTICE("[xeno] starts looking off into the distance."),
		SPAN_NOTICE("We start focusing our sight to look off into the distance."), null, 5)
	if (should_delay)
		if(!do_after(xeno, delay, INTERRUPT_NO_NEEDHAND, BUSY_ICON_GENERIC))
			return
	if(xeno.is_zoomed)
		return
	if(handles_movement)
		RegisterSignal(xeno, COMSIG_MOB_MOVE_OR_LOOK, PROC_REF(handle_mob_move_or_look))
	if(movement_slowdown)
		xeno.speed_modifier += movement_slowdown
		xeno.recalculate_speed()
	xeno.zoom_in()
	button.icon_state = "template_active"
	return ..()

/datum/action/xeno_action/onclick/toggle_long_range/proc/on_zoom_out()
	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.visible_message(SPAN_NOTICE("[xeno] stops looking off into the distance."),
	SPAN_NOTICE("We stop looking off into the distance."), null, 5)
	if(movement_slowdown)
		xeno.speed_modifier -= movement_slowdown
		xeno.recalculate_speed()
	button.icon_state = "template_xeno"

/datum/action/xeno_action/onclick/toggle_long_range/proc/on_zoom_in()
	return

/datum/action/xeno_action/onclick/toggle_long_range/proc/handle_mob_move_or_look(mob/living/carbon/xenomorph/xeno, actually_moving, direction, specific_direction)
	SIGNAL_HANDLER
	movement_buffer--
	if(!actually_moving)
		return
	if(movement_buffer <= 0)
		movement_buffer = initial(movement_buffer)
		xeno.zoom_out() // will also handle icon_state
		UnregisterSignal(xeno, COMSIG_MOB_MOVE_OR_LOOK)

// General use acid spray, can be subtyped to customize behavior.
// ... or mutated at runtime by another action that retrieves and edits these values
// ... as they are all safely mutable. (Except possibly xeno_cooldown)
/datum/action/xeno_action/activable/spray_acid
	ability_stats_type = /datum/xeno_ability_stats/activable_spray_acid
	ability_description = "Spray acid across the ground to burn enemies in its path."
	name = "Spray Acid"
	action_icon_state = "spray_acid"
	var/action_text = "spray acid"
	macro_path = /datum/action/xeno_action/verb/verb_spray_acid
	action_type = XENO_ACTION_CLICK
	ability_uses_acid_overlay = TRUE

	plasma_cost = 40
	xeno_cooldown = 8 SECONDS
	cooldown_message = "Our acid glands refill. We are ready to spray acid again."


	// Configurable options

	var/spray_type = ACID_SPRAY_LINE // Enum for the shape of spray to do
	var/spray_distance = 5 // Distance to spray
	var/spray_effect_type = /obj/effect/xenomorph/spray

	var/activation_delay = FALSE // Is there an activation delay?
	var/activation_delay_length = 0 // Only used if activation_delay is TRUE.

XENO_ABILITY_STATS(activable_spray_acid, datum/action/xeno_action/activable/spray_acid)
	var/obj/effect/xenomorph/spray/spray = XENO_ABILITY_VALUE(ability, spray_effect_type)
	return list(
		XENO_STAT_TILES(spray_distance, "Range"),
	) + spray_stats(spray)

/datum/action/xeno_action/activable/transfer_plasma
	ability_stats_type = /datum/xeno_ability_stats/activable_transfer_plasma
	ability_description = "Give some of your plasma to another xenomorph."
	name = "Transfer Plasma"
	action_icon_state = "transfer_plasma"
	var/plasma_transfer_amount = 50
	var/transfer_delay = 2 SECONDS
	var/max_range = 2
	macro_path = /datum/action/xeno_action/verb/verb_transfer_plasma
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_4

XENO_ABILITY_STATS(activable_transfer_plasma, datum/action/xeno_action/activable/transfer_plasma)
	return list(
		XENO_STAT_PLASMA(plasma_transfer_amount, "Plasma transferred"),
		XENO_STAT_TILES(max_range, "Range"),
		XENO_STAT_DURATION(transfer_delay, "Channel time"),
	)

/datum/action/xeno_action/activable/transfer_plasma/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.xeno_transfer_plasma(target, plasma_transfer_amount, transfer_delay, max_range)
	return ..()

/datum/action/xeno_action/onclick/xenohide
	ability_description = "Flatten yourself to hide beneath objects."
	name = "Hide"
	action_icon_state = "xenohide"
	plasma_cost = 0
	xeno_cooldown = 0.5 SECONDS
	macro_path = /datum/action/xeno_action/verb/verb_hide
	action_type = XENO_ACTION_CLICK
	listen_signal = COMSIG_KB_XENO_HIDE

/datum/action/xeno_action/onclick/xenohide/pathogen
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

/datum/action/xeno_action/onclick/xenohide/can_use_action()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!xeno)
		return FALSE
	if(xeno.on_fire)
		return FALSE
	if(xeno.action_busy)
		return FALSE
	if(!xeno.buckled && !xeno.is_mob_incapacitated() && !LAZYLEN(xeno.buckled_mobs))
		if(!(SEND_SIGNAL(xeno, COMSIG_LIVING_SHIMMY_LAYER) & COMSIG_LIVING_SHIMMY_LAYER_CANCEL))
			return TRUE

/// remove hide and apply modified attack cooldown
/datum/action/xeno_action/onclick/xenohide/proc/post_attack()
	var/mob/living/carbon/xenomorph/xeno = owner
	UnregisterSignal(xeno, list(COMSIG_MOB_STATCHANGE, COMSIG_LIVING_PRE_DOAFTER))
	if(xeno.layer == XENO_HIDING_LAYER)
		xeno.layer = initial(xeno.layer)
		button.icon_state = "template_xeno"
		xeno.update_wounds()
		xeno.update_layer()
	apply_cooldown(4) //2 second cooldown after attacking

/datum/action/xeno_action/onclick/xenohide/give_to(mob/living/living_mob)
	. = ..()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno.layer == XENO_HIDING_LAYER)
		button.icon_state = "template_active"

/datum/action/xeno_action/onclick/place_trap
	ability_description = "Shape a resin hole that can conceal a facehugger or store acid."
	name = "Place resin hole (200)"
	action_icon_state = "place_trap"
	plasma_cost = 200
	macro_path = /datum/action/xeno_action/verb/verb_resin_hole
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_2

/datum/action/xeno_action/activable/place_construction
	ability_description = "Mark a site for a hive structure that sisters can build by donating plasma."
	name = "Order Construction (400)"
	action_icon_state = "morph_resin"
	macro_path = /datum/action/xeno_action/verb/place_construction
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_5

/datum/action/xeno_action/activable/place_construction/not_primary //so it doesn't screw other macros up
	preview_as = /datum/action/xeno_action/activable/place_construction
	ability_primacy = XENO_NOT_PRIMARY_ACTION

/datum/action/xeno_action/activable/xeno_spit
	ability_description = "Spit a projectile at a distant target."
	name = "Xeno Spit"
	action_icon_state = "xeno_spit"
	macro_path = /datum/action/xeno_action/verb/verb_xeno_spit
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_1
	xeno_cooldown = 2.5 SECONDS
	no_cooldown_msg = TRUE // Currently [14.6.25], every xeno that uses this save Boiler has a cooldown far too fast for messages to be worth it
	ability_uses_acid_overlay = TRUE

	var/sound_to_play = "acid_spit"
	var/aim_turf = FALSE
	///should we pick where the mouse is aiming when windup ends
	var/retarget_after_windup = FALSE
	///target obtained from click drag
	var/new_target

/datum/action/xeno_action/activable/xeno_spit/queen_macro //so it doesn't screw other macros up
	ability_stats_type = /datum/xeno_ability_stats/queen_spit
	ability_primacy = XENO_PRIMARY_ACTION_3
	ability_description = "Spit a projectile at a distant target. Available once mature."

XENO_ABILITY_STATS(queen_spit, datum/action/xeno_action/activable/xeno_spit/queen_macro)
	var/damage = /datum/ammo/xeno/acid/spatter::damage
	return list(
		XENO_STAT_VALUE("Acid base burn damage", damage, "burn", "."),
		XENO_STAT_VALUE("Neurotoxin knockdown", /datum/ammo/xeno/toxin/queen::effect_power * GLOBAL_STATUS_MULTIPLIER DECISECONDS_TO_SECONDS, "crowd_control", "s."),
		XENO_STAT_VALUE("Neurotoxin stimulant drain", /datum/ammo/xeno/toxin/queen::drain_power, null, " units."),
		XENO_STAT_VALUE("Neurotoxin range", /datum/ammo/xeno/toxin/queen::max_range, null, " tiles."),
	)

/datum/action/xeno_action/activable/xeno_spit/conditor
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'
	ability_primacy = XENO_PRIMARY_ACTION_2

/datum/action/xeno_action/activable/tail_stab
	ability_stats_type = /datum/xeno_ability_stats/activable_tail_stab
	ability_description = "Thrust your tail at a nearby enemy for a melee strike."
	name = "Tail Stab"
	action_icon_state = "tail_attack"
	action_type = XENO_ACTION_CLICK
	charge_time = 1 SECONDS
	xeno_cooldown = 10 SECONDS
	ability_primacy = XENO_TAIL_STAB
	var/stab_range = 2
	/// Used for defender's tail 'stab'.
	var/blunt_stab = FALSE
	var/damage_multiplier = TAILSTAB_MOB_DAMAGE_MULTIPLIER
	cooldown_message = "Our tail is no longer tired. We can stab with it again."

XENO_ABILITY_STATS(activable_tail_stab, datum/action/xeno_action/activable/tail_stab)
	return list(
		XENO_STAT_TILES(stab_range, "Range"),
		XENO_STAT_VALUE("Melee damage multiplier", XENO_ABILITY_VALUE(ability, damage_multiplier), "brute", "x."),
	)

/datum/action/xeno_action/activable/tail_stab/pathogen
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

/datum/action/xeno_action/onclick/evolve
	name = "Evolve"
	action_icon_state = "evolve"
	action_type = XENO_ACTION_CLICK
	listen_signal = COMSIG_KB_XENO_EVOLVE

/datum/action/xeno_action/onclick/evolve/action_activate()
	. = ..()
	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.do_evolve()

/datum/action/xeno_action/onclick/evolve/can_use_action()
	if(!owner)
		return FALSE
	var/mob/living/carbon/xenomorph/xeno = owner
	// Perform check_state(TRUE) silently:
	if(xeno && !xeno.is_mob_incapacitated() || !xeno.buckled || !xeno.evolving && xeno.plasma_stored >= plasma_cost)
		return TRUE

/datum/action/xeno_action/onclick/transmute
	name = "Transmute"
	action_icon_state = "transmute"
	action_type = XENO_ACTION_CLICK
	macro_path = /mob/living/carbon/xenomorph/proc/verb_transmute

/datum/action/xeno_action/onclick/transmute/action_activate()
	. = ..()
	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.verb_transmute()

/datum/action/xeno_action/onclick/transmute/can_use_action()
	if(!owner)
		return FALSE
	var/mob/living/carbon/xenomorph/xeno = owner
	// Perform check_state(TRUE) silently:
	if(xeno && !xeno.is_mob_incapacitated() || !xeno.buckled || !xeno.evolving && xeno.plasma_stored >= plasma_cost)
		return TRUE

/datum/action/xeno_action/active_toggle/toggle_meson_vision
	ability_description = "Toggle vision that reveals terrain through obstructions."
	name = "Toggle Meson Vision"
	action_icon_state = "project_xeno"
	plasma_cost = 0
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_5

/datum/action/xeno_action/active_toggle/toggle_meson_vision/enable_toggle()
	. = ..()
	owner.sight |= SEE_TURFS

/datum/action/xeno_action/active_toggle/toggle_meson_vision/disable_toggle()
	. = ..()
	owner.sight &= ~SEE_TURFS

/mob/living/carbon/xenomorph/proc/add_abilities()
	if(!caste.base_actions)
		return
	for(var/action_path in caste.base_actions)
		give_action(src, action_path)
	add_predrop_building()

/mob/living/carbon/xenomorph/proc/add_predrop_building()
	if(!istype(SSticker.mode, /datum/game_mode/bug_hunt) || SSobjectives.first_drop_complete || tier < 1 || tier > 3)
		return
	var/has_weeds = FALSE
	var/has_resin = FALSE
	for(var/datum/action/xeno_action/action in actions)
		if(istype(action, /datum/action/xeno_action/onclick/plant_weeds))
			has_weeds = TRUE
		else if(istype(action, /datum/action/xeno_action/activable/secrete_resin))
			has_resin = TRUE
		else
			continue
		action.plasma_cost = 0

	if(!has_weeds)
		give_action(src, /datum/action/xeno_action/onclick/plant_weeds/predrop)
	if(!has_resin)
		give_action(src, /datum/action/xeno_action/onclick/choose_resin/predrop)
		give_action(src, /datum/action/xeno_action/activable/secrete_resin/predrop)

/mob/living/carbon/xenomorph/proc/remove_predrop_building()
	for(var/datum/action/xeno_action/action in actions)
		if(action.type == /datum/action/xeno_action/activable/secrete_resin/predrop)
			QDEL_NULL_LIST(current_building_nodes)
			qdel(action)
		else if(action.type == /datum/action/xeno_action/onclick/plant_weeds/predrop || action.type == /datum/action/xeno_action/onclick/choose_resin/predrop)
			qdel(action)
		else if(istype(action, /datum/action/xeno_action/onclick/plant_weeds) || istype(action, /datum/action/xeno_action/activable/secrete_resin))
			action.plasma_cost = initial(action.plasma_cost)


/datum/action/xeno_action/onclick/toggle_seethrough
	ability_description = "Toggle transparency so you can see what is beneath you."
	name = "Toggle Seethrough"
	action_icon_state = "xenohide"
	xeno_cooldown = 5 SECONDS
	ability_primacy = XENO_BECOME_SEETHROUGH

/datum/action/xeno_action/onclick/toggle_seethrough/pathogen
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'

/datum/action/xeno_action/onclick/toggle_seethrough/use_ability(atom/target)
	var/datum/component/seethrough_mob/seethroughComp = owner.GetComponent(/datum/component/seethrough_mob)
	. = ..()

	if(!.)
		return

	if(!action_cooldown_check())
		return

	seethroughComp.toggle_active()
	apply_cooldown()


/mob/living/carbon/xenomorph/proc/set_orders()
	set category = "Alien.Hivemind-Control"
	set name = "Set Hive Orders (50)"
	set desc = "Give some specific orders to the hive. They can see this on the status pane."

	if(!check_state())
		return
	if(last_special > world.time)
		return
	if(!check_plasma(50))
		return
	use_plasma(50)

	var/txt = strip_html(input("Set the hive's orders to what? Leave blank to clear it.", "Hive Orders",""))
	if(txt)
		xeno_message("<B>The Queen's will overwhelms our instincts...</B>", 3, hivenumber)
		xeno_message("<B>\""+txt+"\"</B>", 3, hivenumber)
		xeno_maptext(txt, "Hive Orders Updated", hivenumber)
		hive.hive_orders = txt
		log_hiveorder("[key_name(usr)] has set the Hive Order to: [txt]")
	else
		hive.hive_orders = ""

	last_special = world.time + 15 SECONDS

/mob/living/carbon/xenomorph/proc/hive_message()
	set category = "Alien.Hivemind"
	set name = "Word of the Queen (50)"
	set desc = "Send a message to all aliens in the hive that is big and visible."
	if(client.prefs.muted & MUTE_IC)
		to_chat(src, SPAN_DANGER("You cannot send Announcements (muted)."))
		return
	if(health <= 0)
		to_chat(src, SPAN_WARNING("You can't do that while unconscious."))
		return FALSE
	if(!check_plasma(50))
		return FALSE

	// Get a reference to the ability to utilize cooldowns
	var/datum/action/xeno_action/onclick/queen_word/word_ability = locate() in actions
	if(!word_ability?.action_cooldown_check())
		return FALSE
	if(word_ability.hidden)
		return FALSE

	var/input = tgui_input_text(src, "This message will be broadcast throughout the hive.", "Word of the Queen", multiline=TRUE)
	if(!input)
		return FALSE

	use_plasma(50)
	word_ability.apply_cooldown()

	xeno_announcement(input, hivenumber, "The words of the [name] reverberate in our head...")

	message_admins("[key_name_admin(src)] has created a Word of the Queen report:")
	log_admin("[key_name_admin(src)] Word of the Queen: [input]")
	return TRUE

/mob/living/carbon/xenomorph/proc/claw_toggle()
	set name = "Permit/Disallow Harming"
	set desc = "Allows you to permit the hive to harm/slash."
	set category = "Alien.Hivemind-Control"

	if(stat)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(!hive)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		CRASH("[src] attempted to toggle slashing without a linked hive")

	if(hive.hive_flags_locked)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(TIMER_COOLDOWN_CHECK(src, COOLDOWN_TOGGLE_SLASH))
		to_chat(src, SPAN_WARNING("You must wait a bit before you can toggle this again."))
		return

	var/current_setting = null
	if(CHECK_MULTIPLE_BITFIELDS(hive.hive_flags, XENO_SLASH_ALLOW_ALL))
		current_setting = "Allowed"
	else if(!(hive.hive_flags & XENO_SLASH_INFECTED) && (hive.hive_flags & XENO_SLASH_NORMAL))
		current_setting = "Restricted - Infected Hosts"
	else if(!(hive.hive_flags & XENO_SLASH_ALLOW_ALL))
		current_setting = "Forbidden"

	var/choice = tgui_input_list(src, "Choose which level of harming hosts to permit to your hive.", "Harming", list("Forbidden", "Restricted - Infected Hosts", "Allowed"), theme="hive_status", default=current_setting)
	if(!choice)
		return

	if(choice == "Allowed")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already allow harming."))
			return
		to_chat(src, SPAN_XENONOTICE("We allow harming."))
		xeno_message(SPAN_XENOANNOUNCE("The Queen has <b>permitted</b> the harming of hosts! Go hog wild!"), hivenumber=hivenumber)
		hive.hive_flags |= XENO_SLASH_ALLOW_ALL
	else if(choice == "Restricted - Infected Hosts")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already forbid harming of infected hosts."))
			return
		to_chat(src, SPAN_XENONOTICE("We forbid harming of infected hosts."))
		xeno_message(SPAN_XENOANNOUNCE("The Queen has <b>restricted</b> the harming of hosts. We can no longer slash infected hosts."), hivenumber=hivenumber)
		hive.hive_flags &= ~XENO_SLASH_INFECTED
		hive.hive_flags |= XENO_SLASH_NORMAL
	else if(choice == "Forbidden")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already forbid harming entirely."))
			return
		to_chat(src, SPAN_XENONOTICE("We forbid harming entirely."))
		xeno_message(SPAN_XENOANNOUNCE("The Queen has <b>forbidden</b> the harming of hosts. We can no longer slash our enemies."), hivenumber=hivenumber)
		hive.hive_flags &= ~XENO_SLASH_ALLOW_ALL

	TIMER_COOLDOWN_START(src, COOLDOWN_TOGGLE_SLASH, 30 SECONDS)

/mob/living/carbon/xenomorph/proc/construction_toggle()
	set name = "Permit/Disallow Construction Placement"
	set desc = "Allows you to permit the hive to place construction nodes freely."
	set category = "Alien.Hivemind-Control"

	if(stat)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(!hive)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		CRASH("[src] attempted to toggle construction without a linked hive")

	if(hive.hive_flags_locked)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(TIMER_COOLDOWN_CHECK(src, COOLDOWN_TOGGLE_CONSTRUCTION))
		to_chat(src, SPAN_WARNING("You must wait a bit before you can toggle this again."))
		return

	var/current_setting = null
	if(CHECK_MULTIPLE_BITFIELDS(hive.hive_flags, XENO_CONSTRUCTION_ALLOW_ALL))
		current_setting = "Anyone"
	else if(!(hive.hive_flags & XENO_CONSTRUCTION_NORMAL) && CHECK_MULTIPLE_BITFIELDS(hive.hive_flags, XENO_CONSTRUCTION_QUEEN|XENO_CONSTRUCTION_LEADERS))
		current_setting = "Leaders"
	else if(!(hive.hive_flags & (XENO_CONSTRUCTION_LEADERS|XENO_CONSTRUCTION_NORMAL)) && (hive.hive_flags & XENO_CONSTRUCTION_QUEEN))
		current_setting = "Queen"

	var/choice = tgui_input_list(src, "Choose which level of construction placement freedom to permit to your hive.", "Construction", list("Queen", "Leaders", "Anyone"), theme="hive_status", default=current_setting)
	if(!choice)
		return

	if(choice == "Anyone")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already allow construction placement to all builder castes."))
			return
		to_chat(src, SPAN_XENONOTICE("We allow construction placement to all builder castes."))
		xeno_message("The Queen has <b>permitted</b> the placement of construction nodes to all builder castes!", hivenumber=hivenumber)
		hive.hive_flags |= XENO_CONSTRUCTION_ALLOW_ALL
	else if(choice == "Leaders")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already restrict construction placement to leaders only."))
			return
		to_chat(src, SPAN_XENONOTICE("We restrict construction placement to leaders only."))
		xeno_message("The Queen has <b>restricted</b> the placement of construction nodes to leading builder castes only.", hivenumber=hivenumber)
		hive.hive_flags &= ~XENO_CONSTRUCTION_NORMAL
		hive.hive_flags |= XENO_CONSTRUCTION_QUEEN|XENO_CONSTRUCTION_LEADERS
	else if(choice == "Queen")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already forbid construction placement entirely."))
			return
		to_chat(src, SPAN_XENONOTICE("We forbid construction placement entirely."))
		xeno_message("The Queen has <b>forbidden</b> the placement of construction nodes to all but herself.", hivenumber=hivenumber)
		hive.hive_flags &= ~(XENO_CONSTRUCTION_LEADERS|XENO_CONSTRUCTION_NORMAL)
		hive.hive_flags |= XENO_CONSTRUCTION_QUEEN

	TIMER_COOLDOWN_START(src, COOLDOWN_TOGGLE_CONSTRUCTION, 30 SECONDS)

/mob/living/carbon/xenomorph/proc/destruction_toggle()
	set name = "Permit/Disallow Special Structure Destruction"
	set desc = "Allows you to permit the hive to destroy special structures freely."
	set category = "Alien.Hivemind-Control"

	if(stat)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(!hive)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		CRASH("[src] attempted to toggle deconstruction without a linked hive")

	if(hive.hive_flags_locked)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(TIMER_COOLDOWN_CHECK(src, COOLDOWN_TOGGLE_DECONSTRUCTION))
		to_chat(src, SPAN_WARNING("You must wait a bit before you can toggle this again."))
		return

	var/current_setting = null
	if(CHECK_MULTIPLE_BITFIELDS(hive.hive_flags, XENO_DECONSTRUCTION_ALLOW_ALL))
		current_setting = "Anyone"
	else if(!(hive.hive_flags & XENO_DECONSTRUCTION_NORMAL) && CHECK_MULTIPLE_BITFIELDS(hive.hive_flags, XENO_DECONSTRUCTION_QUEEN|XENO_DECONSTRUCTION_LEADERS))
		current_setting = "Leaders"
	else if(!(hive.hive_flags & (XENO_DECONSTRUCTION_LEADERS|XENO_DECONSTRUCTION_NORMAL)) && (hive.hive_flags & XENO_DECONSTRUCTION_QUEEN))
		current_setting = "Queen"

	var/choice = tgui_input_list(src, "Choose which level of destruction freedom to permit to your hive.", "Deconstruction", list("Queen", "Leaders", "Anyone"), theme="hive_status", default=current_setting)
	if(!choice)
		return

	if(choice == "Anyone")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already allow special structure destruction to all builder castes and leaders."))
			return
		to_chat(src, SPAN_XENONOTICE("We allow special structure destruction to all builder castes and leaders."))
		xeno_message("The Queen has <b>permitted</b> the destruction of special structures to all builder castes and leaders!", hivenumber=hivenumber)
		hive.hive_flags |= XENO_DECONSTRUCTION_ALLOW_ALL
	else if(choice == "Leaders")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already restrict special structure destruction to leaders only."))
			return
		to_chat(src, SPAN_XENONOTICE("We restrict special structure destruction to leaders only."))
		xeno_message("The Queen has <b>restricted</b> the destruction of special structures to leaders only.", hivenumber=hivenumber)
		hive.hive_flags &= ~XENO_DECONSTRUCTION_NORMAL
		hive.hive_flags |= XENO_DECONSTRUCTION_QUEEN|XENO_DECONSTRUCTION_LEADERS
	else if(choice == "Queen")
		if(current_setting == choice)
			to_chat(src, SPAN_XENOWARNING("We already forbid special structure destruction entirely."))
			return
		to_chat(src, SPAN_XENONOTICE("We forbid special structure destruction entirely."))
		xeno_message("The Queen has <b>forbidden</b> the destruction of special structures to all but herself.", hivenumber=hivenumber)
		hive.hive_flags &= ~(XENO_DECONSTRUCTION_LEADERS|XENO_DECONSTRUCTION_NORMAL)
		hive.hive_flags |= XENO_DECONSTRUCTION_QUEEN

	TIMER_COOLDOWN_START(src, COOLDOWN_TOGGLE_DECONSTRUCTION, 30 SECONDS)

/mob/living/carbon/xenomorph/proc/unnesting_toggle()
	set name = "Permit/Disallow Unnesting"
	set desc = "Allows you to restrict unnesting to drones."
	set category = "Alien.Hivemind-Control"

	if(stat)
		to_chat(src, SPAN_WARNING("You can't do that now."))

	if(!hive)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		CRASH("[src] attempted to toggle unnesting without a linked hive")

	if(hive.hive_flags_locked)
		to_chat(src, SPAN_WARNING("You can't do that now."))
		return

	if(TIMER_COOLDOWN_CHECK(src, COOLDOWN_TOGGLE_UNNESTING))
		to_chat(src, SPAN_WARNING("You must wait a bit before you can toggle this again."))
		return

	var/current_setting = null
	if(!(hive.hive_flags & XENO_UNNESTING_RESTRICTED))
		current_setting = "Anyone"
	else if(hive.hive_flags & XENO_UNNESTING_RESTRICTED)
		current_setting = "Drone castes"

	var/choice = tgui_input_list(src, "Choose which level of unnesting freedom to permit to your hive.", "Unnesting", list("Drone castes", "Anyone"), theme="hive_status", default=current_setting)
	if(!choice)
		return

	if(choice == "Anyone")
		if(!(hive.hive_flags & XENO_UNNESTING_RESTRICTED))
			to_chat(src, SPAN_XENOWARNING("We have already allowed everyone to unnest hosts."))
			return
		to_chat(src, SPAN_XENONOTICE("We have allowed everyone to unnest hosts."))
		xeno_message("The Queen has <b>allowed</b> everyone to unnest hosts.", hivenumber=hivenumber)
		hive.hive_flags &= ~XENO_UNNESTING_RESTRICTED
	else
		if(hive.hive_flags & XENO_UNNESTING_RESTRICTED)
			to_chat(src, SPAN_XENOWARNING("We have already forbidden anyone to unnest hosts, except for the drone caste."))
			return
		to_chat(src, SPAN_XENONOTICE("We have forbidden anyone to unnest hosts, except for the drone caste."))
		xeno_message("The Queen has <b>forbidden</b> anyone to unnest hosts, except for the drone caste.", hivenumber=hivenumber)
		hive.hive_flags |= XENO_UNNESTING_RESTRICTED

	TIMER_COOLDOWN_START(src, COOLDOWN_TOGGLE_UNNESTING, 30 SECONDS)

/mob/living/carbon/xenomorph/proc/xeno_gut(atom/target)
	if(!iscarbon(target))
		return FALSE
	if(HAS_TRAIT(target, TRAIT_HAULED))
		to_chat(src, SPAN_XENOWARNING("[target] needs to be released first."))
		return FALSE
	var/mob/living/carbon/victim = target

	if(get_dist(src, victim) > 1)
		return FALSE

	if(!check_state())
		return FALSE

	if(issynth(victim))
		var/obj/limb/head/synthhead = victim.get_limb("head")
		if(synthhead.status & LIMB_DESTROYED)
			return FALSE

	if(isxeno(victim))
		var/mob/living/carbon/xenomorph/xeno = victim
		if(hivenumber == xeno.hivenumber)
			to_chat(src, SPAN_WARNING("You can't bring yourself to harm a fellow sister to this magnitude."))
			return FALSE

	var/turf/cur_loc = victim.loc
	if(!istype(cur_loc))
		return FALSE

	if(action_busy)
		return FALSE

	if(!check_plasma(200))
		return FALSE

	visible_message(SPAN_XENOWARNING("[src] begins slowly lifting [victim] into the air."),
	SPAN_XENOWARNING("You begin focusing your anger as you slowly lift [victim] into the air."))
	if(do_after(src, 80, INTERRUPT_ALL, BUSY_ICON_HOSTILE, victim))
		if(!victim)
			return FALSE
		if(victim.loc != cur_loc)
			return FALSE
		if(!check_plasma(200))
			return FALSE

		use_plasma(200)

		visible_message(SPAN_XENODANGER("[src] viciously smashes and wrenches [victim] apart!"),
		SPAN_XENODANGER("You suddenly unleash pure anger on [victim], instantly wrenching \him apart!"))
		emote("roar")

		attack_log += text("\[[time_stamp()]\] <font color='red'>gibbed [key_name(victim)]</font>")
		victim.attack_log += text("\[[time_stamp()]\] <font color='orange'>was gibbed by [key_name(src)]</font>")
		victim.gib(create_cause_data("Queen gutting", src)) //Splut

		stop_pulling()
		return TRUE

/datum/action/xeno_action/activable/absorb
	name = "Absorb"
	ability_description = "Absorb a dead mob, gaining evolution and enabling passive evolution gain."
	button_icon_state = "template_pathogen"
	icon_file = 'icons/mob/hud/actions_pathogen.dmi'
	action_icon_state = "headbite"
	macro_path = /datum/action/xeno_action/verb/verb_patho_absorb
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_NOT_PRIMARY_ACTION
	xeno_cooldown = 2.5 SECONDS
	no_cooldown_msg = TRUE // Currently [14.6.25], every xeno that uses this save Boiler has a cooldown far too fast for messages to be worth it

	var/absorb_damage = 50 //how much damage to apply to the body once absorbing is done

/datum/action/xeno_action/activable/absorb/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner

	if(!iscarbon(target_atom))
		return

	var/mob/living/carbon/target_carbon = target_atom

	XENO_ACTION_CHECK(xeno)

	if(target_carbon.stat != DEAD)
		to_chat(xeno, SPAN_XENODANGER("We must use this on a dead target."))
		return

	if(xeno.can_gain_evo)
		to_chat(xeno, SPAN_XENODANGER("We have already absorbed a target, wait until we evolve."))
		return

	if(xeno.tier == 2 && target_carbon.status_flags & PERMANENTLY_DEAD)
		to_chat(xeno, SPAN_XENODANGER("This host can no longer be revived, we must find a healthier one."))
		return

	if(target_carbon.eaten)
		to_chat(xeno, SPAN_XENODANGER("This host has already been consumed."))
		return

	if(xeno.action_busy)
		return

	if(target_carbon.status_flags & XENO_HOST)
		for(var/obj/item/alien_embryo/embryo in target_carbon)
			if(HIVE_ALLIED_TO_HIVE(xeno.hivenumber, embryo.hivenumber))
				to_chat(xeno, SPAN_WARNING("We should not harm this host! It has a sister inside."))
				return

	xeno.visible_message(SPAN_DANGER("[xeno] grabs [target_carbon] aggressively. Their white body begins shifting..."),
	SPAN_XENOWARNING("We grab [target_carbon] aggressively, and begin absorbing them."))

	if(!do_after(xeno, 0.8 SECONDS, INTERRUPT_NO_NEEDHAND, BUSY_ICON_HOSTILE, numticks = 2)) // would be 0.75 but that doesn't really work with numticks
		return

	// To make sure that the headbite does nothing if the target is moved away.
	if(!xeno.Adjacent(target_carbon))
		to_chat(xeno, SPAN_XENOHIGHDANGER("We missed! Our target moved before we could finish headbiting them!"))
		return

	to_chat(xeno, SPAN_XENOHIGHDANGER("We tear into the host, adding their biomass onto our own. Our apotheosis is approaching."))
	playsound(target_carbon,'sound/weapons/alien_bite2.ogg', 50, TRUE)
	xeno.visible_message(SPAN_DANGER("[xeno] pierces [target_carbon]’s head with its inner jaw!"))
	xeno.flick_attack_overlay(target_carbon, "headbite")
	xeno.animation_attack_on(target_carbon, pixel_offset = 16)
	if(xeno.tier == 1)
		xeno.evolution_stored += 100
		target_carbon.apply_armoured_damage(absorb_damage, ARMOR_MELEE, BRUTE, penetration = ARMOR_PENETRATION_TIER_1)
	else if(xeno.tier == 2)
		xeno.evolution_stored += 150
		target_carbon.apply_armoured_damage(absorb_damage * 2, ARMOR_MELEE, BRUTE, penetration = ARMOR_PENETRATION_TIER_1)
	xeno.can_gain_evo = TRUE
	target_carbon.eaten = TRUE
	xeno.xeno_jitter(1 SECONDS)
	xeno.flick_heal_overlay(3 SECONDS, "#00B800")
	xeno.emote("roar")
	log_attack("[key_name(target_carbon)] was absorbed by [key_name(xeno)].")
	apply_cooldown()
	return ..()

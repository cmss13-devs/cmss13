/datum/action/xeno_action
	/// Player-facing explanation shown when comparing strain abilities.
	var/ability_description
	/// Grabs the ability stats for a datum/xeno_ability_stats
	var/ability_stats_type
	/// Representative sprite.
	var/preview_icon_file
	var/preview_icon_state
	/// Equivalent ability when a subtype only changes the macro slot.
	var/preview_as
	icon_file = 'icons/mob/hud/actions_xeno.dmi'
	button_icon_state = "template_xeno"
	var/plasma_cost = 0
	var/macro_path
	var/action_type = XENO_ACTION_CLICK // Determines how macros interact with this action. Defines are in xeno.dm in the defines folder.
	var/ability_primacy = XENO_NOT_PRIMARY_ACTION // Determines how the default ability macros handle this.

	// Cooldown
	/// Cooldown of the ability (do not use the cooldown var)
	/// Probably should only have the cooldown var, but that is for another rework
	var/xeno_cooldown = null
	var/cooldown_message = null
	var/no_cooldown_msg = FALSE

	var/cooldown_timer_id = TIMER_ID_NULL // holds cooldown timer ID

	// Track state so we can effectively REDUCE xeno_cooldown by removing and replacing timers.
	var/current_cooldown_start_time = 0
	var/current_cooldown_duration = 0

	var/duration_timer_id = TIMER_ID_NULL // holds duration timer ID
	var/current_duration_start_time = 0
	var/current_duration_duration = 0

	// Charging
	/// When set, an ability has to be charged up by being the active ability before it can be used
	var/charge_time = null
	var/charge_ready = TRUE
	var/charge_timer_id = TIMER_ID_NULL

	var/charges = NO_ACTION_CHARGES

	/// Should the ability trigger an acid overlay for their respective caste upon action selection and deselection.
	var/ability_uses_acid_overlay = FALSE

	/// When set to TRUE, it will change button visual to "yellow" frame, remember to add FALSE later to stop.
	var/display_buffed = FALSE

/datum/action/xeno_action/New(Target, override_icon_state)
	. = ..()
	if(charges != NO_ACTION_CHARGES)
		RegisterSignal(src, COMSIG_XENO_ACTION_USED, PROC_REF(remove_charge))
	if(charge_time)
		charge_ready = FALSE
	update_button_icon()

/datum/action/xeno_action/Destroy()
	STOP_PROCESSING(SSfasteffects, src)
	. = ..()

/datum/action/xeno_action/process(delta_time)
	if(duration_timer_id != TIMER_ID_NULL)
		return update_duration_visual()

	return update_cooldown_visual()

/datum/action/xeno_action/proc/remove_charge()
	SIGNAL_HANDLER
	charges--
	if(!charges)
		remove_from(owner)

// Actually applies the effects of the action.
// Circa 1/2020, effects for even non-activable abilities are moved
// under this proc.
// __MUST__ call apply_cooldown if xeno_cooldown are desired.
// Should where possible modify no state on the host Xenos besides
// state intrinsic to all Xenos.
// Any strain or caste-specific state should be stored on behavior_delegate objects
// which use_ability invocations can modify using typechecks and typecasts where appropriate.
/datum/action/xeno_action/proc/use_ability(atom/target)
	SHOULD_CALL_PARENT(TRUE)
	if(!owner)
		return FALSE
	track_xeno_ability_stats()
	for(var/datum/action/action in owner.actions)
		action.update_button_icon()
	return TRUE

// Track statistics for this ability
/datum/action/xeno_action/proc/track_xeno_ability_stats()
	if(!owner)
		return
	var/mob/living/carbon/xenomorph/xeno = owner
	if(name && GLOB.round_statistics)
		GLOB.round_statistics.track_ability_usage(name)
		xeno.track_ability_usage(name, xeno.caste_type)

/datum/action/xeno_action/can_use_action()
	if(!owner)
		return FALSE
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno && !xeno.is_mob_incapacitated() && !HAS_TRAIT(xeno, TRAIT_DAZED) && xeno.body_position == STANDING_UP && !xeno.buckled && xeno.plasma_stored >= plasma_cost)
		return TRUE
	return FALSE

/datum/action/xeno_action/give_to(mob/living/living)
	..()
	if(macro_path)
		add_verb(living, macro_path)

/datum/action/xeno_action/update_button_icon()
	if(!button)
		return
	button.icon_state = visual_button_upgrade(button.icon_state)
	if(!can_use_action())
		button.color = rgb(128,0,0,128)
	else if(!action_cooldown_check())
		if(cooldown_timer_id == TIMER_ID_NULL) // if this is null, we're here because we haven't charged up yet
			button.color = rgb(200, 65, 115, 200)
		else
			button.color = rgb(240,180,0,200)
	else
		button.color = rgb(255,255,255,255)

/// Used to display "upgraded" icon or overlay on button to visually indicate that ability A is powered by ability B.
/datum/action/xeno_action/proc/visual_button_upgrade(current_icon_state)
	current_icon_state = remove_upgrade_button_suffix(current_icon_state, "_buffed")

	if(!display_buffed)
		return current_icon_state

	return "[current_icon_state]_buffed"

/datum/action/xeno_action/proc/remove_upgrade_button_suffix(current_icon_state, suffix)
	if(copytext(current_icon_state, length(current_icon_state) - length(suffix) + 1) != suffix)
		return current_icon_state

	return copytext(current_icon_state, 1, length(current_icon_state) - length(suffix) + 1)

// Helper proc that checks and uses plasma if possible, returning TRUE
// if the use was successful
/datum/action/xeno_action/proc/check_and_use_plasma_owner(plasma_to_use)
	if(!check_plasma_owner(plasma_to_use))
		return FALSE

	use_plasma_owner(plasma_to_use)
	return TRUE

// Checks the host Xeno's plasma. Returns TRUE if the amount of plasma
// is sufficient to use the ability and FALSE otherwise.
/datum/action/xeno_action/proc/check_plasma_owner(plasma_to_use)
	if(!owner)
		return

	var/plasma_to_check = plasma_cost
	if(plasma_to_use)
		plasma_to_check = plasma_to_use

	var/mob/living/carbon/xenomorph/xeno = owner
	return xeno.check_plasma(plasma_to_check)

// Uses plasma on the owner.
/datum/action/xeno_action/proc/use_plasma_owner(plasma_to_use)
	if(!owner)
		return

	var/plasma_to_check = plasma_cost
	if(plasma_to_use)
		plasma_to_check = plasma_to_use

	var/mob/living/carbon/xenomorph/xeno = owner
	xeno.use_plasma(plasma_to_check)

/// A wrapper for use_ability that sends a signal
/datum/action/xeno_action/proc/use_ability_wrapper(...)
	// TODO: make hidden a part of can_use_action
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!xeno || !can_use_action() || (!istype(src, /datum/action/xeno_action/onclick/xeno_resting) && !xeno.check_ability_lockout()))
		SEND_SIGNAL(src, COMSIG_XENO_FAILED_ACTION_USED, owner)
		return FALSE

	SEND_SIGNAL(src, COMSIG_XENO_PRE_ACTION_USED, owner)

	if(!hidden && use_ability(arglist(args)))
		SEND_SIGNAL(src, COMSIG_XENO_ACTION_USED, owner)
		return TRUE

	SEND_SIGNAL(src, COMSIG_XENO_FAILED_ACTION_USED, owner)
	return FALSE

// For actions that do something on each life tick
/datum/action/xeno_action/proc/life_tick()
	return

// Activable actions - most abilities in the game. Require Shift/Middle click to do their 'main' effects.
// The action_activate code of these actions does NOT call use_ability.
/datum/action/xeno_action/activable

/datum/action/xeno_action/activable/can_use_action()
	return TRUE

// Called when the action is clicked on.
// For non-activable Xeno actions, this is used to
// actually DO the action.
/datum/action/xeno_action/activable/action_activate()
	. = ..()
	if(!owner)
		return
	if(hidden)
		return // There's no where we want a hidden action to be selectable right?
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno.selected_ability == src)
		if(xeno.deselect_timer > world.time)
			return // We clicked the same ability in a very short time
		if(xeno.client && xeno.client.prefs && xeno.client.prefs.toggle_prefs & TOGGLE_ABILITY_DEACTIVATION_OFF)
			return
		to_chat(xeno, "You will no longer use [name] with [xeno.get_ability_mouse_name()].")
		button.icon_state = "template_xeno"
		xeno.set_selected_ability(null)
		if(charge_time)
			stop_charging_ability()
		if(ability_uses_acid_overlay)
			xeno.overlays -= xeno.acid_overlay
	else
		to_chat(xeno, "You will now use [name] with [xeno.get_ability_mouse_name()].")
		if(xeno.selected_ability)
			xeno.selected_ability.action_deselect()
			if(xeno.selected_ability.charge_time)
				xeno.selected_ability.stop_charging_ability()
		button.icon_state = "template_on"
		xeno.set_selected_ability(src)
		xeno.deselect_timer = world.time + 5 // Half a second
		if(charges != NO_ACTION_CHARGES)
			to_chat(xeno, SPAN_INFO("It has [charges] uses left."))
		if(charge_time)
			start_charging_ability()
		if(ability_uses_acid_overlay && !xeno.resting && xeno.stat != DEAD)
			if(!HAS_TRAIT(xeno, TRAIT_FLOORED))
				xeno.overlays |= xeno.acid_overlay
	update_button_icon()


// Called when a different action is clicked on and this one is deselected.
/datum/action/xeno_action/activable/proc/action_deselect()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(ability_uses_acid_overlay)
		xeno.overlays -= xeno.acid_overlay
	button.icon_state = "template_xeno"
	update_button_icon()

/datum/action/xeno_action/activable/remove_from(mob/living/carbon/xenomorph/xeno)
	..()
	if(xeno.selected_ability == src)
		xeno.set_selected_ability(null)
	if(macro_path)
		remove_verb(xeno, macro_path)


// 'Onclick' actions - the bulk of the ability's work is done when the button is clicked. Just a thin wrapper that immediately calls into
// use_ability. Anything that uses onclick should not require an argument to be handed to action_activate in order to function.
/datum/action/xeno_action/onclick
	action_type = XENO_ACTION_CLICK
	no_cooldown_msg = TRUE

/datum/action/xeno_action/onclick/action_activate()
	. = ..()
	use_ability_wrapper(null)

// Adds a cooldown to this
// According to the cooldown variables set on this and
// the age of the host Xenomorph, where applicable
// IF YOU WANT AGE SCALING SET IT
// THIS PROC SHOULD NEVER BE OVERRIDDEN BY CHILDREN
// AND SHOULD __ALWAYS__ BE CALLED IN USE_ABILITY
/datum/action/xeno_action/proc/apply_cooldown(cooldown_modifier = 1)
	if(!owner)
		return
	var/mob/living/carbon/xenomorph/xeno = owner
	// Uh oh! STINKY! already on cooldown
	if(cooldown_timer_id != TIMER_ID_NULL)
	/*
		Debug log disabled due to our historical inability at doing anything meaningful about it
		And to make room for ones that matter more in regard to our ability to fix.
		The whole of ability code is fucked up, the 'SHOULD NEVER BE OVERRIDDEN' note above is
		completely ignored as about 20 procs override it ALREADY...
		This is broken beyond repair and should just be reimplemented
		log_debug("Xeno action [src] tried to go on cooldown while already on cooldown.")
		log_admin("Xeno action [src] tried to go on cooldown while already on cooldown.")
		*/
		return

	var/cooldown_to_apply = xeno_cooldown * cooldown_modifier

	if(!cooldown_to_apply)
		return

	cooldown_to_apply = cooldown_to_apply * (1 - clamp(xeno.cooldown_reduction_percentage, 0, 0.5))

	// Add a unique timer
	cooldown_timer_id = addtimer(CALLBACK(src, PROC_REF(on_cooldown_end)), cooldown_to_apply, TIMER_UNIQUE|TIMER_STOPPABLE)
	current_cooldown_duration = cooldown_to_apply
	current_cooldown_start_time = world.time
	START_PROCESSING(SSfasteffects, src)

	// Update our button
	update_button_icon()

// Call when you absolutely MUST have a cooldown of the passed duration
// Useful for things like abilities with 2 xeno_cooldown
// Otherwise identical to apply_cooldown, but likewise should not be overridden
/datum/action/xeno_action/proc/apply_cooldown_override(cooldown_duration)
	if(!owner)
		return

	if(cooldown_timer_id != TIMER_ID_NULL)
		deltimer(cooldown_timer_id)

	var/mob/living/carbon/xenomorph/xeno = owner
	// Note: no check to see if we're already on CD. we just flat override whatever's there
	cooldown_duration = cooldown_duration * (1 - clamp(xeno.cooldown_reduction_percentage, 0, 0.5))
	cooldown_timer_id = addtimer(CALLBACK(src, PROC_REF(on_cooldown_end)), cooldown_duration, TIMER_OVERRIDE|TIMER_UNIQUE|TIMER_STOPPABLE)
	current_cooldown_duration = cooldown_duration
	current_cooldown_start_time = world.time
	START_PROCESSING(SSfasteffects, src)

// Checks whether the action is on cooldown. Should not be overridden.
// Returns TRUE if the action can be used and FALSE otherwise.
/datum/action/xeno_action/action_cooldown_check()
	return (cooldown_timer_id == TIMER_ID_NULL) && (!charge_time || charge_ready)

// What occurs when a cooldown ends NATURALLY. Ties into ability_cooldown_over, which tells the source Xeno
// that it can do stuff again and handles any other end-of-cooldown behavior. ability_cooldown_over
// is called when a cooldown ends prematurely and otherwise.
/datum/action/xeno_action/proc/on_cooldown_end()
	if(cooldown_timer_id == TIMER_ID_NULL)
		/* See notes above in apply_cooldown()
		log_debug("Xeno action [src] tried to go off cooldown while already off cooldown.")
		log_admin("Xeno action [src] tried to go off cooldown while already off cooldown.")
		*/
		return

	cooldown_timer_id = TIMER_ID_NULL
	// Don't need to clean up our timer
	current_cooldown_start_time = 0
	current_cooldown_duration = 0
	ability_cooldown_over()
	return

// Immediately force-ends the current cooldown.
/datum/action/xeno_action/proc/end_cooldown()
	if(cooldown_timer_id == TIMER_ID_NULL)
		/* See notes above in apply_cooldown()
		log_debug("Xeno action [src] tried to force end cooldown while already off cooldown.")
		log_admin("Xeno action [src] tried to force end cooldown while already off cooldown.")
		*/
		return

	deltimer(cooldown_timer_id)
	cooldown_timer_id = TIMER_ID_NULL
	current_cooldown_start_time = 0
	current_cooldown_duration = 0
	ability_cooldown_over()
	return

// Attempts to _reduce_ the cooldown by the passed amount in deciseconds. makes use of some state
// we tracked earlier, because unfortunately the timer SS doesn't support querying the time from
// an existing timer by ID. So we just delete it and add a new one if necessary
/datum/action/xeno_action/proc/reduce_cooldown(amount)
	if(cooldown_timer_id == TIMER_ID_NULL)
		/* See notes above in apply_cooldown()
		log_debug("Xeno action [src] tried to force end cooldown while already off cooldown.")
		log_admin("Xeno action [src] tried to force end cooldown while already off cooldown.")
		*/
		return

	// Unconditionally delete the first timer
	deltimer(cooldown_timer_id)
	cooldown_timer_id = TIMER_ID_NULL

	// Are we done, or do we need to add a new timer
	if((current_cooldown_start_time + current_cooldown_duration - amount) < world.time)
		// We are done, no more cooldown.
		current_cooldown_start_time = 0
		current_cooldown_duration = 0
		ability_cooldown_over()
	else
		// Looks like timers are back on the menu, boys
		var/new_cooldown_duration = current_cooldown_duration - amount - (world.time - current_cooldown_start_time)
		cooldown_timer_id = addtimer(CALLBACK(src, PROC_REF(on_cooldown_end)), new_cooldown_duration, TIMER_UNIQUE | TIMER_STOPPABLE)
		current_cooldown_duration = new_cooldown_duration
		current_cooldown_start_time = world.time

	return

// Called when the cooldown ends from any source.
// This is VERY safe to override if you're looking to do extra things when a cooldown
// goes up.
// Possible extensions of this code: add procs that do this
// for all cases, so people that don't understand this code can more
// easily use it
/datum/action/xeno_action/proc/ability_cooldown_over()
	if(!owner)
		return
	for(var/xeno in owner.actions)
		var/datum/action/act = xeno
		act.update_button_icon()
	if(!no_cooldown_msg && owner.client?.prefs.show_cooldown_messages)
		if(cooldown_message)
			to_chat(owner, SPAN_XENODANGER("[cooldown_message]"))
		else
			to_chat(owner, SPAN_XENODANGER("We feel our strength return! We can use [name] again!"))

/datum/action/xeno_action/proc/start_charging_ability()
	charge_timer_id = addtimer(CALLBACK(src, PROC_REF(finish_charging_ability)), charge_time, TIMER_UNIQUE|TIMER_STOPPABLE)
	to_chat(owner, SPAN_XENOWARNING("We start charging up our <b>[name]</b>!"))

/datum/action/xeno_action/proc/finish_charging_ability()
	charge_timer_id = TIMER_ID_NULL
	charge_ready = TRUE
	update_button_icon()

/datum/action/xeno_action/proc/stop_charging_ability()
	charge_ready = FALSE
	update_button_icon()
	if(charge_timer_id == TIMER_ID_NULL)
		return
	deltimer(charge_timer_id)
	charge_timer_id = TIMER_ID_NULL

// Helper proc to check if there is anything blocking the way from mob "mob" to the atom "atom"
// Max distance can be supplied to check some of the way instead of the whole way.
/proc/check_clear_path_to_target(mob/mob, atom/atom, smash_windows = TRUE, max_distance = 1000)
	if(atom.z != mob.z)
		return FALSE

	var/list/turf/path = get_line(mob, atom, include_start_atom = FALSE)
	var/distance = 0
	for(var/turf/turf in path)
		if(distance >= max_distance)
			return FALSE
		distance++

		if(turf.density || turf.opacity)
			return FALSE

		// H'yup, it's the snowflake check for dropships
		if(istype(turf, /turf/closed/shuttle/))
			return FALSE

		for(var/obj/structure/structure in turf)
			if(istype(structure, /obj/structure/window/framed) && smash_windows)
				var/obj/structure/window/framed/W = structure
				if(!W.unslashable)
					W.deconstruct(disassembled = FALSE)

			if(structure.opacity)
				return FALSE

	return TRUE


//An ability that does something actively when toggled
/datum/action/xeno_action/active_toggle
	action_type = XENO_ACTION_ACTIVATE
	var/action_active = FALSE //Is the action active
	var/plasma_use_per_tick = 0 //How much plasma it costs us to upkeep
	var/action_start_message = ""
	var/action_end_message = ""

/datum/action/xeno_action/active_toggle/can_use_action()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(xeno && !xeno.is_mob_incapacitated() && (action_active || xeno.plasma_stored >= plasma_cost))
		return TRUE
	return FALSE

/datum/action/xeno_action/active_toggle/action_activate()
	. = ..()
	toggle_toggle()

/datum/action/xeno_action/active_toggle/life_tick()
	if(action_active && should_use_plasma())
		. = check_and_use_plasma_owner(plasma_use_per_tick)
		if(. == FALSE)
			disable_toggle()
		return
	return FALSE

//Checking if plasma should be used
/datum/action/xeno_action/active_toggle/proc/should_use_plasma()
	return TRUE

/datum/action/xeno_action/active_toggle/proc/toggle_toggle()
	if(action_active)
		disable_toggle()
	else
		var/mob/living/carbon/xenomorph/xeno = owner
		if(!xeno.check_ability_lockout())
			return
		enable_toggle()

/datum/action/xeno_action/active_toggle/proc/disable_toggle()
	action_active = FALSE
	button.icon_state = "template_xeno"
	if(action_end_message)
		to_chat(owner, SPAN_WARNING(action_end_message))

/datum/action/xeno_action/active_toggle/proc/enable_toggle()
	if(!check_and_use_plasma_owner(plasma_cost))
		return
	action_active = TRUE
	button.icon_state = "template_active"
	track_xeno_ability_stats()
	if(action_start_message)
		to_chat(owner, SPAN_NOTICE(action_start_message))

///Use to display duration time of active ability.
/datum/action/xeno_action/proc/start_duration_display(duration)
	if(duration_timer_id != TIMER_ID_NULL)
		deltimer(duration_timer_id)
		duration_timer_id = TIMER_ID_NULL

	duration_timer_id = addtimer(CALLBACK(src, PROC_REF(end_duration_display)), duration, TIMER_STOPPABLE)

	current_duration_start_time = world.time
	current_duration_duration = duration

	START_PROCESSING(SSfasteffects, src)

///Use to stop display duration time of active ability.
/datum/action/xeno_action/proc/end_duration_display()
	if(duration_timer_id != TIMER_ID_NULL)
		deltimer(duration_timer_id)
		duration_timer_id = TIMER_ID_NULL
	current_duration_start_time = 0
	current_duration_duration = 0

	update_button_icon()

/datum/action/xeno_action/proc/update_duration_visual()
	var/time_left = max(current_duration_start_time + current_duration_duration - world.time, 0)
	if(!owner || time_left <= 0 || duration_timer_id == TIMER_ID_NULL)
		button.set_maptext()
		return PROCESS_KILL
	button.set_maptext(SMALL_FONTS(7, round(time_left/10, 0.1)), 4, 4)

/datum/action/xeno_action/proc/update_cooldown_visual()
	var/time_left = max(current_cooldown_start_time + current_cooldown_duration - world.time, 0)
	if(!owner || time_left <= 0 || cooldown_timer_id == TIMER_ID_NULL)
		button.set_maptext()
		return PROCESS_KILL
	button.set_maptext(SMALL_FONTS_COLOR(7, round(time_left/10, 0.1), "#fffb00"), 4, 4)

/datum/action/xeno_action/proc/on_select(mob/user)
	return

/datum/action/xeno_action/proc/on_deselect(mob/user)
	return

/// Type previews and real abilities share the same typed stat declarations
/proc/get_xeno_ability_stats(datum/action/xeno_action/ability)
	var/stats_type = initial(ability.ability_stats_type)
	if(!stats_type)
		return list()
	var/datum/xeno_ability_stats/formatter = new stats_type
	var/list/stats = formatter.get_stats(ability)
	qdel(formatter)
	return stats

/// Compatibility for action button descriptions
/proc/get_xeno_ability_description(datum/action/xeno_action/ability, structured = FALSE)
	var/description = XENO_ABILITY_VALUE(ability, ability_description)
	var/list/stats = get_xeno_ability_stats(ability)
	if(!length(stats))
		return description
	var/list/parts = list(description)
	for(var/list/stat as anything in stats)
		parts += "\n[stat["label"]]: "
		parts += stat["parts"]
	if(structured)
		return parts
	var/list/text_parts = list()
	for(var/part in parts)
		if(islist(part))
			var/list/value_part = part
			text_parts += value_part["text"]
		else
			text_parts += part
	return jointext(text_parts, "")

/datum/action/xeno_action/proc/get_description()
	return get_xeno_ability_description(src)

/datum/xeno_ability_stats/proc/get_stats(datum/action/xeno_action/ability)
	return list()

/// A complete stat row
/proc/xeno_stat_row(label, list/parts)
	return list("label" = label, "parts" = parts)

/// Numeric values
/proc/xeno_description_value(value, kind = null)
	return list("text" = "[value]", "kind" = kind)

/// Melee based attacks
/datum/xeno_ability_stats/proc/melee_damage(datum/action/xeno_action/ability, datum/caste_datum/caste_type, use_caste_upper = FALSE)
	var/lower = initial(caste_type.melee_damage_lower)
	var/upper = initial(caste_type.melee_damage_upper)
	if(!ispath(ability) && isxeno(ability.owner))
		var/mob/living/carbon/xenomorph/xeno = ability.owner
		lower = xeno.melee_damage_lower
		upper = use_caste_upper ? xeno.caste.melee_damage_upper : xeno.melee_damage_upper
	if(use_caste_upper || lower == upper)
		return list(xeno_description_value(upper, "brute"))
	return list(xeno_description_value(lower, "brute"), " to ", xeno_description_value(upper, "brute"))

/// Acid puddle values per application
/datum/xeno_ability_stats/proc/spray_stats(obj/effect/xenomorph/spray/spray)
	var/list/rows = list(
		XENO_STAT_VALUE("Initial splash bonus burn damage", initial(spray.initial_hit_damage), "burn", "."),
		XENO_STAT_VALUE("Standing contact burn damage", initial(spray.damage_amount) * initial(spray.standing_damage_multiplier) * 2, "burn", "."),
		XENO_STAT_VALUE("Prone burn damage per application", initial(spray.damage_amount) * initial(spray.prone_damage_multiplier), "burn", "."),
		XENO_STAT_VALUE("Puddle lifetime", initial(spray.time_to_live) * 0.1, null, "s."),
	)
	if(initial(spray.stun_duration))
		rows += list(XENO_STAT_VALUE("Knockdown", initial(spray.stun_duration) * GLOBAL_STATUS_MULTIPLIER * 0.1, "crowd_control", "s."))
	return rows

/datum/xeno_ability_stats/proc/praetorian_acid_stats()
	return list(
		XENO_STAT_VALUE("Acid stacks to burst", /datum/effects/prae_acid_stacks::max_stacks, null, "."),
		XENO_STAT_VALUE("Acid stack burst burn damage", /datum/effects/prae_acid_stacks::proc_damage, "burn", "."),
	)

/// Baseline action costs and timing
/proc/get_xeno_ability_costs(datum/action/xeno_action/ability)
	var/plasma = ispath(ability) ? initial(ability.plasma_cost) : ability.plasma_cost
	var/cooldown = ispath(ability) ? initial(ability.xeno_cooldown) : ability.xeno_cooldown
	var/charge = ispath(ability) ? initial(ability.charge_time) : ability.charge_time
	var/list/parts = list()
	if(plasma > 0)
		parts += list(XENO_STAT_VALUE("Base plasma cost", plasma, "plasma", "."))
	if(cooldown > 0)
		parts += list(XENO_STAT_VALUE("Base cooldown", cooldown * 0.1, null, "s."))
	if(charge > 0)
		parts += list(XENO_STAT_VALUE("Charge time", charge * 0.1, null, "s."))
	return parts

/// Projectile stats for xeno ammo types
/datum/xeno_ability_stats/proc/projectile_stats(datum/ammo/ammo)
	var/damage = initial(ammo.damage)
	var/range = initial(ammo.max_range)
	var/damage_kind
	switch(initial(ammo.damage_type))
		if(BRUTE)
			damage_kind = "brute"
		if(BURN)
			damage_kind = "burn"
		if(TOX)
			damage_kind = "toxin"
		if(OXY)
			damage_kind = "oxygen"
	var/list/parts = list()
	if(damage > 0)
		parts += list(XENO_STAT_VALUE("Base [damage_kind || "projectile"] damage per projectile", damage, damage_kind, "."))
	parts += list(XENO_STAT_VALUE("Projectile range", range, null, " tiles."))
	return parts

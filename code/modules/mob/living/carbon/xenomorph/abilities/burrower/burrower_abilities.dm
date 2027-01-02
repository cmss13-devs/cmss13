// Burrower Abilities

// Burrow

//#define BURROWING_TIME 12 SECONDS

/datum/action/xeno_action/activable/burrow
	ability_stats_type = /datum/xeno_ability_stats/burrow
	ability_description = "Burrow underground to move unseen, then resurface to strike and trample opponents on you."
	name = "Burrow"
	action_icon_state = "agility_on"
	macro_path = /datum/action/xeno_action/verb/verb_burrow
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_3
	xeno_cooldown = 3 SECONDS // window of vulnerability

	// Stats
	/// How long burrowing lasts.
	//var/burrow_duration = BURROWING_TIME
	/// How long the timer for going into burrow state is.
	var/burrowing_timer = 1.5 SECONDS
	/// Multiplier applied to the above for hard areas to enter (primarily the ship map)
	var/metal_burrow_mult = 2
	/// The stun applied to targets on top of you when unburrowed.
	var/trample_stun = 1.5
	/// Time to unburrow.
	var/unburrow_timer = 0.5 SECONDS
	/// Time to dig through a wall.
	var/wall_dig_timer = 1 SECONDS

	// Burrow checks
	/// If we are manually unburrowing - prevents other unburrow calls from going through, but sets the next var
	var/currently_unburrowing = FALSE
	/// If an unburrow call passed while above was TRUE, used in do_after if failed to see if we continue or not.
	var/delayed_unburrow = FALSE

	// Ignores hard area slowdown, debug only
	var/metal_piercing = FALSE

	// Used for action maptext, current plasma amount, so users don't overextend and die from lack of plasma without noticing
	var/image/maptext_plasma

//#undef BURROWING_TIME

XENO_ABILITY_STATS(burrow, datum/action/xeno_action/activable/burrow)
	return list(
//		XENO_STAT_DURATION(burrow_duration, "Underground duration"),
		XENO_STAT_DURATION(burrowing_timer, "Burrowing time"),
		XENO_STAT_NUMBER(metal_burrow_mult, "Dense ground multiplier"),
		XENO_STAT_DURATION(unburrow_timer, "Unburrowing time"),
		XENO_STAT_DURATION(trample_stun, "Unburrowing trample stun"),
		XENO_STAT_DURATION(wall_dig_timer, "Wall digging time"),
	)

/datum/action/xeno_action/activable/burrow/use_ability(atom/A)
	var/mob/living/carbon/xenomorph/xenomorph = owner

	if(HAS_TRAIT(xenomorph, TRAIT_ABILITY_BURROWED))
		burrow_off(manual_unburrow = TRUE)
		return

	if(!action_cooldown_check())
		return

	burrow()
	//start_duration_display(burrow_duration)
	return ..()

/datum/action/xeno_action/activable/burrow/proc/burrow()
	var/mob/living/carbon/xenomorph/xenomorph = owner
	if(!xenomorph.check_state())
		return

	if(xenomorph.is_ventcrawling || xenomorph.action_busy)
		return

	var/turf/current_turf = get_turf(xenomorph)
	if(!current_turf)
		return

	var/area/current_area = get_area(current_turf)
	if(current_area.flags_area & AREA_NOBURROW)
		to_chat(xenomorph, SPAN_XENODANGER("We scrape around, but it's impossible to dig here!"))
		return

	if(istype(current_turf, /turf/open/floor/almayer/research/containment) || istype(current_turf, /turf/closed/wall/almayer/research/containment))
		to_chat(xenomorph, SPAN_XENOWARNING("We can't escape this cell!"))
		return

	if(xenomorph.clone) //Prevents burrowing on stairs
		to_chat(xenomorph, SPAN_XENOWARNING("We can't burrow here!"))
		return

	var/dig_mult = 1
	if((current_area.flags_area & AREA_SLOW_BURROW) && !metal_piercing)
		to_chat(xenomorph, SPAN_XENODANGER("We scrape around, but it's slow and difficult in this area!"))
		dig_mult = metal_burrow_mult

	to_chat(xenomorph, SPAN_XENOWARNING("We begin burrowing ourselves into the ground."))
	if(!do_after(xenomorph, burrowing_timer * dig_mult, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
		return

	var/turf/open/floor/current_turf_open = current_turf
	// Turn into plating!
	if(istype(current_turf_open) && !(current_turf_open.turf_flags & TURF_HULL) && (current_turf_open.tool_flags & (REMOVE_CROWBAR|BREAK_CROWBAR)))
		if(!current_turf_open.weeds)
			new current_turf_open.tile_type(current_turf_open, 1, current_turf_open.type)
			playsound(current_turf_open, 'sound/items/Crowbar.ogg', 25, 1)
			current_turf_open.make_plating()

	// TODO Make immune to all damage here.
	to_chat(xenomorph, SPAN_XENOWARNING("We burrow ourselves into the ground."))
	QDEL_NULL(xenomorph.observed_atom)
	// Plume of smoke to indicate them burrowing
	new /obj/effect/overlay/temp/smoke_plume(get_turf(xenomorph))
	// Make them invisible to others and seethrough to themselves
	xenomorph.invisibility = 101
	xenomorph.alpha = 100

	// Allow them to ignore bullets, people, and objects for both movement and collision
	xenomorph.flags_can_pass_all_temp = PASS_ALL
	xenomorph.flags_pass_temp = PASS_ALL

	// Allow digging through walls
	RegisterSignal(xenomorph, COMSIG_MOVABLE_TURF_ENTER, PROC_REF(handle_burrow_wall_collision))
	// Reduce movespeed if digging through either obstacles or inside a restricted area
	RegisterSignal(xenomorph, COMSIG_MOVABLE_TURF_ENTERED, PROC_REF(handle_burrow_movement))
	// Go slower so you aren't ZOOMING around underground (subject to change)
	xenomorph.ability_speed_modifier += XENO_SPEED_BURROW_DEBUFF
	//start_duration_display(burrow_duration)

	var/mob/living/carbon/human/hauled = xenomorph.hauled_mob?.resolve()
	if(hauled)
		hauled.forceMove(xenomorph)

	xenomorph.add_traits(list(TRAIT_ABILITY_BURROWED, TRAIT_UNDENSE), TRAIT_SOURCE_ABILITY("Burrow"))
	update_plasma_maptext()
	playsound(xenomorph.loc, 'sound/effects/burrowing_b.ogg', 25)
	xenomorph.update_icons()
	//addtimer(CALLBACK(src, PROC_REF(burrow_off)), burrow_duration)

/datum/action/xeno_action/activable/burrow/proc/handle_burrow_wall_collision(mob/xeno, turf/bumping_turf)
	SIGNAL_HANDLER
	// Going through a normal turf
	if(!bumping_turf.BlockedPassDirs(owner, owner.dir))
		return

	// Already doing this (or something else)
	if(owner.action_busy)
		return

	if(bumping_turf.turf_flags & TURF_HULL)
		to_chat(xeno, SPAN_XENOWARNING("It's impossible to even make a dent to [bumping_turf]."))
		return

	// Get the direction you're digging into
	var/mob_dir = get_dir(owner, bumping_turf)
	var/dig_dir = owner.dir & mob_dir
	if(!dig_dir)
		dig_dir = turn(owner.dir,180) & mob_dir
	if(!dig_dir)
		return
	var/turf/turf_beyond_wall = get_step(bumping_turf, dig_dir)

	if(turf_beyond_wall.turf_flags & TURF_HULL)
		to_chat(xeno, SPAN_XENOWARNING("It's impossible to even make a dent to [bumping_turf]."))
		return

	// Into space
	if (!turf_beyond_wall)
		to_chat(owner, SPAN_XENONOTICE("This wall leads into nowhere!"))
		return

	if(turf_beyond_wall.density)
		turf_beyond_wall = recursively_find_exit(1, turf_beyond_wall, bumping_turf)

	if(isnull(turf_beyond_wall))
		to_chat(owner, SPAN_XENONOTICE("The exit to this wall is too far to reach."))
		return

	var/plasma_mult = get_dist(bumping_turf, turf_beyond_wall)

	/*
	if(entrance_dir)
		if(!step(owner, entrance_dir)) //?
			to_chat(owner, SPAN_WARNING("We can't reach the wall."))
			return
	*/

	INVOKE_ASYNC(src, PROC_REF(async_walldig), bumping_turf, turf_beyond_wall, plasma_mult)

/datum/action/xeno_action/activable/burrow/proc/recursively_find_exit(iteration = 1, turf/turf_beyond_wall, turf/bumping_turf)
	if(iteration > 6) // Not past the screen edge. Burrower is not god
		return null

	// We love reusing code
	var/mob_dir = get_dir(owner, bumping_turf)
	var/dig_dir = owner.dir & mob_dir
	if(!dig_dir)
		dig_dir = turn(owner.dir,180) & mob_dir
	if(!dig_dir)
		return null

	var/turf/turf_beyond_turf_beyond_wall = get_step(turf_beyond_wall, dig_dir)
	if(turf_beyond_turf_beyond_wall.density)
		return recursively_find_exit(iteration = 2, turf_beyond_wall = turf_beyond_turf_beyond_wall)
	else
		return turf_beyond_turf_beyond_wall

/datum/action/xeno_action/activable/burrow/proc/async_walldig(turf/bumping_turf, turf/turf_beyond_wall, plasma_mult = 1)

	var/mob/living/carbon/xenomorph/xenowner = owner
	var/plasma_cost = (xenowner.plasma_max * 0.1 * plasma_mult) - (xenowner.plasma_max * 0.05)

	if(!check_plasma_owner(plasma_cost))
		to_chat(owner, SPAN_XENOWARNING("We don't have enough plasma to dig through this wall!"))
		return

	to_chat(owner, SPAN_XENONOTICE("We start scraping through the thick foundation of [bumping_turf]. This will cost <b>[plasma_cost] plasma.</b>"))
	owner.balloon_alert(owner, "digging through")
	if(!do_after(owner, wall_dig_timer, INTERRUPT_MOVED))
		return

	// It auto-applies the turf movement cost, so we get rid of that
	if(!check_and_use_plasma_owner(plasma_cost)) // 10% multiplied by however many walls we pass through
		update_plasma_maptext()
		to_chat(owner, SPAN_XENOWARNING("We don't have enough plasma to dig through this wall!"))
		return

	update_plasma_maptext()
	// User unburrowed from timer (presumably)
	if(!HAS_TRAIT(owner, TRAIT_ABILITY_BURROWED))
		return
	owner.forceMove(turf_beyond_wall)

/datum/action/xeno_action/activable/burrow/proc/handle_burrow_movement(mob/xeno, turf/walking_turf)
	SIGNAL_HANDLER
	var/mob/living/carbon/xenomorph/xenomorph = owner

	// Prevent duping
	if(!HAS_TRAIT(xeno, TRAIT_ABILITY_BURROWED))
		return

	var/area/burrower_area = get_area(xenomorph)

	if(burrower_area.flags_area & AREA_NOBURROW)
		to_chat(xenomorph, SPAN_WARNING("We're forced out of the ground!"))
		INVOKE_ASYNC(src, PROC_REF(burrow_off))
		log_admin("[xenomorph] was forced out of burrowing!") // TM ONLY
		return
	else if((burrower_area.flags_area & AREA_SLOW_BURROW) || is_blocked_turf(walking_turf, TRUE))
		if(!metal_piercing)
			to_chat(xenomorph, SPAN_WARNING("It's hard to scrape around in this dense area."))
			xenomorph.next_move_slowdown = xenomorph.next_move_slowdown + (SLOWDOWN_AMT_BURROW_DENSE)
	else
		xenomorph.next_move_slowdown = xenomorph.next_move_slowdown + (SLOWDOWN_AMT_BURROW)

	var/obj/effect/alien/weeds/nearby_weeds = locate() in walking_turf
	// Shift weed tiles around to indicate the surfing
	if(nearby_weeds && HIVE_ALLIED_TO_HIVE(nearby_weeds.hivenumber, xenomorph.hivenumber))
		nearby_weeds.update_icon()
	// If not on weeds, summon DIRT as a warning that there is a snake below you
	// Will still alert even if floor is already dirty, due to the decal being overriden by the second variant (half the time)
	else if(prob(33))
		var/obj/effect/decal/cleanable/dirt_type = pick(/obj/effect/decal/cleanable/dirt, /obj/effect/decal/cleanable/dirt/alt_dirt)
		new dirt_type(walking_turf)

	var/mob/living/carbon/xenomorph/xenowner = owner
	// Up to 20 tiles of movement, minus a little safeguard for having the ability to place weeds to recover
	if(!check_and_use_plasma_owner(xenowner.plasma_max * 0.05) || xenowner.plasma_stored <= (/datum/action/xeno_action/onclick/plant_weeds::plasma_cost * 2))
		update_plasma_maptext()
		to_chat(owner, SPAN_XENOWARNING("We lack the energy to keep digging! We resurface."))
		burrow_off()
		return
	// Update on success or failure
	update_plasma_maptext()

/datum/action/xeno_action/activable/burrow/proc/update_plasma_maptext()
	var/mob/living/carbon/xenomorph/xenowner = owner
	LAZYREMOVE(button.overlays, maptext_plasma)
	if(!HAS_TRAIT(xenowner, TRAIT_ABILITY_BURROWED))
		return
	// Color reddens as you run out
	var/color_to_use = "#fffb00"
	if(xenowner.plasma_stored < (xenowner.plasma_max * 0.66))
		color_to_use = "#ff7700"
	if(xenowner.plasma_stored < (xenowner.plasma_max * 0.33))
		color_to_use = "#ff3c00"
	maptext_plasma = image(layer = button.layer + 0.1)
	maptext_plasma.maptext = SMALL_FONTS_COLOR(a_map_s, "[round(xenowner.plasma_stored)]", color_to_use)
	maptext_plasma.maptext_x = a_map_x
	maptext_plasma.maptext_y = a_map_y
	LAZYADD(button.overlays, maptext_plasma)

/datum/action/xeno_action/activable/burrow/var/a_map_x = 12
/datum/action/xeno_action/activable/burrow/var/a_map_y = 18
/datum/action/xeno_action/activable/burrow/var/a_map_s = 5

/datum/action/xeno_action/activable/burrow/proc/do_manual_unburrow()
	currently_unburrowing = TRUE
	owner.balloon_alert(owner, "digging out")
	// Try to dig out! If we fail, set unburrowing to false, and check for forced unburrowing
	if(!do_after(owner, unburrow_timer, INTERRUPT_MOVED))
		currently_unburrowing = FALSE
		// Is there a delayed unburrow queued up? If so, force it anyways
		if(delayed_unburrow)
			burrow_off()
		else
		// Force a small CD if not
			apply_cooldown_override(xeno_cooldown * 0.1)

	// Disable the unburrowing bool now that it's all done
	currently_unburrowing = FALSE
	burrow_off()

/datum/action/xeno_action/activable/burrow/proc/burrow_off(manual_unburrow = FALSE)
	var/mob/living/carbon/xenomorph/xenomorph = owner

	// Already out of it
	if(!HAS_TRAIT(xenomorph, TRAIT_ABILITY_BURROWED))
		return

	// We are busy with below if, shush
	if(currently_unburrowing)
		delayed_unburrow = TRUE
		return

	// Manual unburrows take time.
	if(manual_unburrow)
		// Set this to true to prevent the timer from disabling this for a bit
		currently_unburrowing = TRUE
		// On cancelling, destroy the timer and remove the trait.
		//RegisterSignal(xenomorph, "COMSIG_XENOMORPH_CANCEL_UNBURROW", PROC_REF(on_unburrow_cancel), timerid)

	currently_unburrowing = FALSE
	delayed_unburrow = FALSE


	to_chat(xenomorph, SPAN_NOTICE("We resurface."))
	xenomorph.remove_traits(list(TRAIT_ABILITY_BURROWED, TRAIT_UNDENSE), TRAIT_SOURCE_ABILITY("Burrow"))
	update_plasma_maptext() // Lose trait, update so we lose the maptext
	// Make visible again
	xenomorph.invisibility = FALSE
	xenomorph.alpha = initial(xenomorph.alpha)

	// Make collidable again
	xenomorph.flags_can_pass_all_temp &= ~PASS_ALL
	xenomorph.flags_pass_temp &= ~PASS_ALL
	// Clear turf walk effects
	UnregisterSignal(xenomorph, list(COMSIG_MOVABLE_TURF_ENTER, COMSIG_MOVABLE_TURF_ENTERED))
	// Clear slowdown
	xenomorph.ability_speed_modifier -= XENO_SPEED_BURROW_DEBUFF

	var/mob/living/carbon/human/hauled = xenomorph.hauled_mob?.resolve()
	if(hauled)
		hauled.forceMove(xenomorph.loc)

	playsound(xenomorph.loc, 'sound/effects/burrowoff.ogg', 25)
	for(var/mob/living/carbon/mob in xenomorph.loc)
		if(!xenomorph.can_not_harm(mob))
			INVOKE_ASYNC(xenomorph, TYPE_PROC_REF(/mob/living, throw_carbon), mob, pick(CARDINAL_ALL_DIRS), 1, SPEED_AVERAGE,/* shake_camera =*/ TRUE,/* immobilize =*/ TRUE)
			//xenomorph.throw_carbon(mob, pick(CARDINAL_ALL_DIRS), 1, SPEED_AVERAGE, shake_camera = TRUE, immobilize = TRUE)
			mob.apply_effect(trample_stun, WEAKEN)
			to_chat(mob, SPAN_HIGHDANGER("You're trampled by [xenomorph]!")) // wait what if this is a xeno
			to_chat(xenomorph, SPAN_XENODANGER("We trample [mob] as you dig out of [get_turf(xenomorph)]!"))

	// This is placed at the bottom because make_plating changes the turf, which calls Enter again, which causes burrow_off() to double dip and make the burrower zoom around with negative speed debuffs.
	var/turf/open/floor/current_turf_open = get_turf(xenomorph)
	// Turn into plating!
	if(istype(current_turf_open) && !(current_turf_open.turf_flags & TURF_HULL) && (current_turf_open.tool_flags & (REMOVE_CROWBAR|BREAK_CROWBAR)))
		if(!current_turf_open.weeds)
			new current_turf_open.tile_type(current_turf_open, 1, current_turf_open.type)
			playsound(current_turf_open, 'sound/items/Crowbar.ogg', 25, 1)
			current_turf_open.make_plating()

	xenomorph.update_icons()
	apply_cooldown()

/datum/action/xeno_action/onclick/rupture
	ability_stats_type = /datum/xeno_ability_stats/rupture
	ability_description = "Quickly emerge from burrowing in a burst of powerful spikes that impale and root nearby enemies."
	name = "Rupture"
	icon = 'icons/mob/hud/actions_burrower.dmi'
	action_icon_state = "rupture"
	macro_path = /datum/action/xeno_action/verb/verb_rupture
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_5
	xeno_cooldown = 25 SECONDS
	plasma_cost = 100
	var/normal_radius = 1
	var/hive_radius = 2
	var/normal_spike_damage = 15
	var/hive_spike_damage = 30
	var/normal_root_duration = 1.5 SECONDS
	var/hive_root_duration = 2.5 SECONDS

XENO_ABILITY_STATS(rupture, datum/action/xeno_action/onclick/rupture)
	return list(
		XENO_STAT_TILES(normal_radius, "Spike Radius"),
		XENO_STAT_BRUTE(normal_spike_damage, "Spike Damage"),
		XENO_STAT_CONTROL_DURATION(normal_root_duration, "Spike Root"),
		XENO_STAT_TILES(hive_radius, "Hiveweeds Spike Radius"),
		XENO_STAT_BRUTE(hive_spike_damage, "Hiveweeds Spike Damage"),
		XENO_STAT_CONTROL_DURATION(hive_root_duration, "Hiveweeds Spike Root"),
	)

/datum/action/xeno_action/onclick/rupture/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/xenomorph = owner
	var/turf/xeno_turf = get_turf(xenomorph)

	if(!action_cooldown_check())
		return

	if(!HAS_TRAIT(xenomorph, TRAIT_ABILITY_BURROWED))
		to_chat(xenomorph, SPAN_XENONOTICE("We can only use this ability while burrowed."))
		return

	if(is_blocked_turf(xeno_turf, TRUE))
		to_chat(xenomorph, SPAN_XENOWARNING("We can't emerge from this dense spot!"))
		return

	if(!check_and_use_plasma_owner(plasma_cost))
		to_chat(xenomorph, SPAN_XENOWARNING("We don't have the plasma to secrete the spikes for this."))
		return

	var/datum/action/xeno_action/activable/burrow/burrow_act = get_action(xenomorph, /datum/action/xeno_action/activable/burrow)
	burrow_act.burrow_off()

	var/list/turf/turfs_to_spike
	var/enhanced_spikes = FALSE
	if(xeno_turf.weeds?.weed_strength >= WEED_LEVEL_HIVE)
		enhanced_spikes = TRUE
	for(var/turf/spikable_turf in orange(enhanced_spikes ? 2 : 1, owner))
		if(is_blocked_turf(spikable_turf, TRUE))
			continue
		LAZYADD(turfs_to_spike, spikable_turf)

	for(var/turf/spiking_turf in turfs_to_spike)
		if(get_dist(spiking_turf, owner) > 1)
			// Delayed for aura
			addtimer(CALLBACK(src, PROC_REF(rupture_turf), spiking_turf, enhanced_spikes), 0.2 SECONDS)
		else
			rupture_turf(spiking_turf, enhanced_spikes)

	apply_cooldown()

	return ..()

/datum/action/xeno_action/onclick/rupture/proc/rupture_turf(turf/spiking_turf, enhanced_spikes = FALSE)
	var/mob/living/carbon/xenomorph/xenomorph = owner

	var/obj/effect/alien/resin/spike/burrower/temp_spike = new(spiking_turf, xenomorph.hive.hivenumber)
	QDEL_IN(temp_spike, 0.5 SECONDS)

	for(var/mob/living/creature in spiking_turf)
		if(xenomorph.can_not_harm(creature) || (creature.stat == DEAD))
			continue
		to_chat(creature, SPAN_DANGER("Spikes burrow from the ground, impaling you!"))
		creature.emote(isxeno(creature) ? "roar" : "scream")
		// Apply half ability dmg to each limb
		creature.apply_damage((enhanced_spikes ? hive_spike_damage : normal_spike_damage) * 0.5, BRUTE, "r_leg", sharp = TRUE)
		creature.apply_damage((enhanced_spikes ? hive_spike_damage : normal_spike_damage) * 0.5, BRUTE, "l_leg", sharp = TRUE)

		// Trait handling
		ADD_TRAIT(creature, TRAIT_IMMOBILIZED, TRAIT_SOURCE_ABILITY("Rupture"))
		if(ishuman(creature))
			var/mob/living/carbon/human/target_human = creature
			target_human.update_xeno_hostile_hud()
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(unroot_human), creature, TRAIT_SOURCE_ABILITY("Rupture")), get_xeno_stun_duration(creature, enhanced_spikes ? hive_root_duration : normal_root_duration))

		// FX
		playsound(creature, "alien_bite", enhanced_spikes ? 50 : 25, TRUE)
		animation_flash_color(creature, COLOR_RED)
		shake_camera(creature, 2, 1)

/datum/action/xeno_action/onclick/tremor
	ability_stats_type = /datum/xeno_ability_stats/tremor
	ability_description = "Shake the ground to disrupt the footing of nearby enemies."
	name = "Tremor (100)"
	action_icon_state = "stomp"
	macro_path = /datum/action/xeno_action/verb/verb_tremor
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_4
	xeno_cooldown = 30 SECONDS
	plasma_cost = 100
	cooldown_message = "Our legs are no longer tired. We can shake the ground again."
	var/impact_radius = 3
	var/knockdown_duration = 1
	var/slow_duration = 1

XENO_ABILITY_STATS(tremor, datum/action/xeno_action/onclick/tremor)
	return list(
		XENO_STAT_TILES(impact_radius, "Radius"),
		XENO_STAT_CONTROL_LEGACY(knockdown_duration, "Knockdown"),
		XENO_STAT_CONTROL_DURATION(slow_duration, "Slow"),
	)

/datum/action/xeno_action/onclick/build_tunnel
	ability_description = "Dig a tunnel entrance that sisters can travel through."
	name = "Dig Tunnel (200)"
	action_icon_state = "build_tunnel"
	plasma_cost = 200
	macro_path = /datum/action/xeno_action/verb/verb_dig_tunnel
	action_type = XENO_ACTION_ACTIVATE //doesn't really need a macro
	xeno_cooldown =  4 MINUTES
	cooldown_message = "We are no longer exhausted. We can dig a tunnel again."

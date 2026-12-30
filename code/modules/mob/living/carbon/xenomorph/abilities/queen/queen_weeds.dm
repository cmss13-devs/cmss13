// For queen hive related abilities that interact with weeds/structures from ovi
/datum/status_effect/queen_ripple_immunity
	id = "queen_ripple_immunity"
	duration = 4 SECONDS
	tick_interval = -1
	alert_type = null

/obj/effect/overlay/temp/tent_deployment_area/queen
	invisibility = INVISIBILITY_MAXIMUM

	var/client/queen_client
	var/image/private_indicator

/obj/effect/overlay/temp/tent_deployment_area/queen/anchor
	start_on_spawn = FALSE
	color = "#228822"

/obj/effect/overlay/temp/tent_deployment_area/queen/proc/show_to_queen(client/C)
	if(!C)
		return

	private_indicator = image(loc = loc)
	private_indicator.appearance = appearance
	queen_client = C
	queen_client.images += private_indicator

/obj/effect/overlay/temp/tent_deployment_area/queen/Destroy()
	if(queen_client)
		queen_client.images -= private_indicator
	queen_client = null
	QDEL_NULL(private_indicator)
	return ..()

/turf/proc/closing_bloom_anchor(hive_number)
	if(istype(src, /turf/closed/wall/resin))
		var/turf/closed/wall/resin/wall = src
		return wall.hivenumber == hive_number ? wall : null
	for(var/obj/structure/mineral_door/resin/door in src)
		if(door.hivenumber == hive_number)
			return door
	if(!weeds || weeds.hivenumber != hive_number)
		return null
	if(istype(src, /turf/closed/wall) && istype(weeds, /obj/effect/alien/weeds/weedwall))
		return weeds
	if(istype(weeds, /obj/effect/alien/weeds/weedwall/window) && (locate(/obj/structure/window/framed) in src))
		return weeds
	for(var/obj/effect/alien/resin/structure in src)
		if(!istype(structure, /obj/effect/alien/resin/closing_bloom))
			return structure
	return null

/// Mobs don't block the expansion
/turf/proc/can_grow_closing_bloom()
	if(density)
		return FALSE
	for(var/atom/movable/occupant in src)
		if(!ismob(occupant) && occupant.density)
			return FALSE
	return TRUE

/obj/effect/resin_construct/brood_aegis
	icon = 'icons/mob/xenos/structures48x48.dmi'
	icon_state = "brood_aegis"
	pixel_x = -8
	pixel_y = -8
	layer = RESIN_STRUCTURE_LAYER

/obj/effect/resin_construct/brood_aegis/Initialize(mapload, build_duration)
	. = ..()
	var/static/list/construction_frames
	if(isnull(construction_frames))
		construction_frames = list()
		for(var/frame in 1 to 8)
			construction_frames += icon(initial(icon), "brood_aegis_construct", SOUTH, frame)
	if(isnull(build_duration))
		build_duration = /obj/effect/queen_weed_field/brood_aegis::telegraph
	var/frame_duration = build_duration / length(construction_frames)
	icon_state = ""
	icon = construction_frames[1]
	animate(src, time = frame_duration)
	for(var/frame in 2 to length(construction_frames))
		animate(icon = construction_frames[frame], time = 0)
		animate(time = frame_duration)

/obj/effect/queen_weed_field
	name = "stirring weeds"
	desc = "The weeds are swelling with the Queen's influence!"
	icon = 'icons/mob/xenos/weeds.dmi'
	icon_state = "base"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_WEED_LAYER
	plane = FLOOR_PLANE
	color = "#B176FF"
	alpha = 0
	var/mob/living/carbon/xenomorph/queen/queen
	var/obj/effect/alien/weeds/bound_weeds
	var/requires_weeds = TRUE
	var/turf/center
	var/active = FALSE
	var/telegraph = 2 SECONDS
	var/lifetime = 8 SECONDS
	var/hive_lifetime = 12 SECONDS
	var/list/warning_visuals
	var/keep_telegraph = FALSE
	var/activation_timer
	var/expiry_timer

/obj/effect/queen_weed_field/Initialize(mapload, mob/living/carbon/xenomorph/queen/caster, turf/origin, direction)
	. = ..()
	queen = caster
	center = origin
	dir = direction
	var/turf/field_turf = get_turf(src)
	bound_weeds = field_turf?.weeds
	if(!istype(queen) || (requires_weeds && (!bound_weeds || bound_weeds.hivenumber != queen.hivenumber)))
		return INITIALIZE_HINT_QDEL
	if(queen.hive?.color)
		color = queen.hive.color
	if(requires_weeds)
		RegisterSignal(bound_weeds, COMSIG_PARENT_QDELETING, PROC_REF(cancel))
	else
		bound_weeds = null
	RegisterSignal(queen, list(COMSIG_PARENT_QDELETING, COMSIG_MOB_DEATH, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR), PROC_REF(cancel))
	RegisterSignal(field_turf, COMSIG_PRE_TURF_CHANGE, PROC_REF(cancel))
	activation_timer = addtimer(CALLBACK(src, PROC_REF(activate)), telegraph, TIMER_STOPPABLE)

/obj/effect/queen_weed_field/Destroy()
	QDEL_LIST(warning_visuals)
	if(activation_timer)
		deltimer(activation_timer)
	if(expiry_timer)
		deltimer(expiry_timer)
	if(bound_weeds)
		UnregisterSignal(bound_weeds, COMSIG_PARENT_QDELETING)
	if(queen)
		UnregisterSignal(queen, list(COMSIG_PARENT_QDELETING, COMSIG_MOB_DEATH, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR))
	if(isturf(loc))
		UnregisterSignal(loc, list(COMSIG_PRE_TURF_CHANGE, COMSIG_TURF_ENTERED))
		for(var/mob/living/occupant in loc)
			occupant.recalculate_move_delay = TRUE
			var/datum/component/queen_weed_movement/movement = occupant.GetComponent(/datum/component/queen_weed_movement)
			movement?.check_fields()
	queen = null
	bound_weeds = null
	center = null
	return ..()

/obj/effect/queen_weed_field/proc/cancel()
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/queen_weed_field/proc/is_valid()
	return !QDELETED(queen) && queen.ovipositor && queen.stat != DEAD && (!requires_weeds || (!QDELETED(bound_weeds) && bound_weeds.loc == loc && bound_weeds.hivenumber == queen.hivenumber))

/obj/effect/queen_weed_field/proc/is_hive()
	return bound_weeds.weed_strength >= WEED_LEVEL_HIVE

/obj/effect/queen_weed_field/proc/activate()
	if(!keep_telegraph)
		QDEL_LIST(warning_visuals)
	if(activation_timer)
		deltimer(activation_timer)
	activation_timer = null
	if(!is_valid())
		qdel(src)
		return
	active = TRUE
	alpha = 190
	RegisterSignal(loc, COMSIG_TURF_ENTERED, PROC_REF(on_entered))
	for(var/mob/living/occupant in loc)
		affect(occupant)
	expiry_timer = addtimer(CALLBACK(src, PROC_REF(expire)), is_hive() ? hive_lifetime : lifetime, TIMER_STOPPABLE)

/obj/effect/queen_weed_field/proc/expire()
	expiry_timer = null
	qdel(src)

/obj/effect/queen_weed_field/proc/on_entered(turf/source, atom/movable/entrant)
	SIGNAL_HANDLER
	if(isliving(entrant) && active && is_valid())
		affect(entrant)

/obj/effect/queen_weed_field/proc/affect(mob/living/occupant)
	occupant.AddComponent(/datum/component/queen_weed_movement)
	occupant.recalculate_move_delay = TRUE

/obj/effect/queen_weed_field/proc/hostile_human(mob/living/occupant)
	return ishuman(occupant) && occupant.stat != DEAD && !queen.can_not_harm(occupant)

/obj/effect/queen_weed_field/weed_ripple
	name = "rippling weeds"
	lifetime = 0.2 SECONDS
	hive_lifetime = 0.2 SECONDS
	var/knockdown_duration = 0.5 SECONDS
	var/hive_knockdown_duration = 1 SECONDS
	var/daze_duration = 2 SECONDS
	var/hive_daze_duration = 3 SECONDS
	var/slow_duration = 3 SECONDS
	var/hive_slow_duration = 4 SECONDS
	var/shift_timer

/obj/effect/queen_weed_field/weed_ripple/Initialize(mapload, mob/living/carbon/xenomorph/queen/caster, turf/origin, direction)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	shift_weeds()

/obj/effect/queen_weed_field/weed_ripple/Destroy()
	if(shift_timer)
		deltimer(shift_timer)
	return ..()

/obj/effect/queen_weed_field/weed_ripple/proc/shift_weeds()
	shift_timer = null
	if(active || !is_valid())
		return
	bound_weeds.update_icon()
	shift_timer = addtimer(CALLBACK(src, PROC_REF(shift_weeds)), 0.2 SECONDS, TIMER_STOPPABLE)

/obj/effect/queen_weed_field/weed_ripple/activate()
	if(shift_timer)
		deltimer(shift_timer)
		shift_timer = null
	..()
	if(QDELETED(src))
		return
	alpha = 0
	if(loc == center)
		playsound(center, 'sound/effects/alien_weed_ripple.ogg', 60)
		new /obj/effect/shockwave(center, (is_hive() ? 7 : 5) / 1.5, 3, QUAD_EASING | EASE_OUT)

/obj/effect/queen_weed_field/weed_ripple/affect(mob/living/occupant)
	if(!hostile_human(occupant) || occupant.has_status_effect(/datum/status_effect/queen_ripple_immunity))
		return
	occupant.apply_status_effect(/datum/status_effect/queen_ripple_immunity)
	occupant.KnockDown((is_hive() ? hive_knockdown_duration : knockdown_duration) / GLOBAL_STATUS_MULTIPLIER)
	occupant.Daze((is_hive() ? hive_daze_duration : daze_duration) / GLOBAL_STATUS_MULTIPLIER)
	occupant.Slow((is_hive() ? hive_slow_duration : slow_duration) / GLOBAL_STATUS_MULTIPLIER)
	shake_camera(occupant, is_hive() ? 10 : 6, 1)
	var/direction = get_dir(center, loc)
	if(!direction)
		direction = dir
	if(!occupant.anchored && !occupant.buckled)
		step(occupant, direction)

/obj/effect/queen_weed_field/closing_bloom
	name = "budding resin lattice"
	lifetime = 10 SECONDS
	hive_lifetime = 15 SECONDS
	requires_weeds = FALSE
	/// Delay between successive segments growing away from the first anchor.
	var/growth_interval = 0.1 SECONDS
	var/lattice_health = 400
	var/hive_lattice_health = 700
	var/obj/effect/alien/resin/closing_bloom/lattice

/obj/effect/queen_weed_field/closing_bloom/Initialize(mapload, mob/living/carbon/xenomorph/queen/caster, turf/origin, direction)
	telegraph += max(0, get_dist(origin, loc) - 1) * growth_interval
	return ..()

/obj/effect/queen_weed_field/closing_bloom/is_hive()
	return center?.weeds?.hivenumber == queen.hivenumber && center.weeds?.weed_strength >= WEED_LEVEL_HIVE

/obj/effect/queen_weed_field/closing_bloom/activate()
	var/turf/field_turf = get_turf(src)
	if(!field_turf?.can_grow_closing_bloom() || !is_valid() || !center?.closing_bloom_anchor(queen.hivenumber))
		qdel(src)
		return
	..()
	if(is_hive())
		lattice = new /obj/effect/alien/resin/closing_bloom/thick(loc, queen)
		lattice.health = hive_lattice_health
	else
		lattice = new(loc, queen)
		lattice.health = lattice_health
	flick("[lattice.icon_state]Construct", lattice)
	RegisterSignal(lattice, COMSIG_PARENT_QDELETING, PROC_REF(on_lattice_destroyed))
	alpha = 0

/obj/effect/queen_weed_field/closing_bloom/proc/on_lattice_destroyed()
	SIGNAL_HANDLER
	UnregisterSignal(lattice, COMSIG_PARENT_QDELETING)
	lattice = null
	qdel(src)

/obj/effect/queen_weed_field/closing_bloom/affect(mob/living/occupant)
	return

/obj/effect/queen_weed_field/closing_bloom/Destroy()
	if(lattice)
		UnregisterSignal(lattice, COMSIG_PARENT_QDELETING)
		QDEL_NULL(lattice)
	return ..()

/// Resin lattice that can be shot through but stops movement, xenos can freely walk through, along with prone mobs
/obj/effect/alien/resin/closing_bloom
	name = "resin lattice"
	desc = "A fragile lattice of living resin. It seems to reflexively impede the movement of living things, though it looks like it can be crawled under or shot through."
	icon = 'icons/mob/xenos/effects.dmi'
	icon_state = "ClosingBloom"
	density = TRUE
	can_block_movement = TRUE
	opacity = FALSE
	health = 400
	layer = RESIN_STRUCTURE_LAYER
	should_track_build = TRUE
	var/list/proximity_turfs
	var/list/xeno_view_overlays

/obj/effect/alien/resin/closing_bloom/thick
	icon_state = "ThickClosingBloom"

// lattices are extremely weak to explosions, but do block thrown nades
/obj/effect/alien/resin/closing_bloom/ex_act(severity)
	..(severity * EXPLOSION_DAMAGE_MULTIPLIER_WALL)

/obj/effect/alien/resin/closing_bloom/Initialize(mapload, mob/living/carbon/xenomorph/builder)
	. = ..()
	proximity_turfs = list()
	if(. == INITIALIZE_HINT_QDEL)
		return .
	if(istype(builder) && builder.hive)
		set_hive_data(src, builder.hive.hivenumber)
	for(var/turf/proximity_turf in range(1, src))
		register_proximity_turf(proximity_turf)
	for(var/mob/living/carbon/xenomorph/xeno in range(1, src))
		add_xeno_view_overlay(xeno)
	return .

/obj/effect/alien/resin/closing_bloom/Destroy()
	for(var/turf/proximity_turf as anything in proximity_turfs)
		UnregisterSignal(proximity_turf, list(COMSIG_TURF_ENTERED, COMSIG_PRE_TURF_CHANGE))
	proximity_turfs = null
	if(xeno_view_overlays)
		for(var/obj/effect/client_image_holder/closing_bloom/overlay as anything in xeno_view_overlays.Copy())
			if(overlay.viewer)
				remove_xeno_view_overlay(overlay.viewer)
			else
				qdel(overlay)
	xeno_view_overlays = null
	return ..()

/obj/effect/alien/resin/closing_bloom/proc/register_proximity_turf(turf/proximity_turf)
	if(QDELETED(src) || !proximity_turf || (proximity_turf in proximity_turfs))
		return
	proximity_turfs += proximity_turf
	RegisterSignal(proximity_turf, COMSIG_TURF_ENTERED, PROC_REF(on_proximity_turf_entered))
	RegisterSignal(proximity_turf, COMSIG_PRE_TURF_CHANGE, PROC_REF(on_proximity_turf_change))

/obj/effect/alien/resin/closing_bloom/proc/on_proximity_turf_entered(turf/source, atom/movable/entering)
	SIGNAL_HANDLER
	if(!istype(entering, /mob/living/carbon/xenomorph))
		return
	var/mob/living/carbon/xenomorph/xeno = entering
	if(!xeno.stat && get_dist(src, xeno) <= 1)
		add_xeno_view_overlay(xeno)

/obj/effect/alien/resin/closing_bloom/proc/on_proximity_turf_change(turf/source, path, list/new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	proximity_turfs -= source
	post_change_callbacks += CALLBACK(src, PROC_REF(register_proximity_turf))

/obj/effect/alien/resin/closing_bloom/proc/add_xeno_view_overlay(mob/living/carbon/xenomorph/xeno)
	if(xeno.stat)
		return
	if(xeno_view_overlays)
		for(var/obj/effect/client_image_holder/closing_bloom/overlay as anything in xeno_view_overlays)
			if(overlay.viewer == xeno)
				return
	var/obj/effect/client_image_holder/closing_bloom/overlay = new(get_turf(src), list(xeno), src)
	if(QDELETED(overlay))
		return
	LAZYADD(xeno_view_overlays, overlay)
	RegisterSignal(xeno, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_DEATH, COMSIG_PARENT_QDELETING), PROC_REF(on_xeno_moved))

/obj/effect/alien/resin/closing_bloom/proc/on_xeno_moved(mob/living/carbon/xenomorph/xeno)
	SIGNAL_HANDLER
	if(!QDELING(xeno) && !xeno.stat && get_dist(src, xeno) <= 1)
		return
	remove_xeno_view_overlay(xeno)

/obj/effect/alien/resin/closing_bloom/proc/remove_xeno_view_overlay(mob/living/carbon/xenomorph/xeno)
	if(!xeno || !xeno_view_overlays)
		return
	UnregisterSignal(xeno, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_DEATH, COMSIG_PARENT_QDELETING))
	for(var/obj/effect/client_image_holder/closing_bloom/overlay as anything in xeno_view_overlays)
		if(overlay.viewer != xeno)
			continue
		xeno_view_overlays -= overlay
		qdel(overlay)
		return

/obj/effect/client_image_holder/closing_bloom
	invisibility = INVISIBILITY_OBSERVER
	var/obj/effect/alien/resin/closing_bloom/lattice
	var/mob/living/carbon/xenomorph/viewer

/obj/effect/client_image_holder/closing_bloom/Initialize(mapload, list/mobs_which_see_us, obj/effect/alien/resin/closing_bloom/lattice)
	src.lattice = lattice
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return .
	viewer = mobs_which_see_us[1]
	RegisterSignal(viewer, list(COMSIG_MOB_LOGIN), PROC_REF(on_viewer_login))
	RegisterSignal(viewer, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_GHOSTIZE), PROC_REF(on_viewer_logout))
	return .

/obj/effect/client_image_holder/closing_bloom/Destroy(force)
	if(viewer)
		UnregisterSignal(viewer, list(COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT, COMSIG_MOB_GHOSTIZE))
	lattice = null
	viewer = null
	return ..()

/obj/effect/client_image_holder/closing_bloom/generate_image()
	var/image/created = image(loc = lattice)
	created.appearance = lattice.appearance
	created.alpha = 127
	created.override = TRUE
	return created

/obj/effect/client_image_holder/closing_bloom/proc/on_viewer_login(mob/source)
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(show_to_viewer)), 1)

/obj/effect/client_image_holder/closing_bloom/proc/on_viewer_logout(mob/source)
	SIGNAL_HANDLER
	hide_image_from(source)

/obj/effect/client_image_holder/closing_bloom/proc/show_to_viewer()
	if(QDELETED(lattice) || !viewer)
		return
	if(viewer.client && !viewer.stat && get_dist(lattice, viewer) <= 1)
		show_image_to(viewer)
	else
		hide_image_from(viewer)

/obj/effect/alien/resin/closing_bloom/get_examine_text(mob/user)
	. = ..()
	if(isxeno(user))
		. += SPAN_NOTICE("\nWe sense that we can freely move through.")

/obj/effect/alien/resin/closing_bloom/get_projectile_hit_boolean(obj/projectile/projectile)
	return FALSE

/obj/effect/alien/resin/closing_bloom/initialize_pass_flags(datum/pass_flags_container/pass_flags)
	..()
	if(pass_flags)
		pass_flags.flags_can_pass_all |= PASS_MOB_IS_XENO

/obj/effect/alien/resin/closing_bloom/BlockedPassDirs(atom/movable/mover, target_dir)
	if(isliving(mover))
		var/mob/living/occupant = mover
		if(occupant.body_position == LYING_DOWN)
			return NO_BLOCKED_MOVEMENT
	return ..()

/obj/effect/queen_weed_field/brood_aegis
	name = "budding aegis node"
	telegraph = 6 SECONDS
	var/list/support_tiles
	var/datum/hive_status/reserved_hive

/obj/effect/queen_weed_field/brood_aegis/activate()
	var/turf/node_turf = get_turf(src)
	if(is_valid() && queen.hive == reserved_hive && node_turf.can_grow_closing_bloom() && !(locate(/obj/effect/alien/resin/brood_aegis) in node_turf) && length(reserved_hive?.brood_aegis_nodes) < /obj/effect/alien/resin/brood_aegis::max_nodes)
		new /obj/effect/alien/resin/brood_aegis(loc, queen)
	qdel(src)

/obj/effect/queen_weed_field/brood_aegis/Destroy()
	reserved_hive?.brood_aegis_pending.Remove(src)
	reserved_hive = null
	support_tiles = null
	return ..()

/obj/effect/alien/resin/brood_aegis
	name = "brood aegis node"
	desc = "A glowing mass of congealed resin. Its violet sac radiates a discreet psionic aura."
	icon = 'icons/mob/xenos/structures48x48.dmi'
	icon_state = "brood_aegis"
	light_range = 3
	light_power = 1
	light_color = "#B176FF"
	pixel_x = -8
	pixel_y = -8
	health = 450
	density = FALSE
	layer = RESIN_STRUCTURE_LAYER
	should_track_build = TRUE
	var/datum/hive_status/aegis_hive
	var/datum/weakref/builder_ref
	/// Seconds accumulated toward the next nearby weed restoration pulse.
	var/weed_regrowth_elapsed = 0
	var/beacon_number
	/// Distinguishes the Queen deliberately dissolving a node from destruction by damage.
	var/dissolved_by_queen = FALSE
	/// Whether the node is being destroyed by an allied xenomorph.
	var/deconstructed_by_ally = FALSE
	var/max_nodes = 3
	var/armor_bonus = 10
	var/hive_armor_bonus = 15
	var/plasma_regen = 0.02
	var/hive_plasma_regen = 0.03
	var/neutral_plasma_multiplier = 0.5
	var/healing_multiplier = 0.25
	var/frenzy_damage_bonus = 0.2
	var/hive_frenzy_damage_bonus = 0.3
	var/frenzy_tackle_reduction = 1
	var/regrowth_radius = 7
	var/regrowth_interval = 60
	var/regular_pheromone_strength = XENO_PHERO_STRENGTH_STRONG
	var/hive_pheromone_strength = XENO_PHERO_STRENGTH_VERY_STRONG

/obj/effect/alien/resin/brood_aegis/Initialize(mapload, mob/living/carbon/xenomorph/queen/caster)
	. = ..(mapload, caster)
	aegis_hive = caster?.hive
	if(!aegis_hive || length(aegis_hive.brood_aegis_nodes) >= /obj/effect/alien/resin/brood_aegis::max_nodes)
		return INITIALIZE_HINT_QDEL
	var/list/available_numbers = list()
	for(var/index in 1 to max_nodes)
		available_numbers += index
	for(var/obj/effect/alien/resin/brood_aegis/node as anything in aegis_hive.brood_aegis_nodes)
		available_numbers -= node.beacon_number
	beacon_number = available_numbers[1]
	builder_ref = WEAKREF(caster)
	set_hive_data(src, aegis_hive.hivenumber)
	if(aegis_hive.color)
		light_color = aegis_hive.color
	aegis_hive.brood_aegis_nodes += src
	LAZYADD(caster.built_structures[type], src)
	caster.refresh_resin_build_menu()
	SSminimaps.add_marker(src, get_minimap_flag_for_faction(aegis_hive.hivenumber), image('icons/ui_icons/map_blips.dmi', null, "brood_aegis"))
	xeno_message("Hive: <b>Brood Aegis [beacon_number]</b> has grown at [sanitize_area(get_area_name(src))]! (<a href='byond://?src=\ref[src];aegis_action=watch'>Watch</a>) (<a href='byond://?src=\ref[src];aegis_action=track'>Track</a>)", 3, aegis_hive.hivenumber)
	update_icon()
	set_light(light_range, light_power, light_color)
	START_PROCESSING(SSfastobj, src)

/obj/effect/alien/resin/brood_aegis/Destroy()
	STOP_PROCESSING(SSfastobj, src)
	if(aegis_hive && (src in aegis_hive.brood_aegis_nodes))
		if(dissolved_by_queen)
			xeno_message("Hive: The Queen has dissolved <b>Brood Aegis [beacon_number]</b> at [sanitize_area(get_area_name(src))].", 3, aegis_hive.hivenumber)
		else if(deconstructed_by_ally)
			xeno_message("Hive: <b>Brood Aegis [beacon_number]</b> has been deconstructed by the Hive at [sanitize_area(get_area_name(src))].", 3, aegis_hive.hivenumber)
		else
			xeno_message("Hive: <b>Brood Aegis [beacon_number]</b> has been destroyed at [sanitize_area(get_area_name(src))]!", 3, aegis_hive.hivenumber)
	aegis_hive?.brood_aegis_nodes.Remove(src)
	var/mob/living/carbon/xenomorph/queen/builder = builder_ref?.resolve()
	if(builder?.built_structures)
		builder.remove_built_structure(src)
		builder.refresh_resin_build_menu()
	builder_ref = null
	for(var/mob/living/carbon/xenomorph/xeno as anything in GLOB.living_xeno_list)
		if(xeno.hive != aegis_hive)
			continue
		var/obj/effect/alien/resin/brood_aegis/node = xeno.get_brood_aegis()
		var/armor_bonus = xeno.is_receiving_brood_aegis_warding(node) ? node.get_armor_bonus() : 0
		xeno.set_brood_aegis_armor_bonus(armor_bonus)
		xeno.refresh_brood_aegis_pheromone()
	aegis_hive = null
	return ..()

/obj/effect/alien/resin/brood_aegis/proc/can_clear_from_menu(mob/living/carbon/xenomorph/builder)
	return aegis_hive && builder.hive == aegis_hive && builder_ref?.resolve() == builder

/obj/effect/alien/resin/brood_aegis/proc/dissolve_by_queen()
	dissolved_by_queen = TRUE
	deconstruct(FALSE)

/obj/effect/alien/resin/brood_aegis/proc/can_use_beacon(mob/living/carbon/xenomorph/viewer)
	return !QDELETED(src) && istype(viewer) && viewer.hive && viewer.hive == aegis_hive && (src in aegis_hive.brood_aegis_nodes) && !viewer.banished && viewer.check_state(TRUE) && !viewer.buckled && !HAS_TRAIT(viewer, TRAIT_ABILITY_BURROWED) && !HAS_TRAIT(viewer, TRAIT_HIVEMIND_INTERFERENCE)

/obj/effect/alien/resin/brood_aegis/Topic(href, list/href_list)
	if(!href_list["aegis_action"])
		return ..()
	var/mob/living/carbon/xenomorph/viewer = usr
	if(!can_use_beacon(viewer))
		return
	switch(href_list["aegis_action"])
		if("watch")
			viewer.overwatch_brood_aegis(src)
		if("track")
			var/atom/movable/screen/queen_locator/locator = viewer.hud_used?.locate_leader
			if(!locator)
				return
			locator.tracking_ref = WEAKREF(src)
			locator.tracker_type = TRACKER_BROOD_AEGIS
			viewer.queen_locator()
			to_chat(viewer, SPAN_XENONOTICE("We are now tracking Brood Aegis [beacon_number]."))

/obj/effect/alien/resin/brood_aegis/update_icon()
	icon_state = pheromone() ? "brood_aegis_idle" : "brood_aegis"

/obj/effect/alien/resin/brood_aegis/get_examine_text(mob/user)
	. = ..()
	if(isxeno(user))
		. += SPAN_NOTICE("\nThis is <b>Brood Aegis [beacon_number]</b>.")
		var/emitted_pheromone = pheromone()
		if(emitted_pheromone)
			. += SPAN_NOTICE("\nIt is emitting <b>[emitted_pheromone] pheromones</b>.")
		else
			. += SPAN_NOTICE("\nIt is <b>not emitting any pheromones</b>.")

/obj/effect/alien/resin/brood_aegis/attack_alien(mob/living/carbon/xenomorph/attacker)
	if(!attacker.can_destroy_special() && attacker.hivenumber == aegis_hive?.hivenumber)
		return
	deconstructed_by_ally = attacker.hivenumber == aegis_hive?.hivenumber
	. = ..()
	if(!QDELETED(src))
		deconstructed_by_ally = FALSE
	return .

/obj/effect/alien/resin/brood_aegis/get_projectile_hit_boolean(obj/projectile/projectile)
	return projectile.original == src || projectile.original == get_turf(src)

/obj/effect/alien/resin/brood_aegis/proc/pheromone()
	var/mob/living/carbon/xenomorph/queen/queen = aegis_hive?.living_xeno_queen
	if(QDELETED(queen) || queen.hive != aegis_hive || queen.stat == DEAD)
		queen = builder_ref?.resolve()
	if(queen && queen.hive == aegis_hive && queen.stat != DEAD && queen.ovipositor && !queen.banished)
		return queen.current_aura
	return null

/// Pheromones and every additional benefit share the normal pheromone radius.
/obj/effect/alien/resin/brood_aegis/proc/support_radius()
	return XENO_PHEROMONE_RANGE(pheromone_strength())

/obj/effect/alien/resin/brood_aegis/proc/on_hive_weeds()
	var/turf/node_turf = get_turf(src)
	return node_turf?.weeds && node_turf.weeds.linked_hive == aegis_hive && node_turf.weeds.weed_strength >= WEED_LEVEL_HIVE

/obj/effect/alien/resin/brood_aegis/proc/pheromone_strength()
	return on_hive_weeds() ? hive_pheromone_strength : regular_pheromone_strength

/obj/effect/alien/resin/brood_aegis/proc/get_armor_bonus()
	if(pheromone() != XENO_PHERO_WARDING)
		return 0
	return on_hive_weeds() ? hive_armor_bonus : armor_bonus

/// Restart surviving friendly weed networks, including the nodes belonging to pylons.
/obj/effect/alien/resin/brood_aegis/proc/restore_nearby_weeds()
	for(var/obj/effect/alien/weeds/node/weed_node in range(regrowth_radius, src))
		if(weed_node.linked_hive != aegis_hive)
			continue
		for(var/obj/effect/alien/weeds/weed as anything in weed_node.children.Copy())
			if(QDELETED(weed) || get_dist(src, weed) >= regrowth_radius || get_dist(weed_node, weed) >= weed_node.node_range || istype(weed, /obj/effect/alien/weeds/weedwall))
				continue
			weed.weed_expand()

/// Resolve coverage at use time, preventing lingering or stacked effects
/mob/living/carbon/xenomorph/proc/get_brood_aegis()
	if(stat == DEAD || banished || !isturf(loc) || !hive)
		return
	var/obj/effect/alien/resin/brood_aegis/strongest_node
	for(var/obj/effect/alien/resin/brood_aegis/node as anything in hive.brood_aegis_nodes)
		if(!QDELETED(node) && node.z == z && get_dist(src, node) <= node.support_radius())
			if(!strongest_node || node.pheromone_strength() > strongest_node.pheromone_strength())
				strongest_node = node
	return strongest_node

/mob/living/carbon/xenomorph/proc/is_receiving_brood_aegis_warding(obj/effect/alien/resin/brood_aegis/node)
	return node && node.pheromone() == XENO_PHERO_WARDING && warding_aura && !ignores_pheromones && !LAZYISIN(ignore_aura, XENO_PHERO_WARDING)

/mob/living/carbon/xenomorph/proc/set_brood_aegis_pheromone(aura)
	if(brood_aegis_aura == aura)
		return
	brood_aegis_aura = aura
	hud_set_pheromone()

/mob/living/carbon/xenomorph/proc/refresh_brood_aegis_pheromone()
	var/obj/effect/alien/resin/brood_aegis/node = get_brood_aegis()
	var/aura = node?.pheromone()
	if(ignores_pheromones || LAZYISIN(ignore_aura, aura))
		aura = null
	set_brood_aegis_pheromone(aura)

/mob/living/carbon/xenomorph/proc/brood_aegis_frenzy()
	var/obj/effect/alien/resin/brood_aegis/node = get_brood_aegis()
	if(node && node.pheromone() == XENO_PHERO_FRENZY)
		return node.on_hive_weeds() ? node.hive_frenzy_damage_bonus : node.frenzy_damage_bonus
	return 0

/obj/effect/alien/resin/brood_aegis/process(delta_time)
	weed_regrowth_elapsed += delta_time
	if(weed_regrowth_elapsed >= regrowth_interval)
		weed_regrowth_elapsed %= regrowth_interval
		restore_nearby_weeds()
	var/mode = pheromone()
	update_icon()
	for(var/mob/living/carbon/xenomorph/sister as anything in GLOB.living_xeno_list)
		if(sister.hive != aegis_hive)
			continue
		var/obj/effect/alien/resin/brood_aegis/node = sister.get_brood_aegis()
		var/armor_bonus = sister.is_receiving_brood_aegis_warding(node) ? node.get_armor_bonus() : 0
		sister.set_brood_aegis_armor_bonus(armor_bonus)
		if(!node)
			sister.set_brood_aegis_pheromone(null)
		if(node != src)
			continue
		if(mode && !sister.ignores_pheromones && !LAZYISIN(sister.ignore_aura, mode))
			sister.affected_by_pheromones(mode, pheromone_strength())
		var/aegis_aura = mode
		if(sister.ignores_pheromones || LAZYISIN(sister.ignore_aura, aegis_aura))
			aegis_aura = null
		sister.set_brood_aegis_pheromone(aegis_aura)
		if(mode && mode != XENO_PHERO_RECOVERY)
			continue
		var/hive_weeds = on_hive_weeds()
		var/plasma_rate = hive_weeds ? hive_plasma_regen : plasma_regen
		if(!mode)
			plasma_rate *= neutral_plasma_multiplier
		sister.plasma_stored = min(sister.plasma_max, sister.plasma_stored + sister.plasma_max * plasma_rate * delta_time)
		sister.hud_set_plasma()
		if(!sister.caste || !sister.can_heal || sister.on_fire || sister.health >= sister.maxHealth || sister.last_hit_time + sister.caste.heal_delay_time > world.time || !is_hive_living(aegis_hive))
			continue
		if(mode && (sister.caste.innate_healing || sister.check_weeds_for_healing()))
			continue
		var/healing = sister.caste.heal_standing
		if(sister.body_position == LYING_DOWN || sister.resting)
			healing = sister.health < 0 ? sister.caste.heal_knocked_out : sister.caste.heal_resting
		// heal_wounds normally runs every two seconds. Nodes supply a quarter of that rate.
		sister.heal_wounds(healing * sister.regeneration_multiplier * healing_multiplier * delta_time / 2, mode ? sister.recovery_aura : 0)
		sister.updatehealth()


/obj/effect/queen_weed_field/reclamation_pulse
	keep_telegraph = TRUE
	name = "weed pheromones"
	desc = "A violet cloud of motes that linger in the air."
	icon = null
	plane = GAME_PLANE
	layer = ABOVE_MOB_LAYER
	telegraph = 1 SECONDS
	requires_weeds = FALSE
	var/hive_cloud = FALSE
	var/drag_multiplier = 0.5
	var/hive_drag_multiplier = 0.25
	var/obj/effect/pheromone_cloud/cloud

/obj/effect/pheromone_cloud
	name = "pheromone cloud"
	icon = 'icons/effects/weather.dmi'
	icon_state = "reclamation_pulse"
	plane = GAME_PLANE
	layer = ABOVE_MOB_LAYER
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/queen_weed_field/reclamation_pulse/Destroy()
	QDEL_NULL(cloud)
	return ..()

/obj/effect/queen_weed_field/reclamation_pulse/Initialize(mapload, mob/living/carbon/xenomorph/queen/caster, turf/origin, direction)
	if(origin && caster)
		hive_cloud = origin.weeds?.hivenumber == caster.hivenumber && origin.weeds?.weed_strength >= WEED_LEVEL_HIVE
	return ..()

/obj/effect/queen_weed_field/reclamation_pulse/is_hive()
	return hive_cloud

/obj/effect/queen_weed_field/reclamation_pulse/affect(mob/living/occupant)
	if(!isxeno(occupant))
		return
	var/mob/living/carbon/xenomorph/sister = occupant
	if(sister.hivenumber != queen.hivenumber || sister.banished || sister.stat == DEAD)
		return
	..()
	var/datum/component/queen_weed_movement/movement = sister.GetComponent(/datum/component/queen_weed_movement)
	movement?.start_reclamation_pulse()
	sister.notify_reclamation_pulse()

/mob/living/carbon/xenomorph
	COOLDOWN_DECLARE(reclamation_notice_cooldown)

/// Shared by the cloud and leader bursts so overlapping sources do not flood chat.
/mob/living/carbon/xenomorph/proc/notify_reclamation_pulse()
	if(!COOLDOWN_FINISHED(src, reclamation_notice_cooldown))
		return
	COOLDOWN_START(src, reclamation_notice_cooldown, 12 SECONDS)
	to_chat(src, SPAN_XENONOTICE("The Queen's Reclamation Pulse invigorates us! We can drag hosts and sisters with less slowdown while its pheromones empower us."))

/mob/living/carbon/xenomorph/proc/notify_reclamation_pulse_wearoff()
	to_chat(src, SPAN_XENONOTICE("The Queen's Reclamation Pulse fades. Dragging hosts and sisters takes more effort as the pheromones no longer empower us."))

/obj/effect/queen_weed_field/reclamation_pulse/activate()
	..()
	if(QDELETED(src) || !active)
		return
	cloud = new(loc)
	cloud.color = queen.hive?.color
	if(loc == center)
		release_leader_bursts()

/obj/effect/queen_weed_field/reclamation_pulse/proc/release_leader_bursts()
	for(var/mob/living/carbon/xenomorph/leader in queen.hive.xeno_leader_list)
		if(leader.stat == DEAD || leader.banished || !SSmapping.same_z_map(leader.z, queen.z))
			continue
		var/turf/leader_turf = get_turf(leader)
		var/hive_burst = leader_turf.weeds?.hivenumber == queen.hivenumber && leader_turf.weeds?.weed_strength >= WEED_LEVEL_HIVE
		var/radius = hive_burst ? /datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse::hive_patch_radius : /datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse::patch_radius
		new /obj/effect/xenomorph/xeno_telegraph/reclamation_outline(leader, 1 SECONDS)
		leader.xeno_jitter(1 SECONDS)
		for(var/mob/living/carbon/xenomorph/sister in view(radius, leader_turf))
			if(sister.hivenumber != queen.hivenumber || sister.banished || sister.stat == DEAD)
				continue
			sister.apply_status_effect(/datum/status_effect/queen_reclamation_burst)
			var/datum/status_effect/queen_reclamation_burst/bonus = sister.has_status_effect(/datum/status_effect/queen_reclamation_burst)
			bonus.drag_multiplier = min(bonus.drag_multiplier, hive_burst ? hive_drag_multiplier : drag_multiplier)
			sister.recalculate_move_delay = TRUE

/datum/status_effect/queen_reclamation_burst
	id = "queen_reclamation_burst"
	duration = 6 SECONDS
	tick_interval = -1
	alert_type = null
	status_type = STATUS_EFFECT_REFRESH
	var/drag_multiplier = 1
	var/hivenumber

/datum/status_effect/queen_reclamation_burst/on_apply()
	var/mob/living/carbon/xenomorph/sister = owner
	if(!istype(sister))
		return FALSE
	hivenumber = sister.hivenumber
	sister.AddComponent(/datum/component/queen_weed_movement)
	sister.recalculate_move_delay = TRUE
	var/datum/component/queen_weed_movement/movement = sister.GetComponent(/datum/component/queen_weed_movement)
	movement?.start_reclamation_pulse()
	sister.notify_reclamation_pulse()
	return TRUE

/datum/status_effect/queen_reclamation_burst/on_remove()
	owner.recalculate_move_delay = TRUE
	var/datum/component/queen_weed_movement/movement = owner.GetComponent(/datum/component/queen_weed_movement)
	movement?.check_fields()

/datum/component/queen_weed_movement
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// Previous buff state, used to send the wear off message only on the active to inactive transition
	var/was_reclamation_active = FALSE

/datum/component/queen_weed_movement/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/queen_weed_movement/proc/start_reclamation_pulse()
	was_reclamation_active = TRUE

/datum/component/queen_weed_movement/RegisterWithParent()
	RegisterSignal(parent, COMSIG_CLIENT_MOB_MOVE, PROC_REF(on_move_input))
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	RegisterSignal(parent, COMSIG_XENO_PULL_MULTIPLIER, PROC_REF(pull_multiplier))

/datum/component/queen_weed_movement/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_CLIENT_MOB_MOVE, COMSIG_MOVABLE_MOVED, COMSIG_XENO_PULL_MULTIPLIER))
	var/mob/living/affected = parent
	affected.recalculate_move_delay = TRUE

/datum/component/queen_weed_movement/proc/on_move_input(mob/living/source, destination, direction)
	SIGNAL_HANDLER
	source.recalculate_move_delay = TRUE

/datum/component/queen_weed_movement/proc/on_moved(mob/living/source)
	SIGNAL_HANDLER
	source.recalculate_move_delay = TRUE
	check_fields()

/datum/component/queen_weed_movement/proc/check_fields()
	var/mob/living/affected = parent
	var/has_reclamation_source = !!affected.has_status_effect(/datum/status_effect/queen_reclamation_burst)
	if(!has_reclamation_source)
		for(var/obj/effect/queen_weed_field/reclamation_pulse/field in affected.loc)
			if(!QDELETED(field) && field.active && field.is_valid() && field.queen.hivenumber == affected.hivenumber)
				has_reclamation_source = TRUE
				break
	if(was_reclamation_active && !has_reclamation_source)
		if(istype(affected, /mob/living/carbon/xenomorph))
			var/mob/living/carbon/xenomorph/sister = affected
			sister.notify_reclamation_pulse_wearoff()
	was_reclamation_active = has_reclamation_source
	if(affected.has_status_effect(/datum/status_effect/queen_reclamation_burst))
		return
	for(var/obj/effect/queen_weed_field/field in affected.loc)
		if(!QDELETED(field))
			return
	qdel(src)

/datum/component/queen_weed_movement/proc/pull_multiplier(mob/living/carbon/xenomorph/source, list/movedata)
	SIGNAL_HANDLER
	if(!isliving(source.pulling) || source.banished || source.stat == DEAD)
		return
	var/multiplier = 1
	var/datum/status_effect/queen_reclamation_burst/bonus = source.has_status_effect(/datum/status_effect/queen_reclamation_burst)
	if(bonus && bonus.hivenumber == source.hivenumber)
		multiplier = bonus.drag_multiplier
	for(var/obj/effect/queen_weed_field/reclamation_pulse/field in source.loc)
		if(field.active && field.is_valid() && field.queen.hivenumber == source.hivenumber)
			multiplier = min(multiplier, field.is_hive() ? field.hive_drag_multiplier : field.drag_multiplier)
	movedata["multiplier"] *= multiplier

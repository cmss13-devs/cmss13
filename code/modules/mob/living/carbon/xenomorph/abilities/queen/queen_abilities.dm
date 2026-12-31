/datum/action/xeno_action/onclick/remove_eggsac
	ability_description = "Detach from your ovipositor to move freely again. Stops egg production and pauses hive evolution until you grow a new ovipositor."
	name = "Remove Eggsac"
	action_icon_state = "grow_ovipositor"
	plasma_cost = 0

/datum/action/xeno_action/onclick/grow_ovipositor
	ability_description = "Anchor yourself to grow an ovipositor and lay eggs for the hive."
	name = "Grow Ovipositor"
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
	name = "Heal Xenomorph"
	action_icon_state = "heal_xeno"
	plasma_cost = 600
	macro_path = /datum/action/xeno_action/verb/verb_heal_xeno
	ability_primacy = XENO_PRIMARY_ACTION_5
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 8 SECONDS
	cooldown_message = "If we have the stores, we can heal one of our children again."
	var/heal_radius = 4
	var/telegraph_duration = 2 SECONDS

/datum/action/xeno_action/onclick/screech
	ability_stats_type = /datum/xeno_ability_stats/screech
	ability_description = "Unleash a roar that stuns nearby enemies in sight, knocking down those closest to you and temporarily deafening them. Nearby facehuggers are also affected. Available once mature."
	name = "Screech"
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
	name = "Give Plasma"
	action_icon_state = "queen_give_plasma"
	plasma_cost = 400
	macro_path = /datum/action/xeno_action/verb/verb_plasma_xeno
	listen_signal = COMSIG_KB_XENO_GIVE_PLASMA
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 12 SECONDS
	cooldown_message = "If we have the stores, we can can offer plasma to one of our children again."

/datum/action/xeno_action/onclick/queen_word
	ability_description = "Broadcast a message to your hive."
	name = "Word of the Queen"
	action_icon_state = "queen_word"
	plasma_cost = 50
	xeno_cooldown = 10 SECONDS
	macro_path = /mob/living/carbon/xenomorph/proc/hive_message

/datum/action/xeno_action/activable/gut
	ability_description = "Rip open an adjacent victim with your claws."
	name = "Gut"
	action_icon_state = "gut"
	macro_path = /datum/action/xeno_action/verb/verb_gut
	action_type = XENO_ACTION_CLICK
	xeno_cooldown = 15 MINUTES
	plasma_cost = 200
	cooldown_message = "We feel our anger return. We are ready to gut again."

/datum/action/xeno_action/activable/expand_weeds
	name = "Expand Weeds"
	macro_path = /datum/action/xeno_action/verb/verb_expand_weeds
	listen_signal = COMSIG_KB_XENO_EXPAND_WEEDS
	action_icon_state = "plant_weeds"
	plasma_cost = 50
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
	name = "Projected Resin"
	macro_path = /datum/action/xeno_action/verb/verb_projected_resin
	listen_signal = COMSIG_KB_XENO_PROJECTED_RESIN
	action_icon_state = "secrete_resin"
	plasma_cost = 100
	xeno_cooldown = 0 SECONDS
	xeno_cooldown_interrupt_penalty = 15 SECONDS
	ability_primacy = XENO_NOT_PRIMARY_ACTION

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

	if(!length(queen_owner.current_building_nodes))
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

	if(queued_node.try_fill(queen_owner, build_cost = (plasma_cost != 0)) == SECRETE_RESIN_SUCCESS)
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

// Ovipositor weed support abilities
/datum/action/xeno_action/activable/queen_weed_ability
	action_icon_state = "plant_weeds"
	plasma_cost = 200
	xeno_cooldown = 30 SECONDS
	var/field_type = /obj/effect/queen_weed_field
	var/telegraph_type = /obj/effect/xenomorph/xeno_telegraph/attack/queen
	var/telegraph_color = "#B176FF"
	var/xeno_only_telegraph = FALSE
	/// Lets xenos see the ability's telegraph through walls
	var/show_through_walls_to_xenos = FALSE
	var/target_warning = "select a weeded tile"
	var/line_prompt = "Select another weed tile to choose the lane's direction. Select the origin again to cancel."
	var/patch_radius = 1
	var/hive_patch_radius = 2
	/// Lines use two clicks, their origin, then their cardinal direction.
	var/line_targeting = FALSE
	var/line_length = 5
	var/hive_line_length = 7
	var/turf/line_origin
	var/obj/effect/overlay/temp/tent_deployment_area/queen/anchor/anchor_marker
	var/list/image/direction_arrows
	var/client/indicator_viewer

/datum/action/xeno_action/activable/queen_weed_ability/proc/clear_line_selection()
	line_origin = null
	QDEL_NULL(anchor_marker)
	if(indicator_viewer)
		indicator_viewer.images -= direction_arrows
		indicator_viewer = null
	QDEL_LIST(direction_arrows)

/datum/action/xeno_action/activable/queen_weed_ability/Destroy()
	clear_line_selection()
	return ..()

/datum/action/xeno_action/activable/queen_weed_ability/on_deselect(mob/user)
	clear_line_selection()
	return ..()

/datum/action/xeno_action/activable/queen_weed_ability/hide_from(mob/living/target)
	clear_line_selection()
	return ..()

/datum/action/xeno_action/activable/queen_weed_ability/can_use_action()
	var/mob/living/carbon/xenomorph/queen/queen = owner
	return istype(queen) && queen.ovipositor && !queen.is_mob_incapacitated() && !HAS_TRAIT(queen, TRAIT_DAZED) && has_selection_plasma()

/datum/action/xeno_action/activable/queen_weed_ability/proc/has_selection_plasma()
	var/mob/living/carbon/xenomorph/queen/queen = owner
	return queen.plasma_stored >= plasma_cost

/datum/action/xeno_action/activable/queen_weed_ability/use_ability_wrapper(...)
	var/turf/previous_line_origin = line_origin
	. = ..()
	if(. || previous_line_origin != line_origin)
		return .
	var/mob/living/carbon/xenomorph/queen/queen = owner
	if(istype(queen))
		var/atom/balloon_source = queen
		var/mob/hologram/queen/queen_eye = queen.client?.get_eye()
		if(queen_eye)
			balloon_source = queen_eye
		balloon_source.balloon_alert(queen, target_warning)
	return .

/// Check the actual viewed turf, not thermal vision of a mob behind a wall.
/datum/action/xeno_action/activable/queen_weed_ability/proc/valid_target(turf/target)
	var/mob/living/carbon/xenomorph/queen/queen = owner
	if(!istype(queen) || !target || target.density || !target.weeds || target.weeds.hivenumber != queen.hivenumber)
		return FALSE
	return visible_target(target)

/datum/action/xeno_action/activable/queen_weed_ability/proc/visible_target(turf/target)
	var/mob/living/carbon/xenomorph/queen/queen = owner
	if(!istype(queen) || !target)
		return FALSE
	var/turf/eye = get_turf(queen.client ? queen.client.get_eye() : queen)
	if(!eye || target.z != eye.z || !SSmapping.same_z_map(queen.z, target.z))
		return FALSE
	var/list/view_dimensions = getviewsize(queen.client ? queen.client.view : world.view)
	var/center_x = eye.x + (queen.client ? queen.client.get_pixel_x() / world.icon_size : 0)
	var/center_y = eye.y + (queen.client ? queen.client.get_pixel_y() / world.icon_size : 0)
	return abs(target.x - center_x) <= (view_dimensions[1] - 1) * 0.5 && abs(target.y - center_y) <= (view_dimensions[2] - 1) * 0.5

/datum/action/xeno_action/activable/queen_weed_ability/proc/valid_origin(turf/target)
	return valid_target(target)

/datum/action/xeno_action/activable/queen_weed_ability/proc/valid_selection(turf/target)
	return line_targeting && (!line_origin || line_origin == target) ? valid_origin(target) : valid_target(target)

/// Return endpoints mapped to the first selectable tile, or null for manual targeting.
/datum/action/xeno_action/activable/queen_weed_ability/proc/line_directions(turf/origin)
	return null

/datum/action/xeno_action/activable/queen_weed_ability/proc/resolve_line_endpoint(turf/target)
	return target

/datum/action/xeno_action/activable/queen_weed_ability/proc/show_direction_arrows(list/routes)
	if(!owner.client || !length(routes))
		return
	indicator_viewer = owner.client
	for(var/turf/endpoint as anything in routes)
		var/turf/indicator_tile = routes[endpoint]
		var/image/arrow = image('icons/mob/hud/screen1.dmi', indicator_tile, "centred_arrow", ABOVE_LIGHTING_LAYER, get_dir(line_origin, indicator_tile))
		arrow.plane = ABOVE_LIGHTING_PLANE
		arrow.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		// Map the cyan arrow's blue channel to violet while preserving its shading.
		arrow.color = list(0, 0, 0, 0, 0, 0, 0.9, 0.5, 1.3)
		arrow.transform = matrix().Scale(1.7)
		LAZYADD(direction_arrows, arrow)
	indicator_viewer.images += direction_arrows

/datum/action/xeno_action/activable/queen_weed_ability/use_ability(atom/target)
	if(!can_use_action() || !action_cooldown_check())
		return FALSE
	var/mob/living/carbon/xenomorph/queen/queen = owner
	if(!queen.check_state())
		return FALSE
	var/turf/target_turf = get_turf(target)
	if(line_origin && target_turf == line_origin)
		clear_line_selection()
		return FALSE
	var/turf/line_endpoint = line_origin ? resolve_line_endpoint(target_turf) : target_turf
	var/valid = valid_selection(line_endpoint)
	var/list/routes
	if(line_targeting && !line_origin && valid)
		routes = line_directions(target_turf)
		if(!isnull(routes) && !length(routes))
			show_placement(target_turf, FALSE)
			to_chat(owner, SPAN_XENOWARNING("There is no clear direction for the lattice to grow."))
			return FALSE
	if(!valid)
		show_placement(target_turf, FALSE)
		to_chat(owner, SPAN_XENOWARNING(target_warning))
		return FALSE
	if(line_targeting && !line_origin)
		line_origin = target_turf
		if(length(routes) != 1)
			anchor_marker = new(line_origin)
			anchor_marker.show_to_queen(queen.client)
			show_direction_arrows(routes)
			to_chat(owner, SPAN_XENONOTICE(line_prompt))
			return FALSE
		line_endpoint = routes[1]
	show_placement(target_turf, TRUE)
	var/turf/center = line_targeting ? line_origin : target_turf
	clear_line_selection()
	if(!valid_origin(center) || (line_targeting && center == line_endpoint))
		return FALSE
	var/direction = line_targeting ? get_cardinal_dir(center, line_endpoint) : NORTH
	var/list/turfs = collect_turfs(center, direction, line_endpoint)
	if(!length(turfs) || !check_and_use_plasma_owner())
		return FALSE
	apply_cooldown()
	var/list/fields = create_fields(turfs, center, direction)
	show_telegraph(fields, center)
	playsound(center, "alien_resin_build", 40)
	return ..()

/datum/action/xeno_action/activable/queen_weed_ability/proc/create_fields(list/turfs, turf/center, direction)
	var/list/fields = list()
	for(var/turf/field_turf as anything in turfs)
		fields += new field_type(field_turf, owner, center, direction)
	return fields

/datum/action/xeno_action/activable/queen_weed_ability/proc/show_telegraph(list/fields, turf/center)
	var/list/affected_tiles = list()
	var/radius = 1
	var/duration = 0
	for(var/obj/effect/queen_weed_field/field as anything in fields)
		affected_tiles += get_turf(field)
		radius = max(radius, get_dist(center, field))
		var/field_duration = field.telegraph
		if(field.keep_telegraph)
			field_duration += field.is_hive() ? field.hive_lifetime : field.lifetime
		// Closing Bloom's segments activate in sequence and remove their own warnings.
		duration = max(duration, field_duration)
	var/list/visuals = show_radial_telegraph(center, affected_tiles, line_targeting ? 1 : radius, telegraph_type, duration, telegraph_color)
	for(var/obj/effect/xenomorph/xeno_telegraph/visual as anything in visuals)
		if(xeno_only_telegraph)
			visual.show_only_to_xenos()
		for(var/obj/effect/queen_weed_field/field as anything in fields)
			if(field.loc == visual.loc)
				LAZYADD(field.warning_visuals, visual)
				break
	if(show_through_walls_to_xenos && length(visuals))
		var/obj/effect/xenomorph/xeno_telegraph/queen_weed_outline/outline = new(null, duration)
		outline.show_outline(center, visuals)
	return visuals

/datum/action/xeno_action/activable/queen_weed_ability/proc/collect_turfs(turf/center, direction, turf/endpoint)
	var/list/turfs = list()
	var/hive_weeds = center.weeds.weed_strength >= WEED_LEVEL_HIVE
	if(line_targeting)
		var/turf/next_turf = center
		for(var/index in 1 to (hive_weeds ? hive_line_length : line_length))
			if(!valid_target(next_turf))
				break
			turfs += next_turf
			var/turf/following_turf = get_step(next_turf, direction)
			if(!following_turf || LinkBlocked(owner, next_turf, following_turf))
				break
			next_turf = following_turf
	else
		for(var/turf/nearby in view(hive_weeds ? hive_patch_radius : patch_radius, center))
			if(valid_target(nearby) && (get_dist(center, nearby) <= patch_radius || nearby.weeds.weed_strength >= WEED_LEVEL_HIVE))
				turfs += nearby
	return turfs

/datum/action/xeno_action/activable/queen_weed_ability/weed_ripple
	macro_path = /datum/action/xeno_action/verb/verb_weed_ripple
	ability_primacy = XENO_PRIMARY_ACTION_1
	ability_stats_type = /datum/xeno_ability_stats/queen_weeds/weed_ripple
	name = "Weed Ripple"
	plasma_cost = 300
	action_icon_state = "weed_ripple"
	ability_description = "Knock down, daze, slow, and push enemies away on weeds. Has more range and strenth on Hive weeds."
	field_type = /obj/effect/queen_weed_field/weed_ripple
	show_through_walls_to_xenos = TRUE
	patch_radius = 2
	hive_patch_radius = 3
	target_warning = "select a weeded floor"

XENO_ABILITY_STATS(queen_weeds/weed_ripple, datum/action/xeno_action/activable/queen_weed_ability/weed_ripple)
	return list(
		XENO_STAT_VALUE("Telegraph", /obj/effect/queen_weed_field/weed_ripple::telegraph * 0.1, null, "s."),
		XENO_STAT_TILES(patch_radius, "Radius"),
		XENO_STAT_TILES(hive_patch_radius, "Hive weed radius"),
		XENO_STAT_VALUE("Knockdown duration", /obj/effect/queen_weed_field/weed_ripple::knockdown_duration * 0.1, "crowd_control", "s."),
		XENO_STAT_VALUE("Hive knockdown duration", /obj/effect/queen_weed_field/weed_ripple::hive_knockdown_duration * 0.1, "crowd_control", "s."),
		XENO_STAT_VALUE("Daze duration", /obj/effect/queen_weed_field/weed_ripple::daze_duration * 0.1, "crowd_control", "s."),
		XENO_STAT_VALUE("Hive daze duration", /obj/effect/queen_weed_field/weed_ripple::hive_daze_duration * 0.1, "crowd_control", "s."),
		XENO_STAT_VALUE("Slow duration", /obj/effect/queen_weed_field/weed_ripple::slow_duration * 0.1, "crowd_control", "s."),
		XENO_STAT_VALUE("Hive slow duration", /obj/effect/queen_weed_field/weed_ripple::hive_slow_duration * 0.1, "crowd_control", "s."),
	)

/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom
	macro_path = /datum/action/xeno_action/verb/verb_closing_bloom
	ability_primacy = XENO_PRIMARY_ACTION_2
	ability_stats_type = /datum/xeno_ability_stats/queen_weeds/closing_bloom
	name = "Closing Bloom"
	plasma_cost = 200
	xeno_cooldown = 25 SECONDS
	action_icon_state = "closing_bloom"
	ability_description = "Grow a temporary barrier from a resin structure or a weeded wall towards a selected direction. Xenos, prone mobs, and projectiles can pass through. Has more range and health on Hive weeds."
	field_type = /obj/effect/queen_weed_field/closing_bloom
	show_through_walls_to_xenos = TRUE
	target_warning = "select a resin structure, weeded wall or window"
	line_prompt = "Select a purple arrow or any tile in that direction to grow the resin lattice chain. Select the anchor again to cancel."
	line_targeting = TRUE
	line_length = 5
	hive_line_length = 7

XENO_ABILITY_STATS(queen_weeds/closing_bloom, datum/action/xeno_action/activable/queen_weed_ability/closing_bloom)
	return list(
		XENO_STAT_VALUE("Telegraph", /obj/effect/queen_weed_field/closing_bloom::telegraph * 0.1, null, "s."),
		XENO_STAT_TILES(line_length, "Maximum length"),
		XENO_STAT_TILES(hive_line_length, "Hive weed maximum length"),
		XENO_STAT_VALUE("Health", /obj/effect/queen_weed_field/closing_bloom::lattice_health, "health", "."),
		XENO_STAT_VALUE("Hive weed health", /obj/effect/queen_weed_field/closing_bloom::hive_lattice_health, "health", "."),
		XENO_STAT_VALUE("Duration", /obj/effect/queen_weed_field/closing_bloom::lifetime * 0.1, null, "s."),
		XENO_STAT_VALUE("Hive weed duration", /obj/effect/queen_weed_field/closing_bloom::hive_lifetime * 0.1, null, "s."),
	)

/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/valid_origin(turf/target)
	var/mob/living/carbon/xenomorph/queen/queen = owner
	return visible_target(target) && target.closing_bloom_anchor(queen.hivenumber)

/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/valid_selection(turf/target)
	if(!visible_target(target))
		return FALSE
	if(!line_origin)
		return valid_origin(target)
	if(target.x != line_origin.x && target.y != line_origin.y)
		return FALSE
	return valid_origin(target) || valid_target(target)

/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/proc/closing_bloom_max_length(turf/origin)
	var/mob/living/carbon/xenomorph/queen/caster = owner
	return origin.weeds?.hivenumber == caster.hivenumber && origin.weeds.weed_strength >= WEED_LEVEL_HIVE ? hive_line_length : line_length

/// The second click picks a direction. Recheck the lane in case an obstacle appeared.
/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/resolve_line_endpoint(turf/target)
	if(!visible_target(target) || !valid_origin(line_origin))
		return null
	var/direction = get_dir(line_origin, target)
	if(!(direction in GLOB.cardinals))
		return null
	var/list/routes = line_directions(line_origin, direction)
	return length(routes) ? routes[1] : null

/// Find the furthest selectable endpoint in each lane.
/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/line_directions(turf/origin, selected_direction)
	var/list/routes = list()
	var/max_length = closing_bloom_max_length(origin)
	var/mob/living/carbon/xenomorph/queen/queen = owner
	for(var/direction in GLOB.cardinals)
		if(selected_direction && direction != selected_direction)
			continue
		var/turf/previous = origin
		var/turf/endpoint
		var/turf/first_choice
		for(var/distance in 1 to (max_length + 1))
			var/turf/next_turf = get_step(previous, direction)
			if(!visible_target(next_turf))
				break
			if(next_turf.closing_bloom_anchor(queen.hivenumber))
				if(distance > 1)
					endpoint = next_turf
				break
			if(distance > max_length || !can_extend_lattice(next_turf, distance > 1 ? previous : null))
				break
			if(next_turf.weeds?.hivenumber == queen.hivenumber)
				endpoint = next_turf
				if(!first_choice)
					first_choice = next_turf
			previous = next_turf
		if(endpoint)
			routes[endpoint] = first_choice || endpoint
	return routes

/// The first segment grows out of an anchor. Ignore mobs between subsequent segments.
/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/proc/can_extend_lattice(turf/target, turf/previous)
	if(!target.can_grow_closing_bloom())
		return FALSE
	if(!previous)
		return TRUE
	var/list/ignored_mobs = list()
	for(var/mob/occupant in previous)
		ignored_mobs += occupant
	for(var/mob/occupant in target)
		ignored_mobs += occupant
	return !LinkBlocked(owner, previous, target, ignored_mobs)

/datum/action/xeno_action/activable/queen_weed_ability/proc/show_placement(turf/target, valid)
	if(!target || !visible_target(target))
		return
	var/mob/living/carbon/xenomorph/queen/queen = owner
	var/obj/effect/overlay/temp/tent_deployment_area/queen/marker = new(target)
	marker.color = valid ? "#228822" : "#bb0000"
	marker.show_to_queen(queen.client)

/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/collect_turfs(turf/center, direction, turf/endpoint)
	if(!valid_origin(center))
		return list()
	if(endpoint && (center.x != endpoint.x && center.y != endpoint.y))
		show_placement(endpoint, FALSE)
		return list()
	var/turf/start = get_step(center, direction)
	if(!start || !visible_target(start) || !start.can_grow_closing_bloom())
		show_placement(start, FALSE)
		to_chat(owner, SPAN_XENOWARNING("The lattice must stretch from its resin anchor across unblocked weeds."))
		return list()
	var/max_length = closing_bloom_max_length(center)
	var/second_anchor = endpoint && valid_origin(endpoint) && get_dist(center, endpoint) - 1 <= max_length
	if(endpoint)
		max_length = min(max_length, get_dist(center, endpoint) - (second_anchor ? 1 : 0))
	var/list/turfs = list()
	var/turf/next_turf = start
	for(var/index in 1 to max_length)
		if(second_anchor && next_turf == endpoint)
			break
		var/turf/previous = length(turfs) ? turfs[length(turfs)] : null
		if(!visible_target(next_turf) || !can_extend_lattice(next_turf, previous))
			show_placement(next_turf, FALSE)
			return second_anchor ? list() : turfs
		turfs += next_turf
		show_placement(next_turf, TRUE)
		next_turf = get_step(next_turf, direction)
	return turfs

/datum/action/xeno_action/activable/queen_weed_ability/closing_bloom/valid_target(turf/target)
	return ..() && target.can_grow_closing_bloom()

/// Ordinary weeds alone are not an anchor. Resin walls and doors track their own hive.
/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis
	macro_path = /datum/action/xeno_action/verb/verb_brood_aegis
	ability_primacy = XENO_PRIMARY_ACTION_3
	ability_stats_type = /datum/xeno_ability_stats/queen_weeds/brood_aegis
	plasma_cost = 350
	xeno_cooldown = 75 SECONDS
	name = "Brood Aegis"
	action_icon_state = "brood_aegis"
	ability_description = "Grow a pheromone beacon that carries your pheromones when attached to an ovipositor and regrows nearby weed nodes. Recovery grants off weed healing, Warding grants extra armor and fire extinguishes faster when resisting or patting, Frenzy improves slashes and tackles, no pheromones grants passive health and plasma."
	field_type = /obj/effect/queen_weed_field/brood_aegis

XENO_ABILITY_STATS(queen_weeds/brood_aegis, datum/action/xeno_action/activable/queen_weed_ability/brood_aegis)
	return list(
		XENO_STAT_VALUE("Telegraph", /obj/effect/queen_weed_field/brood_aegis::telegraph * 0.1, null, "s."),
		XENO_STAT_VALUE("Maximum nodes", /obj/effect/alien/resin/brood_aegis::max_nodes, null, "."),
		XENO_STAT_VALUE("Node health", /obj/effect/alien/resin/brood_aegis::health, "health", "."),
		XENO_STAT_VALUE("Armor bonus", /obj/effect/alien/resin/brood_aegis::armor_bonus, "armor", "."),
		XENO_STAT_VALUE("Hive weed armor bonus", /obj/effect/alien/resin/brood_aegis::hive_armor_bonus, "armor", "."),
		XENO_STAT_VALUE("Frenzy slash bonus", /obj/effect/alien/resin/brood_aegis::frenzy_damage_bonus * 100, "brute", "%."),
		XENO_STAT_VALUE("Hive weed Frenzy slash bonus", /obj/effect/alien/resin/brood_aegis::hive_frenzy_damage_bonus * 100, "brute", "%."),
		XENO_STAT_VALUE("Frenzy maximum tackle reduction", /obj/effect/alien/resin/brood_aegis::frenzy_tackle_reduction, "crowd_control", "."),
		XENO_STAT_VALUE("Weed regrowth interval", /obj/effect/alien/resin/brood_aegis::regrowth_interval, null, "s."),
	)

/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis/has_selection_plasma()
	var/mob/living/carbon/xenomorph/queen/queen = owner
	// Dismantling an existing beacon does not require plasma.
	return ..() || length(queen.hive?.brood_aegis_nodes)

/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis/valid_target(turf/target)
	var/mob/living/carbon/xenomorph/queen/caster = owner
	return ..() && caster.hive && length(caster.hive.brood_aegis_nodes) + length(caster.hive.brood_aegis_pending) < /obj/effect/alien/resin/brood_aegis::max_nodes && target.can_grow_closing_bloom() && !(locate(/obj/effect/alien/resin/brood_aegis) in target) && !(locate(/obj/effect/queen_weed_field/brood_aegis) in target)

/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/queen/caster = owner
	var/turf/target_turf = get_turf(target)
	var/obj/effect/alien/resin/brood_aegis/node = locate() in target_turf
	if(node)
		if(!can_use_action() || !caster.check_state() || node.aegis_hive != caster.hive || !visible_target(target_turf))
			show_placement(target_turf, FALSE)
			return FALSE
		show_placement(target_turf, TRUE)
		to_chat(caster, SPAN_XENONOTICE("We dissolve [node]."))
		node.dissolve_by_queen()
		return TRUE
	if(caster.hive && length(caster.hive.brood_aegis_nodes) + length(caster.hive.brood_aegis_pending) >= /obj/effect/alien/resin/brood_aegis::max_nodes)
		show_placement(target_turf, FALSE)
		to_chat(owner, SPAN_XENOWARNING("Our hive already has reached the maximum number of Brood Aegis pylons. Destroy one before growing another."))
		return FALSE
	return ..()

/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis/collect_turfs(turf/center, direction, turf/endpoint)
	var/radius = center.weeds.weed_strength >= WEED_LEVEL_HIVE ? hive_patch_radius : patch_radius
	var/list/tiles = list()
	for(var/turf/tile in view(radius, center))
		tiles += tile
	return tiles

/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis/create_fields(list/turfs, turf/center, direction)
	var/obj/effect/queen_weed_field/brood_aegis/field = new(center, owner, center, direction)
	field.reserved_hive = field.queen.hive
	field.reserved_hive.brood_aegis_pending += field
	field.support_tiles = turfs.Copy()
	return list(field)

/datum/action/xeno_action/activable/queen_weed_ability/brood_aegis/show_telegraph(list/fields, turf/center)
	var/obj/effect/queen_weed_field/brood_aegis/field = fields[1]
	var/obj/effect/resin_construct/brood_aegis/construction = new(center, field.telegraph)
	construction.color = field.reserved_hive.color
	field.warning_visuals = list(construction)

/datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse
	macro_path = /datum/action/xeno_action/verb/verb_reclamation_pulse
	ability_primacy = XENO_PRIMARY_ACTION_4
	ability_stats_type = /datum/xeno_ability_stats/queen_weeds/reclamation_pulse
	plasma_cost = 300
	telegraph_type = /obj/effect/xenomorph/xeno_telegraph/attack/queen/reclamation
	telegraph_color = "#76FF76"
	xeno_only_telegraph = TRUE
	name = "Reclamation Pulse"
	xeno_cooldown = 75 SECONDS
	action_icon_state = "reclamation_pulse"
	ability_description = "Speed up dragging with a pheromone cloud which also bursts from hive leaders. Cast on weeds, or off them if a leader or a Brood Aegis beacon is nearby. Increased range and duration on hive weeds."
	field_type = /obj/effect/queen_weed_field/reclamation_pulse
	patch_radius = 3
	hive_patch_radius = 4

XENO_ABILITY_STATS(queen_weeds/reclamation_pulse, datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse)
	return list(
		XENO_STAT_VALUE("Telegraph", /obj/effect/queen_weed_field/reclamation_pulse::telegraph * 0.1, null, "s."),
		XENO_STAT_TILES(patch_radius, "Radius"),
		XENO_STAT_TILES(hive_patch_radius, "Hive weed radius"),
		XENO_STAT_VALUE("Duration", /obj/effect/queen_weed_field/reclamation_pulse::lifetime * 0.1, null, "s."),
		XENO_STAT_VALUE("Hive weed duration", /obj/effect/queen_weed_field/reclamation_pulse::hive_lifetime * 0.1, null, "s."),
		XENO_STAT_VALUE("Leader burst duration", /datum/status_effect/queen_reclamation_burst::duration * 0.1, null, "s."),
	)

/datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse/valid_target(turf/target)
	if(..())
		return TRUE
	if(!target || target.density || !visible_target(target))
		return FALSE
	var/mob/living/carbon/xenomorph/queen/caster = owner
	for(var/mob/living/carbon/xenomorph/leader in caster.hive?.xeno_leader_list)
		if(leader.stat == DEAD || leader.banished || leader.z != target.z)
			continue
		if(target in view(leader.client ? leader.client.view : world.view, leader))
			return TRUE
	for(var/obj/effect/alien/resin/brood_aegis/node as anything in caster.hive?.brood_aegis_nodes)
		if(QDELETED(node) || node.z != target.z)
			continue
		if(target in view(world.view, node))
			return TRUE
	return FALSE

/datum/action/xeno_action/activable/queen_weed_ability/reclamation_pulse/collect_turfs(turf/center, direction, turf/endpoint)
	var/mob/living/carbon/xenomorph/queen/caster = owner
	var/hive_weeds = center.weeds?.hivenumber == caster.hivenumber && center.weeds?.weed_strength >= WEED_LEVEL_HIVE
	var/radius = hive_weeds ? hive_patch_radius : patch_radius
	var/list/tiles = list()
	for(var/turf/tile in view(radius, center))
		if(!tile.density)
			tiles += tile
	return tiles

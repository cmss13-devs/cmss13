/obj/effect/overlay
	name = "overlay"
	unacidable = TRUE
	var/i_attached //Added for possible image attachments to objects. For hallucinations and the like.

#define BUSY_RING_STEPS 20

/obj/effect/overlay/busy_ring
	icon = 'icons/mob/do_afters.dmi'
	icon_state = "busy_generic"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = FLY_LAYER
	plane = ABOVE_GAME_PLANE

/obj/effect/overlay/busy_ring/Initialize(mapload, image/indicator, duration, datum/maintained_by)
	. = ..()
	if(!indicator)
		return INITIALIZE_HINT_QDEL

	pixel_y = indicator.pixel_y
	if(maintained_by)
		icon = indicator.icon
		icon_state = indicator.icon_state
		RegisterSignal(maintained_by, COMSIG_PARENT_QDELETING, PROC_REF(end_maintenance))
		return .

	var/static/list/animated_rings = list()
	if(!animated_rings[indicator.icon_state])
		animated_rings[indicator.icon_state] = mutable_appearance(indicator.icon, indicator.icon_state)
	underlays += animated_rings[indicator.icon_state]

	var/static/icon/cover
	if(!cover)
		cover = build_progress_cover()
	icon = cover
	icon_state = "0"

	var/step_time = duration / BUSY_RING_STEPS
	animate(src, time = step_time * 0.5)
	for(var/step in 1 to BUSY_RING_STEPS)
		animate(icon_state = "[step]", time = 0)
		animate(time = step == BUSY_RING_STEPS ? step_time * 0.5 : step_time)

/obj/effect/overlay/busy_ring/proc/end_maintenance()
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/overlay/busy_ring/proc/build_progress_cover()
	// Fills clockwise
	var/list/pixel_columns = list(17, 18, 19, 20, 20, 20, 20, 19, 18, 17, 16, 15, 14, 13, 13, 13, 13, 14, 15, 16)
	var/list/pixel_rows = list(22, 22, 21, 20, 19, 18, 17, 16, 15, 15, 15, 15, 16, 17, 18, 19, 20, 21, 22, 22)
	var/icon/frame = icon('icons/effects/effects.dmi', "nothing")
	for(var/index in 1 to BUSY_RING_STEPS)
		frame.DrawBox("#48485c", pixel_columns[index], pixel_rows[index])

	var/icon/progress = icon()
	progress.Insert(frame, icon_state = "0")
	for(var/index in 1 to BUSY_RING_STEPS)
		frame.DrawBox(null, pixel_columns[index], pixel_rows[index])
		progress.Insert(frame, icon_state = "[index]")
	return progress

#undef BUSY_RING_STEPS

/obj/effect/overlay/palmtree_r
	name = "Palm tree"
	icon = 'icons/turf/beach2.dmi'
	icon_state = "palm1"
	density = TRUE
	layer = ABOVE_MOB_LAYER
	anchored = TRUE

/obj/effect/overlay/palmtree_l
	name = "Palm tree"
	icon = 'icons/turf/beach2.dmi'
	icon_state = "palm2"
	density = TRUE
	layer = ABOVE_MOB_LAYER
	anchored = TRUE

/obj/effect/overlay/coconut
	name = "Coconuts"
	icon = 'icons/turf/floors/beach.dmi'
	icon_state = "coconuts"

/obj/effect/overlay/danger
	name = "Danger"
	icon = 'icons/obj/items/weapons/grenade.dmi'
	icon_state = "danger"
	layer = ABOVE_FLY_LAYER

	appearance_flags = RESET_COLOR|KEEP_APART

/obj/effect/overlay/temp
	anchored = TRUE
	layer = ABOVE_FLY_LAYER //above mobs
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT //can't click to examine it
	var/effect_duration = 10 //in deciseconds

	var/start_on_spawn = TRUE

/obj/effect/overlay/temp/New()
	..()
	flick(icon_state, src)
	if(start_on_spawn)
		QDEL_IN(src, effect_duration)

/obj/effect/overlay/temp/smoke_plume
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke_plume"
	layer = BELOW_MOB_LAYER
	effect_duration = 0.7 SECONDS

/proc/scatter_smoke_plumes(list/affected_area)
	var/list/candidate_tiles = list()
	for(var/turf/tile in affected_area)
		candidate_tiles += tile
	var/plume_count = min(rand(5, 8), length(candidate_tiles))
	for(var/index in 1 to plume_count)
		new /obj/effect/overlay/temp/smoke_plume(pick_n_take(candidate_tiles))

/obj/effect/overlay/temp/xeno_dash_smoke
	icon = 'icons/mob/xenos/overlay_effects48x48.dmi'
	icon_state = "smoke_dash"
	layer = BELOW_MOB_LAYER
	pixel_x = -8
	pixel_y = -8
	effect_duration = 0.6 SECONDS

/obj/effect/overlay/temp/xeno_dash_smoke/large
	icon = 'icons/mob/xenos/overlay_effects64x64.dmi'
	pixel_x = -16
	pixel_y = -16
	effect_duration = 0.8 SECONDS

/obj/effect/overlay/temp/point
	name = "arrow"
	desc = "It's an arrow hanging in mid-air. There may be a wizard about."
	icon = 'icons/mob/hud/screen1.dmi'
	icon_state = "arrow"
	anchored = TRUE
	effect_duration = 2.5 SECONDS
	var/glide_time = 0.5 SECONDS

	start_on_spawn = FALSE

// firemission shadow overlay appears over open/glass roofs only
/proc/show_cas_exit_shadow(turf/start, direction, mission_length, duration, obj/docking_port/mobile/marine_dropship/dropship)
	if(!start || !is_ground_level(start.z) || !(direction in GLOB.cardinals) || !dropship || dropship.cas_shadow_alpha <= 0)
		return
	var/icon/silhouette = dropship.get_cas_shadow_icon(direction)
	if(!silhouette)
		return

	var/dx = (direction == EAST) - (direction == WEST)
	var/dy = (direction == NORTH) - (direction == SOUTH)
	// clear the entire silhouette before entering/leaving the strike corridor.
	var/flight_length = dx ? silhouette.Width() : silhouette.Height()
	var/flight_margin = CEILING(flight_length / world.icon_size / 2, 1) + 1
	var/start_x = start.x - dx * flight_margin
	var/start_y = start.y - dy * flight_margin
	var/end_x = start.x + dx * (mission_length + flight_margin)
	var/end_y = start.y + dy * (mission_length + flight_margin)
	var/radius_x = CEILING(silhouette.Width() / world.icon_size / 2, 1)
	var/radius_y = CEILING(silhouette.Height() / world.icon_size / 2, 1)
	var/turf/lower = locate(clamp(min(start_x, end_x) - radius_x, 1, world.maxx), clamp(min(start_y, end_y) - radius_y, 1, world.maxy), start.z)
	var/turf/upper = locate(clamp(max(start_x, end_x) + radius_x, 1, world.maxx), clamp(max(start_y, end_y) + radius_y, 1, world.maxy), start.z)
	var/canvas_width = (upper.x - lower.x + 1) * world.icon_size
	var/canvas_height = (upper.y - lower.y + 1) * world.icon_size
	var/icon/canvas = icon(silhouette)
	canvas.Crop(1, 1, canvas_width, canvas_height)
	canvas.DrawBox("#00000000", 1, 1, canvas_width, canvas_height)
	var/icon/roof_mask = icon(canvas)
	var/has_exposed_ground = FALSE
	for(var/turf/ground as anything in block(lower, upper))
		var/area/ground_area = get_area(ground)
		if(ground_area.ceiling != CEILING_NONE && ground_area.ceiling != CEILING_GLASS)
			continue
		var/mask_x = (ground.x - lower.x) * world.icon_size + 1
		var/mask_y = (ground.y - lower.y) * world.icon_size + 1
		roof_mask.DrawBox(COLOR_WHITE, mask_x, mask_y, mask_x + world.icon_size - 1, mask_y + world.icon_size - 1)
		has_exposed_ground = TRUE
	if(!has_exposed_ground)
		return

	// layer filters use offsets from the canvas center
	var/center_x = lower.x + (upper.x - lower.x) / 2
	var/center_y = lower.y + (upper.y - lower.y) / 2
	return new /obj/effect/overlay/temp/cas_exit_shadow(lower, canvas, silhouette, roof_mask, (start_x - center_x) * world.icon_size, (start_y - center_y) * world.icon_size, (end_x - center_x) * world.icon_size, (end_y - center_y) * world.icon_size, duration, dropship.cas_shadow_alpha)

/obj/effect/overlay/temp/cas_exit_shadow
	name = "dropship shadow"
	layer = ABOVE_BLOOD_LAYER
	start_on_spawn = FALSE

/obj/effect/overlay/temp/cas_exit_shadow/Initialize(mapload, icon/canvas, icon/silhouette, icon/roof_mask, start_x, start_y, end_x, end_y, duration, peak_alpha)
	. = ..()
	if(!canvas || !silhouette || !roof_mask || duration <= 0)
		return INITIALIZE_HINT_QDEL
	effect_duration = duration
	alpha = clamp(peak_alpha, 0, 255)
	icon = canvas
	bound_width = canvas.Width()
	bound_height = canvas.Height()
	add_filter("aircraft", 1, layering_filter(icon = silhouette, x = start_x, y = start_y, color = "#00000000", transform = matrix()))
	add_filter("roof", 2, alpha_mask_filter(icon = roof_mask))
	var/aircraft = get_filter("aircraft")
	animate(aircraft, x = start_x + (end_x - start_x) * CAS_SHADOW_FADE_IN, y = start_y + (end_y - start_y) * CAS_SHADOW_FADE_IN, color = COLOR_BLACK, time = duration * CAS_SHADOW_FADE_IN, easing = LINEAR_EASING)
	animate(x = start_x + (end_x - start_x) * CAS_SHADOW_CLIMB_START, y = start_y + (end_y - start_y) * CAS_SHADOW_CLIMB_START, time = duration * (CAS_SHADOW_CLIMB_START - CAS_SHADOW_FADE_IN), easing = LINEAR_EASING)
	animate(x = end_x, y = end_y, transform = matrix().Scale(CAS_SHADOW_FINAL_SCALE), color = "#00000000", time = duration * (1 - CAS_SHADOW_CLIMB_START), easing = LINEAR_EASING)
	QDEL_IN(src, effect_duration)

/obj/effect/overlay/temp/point/Initialize(mapload, mob/M, atom/actual_pointed_atom)
	. = ..()

	if(!M)
		return INITIALIZE_HINT_QDEL

	var/turf/T1 = loc
	var/turf/T2 = M.loc

	if(T2.x && T2.y)
		var/dist_x = (T2.x - T1.x)
		var/dist_y = (T2.y - T1.y)

		pixel_x = dist_x * 32
		pixel_y = dist_y * 32

		var/offset_x = actual_pointed_atom ? get_pixel_position_x(actual_pointed_atom, relative = TRUE) : 0
		var/offset_y = actual_pointed_atom ? get_pixel_position_y(actual_pointed_atom, relative = TRUE) : 0

		animate(src, pixel_x = offset_x, pixel_y = offset_y, time = glide_time, easing = QUAD_EASING)

	QDEL_IN(src, effect_duration + glide_time)

/obj/effect/overlay/temp/point/big
	icon_state = "big_arrow"
	effect_duration = 4 SECONDS
	var/image/hive_outline
	var/list/outline_viewers

/obj/effect/overlay/temp/point/big/Initialize(mapload, mob/owner, atom/actual_pointed_atom)
	. = ..()
	if(isxeno(owner))
		setup_hive_point(owner, actual_pointed_atom)

/obj/effect/overlay/temp/point/big/proc/setup_hive_point(mob/living/carbon/xenomorph/pointer, atom/target)
	if(!pointer.hive || !pointer.check_improved_pointing())
		return

	icon_state = "big_arrow_grey"
	color = pointer.hive.color || "#a800a8"

	if(isxeno(target))
		hive_outline = image(target.icon, target, target.icon_state, BELOW_MOB_LAYER)
		addtimer(CALLBACK(src, PROC_REF(sync_xeno_outline)), 0.2 SECONDS, TIMER_LOOP | TIMER_DELETE_ME)
	else if(ishuman(target))
		var/mob/living/carbon/human/marine = target
		if(marine.faction != FACTION_MARINE)
			return

		hive_outline = image(loc = marine, layer = BELOW_MOB_LAYER)
		for(var/standing_overlay in marine.overlays_standing)
			if(standing_overlay)
				hive_outline.overlays += standing_overlay
		RegisterSignal(marine, COMSIG_HUMAN_OVERLAY_APPLIED, PROC_REF(add_outline_overlay))
		RegisterSignal(marine, COMSIG_HUMAN_OVERLAY_REMOVED, PROC_REF(remove_outline_overlay))
	else
		return

	hive_outline.appearance_flags = KEEP_APART | KEEP_TOGETHER
	hive_outline.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	hive_outline.filters += filter(type = "outline", size = 1, color = color)

	outline_viewers = list()
	for(var/mob/living/carbon/xenomorph/viewer as anything in pointer.hive.totalXenos)
		if(!viewer.client)
			continue
		viewer.client.images += hive_outline
		outline_viewers += viewer
		RegisterSignal(viewer, list(COMSIG_MOB_LOGOUT, COMSIG_XENO_SET_HIVE), PROC_REF(remove_hive_outline))

/obj/effect/overlay/temp/point/big/proc/sync_xeno_outline()
	var/mob/living/carbon/xenomorph/target = hive_outline.loc
	if(QDELETED(target))
		return
	if(hive_outline.icon != target.icon)
		hive_outline.icon = target.icon
	if(hive_outline.icon_state != target.icon_state)
		hive_outline.icon_state = target.icon_state

/obj/effect/overlay/temp/point/big/proc/add_outline_overlay(mob/living/carbon/human/source, cache_index, images)
	SIGNAL_HANDLER
	hive_outline.overlays += images

/obj/effect/overlay/temp/point/big/proc/remove_outline_overlay(mob/living/carbon/human/source, cache_index, images)
	SIGNAL_HANDLER
	hive_outline.overlays -= images

/obj/effect/overlay/temp/point/big/proc/remove_hive_outline(mob/living/carbon/xenomorph/viewer)
	SIGNAL_HANDLER
	UnregisterSignal(viewer, list(COMSIG_MOB_LOGOUT, COMSIG_XENO_SET_HIVE))
	outline_viewers -= viewer
	if(viewer.client)
		viewer.client.images -= hive_outline

/obj/effect/overlay/temp/point/big/Destroy()
	for(var/mob/living/carbon/xenomorph/viewer as anything in outline_viewers)
		remove_hive_outline(viewer)
	outline_viewers = null
	hive_outline = null
	return ..()

/obj/effect/overlay/temp/point/big/squad
	icon_state = "big_arrow_grey"

/obj/effect/overlay/temp/point/big/squad/Initialize(mapload, mob/owner, atom/actual_pointed_atom, squad_color)
	. = ..()
	color = squad_color

/obj/effect/overlay/temp/point/big/observer
	icon_state = "big_arrow_grey"
	color = "#1c00f6"
	invisibility = INVISIBILITY_OBSERVER
	plane = GHOST_PLANE

/obj/effect/overlay/temp/point/big/queen
	icon_state = "big_arrow_grey"
	invisibility = INVISIBILITY_MAXIMUM

	var/list/client/clients
	var/image/self_icon

/obj/effect/overlay/temp/point/big/queen/proc/show_to_client(client/C)
	if(!C)
		return

	C.images |= self_icon
	clients |= C


/obj/effect/overlay/temp/point/big/queen/Initialize(mapload, mob/owner)
	. = ..()

	if(!owner)
		return INITIALIZE_HINT_QDEL

	self_icon = image(icon, src, icon_state = icon_state)
	LAZYINITLIST(clients)

	show_to_client(owner.client)

	for(var/i in GLOB.observer_list)
		var/mob/M = i
		show_to_client(M.client)

	for(var/i in GLOB.living_xeno_list)
		var/mob/M = i
		show_to_client(M.client)

/obj/effect/overlay/temp/point/big/queen/Destroy()
	for(var/i in clients)
		var/client/C = i
		if(!C)
			continue

		C.images -= self_icon
		LAZYREMOVE(clients, C)

	clients = null
	self_icon = null

	return ..()

//Special laser for coordinates, not for CAS
/obj/effect/overlay/temp/laser_coordinate
	name = "laser"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_ICON
	light_range = 2
	icon = 'icons/obj/items/weapons/projectiles.dmi'
	icon_state = "laser_target_coordinate"
	effect_duration = 600
	var/obj/item/device/binoculars/range/designator/source_binoc

/obj/effect/overlay/temp/laser_coordinate/Initialize(mapload, squad_name, mob/living/user)
	. = ..()
	if(user)
		show_busy_indicator(user, BUSY_ICON_GENERIC, maintained_by = src)

/obj/effect/overlay/temp/laser_coordinate/Destroy()
	if(source_binoc)
		source_binoc.laser_cooldown = world.time + source_binoc.cooldown_duration
		source_binoc.coord = null
		source_binoc = null
	. = ..()

/obj/effect/overlay/temp/laser_target
	name = "laser"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_ICON
	light_range = 2
	icon = 'icons/obj/items/weapons/projectiles.dmi'
	icon_state = "laser_target2"
	effect_duration = 600
	var/target_id
	var/obj/item/device/binoculars/range/designator/source_binoc
	var/datum/cas_signal/signal
	var/mob/living/carbon/human/user

/obj/effect/overlay/temp/laser_target/New(loc, squad_name, _user, tracking_id)
	..()
	user = _user
	if(user)
		show_busy_indicator(user, BUSY_ICON_GENERIC, maintained_by = src)
	if(squad_name)
		name = "[squad_name] laser"
	if(user && user.faction && GLOB.cas_groups[user.faction])
		signal = new(src)
		signal.name = name
		signal.target_id = tracking_id
		signal.linked_cam = new(loc, name)
		GLOB.cas_groups[user.faction].add_signal(signal)


/obj/effect/overlay/temp/laser_target/Destroy()
	if(signal)
		GLOB.cas_groups[user.faction].remove_signal(signal)
		if(signal.linked_cam)
			qdel(signal.linked_cam)
			signal.linked_cam = null
		qdel(signal)
		signal = null
	if(source_binoc)
		source_binoc.laser_cooldown = world.time + source_binoc.cooldown_duration
		source_binoc.laser = null
		source_binoc = null

	. = ..()

/obj/effect/overlay/temp/laser_target/ex_act(severity) //immune to explosions
	return

/obj/effect/overlay/temp/laser_target/get_examine_text(mob/user)
	. = ..()
	if(ishuman(user))
		. += SPAN_DANGER("It's a laser to designate artillery targets, get away from it!")


//used to show where dropship ordnance will impact.
/obj/effect/overlay/temp/blinking_laser
	name = "blinking laser"
	anchored = TRUE
	light_range = 2
	effect_duration = 10
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	icon = 'icons/obj/items/weapons/projectiles.dmi'
	icon_state = "laser_target3"

//animation of the OB shell actually hitting the ground
/obj/effect/overlay/temp/ob_impact
	name = "ob impact animation"
	effect_duration = 12
	var/size_mod = 1

/obj/effect/overlay/temp/ob_impact/Initialize(mapload, atom/owner, size)
	. = ..()
	if(!owner)
		log_debug("Created a [type] without `owner`")
		return INITIALIZE_HINT_QDEL
	size_mod = size
	appearance = owner.appearance
	var/matrix/shell_transform = matrix().Turn(-90)
	shell_transform *= size_mod
	apply_transform(shell_transform)
	add_filter("motionblur", 1, motion_blur_filter(x = 5, y = 0)) //either im stupid and dont know what its supposed to look like or it needs to be x because it got rotated
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_y = 6000
	animate(src, pixel_y = -100, time = 1 SECONDS)
	animate(icon_state = null, icon = null, time = 0.2 SECONDS) // to vanish it immediately

//same as above but for mortar shells
/obj/effect/overlay/temp/mortar_impact
	name = "mortar impact animation"
	effect_duration = 22

/obj/effect/overlay/temp/mortar_impact/Initialize(mapload, atom/owner)
	. = ..()
	if(!owner)
		log_debug("Created a [type] without `owner`")
		return INITIALIZE_HINT_QDEL
	appearance = owner.appearance
	apply_transform(matrix().Turn(-180))
	add_filter("motionblur", 1, motion_blur_filter(x = 0, y = 1))
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_y = 3000
	animate(src, pixel_y = -50, time = 2 SECONDS)
	animate(icon_state = null, icon = null, time = 0.2 SECONDS)

/// Falling projectile animation for CAS missiles.
/obj/effect/overlay/temp/cas_rocket_impact
	name = "cas rocket impact animation"
	effect_duration = 1.8 SECONDS
	light_system = MOVABLE_LIGHT
	light_range = 1.5
	light_power = 0.5
	light_color = LIGHT_COLOR_FIRE
	light_on = TRUE
	var/size_multiplier = 1.2

/obj/effect/overlay/temp/cas_rocket_impact/Initialize(mapload, atom/owner, rocket_size = 1.2)
	. = ..()
	if(!owner)
		log_debug("Created a [type] without `owner`")
		return INITIALIZE_HINT_QDEL
	size_multiplier = rocket_size
	icon = owner.icon
	icon_state = "[initial(owner.icon_state)]_proj"
	var/matrix/rocket_transform = matrix().Turn(90)
	rocket_transform *= size_multiplier
	apply_transform(rocket_transform)
	var/datum/component/overlay_lighting/projectile_light = GetComponent(/datum/component/overlay_lighting)
	projectile_light.set_pixel_offset(16, 16)
	add_filter("motionblur", 1, motion_blur_filter(x = 2, y = 0))
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_x = -16
	pixel_y = 4000
	animate(src, pixel_y = 0, time = 1 SECONDS)
	animate(icon_state = null, icon = null, time = 0.2 SECONDS)

/// Falling projectile animation for CAS minirockets.
/obj/effect/overlay/temp/cas_minirocket_impact
	name = "cas minirocket impact animation"
	effect_duration = 1.5 SECONDS
	light_system = MOVABLE_LIGHT
	light_range = 1
	light_power = 0.5
	light_color = LIGHT_COLOR_FIRE
	light_on = TRUE

/obj/effect/overlay/temp/cas_minirocket_impact/Initialize(mapload, atom/owner)
	. = ..()
	if(!owner)
		log_debug("Created a [type] without `owner`")
		return INITIALIZE_HINT_QDEL
	icon = owner.icon
	icon_state = "[initial(owner.icon_state)]_proj"
	var/matrix/minirocket_transform = matrix().Turn(90)
	minirocket_transform *= 0.8
	apply_transform(minirocket_transform)
	add_filter("motionblur", 1, motion_blur_filter(x = 1, y = 0))
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_y = 4000
	animate(src, pixel_y = 0, time = 0.8 SECONDS)
	animate(icon_state = null, icon = null, time = 0.2 SECONDS)

/// Falling projectile animation for GAU rounds.
/obj/effect/overlay/temp/cas_cannon_impact
	name = "cas cannon impact animation"
	effect_duration = 1.2 SECONDS

/obj/effect/overlay/temp/cas_cannon_impact/Initialize(mapload, atom/owner)
	. = ..()
	if(!owner)
		log_debug("Created a [type] without `owner`")
		return INITIALIZE_HINT_QDEL
	icon = owner.icon
	icon_state = "[initial(owner.icon_state)]_proj"
	var/matrix/cannon_transform = matrix().Turn(-180)
	cannon_transform *= 1.2
	apply_transform(cannon_transform)
	add_filter("motionblur", 1, motion_blur_filter(x = 0, y = 1))
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_y = 4000
	animate(src, pixel_y = 0, time = 0.8 SECONDS)
	animate(icon_state = null, icon = null, time = 0.2 SECONDS)

/// Falling projectile animation for Laser Battery
/obj/effect/overlay/temp/cas_laser_impact
	name = "cas laser impact animation"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	effect_duration = 0.3 SECONDS
	light_system = MOVABLE_LIGHT
	light_range = 1.5
	light_power = 0.5
	light_color = LIGHT_COLOR_FIRE
	light_on = TRUE

/obj/effect/overlay/temp/cas_laser_impact/Initialize(mapload)
	. = ..()
	var/segment_scale = 2
	var/turf/beam_turf = get_turf(src)
	for(var/segment in 1 to (12 / segment_scale))
		if(!beam_turf)
			break
		new /obj/effect/overlay/temp/cas_laser_beam_segment(beam_turf, segment_scale)
		beam_turf = locate(beam_turf.x, beam_turf.y + segment_scale, beam_turf.z)

/// Keeps the beam unbroken across mltiple tiles
/obj/effect/overlay/temp/cas_laser_beam_segment
	name = "cas laser beam"
	icon = 'icons/effects/beam.dmi'
	icon_state = "solar_beam"
	effect_duration = 0.3 SECONDS

/obj/effect/overlay/temp/cas_laser_beam_segment/Initialize(mapload, segment_scale = 1)
	. = ..()
	apply_transform(matrix().Scale(segment_scale, segment_scale))
	pixel_y = world.icon_size * segment_scale * 0.5
	animate(src, alpha = 255, time = 0.1 SECONDS)
	animate(alpha = 0, time = 0.2 SECONDS)

/// Falling projectile animation for cluster bombs.
/obj/effect/overlay/temp/cas_cluster_impact
	name = "cas cluster impact animation"
	effect_duration = 1.8 SECONDS
	var/size_multiplier = 1.5

/obj/effect/overlay/temp/cas_cluster_impact/Initialize(mapload, atom/owner, bomb_size = 1.3)
	. = ..()
	if(!owner)
		log_debug("Created a [type] without `owner`")
		return INITIALIZE_HINT_QDEL
	size_multiplier = bomb_size
	icon = owner.icon
	icon_state = "[initial(owner.icon_state)]_mini"
	var/matrix/bomb_transform = matrix()
	bomb_transform *= size_multiplier
	apply_transform(bomb_transform)
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_x = -16
	pixel_y = 2000
	animate(src, pixel_y = 0, time = 1 SECONDS)
	animate(icon_state = null, icon = null, time = 0.2 SECONDS)

/obj/effect/overlay/temp/emp_sparks
	icon = 'icons/effects/effects.dmi'
	icon_state = "empdisable"
	name = "emp sparks"
	effect_duration = 10
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/overlay/temp/emp_sparks/New(loc)
	setDir(pick(GLOB.cardinals))
	..()

/obj/effect/overlay/temp/emp_pulse
	name = "emp pulse"
	icon = 'icons/effects/effects.dmi'
	icon_state = "emppulse"
	effect_duration = 20

/obj/effect/overlay/temp/elec_arc
	icon = 'icons/effects/effects.dmi'
	icon_state = "electricity"
	name = "electric arc"
	effect_duration = 3 SECONDS
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

//gib animation

/obj/effect/overlay/temp/gib_animation
	icon = 'icons/mob/mob.dmi'
	effect_duration = 14

/obj/effect/overlay/temp/gib_animation/New(Loc, mob/source_mob, gib_icon)
	if(!source_mob)
		return

	pixel_x = source_mob.pixel_x
	pixel_y = source_mob.pixel_y
	icon_state = gib_icon
	..()

/obj/effect/overlay/temp/gib_animation/ex_act(severity)
	return


/obj/effect/overlay/temp/gib_animation/animal
	icon = 'icons/mob/animal.dmi'
	effect_duration = 12


/obj/effect/overlay/temp/gib_animation/xeno
	icon = 'icons/mob/xenos/effects.dmi'
	effect_duration = 10

/obj/effect/overlay/temp/gib_animation/xeno/Initialize(mapload, mob/source_mob, gib_icon, new_icon)
	. = ..()
	if(new_icon)
		icon = new_icon

//dust animation

/obj/effect/overlay/temp/dust_animation
	icon = 'icons/mob/mob.dmi'
	effect_duration = 12

/obj/effect/overlay/temp/dust_animation/New(Loc, mob/source_mob, gib_icon)
	if(!source_mob)
		return

	pixel_x = source_mob.pixel_x
	pixel_y = source_mob.pixel_y
	icon_state = gib_icon
	..()

//acid pool splash animation

/obj/effect/overlay/temp/acid_pool_splash
	name = "acid splash"
	icon = 'icons/mob/xenos/effects.dmi'
	icon_state = "pool_splash"
	effect_duration = 10 SECONDS

/obj/effect/overlay/temp/dropship_reticle
	name = "Targeting Reticle"
	desc = "A targeting reticle for a dropship's HUD."
	icon = 'icons/mob/hud/dropship_hud.dmi'
	icon_state = "direct_fire_reticle"
	anchored = TRUE
	layer = ABOVE_LIGHTING_LAYER
	plane = ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = 0
	effect_duration = 1 MINUTES

	var/image/reticle_image = null
	var/shuttle_tag = null

/obj/effect/overlay/temp/dropship_reticle/Initialize(mapload, ...)
	. = ..()
	if(!isturf(loc))
		return INITIALIZE_HINT_QDEL
	GLOB.dropship_reticles += src

/obj/effect/overlay/temp/dropship_reticle/Destroy()
	remove_from_all_clients()
	GLOB.dropship_reticles -= src
	return ..()

/obj/effect/overlay/temp/dropship_reticle/proc/update_visibility_for_mob(mob/mob_user)
	var/datum/mob_hud/dropship/dropship_hud = GLOB.huds[MOB_HUD_DROPSHIP]
	if(dropship_hud?.can_see_reticles(mob_user))
		if(mob_user.client)
			mob_user.client.images += src.get_reticle_image()
	else
		if(mob_user.client)
			mob_user.client.images -= src.get_reticle_image()

/obj/effect/overlay/temp/dropship_reticle/proc/get_reticle_image()
	if(!reticle_image)
		reticle_image = image(icon, loc, icon_state, layer)
		reticle_image.plane = ABOVE_LIGHTING_PLANE
		reticle_image.alpha = 255
	return reticle_image

/obj/effect/overlay/temp/dropship_reticle/proc/update_target(x, y, z)
	var/turf/new_loc = locate(x, y, z)
	if(!new_loc)
		return
	forceMove(new_loc)
	reticle_image = null

/obj/effect/overlay/temp/dropship_reticle/proc/remove_from_all_clients()
	var/datum/mob_hud/dropship/dropship_hud = GLOB.huds[MOB_HUD_DROPSHIP]
	if(dropship_hud)
		for(var/mob/mob_user as anything in dropship_hud.hudusers)
			if(mob_user.client)
				if(reticle_image)
					mob_user.client.images -= reticle_image
	for(var/mob/living/carbon/human/mob_user as anything in GLOB.alive_human_list)
		if(mob_user.client && reticle_image)
			mob_user.client.images -= reticle_image

/obj/effect/overlay/temp/dropship_reticle/direct
	name = "Impact Reticle"
	desc = "The projected suborbital impact zone for a dropship's HUD."
	icon = 'icons/mob/hud/dropship_hud.dmi'
	icon_state = "impact_reticle"

/// Keep the shared HUD image in sync as a guided missile tracks or loses its target.
/obj/effect/overlay/temp/dropship_reticle/direct/proc/update_guidance(turf/impact, locked_on)
	if(loc != impact)
		forceMove(impact)
	icon_state = locked_on ? "lock_on_reticle" : "impact_reticle"
	if(reticle_image)
		reticle_image.loc = impact
		reticle_image.icon_state = icon_state

/obj/effect/overlay/temp/dropship_reticle/direct/proc/spawn_reticle(x, y, z)
	return new /obj/effect/overlay/temp/dropship_reticle/direct(locate(x, y, z))

/obj/effect/overlay/temp/dropship_reticle/firemission
	name = "Firemission Reticle"
	desc = "The projected firemission target zone for a dropship's HUD."
	icon = 'icons/mob/hud/dropship_hud.dmi'
	icon_state = "firemission_reticle"

/obj/effect/overlay/temp/dropship_reticle/firemission/proc/spawn_reticle(x, y, z)
	return new /obj/effect/overlay/temp/dropship_reticle/firemission(locate(x, y, z))

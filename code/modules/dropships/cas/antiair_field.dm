// Ground coverage, weather and HUD markers. Weapon effects live in dropship_antiair.dm.
GLOBAL_LIST_EMPTY(antiair_fields_by_z)
/// Each field appears once here, even when indexed on several levels.
GLOBAL_LIST_EMPTY(antiair_fields)

/// One public weather effect per field, shared by all tiles in the footprint.
/obj/effect/weather_vfx_holder/skyspit
	icon_state = "skyspit_antiair"
	vis_flags = NONE
	blocks_emissive = EMISSIVE_BLOCK_NONE

/obj/effect/weather_vfx_holder/skyspit/chaff
	icon_state = "skyspit_chaff"

/// Each field tracks its current footprint and expires independently.
/datum/antiair_field
	var/list/centers_by_z
	var/radius = 0
	var/duration
	var/effects = NONE
	var/damage_type
	/// Higher priorities win overlapping areas.
	var/damage_priority = 0
	var/list/footprint
	var/passenger_warning = "The ship jolts violently!"

/datum/antiair_field/New(turf/origin)
	. = ..()
	centers_by_z = get_centers_by_z(origin)
	footprint = build_footprint()
	GLOB.antiair_fields += src
	for(var/level in centers_by_z)
		LAZYADD(GLOB.antiair_fields_by_z[level], src)
	update_pilot_markers(footprint, 1)
	if(effects & ANTIAIR_EXTINGUISH_FLARES)
		for(var/turf/tile as anything in footprint)
			SEND_SIGNAL(tile, COMSIG_TURF_EXTINGUISH_SKY_FLARES)
	if(duration)
		QDEL_IN(src, duration)

/datum/antiair_field/Destroy()
	GLOB.antiair_fields -= src
	for(var/level in centers_by_z)
		var/list/fields = GLOB.antiair_fields_by_z[level]
		fields -= src
		if(!length(fields))
			GLOB.antiair_fields_by_z -= level
	update_pilot_markers(footprint, -1)
	footprint = null
	centers_by_z = null
	return ..()

/datum/antiair_field/proc/get_centers_by_z(turf/origin)
	return list("[origin.z]" = origin)

/datum/antiair_field/proc/build_footprint()
	var/list/tiles = list()
	for(var/level in centers_by_z)
		var/turf/center = centers_by_z[level]
		tiles += RANGE_TURFS(radius, center)
	return tiles

/datum/antiair_field/proc/update_pilot_markers(list/tiles, delta)
	if(!(effects & (ANTIAIR_DAMAGE_WEAPONS|ANTIAIR_INTERFERENCE)))
		return
	var/datum/mob_hud/dropship/pilot_hud = GLOB.huds[MOB_HUD_DROPSHIP]
	if(delta < 0 && !touches_other_field())
		pilot_hud.remove_isolated_antiair_field(tiles)
		return
	pilot_hud.update_antiair_coverage(tiles, effects, delta)

/// Include the neighboring ring because a field just outside the footprint can share a HUD border.
/datum/antiair_field/proc/touches_other_field()
	for(var/level in centers_by_z)
		var/turf/center = centers_by_z[level]
		for(var/datum/antiair_field/other as anything in GLOB.antiair_fields_by_z[level])
			if(other != src && get_dist(center, other.centers_by_z[level]) <= radius + other.radius + 1)
				return TRUE
	return FALSE

/datum/antiair_field/proc/covers_turf(turf/tile)
	if(!tile)
		return FALSE
	var/turf/center = centers_by_z["[tile.z]"]
	return center && get_dist(tile, center) <= radius

/turf/proc/get_antiair_effects()
	var/effects = NONE
	for(var/datum/antiair_field/field as anything in GLOB.antiair_fields_by_z["[z]"])
		if(field.covers_turf(src))
			effects |= field.effects
	return effects

/turf/proc/blocks_direct_fire()
	return !!(get_antiair_effects() & ANTIAIR_BLOCK_DIRECT_FIRE)

/turf/proc/get_antiair_field(effect)
	var/datum/antiair_field/selected
	for(var/datum/antiair_field/field as anything in GLOB.antiair_fields_by_z["[z]"])
		if(!(field.effects & effect) || !field.covers_turf(src))
			continue
		if(!selected || field.damage_priority > selected.damage_priority)
			selected = field
	return selected

/datum/antiair_field/proc/add_ceiling_descriptions(list/descriptions)
	return

/datum/antiair_field/xeno
	var/hivenumber
	var/outline_color = COLOR_LIME
	var/weather_type = /obj/effect/weather_vfx_holder/skyspit
	var/obj/effect/weather_vfx_holder/skyspit/weather
	var/list/xeno_markers
	passenger_warning = "The ship jolts violently as it veers away from the acid cloud!"

/// Acid Skyspit
/datum/antiair_field/xeno/acid
	radius = 4
	duration = 8 SECONDS
	effects = ANTIAIR_DAMAGE_WEAPONS | ANTIAIR_EXTINGUISH_FLARES
	damage_type = /datum/dropship_antiair_damage/corrosion
	damage_priority = CORROSION_REGULAR

/datum/antiair_field/xeno/acid/weak
	damage_type = /datum/dropship_antiair_damage/corrosion/weak
	damage_priority = CORROSION_WEAK

/datum/antiair_field/xeno/acid/strong
	damage_type = /datum/dropship_antiair_damage/corrosion/strong
	damage_priority = CORROSION_STRONG

/// Queen's Acid Skyspit is smaller and lasts shorter but fires faster
/datum/antiair_field/xeno/acid/queen
	radius = 3
	duration = 5 SECONDS

/// Neurotoxin Skyspit
/datum/antiair_field/xeno/chaff
	radius = 5
	duration = 15 SECONDS
	effects = ANTIAIR_INTERFERENCE | ANTIAIR_EXTINGUISH_FLARES
	outline_color = COLOR_ORANGE
	weather_type = /obj/effect/weather_vfx_holder/skyspit/chaff

/// Spore Pylon has the effects of both Corrosion and Chaff
/datum/antiair_field/xeno/spore_pylon
	radius = 1
	effects = ANTIAIR_DAMAGE_WEAPONS | ANTIAIR_INTERFERENCE
	damage_type = /datum/dropship_antiair_damage/corrosion
	damage_priority = CORROSION_REGULAR
	var/max_radius = 7
	var/growth_interval = 15 SECONDS
	var/growth_timer = TIMER_ID_NULL

/datum/antiair_field/xeno/spore_pylon/New(turf/origin, hive)
	. = ..()
	if(radius < max_radius)
		growth_timer = addtimer(CALLBACK(src, PROC_REF(grow)), growth_interval, TIMER_LOOP|TIMER_STOPPABLE|TIMER_DELETE_ME)

/// Spread the spores to higher z levels
/datum/antiair_field/xeno/spore_pylon/get_centers_by_z(turf/origin)
	var/list/centers = ..()
	if(!is_ground_level(origin.z))
		return centers
	for(var/direction in list(UP, DOWN))
		var/turf/current = origin
		while(TRUE)
			current = direction == UP ? SSmapping.get_turf_above(current) : SSmapping.get_turf_below(current)
			if(!current || !is_ground_level(current.z) || centers["[current.z]"])
				break
			centers["[current.z]"] = current
	return centers

/datum/antiair_field/xeno/spore_pylon/proc/grow()
	if(radius >= max_radius)
		return
	radius++
	var/list/perimeter = get_perimeter()
	var/list/new_tiles = list()
	for(var/turf/tile as anything in perimeter)
		if(get_dist(tile, centers_by_z["[tile.z]"]) == radius)
			new_tiles += tile
	footprint += new_tiles
	update_xeno_coverage(new_tiles, perimeter)
	update_pilot_markers(new_tiles, 1)
	if(radius == max_radius)
		deltimer(growth_timer)
		growth_timer = TIMER_ID_NULL

/datum/antiair_field/xeno/add_ceiling_descriptions(list/descriptions)
	if(effects & ANTIAIR_DAMAGE_WEAPONS)
		descriptions |= "A thick smog of acidic gas lingers above."
	if(effects & ANTIAIR_INTERFERENCE)
		descriptions |= "A cloud of neurotoxic chaff hangs in the sky."

/datum/antiair_field/xeno/New(turf/origin, hive)
	. = ..(origin)
	hivenumber = hive
	weather = new weather_type()
	update_xeno_coverage(footprint, get_perimeter())

/// Corners combine both exposed directions.
/datum/antiair_field/xeno/proc/get_perimeter()
	var/list/perimeter = list()
	for(var/level in centers_by_z)
		var/turf/center = centers_by_z[level]
		var/left = max(1, center.x - radius)
		var/right = min(world.maxx, center.x + radius)
		var/bottom = max(1, center.y - radius)
		var/top = min(world.maxy, center.y + radius)
		for(var/x in left to right)
			perimeter[locate(x, top, center.z)] |= NORTH
			perimeter[locate(x, bottom, center.z)] |= SOUTH
		for(var/y in bottom to top)
			perimeter[locate(left, y, center.z)] |= WEST
			perimeter[locate(right, y, center.z)] |= EAST
	return perimeter

/// Only new tiles need weather. The outline follows the full perimeter.
/datum/antiair_field/xeno/proc/update_xeno_coverage(list/new_tiles, list/perimeter)
	for(var/turf/tile as anything in new_tiles)
		tile.vis_contents += weather

	var/list/previous = xeno_markers
	xeno_markers = list()
	for(var/turf/tile as anything in perimeter)
		var/image/outline = image(/obj/effect/xenomorph/xeno_telegraph/perimeter::icon, tile, "[perimeter[tile]]", FLY_LAYER)
		outline.color = outline_color
		outline.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		xeno_markers += outline
	update_xeno_markers(previous)

/datum/antiair_field/xeno/Destroy()
	var/list/previous = xeno_markers
	xeno_markers = null
	update_xeno_markers(previous)
	QDEL_NULL(weather)
	return ..()

/datum/antiair_field/xeno/proc/update_xeno_markers(list/previous)
	var/list/updated = list()
	for(var/datum/mob_hud/xeno/hud in GLOB.huds)
		for(var/mob/viewer as anything in hud.hudusers)
			var/client/recipient = viewer.client
			if(!recipient || updated[recipient] || !can_see_xeno_markers(viewer))
				continue
			updated[recipient] = TRUE
			if(length(previous))
				recipient.images -= previous
			if(length(xeno_markers))
				recipient.images += xeno_markers

/image/antiair_marker
	var/list_index
	var/acid_count = 0
	var/chaff_count = 0
	var/acid_edges = NONE
	var/chaff_edges = NONE

/// Reconstruct a HUD from active fields
/datum/mob_hud/dropship/proc/rebuild_antiair_markers()
	LAZYINITLIST(antiair_by_turf)
	for(var/image/antiair_marker/marker as anything in antiair_markers)
		marker.acid_count = 0
		marker.chaff_count = 0
	var/list/added = list()
	for(var/datum/antiair_field/field as anything in GLOB.antiair_fields)
		adjust_antiair_counts(field.footprint, field.effects, 1, added)
	refresh_antiair_tiles(antiair_by_turf.Copy(), added)

/datum/mob_hud/dropship/proc/update_antiair_coverage(list/tiles, effects, delta)
	LAZYINITLIST(antiair_by_turf)
	var/list/changed = list()
	var/list/added = list()
	adjust_antiair_counts(tiles, effects, delta, added, changed)
	if(length(changed))
		refresh_antiair_tiles(changed, added)

/datum/mob_hud/dropship/proc/adjust_antiair_counts(list/tiles, effects, delta, list/added, list/changed)
	var/acid_delta = (effects & ANTIAIR_DAMAGE_WEAPONS) ? delta : 0
	var/chaff_delta = (effects & ANTIAIR_INTERFERENCE) ? delta : 0
	if(!acid_delta && !chaff_delta)
		return
	for(var/turf/tile as anything in tiles)
		var/image/antiair_marker/marker = antiair_by_turf[tile]
		if(!marker)
			marker = new('icons/mob/hud/dropship_hud.dmi', tile, "hazard_fill", ABOVE_LIGHTING_LAYER - 1)
			marker.plane = ABOVE_LIGHTING_PLANE
			marker.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			antiair_by_turf[tile] = marker
			marker.list_index = length(antiair_by_turf)
			added += marker
		var/had_acid = !!marker.acid_count
		var/had_chaff = !!marker.chaff_count
		marker.acid_count += acid_delta
		marker.chaff_count += chaff_delta
		if(!changed || (had_acid == !!marker.acid_count && had_chaff == !!marker.chaff_count))
			continue
		changed[tile] = TRUE
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(tile, direction)
			if(antiair_by_turf[neighbor])
				changed[neighbor] = TRUE

/datum/mob_hud/dropship/proc/refresh_antiair_tiles(list/changed, list/added)
	LAZYINITLIST(antiair_markers)
	antiair_markers += added
	var/list/removed = list()
	for(var/turf/tile as anything in changed)
		var/image/antiair_marker/marker = antiair_by_turf[tile]
		if(!marker.acid_count && !marker.chaff_count)
			remove_antiair_marker(marker)
			removed += marker
			continue
		marker.update_edges(antiair_by_turf)
	send_antiair_changes(added, removed)

/datum/mob_hud/dropship/proc/remove_isolated_antiair_field(list/tiles)
	if(length(tiles) == length(antiair_markers))
		send_antiair_changes(null, antiair_markers)
		antiair_markers.Cut()
		antiair_by_turf.Cut()
		return
	var/list/removed = list()
	for(var/turf/tile as anything in tiles)
		var/image/antiair_marker/marker = antiair_by_turf[tile]
		remove_antiair_marker(marker)
		removed += marker
	send_antiair_changes(null, removed)

/datum/mob_hud/dropship/proc/send_antiair_changes(list/added, list/removed)
	if(!length(removed) && !length(added))
		return
	for(var/mob/viewer as anything in hudusers)
		if(!can_see_reticles(viewer))
			continue
		if(length(removed))
			viewer.client.images -= removed
		if(length(added))
			viewer.client.images += added

/datum/mob_hud/dropship/proc/remove_antiair_marker(image/antiair_marker/marker)
	var/last = length(antiair_markers)
	var/index = marker.list_index
	if(index != last)
		var/image/antiair_marker/replacement = antiair_markers[last]
		replacement.list_index = index
		antiair_markers[index] = replacement
		antiair_by_turf.Swap(index, last)
	antiair_markers.Cut(last)
	antiair_by_turf.Cut(last)

/image/antiair_marker/proc/update_edges(list/markers)
	var/new_acid_edges = NONE
	var/new_chaff_edges = NONE
	for(var/direction in GLOB.cardinals)
		var/image/antiair_marker/neighbor = markers[get_step(loc, direction)]
		if(acid_count && !neighbor?.acid_count)
			new_acid_edges |= direction
		if(chaff_count && !neighbor?.chaff_count)
			new_chaff_edges |= direction
	if(acid_edges == new_acid_edges && chaff_edges == new_chaff_edges)
		return
	acid_edges = new_acid_edges
	chaff_edges = new_chaff_edges
	overlays.Cut()
	var/static/list/acid_borders[ALL_CARDINALS]
	var/static/list/chaff_borders[ALL_CARDINALS]
	if(acid_edges)
		if(!acid_borders[acid_edges])
			acid_borders[acid_edges] = mutable_appearance(icon, "acid_[acid_edges]")
		overlays += acid_borders[acid_edges]
	var/dashed_edges = chaff_edges & ~acid_edges
	if(dashed_edges)
		if(!chaff_borders[dashed_edges])
			chaff_borders[dashed_edges] = mutable_appearance(icon, "chaff_[dashed_edges]")
		overlays += chaff_borders[dashed_edges]
	var/acid_corner = IS_DIAGONAL_DIR(acid_edges)
	var/chaff_corner = IS_DIAGONAL_DIR(chaff_edges)
	if(acid_corner && chaff_corner)
		var/static/list/combined_labels[ALL_CARDINALS]
		add_corner_label(combined_labels, acid_edges, "label_acid_chaff", -7)
	else if(acid_corner)
		var/static/list/acid_labels[ALL_CARDINALS]
		add_corner_label(acid_labels, acid_edges, "label_acid")
	else if(chaff_corner)
		var/static/list/chaff_labels[ALL_CARDINALS]
		add_corner_label(chaff_labels, chaff_edges, "label_chaff")

/image/antiair_marker/proc/add_corner_label(list/labels, corner, label_state, south_offset = -15)
	if(!labels[corner])
		var/mutable_appearance/label = mutable_appearance(icon, label_state)
		label.pixel_x = (corner & EAST) ? -3 : 1
		if(corner & SOUTH)
			label.pixel_y = south_offset
		labels[corner] = label
	overlays += labels[corner]

/datum/antiair_field/xeno/proc/can_see_xeno_markers(mob/viewer)
	if(isobserver(viewer))
		return TRUE
	var/mob/living/carbon/xenomorph/xeno = viewer
	return istype(xeno) && xeno.hivenumber == hivenumber

/datum/antiair_field/xeno/proc/set_xeno_markers(mob/viewer, show)
	if(!viewer.client || !length(xeno_markers) || !can_see_xeno_markers(viewer))
		return
	if(show)
		viewer.client.images |= xeno_markers
	else
		viewer.client.images -= xeno_markers

/// Motion detector ping for Boiler/Queen Eye when the CAS Camera is moving nearby
/proc/xeno_psy_ping(turf/target)
	var/area/target_area = get_area(target)
	for(var/mob/living/carbon/xenomorph/boiler/boiler in GLOB.living_xeno_list)
		if(boiler.is_zoomed && boiler.z == target.z && get_area(boiler) == target_area)
			boiler.show_psychic_blip(target)
	for(var/mob/hologram/queen/eye in GLOB.hologram_list)
		if(eye.z != target.z || get_area(eye) != target_area)
			continue
		var/mob/living/carbon/xenomorph/queen/queen = eye.linked_mob
		queen?.show_psychic_blip(target)

/mob/living/carbon/xenomorph
	COOLDOWN_DECLARE(psychic_pulse)

/mob/living/carbon/xenomorph/proc/show_psychic_blip(turf/target)
	if(!client || !COOLDOWN_FINISHED(src, psychic_pulse))
		return
	COOLDOWN_START(src, psychic_pulse, 4 SECONDS)
	var/image/pulse = image('icons/mob/hud/xeno_markers.dmi', target, "blip", BELOW_FULLSCREEN_LAYER)
	pulse.plane = FULLSCREEN_PLANE
	pulse.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flick_overlay_to_clients(pulse, list(client), 1 SECONDS)
	SEND_SOUND(src, sound('sound/effects/alien_psychic_warning.ogg', volume = 60))

/datum/antiair_field/xeno/announce_hit(turf/target, obj/structure/machinery/computer/dropship_weapons/console)
	xeno_announcement("The metal bird's cries can be heard from the sky. It has been injured!", hivenumber, XENO_GENERAL_ANNOUNCE)
	playsound(target, 'sound/effects/supercapacitors_charging.ogg', 80, TRUE, sound_range = 75, falloff = 8)
	for(var/mob/living/witness in range(10, target))
		var/aircraft = (witness.mob_flags & KNOWS_TECHNOLOGY) ? "dropship" : "large bird"
		witness.show_message(SPAN_HIGHDANGER("You hear the [aircraft] veer off course as it flies through a cloud of acidic gas!"), SHOW_MESSAGE_AUDIBLE)
		shake_camera(witness, 10, 1)
	return ..()

/datum/antiair_field/proc/announce_hit(turf/target, obj/structure/machinery/computer/dropship_weapons/console)
	var/obj/docking_port/mobile/marine_dropship/shuttle = SSshuttle.getShuttle(console.shuttle_tag)
	if(!shuttle)
		return
	playsound(console, 'sound/mecha/internaldmgalarm.ogg', 75, FALSE)
	var/list/deck = list()
	var/turf/cockpit
	for(var/area/interior as anything in shuttle.shuttle_areas)
		playsound_area(interior, 'sound/effects/Explosion1.ogg')
		for(var/turf/tile in interior)
			deck += tile
			if(!cockpit && (locate(/obj/structure/bed/chair/dropship/pilot) in tile))
				cockpit = tile
			for(var/mob/living/passenger in tile)
				to_chat(passenger, SPAN_DANGER(passenger_warning))
				shake_camera(passenger, 20, 1)

	var/spark_count = min(17, length(deck))
	for(var/index in 1 to spark_count)
		new /obj/effect/particle_effect/sparks(pick_n_take(deck))
	if(cockpit)
		create_shrapnel(cockpit, 16, SOUTH, 180, /datum/ammo/bullet/shrapnel/spall, create_cause_data("anti-air spall", null), FALSE, 0.25)

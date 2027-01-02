/// range that we can remove labels when we click near them with the removal tool
#define LABEL_REMOVE_RANGE 20
/// How often a tacmap can be submitted
#define CANVAS_COOLDOWN_TIME 3 MINUTES
/// List of minimap_flag=world.time for a faction wide cooldown on tacmap submissions
GLOBAL_VAR_INIT(faction_tacmap_cooldown, alist()) // TODO: Change to GLOBAL_ALIST_EMPTY
///A player needs to be unbanned from ALL these roles in order to be able to use the minimap drawing tool
GLOBAL_LIST_INIT(roles_allowed_minimap_draw, list(JOB_SQUAD_LEADER, JOB_SQUAD_TEAM_LEADER, JOB_SO, JOB_XO, JOB_CO))
GLOBAL_PROTECT(roles_allowed_minimap_draw)

/**
 *  # Minimaps subsystem
 *
 * Handles updating and handling of the by-zlevel minimaps
 *
 * Minimaps are a low priority subsystem that fires relatively often
 * the Initialize proc draws the maps during round setup, after Nightmare inserts have loaded
 *
 * Fire() for this subsystem doens't actually updates anything, and purely just reapplies the overlays that it already tracks
 * actual updating of marker locations is handled by [/datum/controller/subsystem/minimaps/proc/on_move]
 * and zlevel changes are handled in [/datum/controller/subsystem/minimaps/proc/on_z_change]
 * tracking of the actual atoms you want to be drawn on is done by means of datums holding info pertaining to them with [/datum/hud_displays]
 *
 * Todo
 * *: add fetching of images to allow stuff like adding/removing xeno crowns easily
 * *: add a system for viscontents so things like minimap draw are more responsive
 */
SUBSYSTEM_DEF(minimaps)
	name = "Minimaps"
	init_order = SS_INIT_MINIMAP
	flags = SS_NO_INIT // Initialized on round start, after Nightmare finishes loading
	priority = SS_PRIORITY_MINIMAPS
	wait = 10
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	///Minimap hud display datums sorted by zlevel
	var/list/datum/hud_displays/minimaps_by_z = list()
	///Assoc list of images we hold by their source
	var/list/image/images_by_source = list()
	///the update target datums, sorted by update flag type
	var/list/update_targets = list()
	///Nonassoc list of updaters we want to have their overlays reapplied
	var/list/datum/minimap_updater/update_targets_unsorted = list()
	///list of holders for data relating to tracked zlevel and tracked atum
	var/list/datum/minimap_updater/updaters_by_datum = list()
	///assoc list of hash = image of images drawn by players
	var/list/image/drawn_images = list()
	///assoc list of CIC private drawings
	var/list/image/cic_drawings = list()
	///assoc list of transmitted drawings
	var/list/image/transmitted_drawings = list()
	///list of callbacks we need to invoke late because Initialize happens early, or a Z-level was loaded after init
	var/list/list/datum/callback/earlyadds = list()
	///assoc list of minimap objects that are hashed so we have to update as few as possible
	var/list/hashed_minimaps = list()
	///list of individual client minimap copies for tracking and updates
	var/list/atom/movable/screen/minimap/client_minimap_copies = list()
	///assoc list storing frozen overlay states when updates are sent
	var/list/frozen_overlay_states = list()
	///firesupport area coverage, not included in frozen marker lists
	var/list/datum/fire_support_warning/fire_support_warnings = list()

/datum/controller/subsystem/minimaps/PreInit()
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(Initialize)))

/datum/controller/subsystem/minimaps/Initialize()
	initialized = TRUE
	for(var/datum/space_level/z_level as anything in SSmapping.z_list)
		load_new_z(null, z_level)

	RegisterSignal(SSdcs, COMSIG_GLOB_NEW_Z, PROC_REF(load_new_z))

	return SS_INIT_SUCCESS

/datum/controller/subsystem/minimaps/stat_entry(msg)
	msg = "Upd:[length(update_targets_unsorted)] Mark:[length(images_by_source)]"
	return ..()

/datum/controller/subsystem/minimaps/Recover()
	minimaps_by_z = SSminimaps.minimaps_by_z
	images_by_source = SSminimaps.images_by_source
	update_targets = SSminimaps.update_targets
	update_targets_unsorted = SSminimaps.update_targets_unsorted
	updaters_by_datum = SSminimaps.updaters_by_datum
	drawn_images = SSminimaps.drawn_images
	fire_support_warnings = SSminimaps.fire_support_warnings

/datum/controller/subsystem/minimaps/fire(resumed)
	var/static/iteration = 0
	var/static/list/shared_comms_cache
	var/depthcount = 0
	if(!resumed || !shared_comms_cache)
		iteration = 0
		shared_comms_cache = list()
	for(var/datum/minimap_updater/updater as anything in update_targets_unsorted)
		if(depthcount < iteration) //under high load update in chunks
			depthcount++
			continue

		var/atom/movable/screen/minimap/target = updater.minimap
		var/is_live = FALSE
		if(istype(target))
			is_live = target.live

		if(!is_live)
			update_targets_unsorted -= updater
			continue

		// Idle observer maps still occupy a position when the subsystem resumes.
		if(!target.is_observer_minimap || length(target.terrain_viewers))
			updater.apply_live_blips(target)
			if(target.should_refresh_transient_markers())
				target.update_fire_support_warnings(shared_comms_cache)
		depthcount++
		iteration++
		if(MC_TICK_CHECK)
			return
	iteration = 0
	// Live maps were refreshed above; only frozen maps need a separate pass.
	refresh_fire_support_warnings(skip_live = TRUE, shared_comms_cache = shared_comms_cache)
	shared_comms_cache = null

///Creates a minimap for a particular z level
/datum/controller/subsystem/minimaps/proc/load_new_z(datum/dcs, datum/space_level/z_level)
	SIGNAL_HANDLER

	var/level = z_level.z_value
	ASSERT(!minimaps_by_z["[level]"], "Duplicate load_new_z call for [level]!")
	minimaps_by_z["[level]"] = new /datum/hud_displays
	if(!is_mainship_level(level) && !is_ground_level(level) && !(SSmapping.level_trait(level, ZTRAIT_AWAY))) //todo: maybe move this around
		return
	var/datum/hud_displays/hud_data = minimaps_by_z["[level]"]
	var/icon/icon_gen = new('icons/ui_icons/minimap.dmi') //600x600 blank icon template for drawing on the map
	var/icon/ceiling_overlay = icon('icons/ui_icons/minimap.dmi')
	var/xmin = world.maxx
	var/ymin = world.maxy
	var/xmax = 1
	var/ymax = 1

	for(var/xval = 1 to world.maxx)
		for(var/yval = 1 to world.maxy) //Scan all the turfs and draw as needed
			var/turf/location = locate(xval,yval,level)
			if(istype(location, /turf/open/space))
				continue
			var/area/turfloc = location.loc
			if(location.weeds || istype(location, /turf/closed/wall/resin) || (locate(/obj/structure/mineral_door/resin) in location) || (locate(/obj/structure/alien/movable_wall) in location))
				hud_data.pending_resin[location] = TRUE
			var/base_color = location.minimap_color
			var/ceiling_color
			if(turfloc.ceiling >= CEILING_PROTECTION_TIER_4)
				ceiling_color = MINIMAP_CEILING_TIER_4
			else if(turfloc.ceiling >= CEILING_PROTECTION_TIER_3)
				ceiling_color = MINIMAP_CEILING_TIER_3
			else if(turfloc.ceiling >= CEILING_PROTECTION_TIER_2)
				ceiling_color = MINIMAP_CEILING_TIER_2
			else if(turfloc.ceiling >= CEILING_PROTECTION_TIER_1)
				ceiling_color = MINIMAP_CEILING_TIER_1
			else if(turfloc.ceiling >= CEILING_GLASS)
				ceiling_color = MINIMAP_CEILING_TIER_GLASS

			if(location.density)
				if(!istype(location, /turf/closed/wall/almayer/outer)) // Ignore almayer border
					xmin = min(xmin, xval)
					ymin = min(ymin, yval)
					xmax = max(xmax, xval)
					ymax = max(ymax, yval)
			else
				var/atom/movable/alttarget = (locate(/obj/structure/machinery/door) in location) || (locate(/obj/structure/fence) in location)
				if(alttarget)
					base_color = alttarget.minimap_color
				else if(turfloc.minimap_color)
					base_color = BlendRGB(location.minimap_color, turfloc.minimap_color, 0.5)

			xmin = min(xmin, xval)
			ymin = min(ymin, yval)
			xmax = max(xmax, xval)
			ymax = max(ymax, yval)

			icon_gen.DrawBox(base_color, xval, yval)
			if(ceiling_color)
				ceiling_overlay.DrawBox(ceiling_color, xval, yval)

	xmin = xmin * MINIMAP_SCALE - 1
	ymin = ymin * MINIMAP_SCALE - 1
	xmax = min(xmax * MINIMAP_SCALE, MINIMAP_PIXEL_SIZE)
	ymax = min(ymax * MINIMAP_SCALE, MINIMAP_PIXEL_SIZE)

	icon_gen.Scale(icon_gen.Width() * MINIMAP_SCALE, icon_gen.Height() * MINIMAP_SCALE) //scale it up x2 to make it easer to see
	icon_gen.Crop(xmin, ymin, MINIMAP_PIXEL_SIZE + xmin - 1, MINIMAP_PIXEL_SIZE + ymin - 1) //then trim it down also cutting anything unused on the bottom left
	// ditto for the ceiling
	ceiling_overlay.Scale(ceiling_overlay.Width() * MINIMAP_SCALE, ceiling_overlay.Height() * MINIMAP_SCALE)
	ceiling_overlay.Crop(xmin, ymin, MINIMAP_PIXEL_SIZE + xmin - 1, MINIMAP_PIXEL_SIZE + ymin - 1)

	// Determine and assign the offsets
	hud_data.x_offset = floor((MINIMAP_PIXEL_SIZE - xmax - 1) / 2) - xmin
	hud_data.y_offset = floor((MINIMAP_PIXEL_SIZE - ymax - 1) / 2) - ymin
	hud_data.x_max = xmax
	hud_data.y_max = ymax
	hud_data.scaled_x_min = xmin
	hud_data.scaled_y_min = ymin

	// Center the map icon
	icon_gen.Shift(EAST, hud_data.x_offset + xmin)
	icon_gen.Shift(NORTH, hud_data.y_offset + ymin)

	ceiling_overlay.Shift(EAST, hud_data.x_offset + xmin)
	ceiling_overlay.Shift(NORTH, hud_data.y_offset + ymin)

	// Cache the overlay for all clients to use
	hud_data.hud_image = icon_gen //done making the image!
	hud_data.cached_ceiling_overlay = ceiling_overlay

	//lateload icons
	if(!LAZYACCESS(earlyadds, "[level]"))
		return

	for(var/datum/callback/callback as anything in LAZYACCESS(earlyadds, "[level]"))
		callback.Invoke()
	LAZYREMOVE(earlyadds, "[level]")

/// Creates ceiling protection overlay for a specific z-level
/datum/controller/subsystem/minimaps/proc/create_ceiling_overlay(z_level)
	var/datum/hud_displays/hud_data = minimaps_by_z["[z_level]"]
	if(!hud_data)
		return null

	// Return cached overlay
	return hud_data.cached_ceiling_overlay

/**
 * Adds an atom to the processing updaters that will have blips drawn on them
 * Arguments:
 * * target: the target we want to be updating the overlays on
 * * flags: flags for the types of blips we want to be updated
 * * ztarget: zlevel we want to be updated with
 */
/datum/controller/subsystem/minimaps/proc/add_to_updaters(atom/target, flags, ztarget, drawing, labels)
	var/datum/minimap_updater/holder = new(target, ztarget, drawing)
	for(var/flag in bitfield2list(flags))
		LAZYADD(update_targets["[flag]"], holder)

		// Check if this is a non-live minimap that should get frozen blip positions
		var/use_frozen_blips = FALSE
		var/atom/movable/screen/minimap/minimap_target
		if(istype(target, /atom/movable/screen/minimap))
			minimap_target = target
		if(minimap_target)
			if(!minimap_target.live)
				var/frozen_key = "[ztarget]-[flag]"
				if(frozen_overlay_states[frozen_key])
					// Use frozen blips for late joiners
					for(var/image/frozen_blip in frozen_overlay_states[frozen_key])
						// Only add if it's actually a blip
						if(frozen_blip.icon_state)
							holder.raw_blips += frozen_blip
					use_frozen_blips = TRUE

		// If no frozen state available or this is a live map, use current blips
		if(!use_frozen_blips)
			holder.raw_blips += minimaps_by_z["[ztarget]"].images_raw["[flag]"]
		if(holder.drawing)
			var/add_drawings = TRUE
			if(minimap_target)
				if(minimap_target.live)
					add_drawings = FALSE
			if(add_drawings)
				if(minimap_target)
					if(!minimap_target.live && minimap_target.drawing)
						if(cic_drawings["[ztarget]-[flag]"])
							holder.raw_blips += cic_drawings["[ztarget]-[flag]"]
				else
					// Other non-live updaters get CIC drawings
					if(cic_drawings["[ztarget]-[flag]"])
						holder.raw_blips += cic_drawings["[ztarget]-[flag]"]
		if(!labels)
			continue
		LAZYADD(update_targets["[flag]label"], holder)
	updaters_by_datum[target] = holder
	update_targets_unsorted += holder
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(remove_updater))

/// Draw ordinary markers both on first display and when their positions change.
/datum/minimap_updater/proc/apply_live_blips(atom/movable/screen/minimap/map)
	var/list/visible = list()
	var/datum/hud_displays/display = SSminimaps.minimaps_by_z["[map.target]"]
	if(map.get_viewing_hive())
		if(!map.hide_resin)
			visible += display.hive_overlays(map.hive_flag)
		visible += display.queen_eye_blips(map.hive_flag, map.target, watchable = TRUE)
		// Live maps keep tracking contacts after dismount. Reveal maps already include human markers.
		if(!(map.minimap_flags & MINIMAP_FLAG_USCM))
			visible += display.marine_sightings(map.hive_flag, map.target)
	if(map.is_observer_minimap)
		if(!map.hide_resin)
			visible += display.observer_resin_overlays()
		visible += display.queen_eye_blips(map.minimap_flags, map.target)
		for(var/image/blip as anything in raw_blips)
			if(!blip.maptext)
				visible += blip
	else
		visible += raw_blips
	visible += map.current_drawing_overlays
	map.set_visible_blips(visible)

/// A map's canvas and labels share the same level and exact faction flag.
/datum/controller/subsystem/minimaps/proc/is_map_annotation(key, hash)
	return key == hash || string_starts_with(key, "[hash]label-")

/// Publish just this map's annotations, leaving other factions' snapshots intact.
/datum/controller/subsystem/minimaps/proc/publish_map_annotations(hash, list/frozen)
	clear_map_annotations(transmitted_drawings, hash)
	clear_map_annotations(drawn_images, hash)
	for(var/key in cic_drawings)
		if(!is_map_annotation(key, hash))
			continue
		var/image/cic_drawing = cic_drawings[key]
		if(!cic_drawing)
			continue
		var/icon/transmitted_icon = cic_drawing.icon
		if(!cic_drawing.maptext)
			transmitted_icon = get_drawing_snapshot(cic_drawing)
		var/image/transmitted_copy = new(transmitted_icon, cic_drawing.icon_state, cic_drawing.layer, cic_drawing.dir)
		transmitted_copy.pixel_x = cic_drawing.pixel_x
		transmitted_copy.pixel_y = cic_drawing.pixel_y
		transmitted_copy.plane = TACMAP_PLANE
		transmitted_copy.layer = -0.6
		transmitted_copy.alpha = cic_drawing.alpha
		transmitted_copy.color = cic_drawing.color
		transmitted_copy.transform = cic_drawing.transform
		transmitted_copy.appearance_flags = cic_drawing.appearance_flags
		transmitted_copy.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		// Copy maptext properties for labels
		transmitted_copy.maptext = cic_drawing.maptext
		transmitted_copy.maptext_x = cic_drawing.maptext_x
		transmitted_copy.maptext_y = cic_drawing.maptext_y
		transmitted_copy.maptext_width = cic_drawing.maptext_width
		transmitted_drawings[key] = transmitted_copy
		// Update legacy storage
		drawn_images[key] = transmitted_copy
		frozen += transmitted_copy

/datum/controller/subsystem/minimaps/proc/apply_drawings_to_live_minimaps(minimap_flag, share_sightings = FALSE)
	var/hive_flag = get_minimap_hive_flag(minimap_flag)
	for(var/z_level in minimaps_by_z)
		var/datum/hud_displays/display = minimaps_by_z[z_level]
		var/list/frozen_overlays = display.hive_overlays(minimap_flag, TRUE).Copy()
		if(hive_flag && display.hud_image)
			frozen_overlays += display.queen_eye_blips(hive_flag, text2num(z_level))
		for(var/flag in bitfield2list(minimap_flag))
			var/list/blips = display.images_raw["[flag]"]
			if(share_sightings && flag == hive_flag && display.hud_image)
				blips = blips + display.marine_sightings(flag, text2num(z_level), TRUE)
			for(var/image/live_blip as anything in blips)
				frozen_overlays += live_blip.minimap_snapshot()

			publish_map_annotations("[z_level]-[flag]", frozen_overlays)

		frozen_overlay_states["[z_level]-[minimap_flag]"] = frozen_overlays

	refresh_published_maps(minimap_flag)

/// Copy the displayed appearance without retaining live Overwatch targets.
/image/proc/minimap_snapshot(image/snapshot)
	RETURN_TYPE(/image)
	if(!snapshot)
		snapshot = new
	snapshot.appearance = appearance
	snapshot.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	return snapshot

/// Frozen overlays already contain the published drawing and labels.
/datum/controller/subsystem/minimaps/proc/apply_published_map(atom/movable/screen/minimap/map)
	var/list/frozen = frozen_overlay_states["[map.target]-[map.minimap_flags]"]
	if(isnull(frozen))
		map.update_drawing_overlay(show_cic_drawings = FALSE)
		return
	map.clear_drawing_overlays()
	map.set_visible_blips(frozen)

/datum/controller/subsystem/minimaps/proc/refresh_published_maps(minimap_flag)
	for(var/atom/movable/screen/minimap/client_map as anything in client_minimap_copies)
		if(client_map.live || !client_map.drawing || !(client_map.minimap_flags & minimap_flag))
			continue
		apply_published_map(client_map)

	// Now apply transmitted drawings to live minimaps only
	for(var/datum/minimap_updater/updater as anything in update_targets_unsorted)
		var/atom/movable/screen/minimap/target = updater.minimap
		if(istype(target) && target.live && target.minimap_flags & minimap_flag)
			target.update_drawing_overlay(show_cic_drawings = target.is_cic_minimap)

/// Refreshes CIC drawing overlays for real time updates
/datum/controller/subsystem/minimaps/proc/refresh_cic_drawing_overlays(zlevel, minimap_flag)
	for(var/datum/minimap_updater/updater in update_targets_unsorted)
		var/atom/movable/screen/minimap/target = updater.minimap
		if(istype(target) && target.is_cic_minimap && target.target == zlevel && target.minimap_flags & minimap_flag)
			target.update_drawing_overlay(show_cic_drawings = TRUE)

/// Removes client copy from tracking when deleted
/datum/controller/subsystem/minimaps/proc/remove_client_copy(atom/movable/screen/minimap/source)
	SIGNAL_HANDLER
	client_minimap_copies -= source
	for(var/hash in hashed_minimaps)
		if(hashed_minimaps[hash] == source)
			hashed_minimaps -= hash
			break
	UnregisterSignal(source, COMSIG_PARENT_QDELETING)

/**
 * Removes a atom from the subsystems updating overlays
 */
/datum/controller/subsystem/minimaps/proc/remove_updater(atom/target)
	SIGNAL_HANDLER
	UnregisterSignal(target, COMSIG_PARENT_QDELETING)
	var/datum/minimap_updater/holder = updaters_by_datum[target]
	updaters_by_datum -= target
	for(var/key in update_targets)
		LAZYREMOVE(update_targets[key], holder)
	update_targets_unsorted -= holder

/// Changes before map generation are picked up by the initial terrain scan.
/datum/controller/subsystem/minimaps/proc/queue_resin_update(turf/location)
	if(!isturf(location))
		return
	var/datum/hud_displays/display = minimaps_by_z["[location.z]"]
	if(display?.hud_image)
		display.pending_resin[location] = TRUE

/// Both the native minimap and the Queen's popout can share cached live maps.
/atom/movable/screen/minimap/proc/get_viewing_hive()
	if(!live || !hive_flag)
		return
	for(var/client/viewer as anything in terrain_viewers)
		var/mob/living/carbon/xenomorph/xeno = viewer?.mob
		if(istype(xeno) && xeno.hive?.minimap_type == hive_flag && (src in viewer.screen))
			return xeno.hive

/// During overwatch the Eye is inside the watched xeno and moves with it.
/datum/hud_displays/proc/queen_eye_blips(flags, level, watchable = FALSE)
	RETURN_TYPE(/list)
	var/list/blips = list()
	for(var/mob/hologram/queen/eye in GLOB.hologram_list)
		if(!(flags & get_minimap_flag_for_faction(eye.hivenumber)))
			continue
		var/turf/location = get_turf(eye)
		if(location?.z != level)
			continue
		var/static/image/eye_icon
		if(!eye_icon)
			eye_icon = image('icons/ui_icons/map_blips.dmi', icon_state = "queeneye")
		var/image/hive_minimap_blip/background = new('icons/ui_icons/map_blips.dmi', null, "background_queeneye", ABOVE_FLOAT_LAYER)
		if(watchable)
			background.hive_target = WEAKREF(eye)
		background.overlays += eye_icon
		background.pixel_x = MINIMAP_PIXEL_FROM_WORLD(location.x) + x_offset
		background.pixel_y = MINIMAP_PIXEL_FROM_WORLD(location.y) + y_offset
		blips += background
	return blips

/// Share one visibility pass between all open maps for this hive and level.
/datum/hud_displays/proc/marine_sightings(flag, level, force_refresh = FALSE)
	RETURN_TYPE(/list)
	var/key = "[flag]"
	if(!force_refresh && world.time < next_sighting_update[key])
		return sightings[key]

	var/list/contacts = list()
	var/list/previous = contact_images[key]
	var/list/current = list()
	// The infecting hive senses its hosts even through cover, camouflage and containers.
	for(var/mob/living/carbon/human/host as anything in GLOB.human_mob_list)
		if(!(host.status_flags & XENO_HOST))
			continue
		var/turf/host_turf = get_turf(host)
		if(host_turf?.z != level)
			continue
		for(var/obj/item/alien_embryo/embryo in host)
			if(embryo.affected_mob != host || get_minimap_flag_for_faction(embryo.hivenumber) != flag)
				continue
			var/host_key = REF(host)
			var/image/contact = human_contact(host_turf, previous?[host_key], TRUE)
			current[host_key] = contact
			contacts += contact
			break

	for(var/mob/living/carbon/xenomorph/spotter as anything in GLOB.living_xeno_list)
		if(spotter.hive?.minimap_type != flag || spotter.stat != CONSCIOUS || spotter.blinded || spotter.eye_blind)
			continue
		var/client/viewer = spotter.client
		var/atom/eye = viewer?.virtual_eye
		if(eye?.z != level || (spotter.sight & BLIND) || HAS_TRAIT(spotter, TRAIT_HIVEMIND_INTERFERENCE) || HAS_TRAIT(spotter, TRAIT_ABILITY_BURROWED))
			continue
		var/list/dimensions = getviewsize(viewer.view)
		var/center_x = eye.x + round(viewer.get_pixel_x() / world.icon_size, 1)
		var/center_y = eye.y + round(viewer.get_pixel_y() / world.icon_size, 1)
		var/left = center_x - floor(dimensions[1] * 0.5)
		var/bottom = center_y - floor(dimensions[2] * 0.5)
		var/list/candidates = SSmapgrids.get_movables_in_region(level, left, left + dimensions[1] - 1, bottom, bottom + dimensions[2] - 1)
		collect_marine_contacts(spotter, level, candidates, contacts, current, previous)
	contact_images[key] = current
	sightings[key] = contacts
	next_sighting_update[key] = world.time + MINIMAP_SIGHTING_INTERVAL
	return contacts

/// Predator/Scout cloaking grant the cloak trait. Sniper suits track camouflage separately.
/mob/living/carbon/human/proc/is_cloaked_on_hive_map()
	if(HAS_TRAIT(src, TRAIT_CLOAKED))
		return TRUE
	var/obj/item/clothing/suit/storage/marine/ghillie/ghillie = wear_suit
	return istype(ghillie) && ghillie.camo_active

/// Grid cells can span linked levels and include occupants of containers.
/datum/hud_displays/proc/collect_marine_contacts(mob/living/carbon/xenomorph/spotter, level, list/candidates, list/contacts, list/current, list/previous)
	var/list/visible
	for(var/mob/living/carbon/human/marine in candidates)
		if(marine.z != level || !isturf(marine.loc) || marine.faction != FACTION_MARINE || marine.stat == DEAD || !marine.alpha || marine.invisibility > spotter.see_invisible)
			continue
		var/marine_key = REF(marine)
		if(current[marine_key])
			continue
		if(marine.is_cloaked_on_hive_map())
			continue
		if(!(spotter.sight & SEE_MOBS))
			if(isnull(visible))
				visible = view(spotter.client)
			if(!(marine in visible))
				continue
		var/image/contact = human_contact(marine, previous?[marine_key])
		current[marine_key] = contact
		contacts += contact

/datum/hud_displays/proc/human_contact(atom/target, image/contact, infected = FALSE)
	RETURN_TYPE(/image)
	if(!contact)
		contact = image('icons/ui_icons/map_blips.dmi', icon_state = "background")
		contact.color = "#ff3838"
	contact.pixel_x = MINIMAP_PIXEL_FROM_WORLD(target.x) + x_offset
	contact.pixel_y = MINIMAP_PIXEL_FROM_WORLD(target.y) + y_offset
	if(infected && !length(contact.overlays))
		var/static/image/marker
		if(!marker)
			marker = image('icons/ui_icons/map_blips.dmi', icon_state = "infected")
			marker.appearance_flags |= RESET_COLOR
		contact.overlays += marker
	else if(!infected && length(contact.overlays))
		contact.overlays.Cut()
	return contact

/// Never grant private overlays to a multi hive map.
/proc/get_minimap_hive_flag(flags)
	var/hive_flag = flags & (MINIMAP_FLAG_ALL_XENOS | MINIMAP_FLAG_XENO_K_SERIES)
	if(hive_flag & (hive_flag - 1))
		return NONE
	return hive_flag

/// Observers share the existing terrain chunks without gaining hive specific markers or controls.
/datum/hud_displays/proc/observer_resin_overlays()
	RETURN_TYPE(/list)
	var/refresh = world.time >= next_observer_resin_refresh
	if(refresh)
		refresh_resin()
		next_observer_resin_refresh = world.time + MINIMAP_RESIN_INTERVAL

	var/list/visible = list()
	for(var/key in hive_terrain)
		var/datum/hive_minimap_terrain/terrain = hive_terrain[key]
		if(refresh)
			terrain.render(src)
		visible += terrain.overlays
	return visible

/// Only visible maps and explicit publications request terrain. Keep queued changes while hidden.
/datum/hud_displays/proc/hive_overlays(flag, publish = FALSE)
	RETURN_TYPE(/list)
	flag = get_minimap_hive_flag(flag)
	if(!flag)
		return list()
	var/key = "[flag]"
	var/datum/hive_minimap_terrain/terrain = hive_terrain[key]
	if(!terrain)
		terrain = new
		hive_terrain[key] = terrain
	if(publish || world.time >= terrain.next_refresh)
		refresh_resin()
		terrain.render(src)
		terrain.next_refresh = world.time + MINIMAP_RESIN_INTERVAL
	return terrain.overlays

/// Resolve the final occupant after turf replacements. Structures take priority over weeds.
/datum/hud_displays/proc/refresh_resin()
	if(!length(pending_resin))
		return
	for(var/turf/location as anything in pending_resin)
		var/px = location.x * MINIMAP_SCALE + x_offset
		var/py = location.y * MINIMAP_SCALE + y_offset
		if(px < 1 || py < 1 || px > MINIMAP_PIXEL_SIZE || py > MINIMAP_PIXEL_SIZE)
			continue
		var/hive
		var/tint
		var/turf/closed/wall/resin/wall = location
		var/obj/structure/mineral_door/resin/door = locate() in location
		var/obj/structure/alien/movable_wall/moving_wall = locate() in location
		if(istype(wall))
			hive = wall.hivenumber
			tint = wall.hive_map_color
		else if(door)
			hive = door.hivenumber
			tint = door.hive_map_color
		else if(moving_wall)
			hive = moving_wall.hivenumber
			tint = moving_wall.hive_map_color
		else if(location.weeds)
			hive = location.weeds.hivenumber
			var/weed_color = location.weeds.weed_strength >= WEED_LEVEL_HIVE ? MINIMAP_AREA_HIVE_WEEDS : MINIMAP_AREA_WEEDS
			tint = BlendRGB(hud_image.GetPixel(px, py), weed_color, 0.65)

		var/flag = tint ? get_minimap_flag_for_faction(hive) : 0
		var/key = "[flag]"
		var/previous = resin_owners[location]
		if(previous && previous != key)
			hive_terrain[previous].pending[location] = null
			resin_owners -= location
		if(get_minimap_hive_flag(flag))
			if(!hive_terrain[key])
				hive_terrain[key] = new /datum/hive_minimap_terrain
			hive_terrain[key].pending[location] = tint
			resin_owners[location] = key
	pending_resin.Cut()

#define RESIN_CHUNK_SIZE 64

/// Identifies terrain in a snapshot without hiding blips or drawings on the same layer.
/image/hive_minimap_chunk

/datum/hive_minimap_terrain
	var/next_refresh = 0
	/// Desired colors by turf. A null color clears the overlay and reveals the base map.
	var/list/pending
	var/list/painted
	var/list/image/chunks
	var/list/overlays

/datum/hive_minimap_terrain/New()
	..()
	pending = list()
	painted = list()
	chunks = list()
	overlays = list()

/// Replace only changed chunks. Previously published images must remain immutable.
/datum/hive_minimap_terrain/proc/render(datum/hud_displays/display)
	if(!length(pending))
		return
	var/static/icon/blank
	if(!blank)
		blank = icon('icons/ui_icons/minimap.dmi')
		blank.Crop(1, 1, RESIN_CHUNK_SIZE, RESIN_CHUNK_SIZE)
	var/list/icon/changed = list()
	for(var/turf/location as anything in pending)
		var/tint = pending[location]
		if(painted[location] == tint)
			continue
		if(tint)
			painted[location] = tint
		else
			painted -= location
		var/px = location.x * MINIMAP_SCALE + display.x_offset - 1
		var/py = location.y * MINIMAP_SCALE + display.y_offset - 1
		// Centering may place either edge of a tile across a chunk boundary.
		var/right = min(px + MINIMAP_SCALE - 1, MINIMAP_PIXEL_SIZE - 1)
		var/top = min(py + MINIMAP_SCALE - 1, MINIMAP_PIXEL_SIZE - 1)
		for(var/left = px - px % RESIN_CHUNK_SIZE to right step RESIN_CHUNK_SIZE)
			for(var/bottom = py - py % RESIN_CHUNK_SIZE to top step RESIN_CHUNK_SIZE)
				var/key = "[left],[bottom]"
				var/icon/tile = changed[key]
				if(!tile)
					var/image/old = chunks[key]
					tile = icon(old?.icon || blank)
					changed[key] = tile
				tile.DrawBox(tint, max(1, px - left + 1), max(1, py - bottom + 1), min(RESIN_CHUNK_SIZE, right - left + 1), min(RESIN_CHUNK_SIZE, top - bottom + 1))
	pending.Cut()
	for(var/key in changed)
		var/list/offset = splittext(key, ",")
		var/image/hive_minimap_chunk/chunk = new(changed[key], layer = BELOW_FLOAT_LAYER - 1)
		chunk.pixel_x = text2num(offset[1])
		chunk.pixel_y = text2num(offset[2])
		chunks[key] = chunk
	if(length(changed))
		overlays = list()
		for(var/key in chunks)
			overlays += chunks[key]

#undef RESIN_CHUNK_SIZE

/**
 * Holder datum for a zlevels data, concerning the overlays and the drawn level itself
 * The individual image trackers have a raw and a normal list
 * raw lists just store the images, while the normal ones are assoc list of [tracked_atom] = image
 * the raw lists are to speed up the Fire() of the subsystem so we don't have to filter through
 */
/datum/hud_displays
	/// Live sightings shared by viewers of the same hive and level.
	var/list/sightings
	/// Per hive images from the last scan, keyed by reference strings so deleted mobs can be collected.
	var/list/contact_images
	var/list/next_sighting_update
	/// Combine growth, replacement and removal on the same tile until the next update.
	var/list/pending_resin
	var/next_observer_resin_refresh = 0
	/// Map flag previously painted at each tile, for removal or hive transfers.
	var/list/resin_owners
	/// Independent chunk caches keyed by hive minimap flag.
	var/list/datum/hive_minimap_terrain/hive_terrain
	///Actual icon of the drawn zlevel with all of its atoms
	var/icon/hud_image
	///Assoc list of updating images; list("[flag]" = list([source] = blip)
	var/list/images_assoc = list()
	///Raw list containing updating images by flag; list("[flag]" = list(blip))
	var/list/images_raw = list()
	///Cached ceiling protection overlay to prevent lagspikes
	var/icon/cached_ceiling_overlay
	///x offset of the actual icon to center it to screens
	var/x_offset = 0
	///y offset of the actual icons to keep it to screens
	var/y_offset = 0
	///max x for this zlevel
	var/x_max = 1
	///max y for this zlevel
	var/y_max = 1
	///scaled x minimum for ceiling overlay positioning
	var/scaled_x_min = 1
	///scaled y minimum for ceiling overlay positioning
	var/scaled_y_min = 1

/datum/hud_displays/New()
	..()
	sightings = list()
	contact_images = list()
	next_sighting_update = list()
	pending_resin = list()
	resin_owners = list()
	hive_terrain = list()
	for(var/flag in GLOB.all_minimap_flags)
		images_assoc["[flag]"] = list()
		images_raw["[flag]"] = list()
		images_assoc["[flag]label"] = list()
		images_raw["[flag]label"] = list()

/**
 * Holder datum to ease updating of atoms to update
 */
/datum/minimap_updater
	/// Atom to update with the overlays
	var/atom/minimap
	///Target zlevel we want to be updating to
	var/ztarget = 0
	/// list of overlays we update
	var/list/raw_blips
	/// does this updater showing map drawing
	var/drawing

/datum/minimap_updater/New(minimap, ztarget, drawing)
	..()
	src.minimap = minimap
	src.ztarget = ztarget
	src.drawing = drawing
	raw_blips = list()

/**
 * Adds an atom we want to track with blips to the subsystem. Be sure to remove first if there potentially already is one.
 * Arguments:
 * * target: atom we want to track
 * * hud_flags: tracked HUDs we want this atom to be displayed on
 * * marker: image or mutable_appearance we want to be using on the map
 */
/datum/controller/subsystem/minimaps/proc/add_marker(atom/target, hud_flags = NONE, image/blip, image_x, image_y, is_label=FALSE)
	if(!hud_flags || !blip)
		CRASH("Invalid marker added to subsystem")

	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return
	var/datum/hud_displays/minimap = minimaps_by_z["[target_turf.z]"]

	if(!initialized || !minimap) //the minimap doesn't exist yet, z level was probably loaded after init
		for(var/datum/callback/callback as anything in LAZYACCESS(earlyadds, "[target_turf.z]"))
			if(callback.arguments[1] == target)
				return
		LAZYADDASSOCLIST(earlyadds, "[target_turf.z]", CALLBACK(src, PROC_REF(add_marker), target, hud_flags, blip, image_x, image_y, is_label))
		RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(remove_earlyadd), override = TRUE) //Override required for late z-level loading to prevent hard dels where an atom is initiated during z load, but is qdel'd before it finishes
		return

	blip.pixel_x = MINIMAP_PIXEL_FROM_WORLD(target_turf.x) + minimap.x_offset + image_x
	blip.pixel_y = MINIMAP_PIXEL_FROM_WORLD(target_turf.y) + minimap.y_offset + image_y

	images_by_source[target] = blip
	for(var/flag in bitfield2list(hud_flags))
		if(is_label)
			flag = "[flag]label"
		minimap.images_assoc["[flag]"][target] = blip
		minimap.images_raw["[flag]"] += blip
		for(var/datum/minimap_updater/updater as anything in update_targets["[flag]"])
			if(target_turf.z == updater.ztarget)
				updater.raw_blips += blip
	if(ismovableatom(target))
		RegisterSignal(target, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_z_change))
		blip.RegisterSignal(target, COMSIG_MOVABLE_MOVED, TYPE_PROC_REF(/image, minimap_on_move))
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(remove_marker), override = TRUE) //override for atoms that were on a late loaded z-level, overrides the remove_earlyadd above

///Removes the object from the earlyadds list, in case it was qdel'd before the z-level was fully loaded
/datum/controller/subsystem/minimaps/proc/remove_earlyadd(atom/source)
	SIGNAL_HANDLER
	remove_marker(source)
	var/turf/source_turf = get_turf(source)
	for(var/datum/callback/callback in LAZYACCESS(earlyadds, "[source_turf.z]"))
		if(callback.arguments[1] != source)
			continue
		earlyadds["[source_turf.z]"] -= callback
		UnregisterSignal(source, COMSIG_PARENT_QDELETING)
		return

/**
 * Called on zlevel change of a blip-atom so we can update the image lists as needed
 *
 * TODO gross amount of assoc usage and unneeded ALL FLAGS iteration
 */
/datum/controller/subsystem/minimaps/proc/on_z_change(atom/movable/source, oldz, newz)
	SIGNAL_HANDLER

	var/image/blip = images_by_source[source]
	if(!blip)
		CRASH("Blip for [source] is lost (transition from [oldz] to [newz])!")

	blip.minimap_on_move(source)

	var/datum/hud_displays/new_z_map = minimaps_by_z["[newz]"]
	var/datum/hud_displays/old_z_map = minimaps_by_z["[oldz]"]

	// Assumption: Never would a label be attached to a moveable atom
	for(var/flag in GLOB.all_minimap_flags)
		if(!old_z_map?.images_assoc["[flag]"][source])
			continue

		// todo maybe make update_targets also sort by zlevel?
		for(var/datum/minimap_updater/updater as anything in update_targets["[flag]"])
			if(updater.ztarget == oldz)
				updater.raw_blips -= blip
			else if(updater.ztarget == newz)
				updater.raw_blips += blip

		if(new_z_map)
			new_z_map.images_assoc["[flag]"][source] = blip
			new_z_map.images_raw["[flag]"] += blip
		old_z_map.images_assoc["[flag]"] -= source
		old_z_map.images_raw["[flag]"] -= blip

/**
 * Updates overlay position on the map when an atom moves, even when inside another atom (1 depth)
 */
/image/proc/minimap_on_move(atom/movable/source, oldloc)
	SIGNAL_HANDLER

	if(oldloc && !isturf(oldloc))
		UnregisterSignal(oldloc, COMSIG_MOVABLE_MOVED)

	if(source.z)
		// Typical handling
		var/datum/hud_displays/minimap = SSminimaps.minimaps_by_z["[source.z]"]
		pixel_x = MINIMAP_PIXEL_FROM_WORLD(source.x) + minimap.x_offset
		pixel_y = MINIMAP_PIXEL_FROM_WORLD(source.y) + minimap.y_offset
		return

	// Inside some other atom handling (first call or on_z_change)
	var/atom/movable/movable_loc = source.loc
	// Edgecase for on_z_change calling us: We should already be registered because its moving the owner again when we're registered to the container already
	// Tunnels are stationary, and travelling between them moves the occupant directly, so registering movement signals on them is unnecessary.
	if(oldloc && !istype(movable_loc, /obj/structure/tunnel))
		RegisterSignal(movable_loc, COMSIG_MOVABLE_MOVED, TYPE_PROC_REF(/image, minimap_on_move))
	var/datum/hud_displays/minimap = SSminimaps.minimaps_by_z["[movable_loc.z]"]
	if(minimap)
		pixel_x = MINIMAP_PIXEL_FROM_WORLD(movable_loc.x) + minimap.x_offset
		pixel_y = MINIMAP_PIXEL_FROM_WORLD(movable_loc.y) + minimap.y_offset

/**
 * Removes an atom and it's blip from the subsystem
 */
/datum/controller/subsystem/minimaps/proc/remove_marker(atom/source)
	SIGNAL_HANDLER
	var/image/blip = images_by_source[source]
	if(!blip) //already removed
		// ASSUMPTION: Never could a null blip be added for a source
		return
	UnregisterSignal(source, list(COMSIG_PARENT_QDELETING, COMSIG_MOVABLE_Z_CHANGED))
	blip.UnregisterSignal(source, COMSIG_MOVABLE_MOVED)
	var/turf/source_turf = get_turf(source)
	var/datum/hud_displays/minimap = minimaps_by_z["[source_turf.z]"]
	for(var/flag in GLOB.all_minimap_flags)
		minimap.images_assoc["[flag]"] -= source
		minimap.images_assoc["[flag]label"] -= source
		minimap.images_raw["[flag]"] -= blip
		minimap.images_raw["[flag]label"] -= blip
		for(var/datum/minimap_updater/updater as anything in update_targets["[flag]"])
			if(updater.ztarget == source_turf.z)
				updater.raw_blips -= blip
		for(var/datum/minimap_updater/updater as anything in update_targets["[flag]label"])
			if(updater.ztarget == source_turf.z)
				updater.raw_blips -= blip
	images_by_source -= source

/// Checks if the source has a marker already set
/datum/controller/subsystem/minimaps/proc/has_marker(atom/source)
	var/turf/turf_gotten = get_turf(source)

	if(!turf_gotten)
		return

	var/z_level = turf_gotten.z

	if(minimaps_by_z["[z_level]"])
		for(var/flag in GLOB.all_minimap_flags)
			if(source in minimaps_by_z["[z_level]"].images_assoc["[flag]"])
				return TRUE
			if(source in minimaps_by_z["[z_level]"].images_assoc["[flag]label"])
				return TRUE

	return FALSE

/// Pick the shared map matching this viewer's preferences. Publications always use the full map.
/datum/controller/subsystem/minimaps/proc/fetch_viewer_minimap(client/viewer, zlevel, flags, live, drawing, obj/structure/machinery/computer/overwatch/coordinate_console, cic_drawings_visible = FALSE)
	RETURN_TYPE(/atom/movable/screen/minimap)
	return fetch_minimap_object(
		zlevel,
		flags,
		live = live,
		popup = FALSE,
		drawing = drawing,
		ceiling = viewer?.prefs?.show_minimap_ceiling_protection,
		coordinate_console = coordinate_console,
		cic_drawings_visible = cic_drawings_visible,
		hide_resin = viewer?.prefs?.hide_minimap_resin,
		observer = isobserver(viewer?.mob),
	)

/**
 * Fetches a /atom/movable/screen/minimap instance or creates one if none exists
 * Note this does not destroy them when the map is unused, might be a potential thing to do?
 * Arguments:
 * * zlevel: zlevel to fetch map for
 * * flags: map flags to fetch from
 */
/datum/controller/subsystem/minimaps/proc/fetch_minimap_object(zlevel, flags, live, popup, drawing, ceiling, client/for_client, uncached = FALSE, obj/structure/machinery/computer/overwatch/coordinate_console, cic_drawings_visible = FALSE, hide_resin = FALSE, observer = FALSE)
	if(!zlevel || zlevel <= 0 || !SSminimaps.initialized)
		return null
	if(!SSminimaps.minimaps_by_z["[zlevel]"])
		return null

	if(!SSminimaps.minimaps_by_z["[zlevel]"].hud_image)
		return null

	var/hash = "[zlevel]-[flags]-[!!live]-[!!popup]-[!!drawing]-[!!ceiling]"
	// The hunter globe also uses all marker flags. Only ghosts can request all hives' terrain.
	if(flags == MINIMAP_FLAG_ALL)
		hide_resin = !observer || hide_resin
	else
		hide_resin = hide_resin && !!get_minimap_hive_flag(flags)
	if(hide_resin)
		hash += "-no-resin"
	if(coordinate_console)
		hash += "-overwatch-[REF(coordinate_console)]"
	if(cic_drawings_visible)
		hash += "-cic"

	if(for_client)
		uncached = TRUE
	var/atom/movable/screen/minimap/map
	if(!uncached)
		map = hashed_minimaps[hash]
	if(!map)
		map = new(null, null, zlevel, flags, live, popup, drawing, hide_resin)
		map.coordinate_console = coordinate_console
		map.is_cic_minimap = cic_drawings_visible
		// A level or overlay variant first opened after publication missed the live refresh.
		if(live && drawing)
			map.update_drawing_overlay(show_cic_drawings = cic_drawings_visible)
		if(uncached)
			map.warning_client = for_client
		if(!map.icon)
			CRASH("Empty and unusable minimap generated for '[hash]'")
		if(!uncached)
			hashed_minimaps[hash] = map
		if(ceiling)
			var/icon/ceiling_overlay = create_ceiling_overlay(zlevel)
			if(ceiling_overlay)
				if(!map.hide_resin && (map.hive_flag || map.is_observer_minimap))
					map.ceiling_overlay = image(ceiling_overlay, layer = BELOW_FLOAT_LAYER)
					map.overlays += map.ceiling_overlay
				else
					map.add_filter("ceiling_protection", 9, layering_filter(icon = ceiling_overlay, blend_mode = BLEND_OVERLAY))
		if(!live && !popup)
			client_minimap_copies += map
			RegisterSignal(map, COMSIG_PARENT_QDELETING, PROC_REF(remove_client_copy))
			if(drawing)
				apply_published_map(map)
	map.update_fire_support_warnings()
	return map

/// Clears all current drawings and labels for the provided `zlevels` (list or singular z) and `minimap_flag`
/datum/controller/subsystem/minimaps/proc/clear_drawings_and_labels(list/zlevels, minimap_flag)
	if(!islist(zlevels))
		zlevels = list(zlevels)

	for(var/z in zlevels)
		var/image/selected_drawing_image = get_drawing_image(z, minimap_flag)
		selected_drawing_image?.icon = icon('icons/ui_icons/minimap.dmi')
		var/hash = "[z]-[minimap_flag]"
		clear_map_annotations(transmitted_drawings, hash, frozen_overlay_states[hash])
		clear_map_annotations(cic_drawings, hash)
		clear_map_annotations(drawn_images, hash)

	// Clearing annotations must not replace the last published positions.
	refresh_published_maps(minimap_flag)

/// Faction keys may share a numeric prefix, e.g. 1 and 128.
/datum/controller/subsystem/minimaps/proc/clear_map_annotations(list/drawings, hash, list/frozen)
	for(var/key in drawings)
		if(!is_map_annotation(key, hash))
			continue
		if(frozen)
			frozen -= drawings[key]
		drawings -= key

///fetches the drawing icon for a minimap flag and returns it, creating it if needed. assumes minimap_flag is ONE flag
/datum/controller/subsystem/minimaps/proc/get_drawing_image(zlevel, minimap_flag)
	var/hash = "[zlevel]-[minimap_flag]"
	if(cic_drawings[hash])
		return cic_drawings[hash]
	var/image/blip = new // could use MA but yolo
	blip.icon = icon('icons/ui_icons/minimap.dmi')
	cic_drawings[hash] = blip
	return blip

/// Keep the drawing's lower-left origin when exporting the editable canvas to map pixels.
/datum/controller/subsystem/minimaps/proc/get_drawing_snapshot(image/drawing)
	var/icon/snapshot = icon(drawing.icon)
	snapshot.Crop(1, 1, MINIMAP_PIXEL_SIZE, MINIMAP_PIXEL_SIZE)
	return snapshot

///Default HUD screen minimap object
/atom/movable/screen/minimap
	name = "Minimap"
	icon = null
	icon_state = ""
	layer = TACMAP_LAYER
	plane = TACMAP_PLANE
	screen_loc = "1,1"
	appearance_flags = TILE_BOUND|PIXEL_SCALE
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	del_on_map_removal = FALSE
	/// How many pixels to shift each update
	var/shift_size = 8
	/// The horizontal max for this map (set at Initialize)
	var/x_max = 1
	/// The vertical max for this map (set at Initialize)
	var/y_max = 1
	/// The current x pixel shift
	var/cur_x_shift = 0
	/// The current y pixel shift
	var/cur_y_shift = 0
	/// Whether the horizontal shift is currently pushing the map westward
	var/west_x_shift = TRUE
	/// Whether the vertical shift is currently pushing the map southward
	var/south_y_shift = TRUE
	/// Is the minimap live
	var/live
	/// Minimap flags
	var/minimap_flags
	/// Single owning hive, excluding extra endgame faction flags.
	var/hive_flag
	/// Minimap target
	var/target
	/// Is drawing enbabled
	var/drawing
	/// Is this a CIC minimap
	var/is_cic_minimap = FALSE
	/// Is this an observer minimap
	var/is_observer_minimap = FALSE
	/// Current drawing overlays for cleanup
	var/list/current_drawing_overlays = list()
	/// Incoming strike coverage, excluded from cic tacmap updates
	var/list/fire_support_warning_overlays = list()
	/// Owner of a personal map, console minimaps don't apply to the shared minimap
	var/client/warning_client
	/// Native viewers and their optional private marker HUD layers.
	var/list/personal_marker_layers
	/// Clients displaying a live hive or observer map.
	var/list/client/terrain_viewers
	/// Shared maps are cached separately for each overlay setting.
	var/hide_resin = FALSE
	/// Draw roof coverage above resin chunks and below markers, independently of published snapshots.
	var/image/ceiling_overlay
	/// Weak targets and their displayed coordinates, updated only when the map redraws.
	var/list/hive_blips
	/// Whether refresh eligibility is determined by the registered popout viewers
	var/track_popout_viewers = FALSE
	/// Clients currently displaying the popout map
	var/list/client/popout_viewers = list()
	/// OW console supplying squad specific saved coords
	var/obj/structure/machinery/computer/overwatch/coordinate_console
	/// Saved coords currently applied to this map
	var/list/saved_coordinate_overlays = list()
	/// Coords mapped to reusable markers
	var/list/saved_coordinate_cache = list()
	/// Active CAS signals visible to this dropship
	var/list/cas_signal_overlays = list()
	/// Max ratio to x_max/y_max you can scroll the map to
	var/max_scroll_ratio = 0.8

	var/atom/movable/screen/minimap_tool/draw_tool/active_draw_tool
	/// List of turfs that have labels attached to them. kept around so it can be cleared
	var/list/turf/labelled_turfs = list()

/atom/movable/screen/minimap/MouseWheel(delta_x, delta_y, location, control, params)
	var/mob/user = usr
	var/list/mods = params2list(params)

	if(!user)
		return

	var/atom/movable/screen/plane_master/minimap/plane_master = user.hud_used.plane_masters["[TACMAP_PLANE]"]

	if(!plane_master)
		return

	var/matrix/transform = plane_master.transform

	if(!transform)
		plane_master.transform = matrix()

	var/shift_click = mods[SHIFT_CLICK]
	var/x_shift = plane_master.cur_x_shift
	var/max_x_shift = x_max * max_scroll_ratio
	var/y_shift = plane_master.cur_y_shift
	var/max_y_shift = y_max * max_scroll_ratio

	// Out of bounds checks
	if(x_shift > max_x_shift && (shift_click ? delta_y < 0 : delta_x < 0) || x_shift < max_x_shift * -1 && (shift_click ? delta_y > 0 : delta_x > 0))
		return

	if(y_shift > max_y_shift && (shift_click ? delta_x < 0 : delta_y < 0) || y_shift < max_y_shift * -1 && (shift_click ? delta_x > 0 : delta_y > 0))
		return

	if(shift_click)
		transform.Translate(delta_y / 32, delta_x / 32)
		plane_master.cur_x_shift -= delta_y / 32
		plane_master.cur_y_shift -= delta_x / 32
	else
		transform.Translate(delta_x / 32, delta_y / 32)
		plane_master.cur_x_shift -= delta_x / 32
		plane_master.cur_y_shift -= delta_y / 32

	plane_master.transform = transform

/atom/movable/screen/minimap/Initialize(mapload, datum/hud/hud_owner, target, minimap_flags, live = TRUE, popup = FALSE, drawing = TRUE, hide_resin = FALSE)
	. = ..()
	if(!SSminimaps.minimaps_by_z["[target]"])
		return

	icon = SSminimaps.minimaps_by_z["[target]"].hud_image
	src.drawing = drawing
	src.minimap_flags = minimap_flags
	hive_flag = get_minimap_hive_flag(minimap_flags)
	src.hide_resin = hide_resin
	src.target = target
	src.live = live
	// Set observer flag based on flags
	if(minimap_flags == MINIMAP_FLAG_ALL)
		src.is_observer_minimap = TRUE
	if(live)
		SSminimaps.add_to_updaters(src, minimap_flags, target, drawing, labels=drawing)
		if(!is_observer_minimap)
			var/datum/minimap_updater/updater = SSminimaps.updaters_by_datum[src]
			updater.apply_live_blips(src)

	x_max = SSminimaps.minimaps_by_z["[target]"].x_max
	y_max = SSminimaps.minimaps_by_z["[target]"].y_max

	apply_minimap_filters()

/// Xeno minimap texture
/atom/movable/screen/minimap/proc/hive_minimap_texture()
	RETURN_TYPE(/icon)
	var/static/icon/texture
	if(texture)
		return texture

	var/list/tiles = list()
	for(var/variant in 0 to 15)
		tiles += icon('icons/mob/xenos/weeds.dmi', "weed[variant]")
	texture = icon('icons/ui_icons/minimap.dmi')
	texture.Crop(1, 1, MINIMAP_PIXEL_SIZE, MINIMAP_PIXEL_SIZE)
	var/last_tile = ceil(MINIMAP_PIXEL_SIZE / world.icon_size) - 1
	for(var/x in 0 to last_tile)
		for(var/y in 0 to last_tile)
			var/index = (x + 5 * y) % length(tiles)
			texture.Blend(tiles[index + 1], ICON_OVERLAY, x * world.icon_size + 1, y * world.icon_size + 1)

	texture.MapColors(0,0,0,0, 0,0,0,0, 0,0,0,-1.5, 1,1,1,0.22, 0,0,0,0)
	return texture

/atom/movable/screen/minimap/proc/apply_minimap_filters()
	add_filter("border_outline", 1, outline_filter(2, COLOR_BLACK))
	if(hive_flag)
		var/glow_color = "#9854c299"
		add_filter("map_glow", 2, drop_shadow_filter(x = 0, y = 0, size = 3, offset = 1, color = glow_color))
		add_filter("hive_veins", 3, layering_filter(icon = hive_minimap_texture(), color = "#be8aee6b", blend_mode = BLEND_INSET_OVERLAY))
		animate(get_filter("map_glow"), color = "#cf9affd9", time = 2 SECONDS, easing = SINE_EASING, loop = -1)
		animate(color = glow_color, time = 2 SECONDS, easing = SINE_EASING)
		return

	add_filter("map_glow", 2, drop_shadow_filter(x = 0, y = 0, size = 3, offset = 1, color = "#c0f7ff"))
	add_filter("overlay1", 3, layering_filter(x = -480, y = 0, icon = 'icons/mob/hud/minimap_overlay.dmi', blend_mode = BLEND_INSET_OVERLAY))
	add_filter("overlay2", 4, layering_filter(x = 0, y = 0, icon = 'icons/mob/hud/minimap_overlay.dmi', blend_mode = BLEND_INSET_OVERLAY))
	add_filter("overlay3", 5, layering_filter(x = -480, y = 480, icon = 'icons/mob/hud/minimap_overlay.dmi', blend_mode = BLEND_INSET_OVERLAY))
	add_filter("overlay4", 6, layering_filter(x = 0, y = 480, icon = 'icons/mob/hud/minimap_overlay.dmi', blend_mode = BLEND_INSET_OVERLAY))
	add_filter("overlay5", 7, layering_filter(x = 480, y = 0, icon = 'icons/mob/hud/minimap_overlay.dmi', blend_mode = BLEND_INSET_OVERLAY))
	add_filter("overlay6", 8, layering_filter(x = 480, y = 480, icon = 'icons/mob/hud/minimap_overlay.dmi', blend_mode = BLEND_INSET_OVERLAY))

/// client ceiling layer for minimaps embedded in a console
/atom/movable/screen/minimap_ceiling_layer
	name = ""
	plane = TACMAP_PLANE
	layer = TACMAP_LAYER + 0.1
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blend_mode = BLEND_OVERLAY
	appearance_flags = NONE
	var/target_zlevel
	var/enabled = FALSE

/atom/movable/screen/minimap_ceiling_layer/Initialize(mapload, map_ref, target_zlevel, matrix/map_transform)
	. = ..()
	src.target_zlevel = target_zlevel
	assigned_map = map_ref
	screen_loc = "[map_ref]:1,1"
	transform = map_transform

/atom/movable/screen/minimap_ceiling_layer/proc/set_enabled(new_enabled)
	enabled = new_enabled
	if(!enabled)
		icon = null
		return

	var/datum/hud_displays/hud_data = SSminimaps.minimaps_by_z["[target_zlevel]"]
	icon = hud_data?.cached_ceiling_overlay

/// Updates drawing overlay for this minimap based on what drawings should be visible
/atom/movable/screen/minimap/proc/update_drawing_overlay(show_cic_drawings = FALSE)
	clear_drawing_overlays()

	if(!drawing)
		return

	var/list/drawing_images = list()

	// Add CIC drawings if this map should see them
	if(show_cic_drawings)
		for(var/flag in bitfield2list(minimap_flags))
			if(SSminimaps.cic_drawings["[target]-[flag]"])
				drawing_images += SSminimaps.cic_drawings["[target]-[flag]"]
			// Add all labels for this z-level and flag combination
			for(var/key in SSminimaps.cic_drawings)
				if(string_starts_with(key, "[target]-[flag]label-"))
					drawing_images += SSminimaps.cic_drawings[key]
	else
		// Add transmitted drawings
		for(var/flag in bitfield2list(minimap_flags))
			if(SSminimaps.transmitted_drawings["[target]-[flag]"])
				drawing_images += SSminimaps.transmitted_drawings["[target]-[flag]"]
			// Add all transmitted labels for this z-level and flag combination
			for(var/key in SSminimaps.transmitted_drawings)
				if(string_starts_with(key, "[target]-[flag]label-"))
					drawing_images += SSminimaps.transmitted_drawings[key]

	if(length(drawing_images))
		// Apply drawing images as overlays directly
		overlays += drawing_images
		current_drawing_overlays = drawing_images

/// Clears all overlays from current_drawing_overlays from this minimap and resets current_drawing_overlays
/atom/movable/screen/minimap/proc/clear_drawing_overlays()
	if(length(current_drawing_overlays))
		overlays -= current_drawing_overlays
		current_drawing_overlays = list()

/atom/movable/screen/minimap/Destroy()
	SSminimaps.hashed_minimaps -= src
	warning_client = null
	coordinate_console = null
	for(var/client/viewer as anything in personal_marker_layers)
		release_personal_markers(viewer)
	personal_marker_layers = null
	terrain_viewers = null
	hive_blips = null
	popout_viewers = null
	fire_support_warning_overlays = null
	saved_coordinate_overlays = null
	saved_coordinate_cache = null
	cas_signal_overlays = null
	return ..()

/atom/movable/screen/minimap/clicked(mob/user, list/mods)
	// Maps are shared. Only notify the player who clicked, including on a popout.
	SEND_SIGNAL(user, COMSIG_MOB_MINIMAP_SCREEN_CLICKED, src, mods, text2num(mods[ICON_X]), text2num(mods[ICON_Y]))
	return TRUE

/// Only interactive hive markers need a target. Tunnel targets survive publication.
/image/hive_minimap_blip
	var/datum/weakref/hive_target

/image/hive_minimap_blip/tunnel

/// A tunnel can be selected from the published map while it still belongs to the hive.
/image/hive_minimap_blip/tunnel/minimap_snapshot()
	var/image/hive_minimap_blip/tunnel/snapshot = new
	snapshot.hive_target = hive_target
	return ..(snapshot)

/// Live marker images move between redraws. Keep hit testing aligned with the displayed frame.
/atom/movable/screen/minimap/proc/set_visible_blips(list/blips)
	if(!live && hide_resin)
		// Never mutate the shared snapshot when a viewer hides terrain.
		blips = blips.Copy()
		for(var/image/hive_minimap_chunk/chunk in blips)
			blips -= chunk
	overlays = blips
	if(ceiling_overlay)
		overlays += ceiling_overlay
	if(!hive_flag)
		return
	hive_blips = list()
	for(var/image/hive_minimap_blip/blip in blips)
		if(!blip.hive_target)
			continue
		hive_blips += blip.hive_target
		hive_blips += blip.pixel_x
		hive_blips += blip.pixel_y

/atom/movable/screen/minimap/proc/hive_target_at_pixel(mob/living/carbon/xenomorph/viewer, click_x, click_y, tunnels = FALSE)
	RETURN_TYPE(/atom)
	var/atom/closest
	var/best_distance = INFINITY
	for(var/index in 1 to length(hive_blips) step 3)
		var/distance = blip_distance(click_x, click_y, hive_blips[index + 1], hive_blips[index + 2])
		if(distance >= best_distance)
			continue
		var/datum/weakref/target_ref = hive_blips[index]
		var/atom/candidate = target_ref.resolve()
		if(!candidate || candidate == viewer)
			continue
		if(tunnels)
			var/obj/structure/tunnel/tunnel = candidate
			if(!istype(tunnel) || tunnel.hive != viewer.hive || tunnel.z != target)
				continue
		else if(istype(candidate, /mob/hologram/queen))
			if(viewer == viewer.hive.living_xeno_queen || candidate != viewer.hive.get_queen_eye())
				continue
		else
			var/mob/living/carbon/xenomorph/sister = candidate
			if(!viewer.can_watch_sister(sister))
				continue
		closest = candidate
		best_distance = distance
	return closest

/// Blips are image overlays, so the map receives the click. Prefer the nearest eligible overlapping marker.
/atom/movable/screen/minimap/proc/blip_distance(click_x, click_y, blip_x, blip_y)
	var/dx = abs(click_x - blip_x - MINIMAP_BLIP_CENTER)
	var/dy = abs(click_y - blip_y - MINIMAP_BLIP_CENTER)
	if(dx > MINIMAP_BLIP_RADIUS || dy > MINIMAP_BLIP_RADIUS)
		return INFINITY
	return dx * dx + dy * dy

/atom/movable/screen/minimap/proc/xeno_ctrl_click(mob/living/carbon/xenomorph/viewer, click_x, click_y)
	if(!hive_flag || hive_flag != viewer.hive?.minimap_type || !(src in viewer.client?.screen) || viewer.client.active_draw_tool)
		return
	var/obj/structure/tunnel/origin = viewer.loc
	if(istype(origin))
		var/obj/structure/tunnel/destination = hive_target_at_pixel(viewer, click_x, click_y, tunnels = TRUE)
		if(destination)
			// Tunnel travel waits on do_after, so keep it out of the click signal handler.
			INVOKE_ASYNC(origin, TYPE_PROC_REF(/obj/structure/tunnel, travel_to), viewer, destination)
			return

	if(!live || !viewer.check_state(TRUE) || should_block_game_interaction(viewer))
		return
	var/mob/selection = hive_target_at_pixel(viewer, click_x, click_y)
	if(selection)
		if(istype(selection, /mob/hologram/queen))
			viewer.overwatch(viewer.hive.living_xeno_queen, watch_eye = selection)
		else
			viewer.overwatch(selection)
		return

	if(viewer != viewer.hive.living_xeno_queen)
		return
	var/mob/hologram/queen/eye = viewer.hive.get_queen_eye()
	if(!eye)
		return
	if(!eye.jump_to_weeds(viewer, turf_at_pixel(click_x, click_y)))
		to_chat(viewer, SPAN_XENOWARNING("We can only move our Eye to our hive's weeds on this map."))
		return

	if(assigned_map)
		return
	var/mob/living/carbon/xenomorph/queen/queen = viewer
	if(istype(queen) && (queen in queen.tacmap?.interactees))
		queen.tacmap.on_unset_interaction(queen)
		return
	var/datum/action/minimap/action = viewer.minimap_ref?.resolve()
	if(action?.map == src)
		action.toggle_minimap(FALSE)

/// Icon coordinates already account for panning and the popout's transform.
/atom/movable/screen/minimap/proc/turf_at_pixel(pixel_x, pixel_y)
	RETURN_TYPE(/turf)
	if(pixel_x < 1 || pixel_y < 1 || pixel_x > MINIMAP_PIXEL_SIZE || pixel_y > MINIMAP_PIXEL_SIZE)
		return
	var/datum/hud_displays/display = SSminimaps.minimaps_by_z["[target]"]
	if(!display?.hud_image)
		return
	var/tile_x = floor((pixel_x - display.x_offset) / MINIMAP_SCALE)
	var/tile_y = floor((pixel_y - display.y_offset) / MINIMAP_SCALE)
	return locate(tile_x, tile_y, target)

/atom/movable/screen/minimap_locator
	name = "You are here"
	icon = 'icons/ui_icons/map_blips.dmi'
	icon_state = "locator"
	plane = TACMAP_PLANE
	layer = INTRO_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/atom/movable/screen/minimap/current_map
	var/atom/movable/currently_tracking
	var/shift_x = 0
	var/shift_y = 0
	var/mob/living/carbon/owner = null //null so the owner is the thing we track first

///Get the current x and y shift and mover of the minimap
/atom/movable/screen/minimap_locator/proc/link_locator(action_map, atom/movable/mover)
	if(action_map)
		current_map = action_map
	if(mover)
		currently_tracking = mover
		if(!owner)
			owner = mover
	shift_x = current_map.cur_x_shift
	shift_y = current_map.cur_y_shift

///updates the screen loc of the locator so that it's on the movers location on the minimap
/atom/movable/screen/minimap_locator/proc/update(atom/movable/mover, atom/oldloc, direction)
	SIGNAL_HANDLER
	link_locator()
	icon_state = (isxeno(currently_tracking) && istype(currently_tracking.loc, /obj/structure/tunnel)) ? "border" : initial(icon_state)
	var/turf/mover_turf = get_turf(currently_tracking)
	var/x_coord = mover_turf.x * MINIMAP_SCALE
	var/y_coord = mover_turf.y * MINIMAP_SCALE
	x_coord += SSminimaps.minimaps_by_z["[mover_turf.z]"].x_offset - shift_x
	y_coord += SSminimaps.minimaps_by_z["[mover_turf.z]"].y_offset - shift_y
	// + 1 because tiles start at 1
	var/x_tile = FLOOR(x_coord/32, 1) + 1
	var/x_pixel = x_coord % 32 - MINIMAP_BLIP_RADIUS
	var/y_tile = FLOOR(y_coord/32, 1) + 1
	var/y_pixel = y_coord % 32 - MINIMAP_BLIP_RADIUS
	screen_loc = "[x_tile]:[x_pixel],[y_tile]:[y_pixel]"


/**
 * Action that gives the owner access to the minimap pool
 */
/datum/action/minimap
	name = "Toggle Minimap"
	action_icon_state = "minimap"
	/// Ceiling overlay action matching this minimap's HUD.
	var/ceiling_action_type = /datum/action/minimap_ceiling
	///Flags to allow the owner to see others of this type
	var/minimap_flags = MINIMAP_FLAG_ALL
	///marker flags this will give the target, mostly used for marine minimaps
	var/marker_flags = MINIMAP_FLAG_ALL
	///boolean as to whether the minimap is currently shown
	var/minimap_displayed = FALSE
	///Minimap object we'll be displaying - Generally you should use change_map() to set this not set it directly
	var/atom/movable/screen/minimap/map
	///Overrides what the locator tracks aswell what z the map displays as opposed to always tracking the minimap's owner. Default behavior when null.
	var/atom/movable/locator_override
	///Minimap "You are here" indicator for when it's up
	var/atom/movable/screen/minimap_locator/locator
	///Sets a fixed z level to be tracked by this minimap action instead of being influenced by the owner's / locator override's z level.
	var/default_overwatch_level = 0
	/// Is it live
	var/live = FALSE
	/// Can it see tacmap drawings
	var/drawing = TRUE
	/// Is this a CIC map
	var/is_cic_minimap = FALSE
	/// List of paths to the kinds tools we will be using (static because nothing changes it ATM)
	var/static/list/atom/movable/screen/tool_paths = list(
		/atom/movable/screen/minimap_tool/up/simple,
		/atom/movable/screen/minimap_tool/down/simple,
		/atom/movable/screen/minimap_tool/change_map,
		)
	/// LAZYLIST of references to the tools we will be using
	var/list/atom/movable/screen/minimap_tool/tool_references = null

/datum/action/minimap/New(Target, new_minimap_flags, new_marker_flags)
	. = ..()
	locator = new
	if(new_minimap_flags)
		minimap_flags = new_minimap_flags
	if(new_marker_flags)
		marker_flags = new_marker_flags

/datum/action/minimap/Destroy()
	. = ..() // Parent will perform remove_from
	map = null
	locator_override = null
	QDEL_NULL(locator)
	QDEL_NULL_LIST(tool_references)

/datum/action/minimap/action_activate()
	. = ..()
	// Try to initialize map if it doesn't exist
	if(!map)
		try_initialize_map()
		if(!map)
			to_chat(owner, SPAN_WARNING("Minimap data is not available for this area."))
			return FALSE

	if(!minimap_displayed)
		if(!isobserver(owner) && owner.is_mob_incapacitated())
			return FALSE
		if(owner.client?.using_tacmap())
			to_chat(owner, SPAN_WARNING("You're already using a tacmap. Close it to open another one."))
			return FALSE

	return toggle_minimap()

/// SIGNAL_HANDLER for COMSIG_MOB_GHOSTIZE and COMSIG_PARENT_QDELETING to close the tacmap
/datum/action/minimap/proc/on_mob_lost(mob/user)
	SIGNAL_HANDLER
	toggle_minimap(force_state=FALSE)

/// Toggles the minimap, has a variable to force on or off (most likely only going to be used to close it)
/datum/action/minimap/proc/toggle_minimap(force_state)
	// No force state? Invert the current state
	if(isnull(force_state))
		force_state = !minimap_displayed
	if(force_state == minimap_displayed)
		return FALSE
	if(force_state)
		if(owner.client?.using_main_tacmap || (map in owner.client?.screen))
			to_chat(owner, SPAN_WARNING("You already have a minimap open!"))
			return FALSE
		if(!attempt_to_get_map())
			return FALSE
		var/atom/movable/owner_eye = get_locator_eye()
		if(!locator_override && owner_eye == owner && ismovableatom(owner.loc) && !istype(owner.loc, /obj/structure/tunnel))
			override_locator(owner.loc)
		var/atom/movable/tracking = locator_override || owner_eye
		if(owner.client)
			RegisterSignal(owner.client, COMSIG_CLIENT_MINIMAP_OVERLAY_CHANGED, PROC_REF(on_overlay_change))
			RegisterSignal(owner.client, COMSIG_CLIENT_EYE_CHANGED, PROC_REF(on_update_eye))
			if(tool_references)
				owner.client.remove_from_screen(tool_references)
				QDEL_NULL_LIST(tool_references)
			for(var/path in get_tool_paths())
				LAZYADD(tool_references, new path(null, map.target, minimap_flags, map, null))
			owner.client.add_to_screen(tool_references)
			map.show_to(owner.client)
			owner.client.add_to_screen(locator)
		track_locator(tracking)
		owner.set_minimap_overlay_actions(TRUE)
		RegisterSignal(owner, list(COMSIG_MOB_GHOSTIZE, COMSIG_PARENT_QDELETING), PROC_REF(on_mob_lost))
	else
		var/atom/movable/tracking = locator.currently_tracking
		if(owner.client)
			owner.client.remove_from_screen(locator)
			map?.hide_from(owner.client)
			owner.client.remove_from_screen(tool_references)
			QDEL_NULL_LIST(tool_references)
			UnregisterSignal(owner.client, list(COMSIG_CLIENT_MINIMAP_OVERLAY_CHANGED, COMSIG_CLIENT_EYE_CHANGED))
		owner.set_minimap_overlay_actions(FALSE)
		if(locator_override)
			clear_locator_override(reset_to_owner = FALSE)
		if(tracking)
			locator.UnregisterSignal(tracking, COMSIG_MOVABLE_MOVED)
			UnregisterSignal(tracking, COMSIG_MOVABLE_Z_CHANGED)
		locator.currently_tracking = null
		UnregisterSignal(owner, list(COMSIG_MOB_GHOSTIZE, COMSIG_PARENT_QDELETING))
	minimap_displayed = force_state
	return TRUE

/// A tunnel becomes the client's eye, but the occupant is what moves between tunnels.
/datum/action/minimap/proc/get_locator_eye()
	RETURN_TYPE(/atom/movable)
	var/atom/eye = owner.client?.get_eye()
	if(!ismovableatom(eye) || (eye == owner.loc && istype(eye, /obj/structure/tunnel)))
		return owner
	return eye

/// SIGNAL_HANDLER for COMSIG_CLIENT_EYE_CHANGED to override_locator to the new eye
/datum/action/minimap/proc/on_update_eye()
	SIGNAL_HANDLER
	override_locator()

/// Refresh both viewer preferences without losing the tracked eye or the selected level.
/datum/action/minimap/proc/on_overlay_change(client/target)
	SIGNAL_HANDLER
	if(minimap_displayed && map)
		change_map(SSminimaps.fetch_viewer_minimap(target, map.target, map.minimap_flags, map.live, map.drawing))

/// Call this to alter the map so screen can be hidden/shown to owner, locator updated, etc.
/// Returns TRUE if a change occured
/datum/action/minimap/proc/change_map(atom/movable/screen/minimap/new_linked_map)
	if(map == new_linked_map)
		return FALSE
	. = TRUE

	if(minimap_displayed)
		if(!new_linked_map)
			toggle_minimap(FALSE)
		else if(owner.client)
			map?.hide_from(owner.client)

	map = new_linked_map

	if(map && minimap_displayed && owner.client)
		map.show_to(owner.client)
		locator.link_locator(map)
		locator.update()
		for(var/atom/movable/screen/minimap_tool/tool in owner.client.screen)
			tool.linked_map = map

/datum/action/minimap/proc/get_tool_paths()
	RETURN_TYPE(/list)
	return tool_paths

/// Move both subscriptions together before switching levels, so closing the map always cleans up the right target.
/datum/action/minimap/proc/track_locator(atom/movable/new_track)
	var/atom/movable/tracking = locator.currently_tracking
	if(tracking == new_track || QDELETED(new_track))
		return
	var/turf/new_turf = get_turf(new_track)
	if(!new_turf)
		return
	var/turf/old_turf = get_turf(tracking)
	if(tracking)
		locator.UnregisterSignal(tracking, COMSIG_MOVABLE_MOVED)
		UnregisterSignal(tracking, COMSIG_MOVABLE_Z_CHANGED)

	locator.link_locator(map, new_track)
	locator.RegisterSignal(new_track, COMSIG_MOVABLE_MOVED, TYPE_PROC_REF(/atom/movable/screen/minimap_locator, update))
	RegisterSignal(new_track, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_z_change))
	if(minimap_displayed && old_turf?.z != new_turf.z)
		on_z_change(new_track, old_turf?.z, new_turf.z)
	if(locator.currently_tracking)
		locator.update(new_track)

/// A vehicle may override the eye even while the map is closed.
/datum/action/minimap/proc/override_locator(atom/movable/to_track)
	var/atom/movable/owner_eye = get_locator_eye()
	if(locator_override)
		clear_locator_override(reset_to_owner = FALSE)
	if(to_track && to_track != owner_eye)
		locator_override = to_track
		RegisterSignal(to_track, COMSIG_PARENT_QDELETING, PROC_REF(on_locator_override_deletion))
		RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_exit_check))
	if(minimap_displayed)
		track_locator(locator_override || owner_eye)

/// SIGNAL_HANDLER for the owner triggering COMSIG_MOVABLE_MOVED to clear the locator override
/datum/action/minimap/proc/on_exit_check(atom/movable/source, oldloc, direction, Forced)
	SIGNAL_HANDLER
	clear_locator_override()

/// SIGNAL_HANDLER for COMSIG_PARENT_QDELETING on the locator_override to clear the locator override
/datum/action/minimap/proc/on_locator_override_deletion(atom/source, forced)
	SIGNAL_HANDLER
	clear_locator_override()

/// Release the container override without subscribing to movement while the map is closed.
/datum/action/minimap/proc/clear_locator_override(reset_to_owner = TRUE)
	if(!locator_override)
		return
	UnregisterSignal(owner, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(locator_override, COMSIG_PARENT_QDELETING)
	locator_override = null
	if(reset_to_owner && minimap_displayed)
		track_locator(get_locator_eye())

/datum/action/minimap/proc/supports_resin_overlay()
	return FALSE

/datum/action/minimap/give_to(mob/mob)
	. = ..()
	try_initialize_map()

	give_action(mob, ceiling_action_type)
	if(supports_resin_overlay())
		give_action(mob, /datum/action/minimap_overlay/resin)
	mob.set_minimap_overlay_actions(FALSE)

/// Attempts to initialize the minimap object for current z-level
/datum/action/minimap/proc/try_initialize_map()
	// Check if subsystem is still initializing
	if(!SSminimaps.initialized)
		return FALSE

	if(!owner?.client)
		return FALSE

	var/atom/movable/tracking = locator_override || get_locator_eye()
	if(default_overwatch_level)
		if(default_overwatch_level <= 0 || default_overwatch_level > length(SSmapping.z_list))
			return FALSE
		// Try to trigger z-level loading if it doesn't exist
		if(!SSminimaps.minimaps_by_z["[default_overwatch_level]"])
			var/datum/space_level/z_level = SSmapping.z_list[default_overwatch_level]
			if(z_level)
				SSminimaps.load_new_z(null, z_level)
		if(!SSminimaps.minimaps_by_z["[default_overwatch_level]"])
			return FALSE
		change_map(SSminimaps.fetch_viewer_minimap(owner.client, default_overwatch_level, minimap_flags, live, drawing))
		if(!map)
			return FALSE
		return TRUE

	// Try to trigger z-level loading if it doesn't exist
	var/turf/tracking_turf = get_turf(tracking)
	if(!tracking_turf)
		return FALSE
	if(!SSminimaps.minimaps_by_z["[tracking_turf.z]"])
		if(!SSmapping.z_list || tracking_turf.z > length(SSmapping.z_list))
			return FALSE
		var/datum/space_level/z_level = SSmapping.z_list[tracking_turf.z]
		if(z_level)
			SSminimaps.load_new_z(null, z_level)
	if(!SSminimaps.minimaps_by_z["[tracking_turf.z]"])
		return FALSE
	// Only require hud_image for ground levels
	if(!SSminimaps.minimaps_by_z["[tracking_turf.z]"].hud_image && (is_ground_level(tracking_turf.z) || SSmapping.level_trait(tracking_turf.z, ZTRAIT_AWAY)))
		return FALSE
	change_map(SSminimaps.fetch_viewer_minimap(owner.client, tracking_turf.z, minimap_flags, live, drawing))
	if(!map) // Handle null return from fetch_minimap_object
		return FALSE
	return TRUE

/datum/action/minimap/remove_from(mob/mob)
	toggle_minimap(FALSE)
	if(supports_resin_overlay())
		remove_action(mob, /datum/action/minimap_overlay/resin)
	clear_locator_override(reset_to_owner = FALSE)
	return ..()

/// SIGNAL_HANDLER for COMSIG_MOVABLE_Z_CHANGED when the tracked atom changes zlevel to update the viewed map
/datum/action/minimap/proc/on_z_change(atom/movable/source, oldz, newz)
	SIGNAL_HANDLER

	if(minimap_displayed && !attempt_to_get_map())
		toggle_minimap(force_state = FALSE)

/datum/action/minimap/proc/attempt_to_get_map()
	var/turf/owner_turf = get_turf(locator_override || get_locator_eye())
	var/map_level = default_overwatch_level || owner_turf?.z
	var/datum/hud_displays/display = SSminimaps.minimaps_by_z["[map_level]"]
	if(!display?.hud_image)
		return null
	change_map(SSminimaps.fetch_viewer_minimap(owner.client, map_level, minimap_flags, live, drawing))
	return map

/datum/action/minimap/xeno
	icon_file = 'icons/mob/hud/actions_xeno.dmi'
	button_icon_state = "template_xeno"
	ceiling_action_type = /datum/action/minimap_ceiling/xeno
	minimap_flags = MINIMAP_FLAG_XENO
	live = FALSE
	drawing = TRUE

/datum/action/minimap/xeno/see_humans
	minimap_flags = MINIMAP_FLAG_CLF|MINIMAP_FLAG_USCM|MINIMAP_FLAG_WY|MINIMAP_FLAG_PMC|MINIMAP_FLAG_UPP

/datum/action/minimap/xeno/New(target, new_minimap_flags, new_marker_flags, hive_number)
	if(hive_number)
		minimap_flags = (minimap_flags & ~MINIMAP_FLAG_XENO) | get_minimap_flag_for_faction(hive_number)

	return ..()

/datum/action/minimap/xeno/give_to(mob/target)
	. = ..()
	if(isxeno(owner))
		var/mob/living/carbon/xenomorph/xeno_owner = owner
		RegisterSignal(xeno_owner, COMSIG_MOB_MINIMAP_SCREEN_CLICKED, PROC_REF(on_map_click))
		RegisterSignal(xeno_owner, COMSIG_XENO_SET_HIVE, PROC_REF(on_hive_change))
		if(xeno_owner.hive)
			RegisterSignal(xeno_owner.hive, COMSIG_HIVE_NEW_QUEEN, PROC_REF(on_new_queen))
			if(xeno_owner.hive.living_xeno_queen)
				RegisterSignal(xeno_owner.hive.living_xeno_queen, list(COMSIG_QUEEN_MOUNT_OVIPOSITOR, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR), PROC_REF(reset))

/datum/action/minimap/xeno/remove_from(mob/target)
	. = ..()
	if(isxeno(target))
		var/mob/living/carbon/xenomorph/xeno_owner = target
		UnregisterSignal(xeno_owner, list(COMSIG_XENO_SET_HIVE, COMSIG_MOB_MINIMAP_SCREEN_CLICKED))
		if(xeno_owner.hive)
			UnregisterSignal(xeno_owner.hive, COMSIG_HIVE_NEW_QUEEN)
			if(xeno_owner.hive.living_xeno_queen)
				UnregisterSignal(xeno_owner.hive.living_xeno_queen, list(COMSIG_QUEEN_MOUNT_OVIPOSITOR, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR))

/datum/action/minimap/xeno/proc/on_map_click(mob/living/carbon/xenomorph/viewer, atom/movable/screen/minimap/clicked_map, list/mods, click_x, click_y)
	SIGNAL_HANDLER
	if(mods[CTRL_CLICK] && mods[LEFT_CLICK] && !mods[SHIFT_CLICK] && !mods[ALT_CLICK])
		clicked_map.xeno_ctrl_click(viewer, click_x, click_y)

/// SIGNAL_HANDLER for COMSIG_XENO_SET_HIVE to update all signals and trigger a reset
/datum/action/minimap/xeno/proc/on_hive_change(mob/living/carbon/xenomorph/target, datum/hive_status/old_hive, datum/hive_status/new_hive)
	SIGNAL_HANDLER
	if(old_hive)
		UnregisterSignal(old_hive, COMSIG_HIVE_NEW_QUEEN)
		if(old_hive.living_xeno_queen)
			UnregisterSignal(old_hive.living_xeno_queen, list(COMSIG_QUEEN_MOUNT_OVIPOSITOR, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR))
	if(new_hive)
		RegisterSignal(new_hive, COMSIG_HIVE_NEW_QUEEN, PROC_REF(on_new_queen))
		if(new_hive.living_xeno_queen)
			RegisterSignal(new_hive.living_xeno_queen, list(COMSIG_QUEEN_MOUNT_OVIPOSITOR, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR), PROC_REF(reset))
		reset()

/// SIGNAL_HANDLER for COMSIG_HIVE_NEW_QUEEN to update ovi signals and on queen loss a reset
/datum/action/minimap/xeno/proc/on_new_queen(datum/hive_status/hive, mob/living/carbon/xenomorph/queen/new_queen)
	SIGNAL_HANDLER
	if(new_queen)
		RegisterSignal(new_queen, list(COMSIG_QUEEN_MOUNT_OVIPOSITOR, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR), PROC_REF(reset))
		return

	if(hive.living_xeno_queen)
		UnregisterSignal(hive.living_xeno_queen, list(COMSIG_QUEEN_MOUNT_OVIPOSITOR, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR))
	reset()

/// A popout can outlive the main editor window.
/datum/action/minimap/xeno/proc/close_queen_editor()
	var/mob/living/carbon/xenomorph/queen/queen = owner
	if(!istype(queen) || !queen.tacmap)
		return FALSE
	var/was_open = (queen in queen.tacmap.interactees)
	if(was_open)
		queen.tacmap.on_unset_interaction(queen)
	queen.tacmap.close_popout_tacmaps(queen)
	return was_open

/// Reopen an active map when the Queen mounts or dismounts the ovipositor.
/datum/action/minimap/xeno/proc/reset()
	SIGNAL_HANDLER
	var/had_tacmap_open = close_queen_editor()
	if(minimap_displayed)
		had_tacmap_open = TRUE
		toggle_minimap(FALSE)

	if(had_tacmap_open)
		action_activate()

/datum/action/minimap/xeno/action_activate()
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return
	if(close_queen_editor())
		return TRUE

	if(xeno.hive?.tacmap_requires_queen && (!xeno.hive.living_xeno_queen || xeno.hive.living_xeno_queen.stat == DEAD) && !isqueen(xeno))
		to_chat(xeno, SPAN_WARNING("Without a Queen, your connection to the hivemind is unable to focus like this!"))
		return

	return ..()

/datum/action/minimap/xeno/get_tool_paths()
	var/mob/living/carbon/xenomorph/queen/queen = owner
	if(istype(queen) && queen.ovipositor && queen.tacmap?.minimap_flag == minimap_flags)
		return tool_paths + /atom/movable/screen/minimap_tool/queen_draw
	return ..()

/datum/action/minimap/xeno/toggle_minimap(force_state)
	// No force state? Invert the current state
	if(isnull(force_state))
		force_state = !minimap_displayed

	if(force_state && isxeno(owner))
		var/mob/living/carbon/xenomorph/xeno = owner
		// Is a queen on ovi required for live tacmap?
		var/should_be_live = !xeno.hive.tacmap_live_requires_queen_ovi || !!xeno.hive.living_xeno_queen?.ovipositor || isqueen(xeno)
		// If live status changed, reset the map so it gets recreated with correct mode
		if(live != should_be_live)
			change_map(null)
			live = should_be_live

	return ..()

/datum/action/minimap/marine
	minimap_flags = MINIMAP_FLAG_USCM
	marker_flags = MINIMAP_FLAG_USCM

/datum/action/minimap/marine/live
	live = TRUE

/datum/action/minimap/marine/upp
	minimap_flags = MINIMAP_FLAG_UPP
	marker_flags = MINIMAP_FLAG_UPP

/datum/action/minimap/ai	//I'll keep this as seperate type despite being identical so it's easier if people want to make different aspects different.
	minimap_flags = MINIMAP_FLAG_USCM
	marker_flags = MINIMAP_FLAG_USCM

/datum/action/minimap/upp
	minimap_flags = MINIMAP_FLAG_UPP
	marker_flags = MINIMAP_FLAG_UPP

/datum/action/minimap/pmc
	minimap_flags = MINIMAP_FLAG_PMC
	marker_flags = MINIMAP_FLAG_PMC

/datum/action/minimap/xeno/supports_resin_overlay()
	return !!get_minimap_hive_flag(minimap_flags)

/datum/action/minimap/observer
	minimap_flags = MINIMAP_FLAG_ALL
	marker_flags = NONE
	live = TRUE
	drawing = FALSE

/datum/action/minimap/observer/give_to(mob/target)
	. = ..()
	RegisterSignal(target, COMSIG_MOB_MINIMAP_SCREEN_CLICKED, PROC_REF(on_map_click))

/datum/action/minimap/observer/remove_from(mob/target)
	UnregisterSignal(target, COMSIG_MOB_MINIMAP_SCREEN_CLICKED)
	return ..()

/datum/action/minimap/observer/proc/on_map_click(mob/dead/observer/viewer, atom/movable/screen/minimap/clicked_map, list/mods, click_x, click_y)
	SIGNAL_HANDLER
	if(!mods[CTRL_CLICK] || !minimap_displayed || clicked_map != map)
		return
	var/mob/target = map.orbit_target_at_pixel(click_x, click_y)
	var/turf/destination = map.turf_at_pixel(click_x, click_y)
	if(!target && !destination)
		return
	toggle_minimap(FALSE)
	if(target)
		viewer.ManualFollow(target)
	else
		viewer.abstract_move(destination)

/// Only inspect mob markers on this level when a ghost clicks, never hidden mobs on the turf.
/atom/movable/screen/minimap/proc/orbit_target_at_pixel(click_x, click_y)
	RETURN_TYPE(/mob)
	var/datum/hud_displays/display = SSminimaps.minimaps_by_z["[target]"]
	var/mob/closest
	var/best_distance = INFINITY
	for(var/flag in bitfield2list(minimap_flags))
		var/list/markers = display.images_assoc["[flag]"]
		for(var/mob/candidate in markers)
			var/image/blip = markers[candidate]
			var/distance = blip_distance(click_x, click_y, blip.pixel_x, blip.pixel_y)
			if(distance < best_distance)
				closest = candidate
				best_distance = distance
	for(var/image/hive_minimap_blip/eye as anything in display.queen_eye_blips(minimap_flags, target, watchable = TRUE))
		var/distance = blip_distance(click_x, click_y, eye.pixel_x, eye.pixel_y)
		if(distance < best_distance)
			closest = eye.hive_target.resolve()
			best_distance = distance
	return closest

/datum/action/minimap/observer/supports_resin_overlay()
	return TRUE

/// Keep overlay buttons next to the minimap after strain or caste changes.
/mob/proc/set_minimap_overlay_actions(visible)
	var/datum/action/minimap/map_action = locate() in actions
	var/list/controls = list()
	for(var/datum/action/minimap_overlay/control in actions)
		controls += control
	if(visible && map_action)
		actions -= controls
		actions.Insert(actions.Find(map_action) + 1, controls)
	for(var/datum/action/minimap_overlay/control as anything in controls)
		if(visible)
			control.unhide_from(src)
			control.update_button_icon()
		else
			control.hide_from(src)

/datum/action/minimap_overlay
	hidden = TRUE
	cooldown = 2 SECONDS
	var/overlay_name

/datum/action/minimap_overlay/proc/is_enabled()
	return FALSE

/datum/action/minimap_overlay/proc/toggle_overlay()
	return

/datum/action/minimap_overlay/update_button_icon()
	. = ..()
	if(button && owner?.client?.prefs)
		button.icon_state = is_enabled() ? "template_on" : (button_icon_state || "template")

/datum/action/minimap_overlay/action_activate()
	. = ..()
	if(!owner?.client?.prefs)
		return FALSE
	toggle_overlay()
	owner.client.prefs.save_preferences()
	to_chat(owner, SPAN_NOTICE("[overlay_name] overlay [is_enabled() ? "enabled" : "disabled"] on minimaps."))
	update_button_icon()
	SEND_SIGNAL(owner.client, COMSIG_CLIENT_MINIMAP_OVERLAY_CHANGED)
	return TRUE

/datum/action/minimap_ceiling
	parent_type = /datum/action/minimap_overlay
	name = "Toggle Minimap Ceiling Overlay"
	overlay_name = "Ceiling protection"
	action_icon_state = "minimap_ceiling"

/datum/action/minimap_ceiling/is_enabled()
	return owner.client.prefs.show_minimap_ceiling_protection

/datum/action/minimap_ceiling/toggle_overlay()
	owner.client.prefs.show_minimap_ceiling_protection = !is_enabled()

/datum/action/minimap_ceiling/xeno
	icon_file = 'icons/mob/hud/actions_xeno.dmi'
	button_icon_state = "template_xeno"

/datum/action/minimap_overlay/resin
	name = "Toggle Minimap Resin Overlay"
	overlay_name = "Weeds and resin"
	icon_file = 'icons/mob/hud/actions_xeno.dmi'
	button_icon_state = "template_xeno"
	action_icon_state = "minimap_resin"

/datum/action/minimap_overlay/resin/is_enabled()
	return !owner.client.prefs.hide_minimap_resin

/datum/action/minimap_overlay/resin/toggle_overlay()
	owner.client.prefs.hide_minimap_resin = is_enabled()

/atom/movable/screen/exit_map
	name = "Close Minimap"
	desc = "Close the minimap."
	icon = 'icons/ui_icons/minimap_buttons.dmi'
	icon_state = "close"
	screen_loc = "RIGHT,TOP"
	plane = ABOVE_TACMAP_PLANE
	layer = INTRO_LAYER
	var/datum/component/tacmap/linked_map

/atom/movable/screen/exit_map/Initialize(mapload, linked_map)
	. = ..()
	src.linked_map = linked_map

/atom/movable/screen/exit_map/MouseEntered(location, control, params)
	. = ..()
	add_filter("mouseover", 1, outline_filter(1, COLOR_WHITE))
	if(desc)
		openToolTip(usr, src, params, title = name, content = desc, special="offset_left")

/atom/movable/screen/exit_map/MouseExited(location, control, params)
	. = ..()
	remove_filter("mouseover")
	if(desc)
		closeToolTip(usr)

/atom/movable/screen/exit_map/clicked(mob/user, list/mods)
	linked_map.on_unset_interaction(user)
	return TRUE

/atom/movable/screen/minimap_tool
	icon = 'icons/ui_icons/minimap_buttons.dmi'
	layer = TACMAP_LAYER
	plane = ABOVE_TACMAP_PLANE
	///x offset of the minimap icon for this zlevel. mostly used for shorthand
	var/x_offset
	///y offset of the minimap icon for this zlevel. mostly used for shorthand
	var/y_offset
	///zlevel that this minimap tool applies to and which it will be drawing on
	var/zlevel
	/// active mouse icon when the tool is selected
	var/active_mouse_icon
	///one minimap flag that this tool will be drawing on
	var/minimap_flag
	/// reference to the icon we are manipulating when drawing, fetched during initialize
	var/image/drawn_image
	/// what minimap screen we drawing to
	var/atom/movable/screen/minimap/linked_map
	/// datum owner of this minimap tool
	var/datum/component/tacmap/owner

/atom/movable/screen/minimap_tool/Initialize(mapload, zlevel, minimap_flag, linked_map, owner)
	. = ..()
	src.owner = owner
	src.minimap_flag = minimap_flag
	src.zlevel = zlevel
	src.linked_map = linked_map
	if(SSminimaps.initialized)
		set_zlevel(zlevel, minimap_flag)
		return
	LAZYADDASSOCLIST(SSminimaps.earlyadds, "[zlevel]", CALLBACK(src, PROC_REF(set_zlevel), zlevel, minimap_flag))

/atom/movable/screen/minimap_tool/Destroy()
	drawn_image = null
	linked_map = null
	owner = null
	. = ..()

///Setter for the offsets of the x and y of drawing based on the input z, and the drawn_image
/atom/movable/screen/minimap_tool/proc/set_zlevel(zlevel, minimap_flag)
	x_offset = SSminimaps.minimaps_by_z["[zlevel]"] ? SSminimaps.minimaps_by_z["[zlevel]"].x_offset : 0
	y_offset = SSminimaps.minimaps_by_z["[zlevel]"] ? SSminimaps.minimaps_by_z["[zlevel]"].y_offset : 0
	drawn_image = SSminimaps.get_drawing_image(zlevel, minimap_flag)

/atom/movable/screen/minimap_tool/MouseEntered(location, control, params)
	. = ..()
	add_filter("mouseover", 1, outline_filter(1, COLOR_WHITE))
	if(desc)
		openToolTip(usr, src, params, title = name, content = desc, special="offset_left")

/atom/movable/screen/minimap_tool/MouseExited(location, control, params)
	. = ..()
	remove_filter("mouseover")
	if(desc)
		closeToolTip(usr)

/atom/movable/screen/minimap_tool/clicked(mob/user, list/mods)
	if(LAZYACCESS(mods, LEFT_CLICK))
		RegisterSignal(user, COMSIG_MOB_MOUSEDOWN, PROC_REF(on_mousedown))
		user.client.mouse_pointer_icon = active_mouse_icon
	return TRUE

/**
 * handles actions when the mouse is held down while the tool is active.
 * returns COMSIG_MOB_CLICK_CANCELED to continue handling, NONE to cancel
 */
/atom/movable/screen/minimap_tool/proc/on_mousedown(mob/source, atom/object, location, control, params)
	SIGNAL_HANDLER
	if(!(src in source.client.screen))
		UnregisterSignal(source, COMSIG_MOB_MOUSEDOWN)
		source.client.mouse_pointer_icon = null
		return NONE
	if(istype(object, /atom/movable/screen/minimap_tool) || istype(object, /atom/movable/screen/exit_map))
		linked_map.active_draw_tool = null
		UnregisterSignal(source, COMSIG_MOB_MOUSEDOWN)
		source.client.mouse_pointer_icon = null
		return NONE
	return COMSIG_MOB_CLICK_CANCELED

/atom/movable/screen/minimap_tool/draw_tool
	icon_state = "draw"
	desc = "Draw using a color. Drag to draw freely, middle click to place a dot. Middle click this button to unselect."
	// color that this draw tool will be drawing in
	color = COLOR_PINK
	///temporary existing list used to calculate a line between the start of a click and the end of a click
	var/list/starting_coords

	var/list/freedraw_queue = list()
	var/list/last_coords
	/// Width of the lines this is going to draw
	var/width = 0

	/// Whether we're drawing right now. Used to no-op clickdrag macros that we want to blackhole without deleting the verb from the client
	var/drawing

/atom/movable/screen/minimap_tool/draw_tool/clicked(mob/user, list/mods)
	. = ..()
	if(LAZYACCESS(mods, MIDDLE_CLICK))
		user.client.active_draw_tool = null
		linked_map.active_draw_tool = null
		winset(user, "drawingtools", "reset=true")
		return

	winset(user, "drawingtools", "parent=default;name=MouseDragMove;command=\".mouse-draw \[\[mapwindow.map.mouse-pos.x]] \[\[mapwindow.map.mouse-pos.y]] \[\[mapwindow.map.size.x]] \[\[mapwindow.map.size.y]] \[\[mapwindow.map.view-size.x]] \[\[mapwindow.map.view-size.y]]\"")
	add_verb(user.client, /client/proc/handle_draw)
	linked_map.active_draw_tool = src
	user.client.active_draw_tool = src

/client/var/atom/movable/screen/minimap_tool/draw_tool/active_draw_tool
/client/var/last_drawn
/client/proc/handle_draw(mouse_x as num, mouse_y as num, size_x as num, size_y as num, view_size_x as num, view_size_y as num)
	set instant = TRUE
	set category = null
	set hidden = TRUE
	set name = ".mouse-draw"

	if(!active_draw_tool)
		return

	if (!active_draw_tool.drawing)
		return

	mouse_y = size_y - mouse_y

	var/horizontal_letterbox = size_x - view_size_x
	var/vertical_letterbox = size_y - view_size_y

	if(horizontal_letterbox)
		mouse_x -= floor(horizontal_letterbox / 2)

	if(vertical_letterbox)
		mouse_y -= floor(vertical_letterbox / 2)

	mouse_x = floor(mouse_x * (SCREEN_PIXEL_SIZE / view_size_x))
	mouse_y = floor(mouse_y * (SCREEN_PIXEL_SIZE / view_size_y))

	if(mouse_x < 0 || mouse_y < 0)
		return

	active_draw_tool.freedraw_queue += vector(mouse_x, mouse_y)

	if(last_drawn == world.time)
		return
	last_drawn = world.time

	sleep(0) // to reschedule us to the end of the tick

	if(!mob)
		return
	active_draw_tool?.process_queue(mob)


/atom/movable/screen/minimap_tool/draw_tool/proc/process_queue(mob/user)
	var/icon/slate = icon(drawn_image.icon)
	var/first = TRUE
	var/atom/movable/screen/plane_master/minimap/plane_master = user.hud_used.plane_masters["[TACMAP_PLANE]"]

	if(!plane_master)
		return

	if(!last_coords)
		var/vector/first_in_queue = freedraw_queue[1]
		last_coords = list(first_in_queue.x + plane_master.cur_x_shift, first_in_queue.y + plane_master.cur_x_shift)
	else
		first = FALSE

	for(var/vector/vector in freedraw_queue)
		if(first)
			first = FALSE
			continue

		var/px = vector.x + plane_master.cur_x_shift
		var/py = vector.y + plane_master.cur_y_shift

		if(width)
			draw_line_width(last_coords, list(px, py), slate, width)
		else
			draw_line(last_coords, list(px, py), slate)
		last_coords = list(px, py)

	addtimer(VARSET_CALLBACK(src, last_coords, null), 2, TIMER_UNIQUE|TIMER_OVERRIDE)
	addtimer(VARSET_CALLBACK(src, freedraw_queue, list()), 2, TIMER_UNIQUE|TIMER_OVERRIDE)
	drawn_image.icon = slate
	SSminimaps.refresh_cic_drawing_overlays(zlevel, minimap_flag)
	freedraw_queue = list()

/atom/movable/screen/minimap_tool/draw_tool/on_mousedown(mob/source, atom/object, location, control, params)
	. = ..()
	if(!.)
		return

	// N.B. popup tacmap is a different control; we never want to receive drawing inputs from it.
	if (control != "mapwindow.map")
		drawing = FALSE
		return COMSIG_MOB_CLICK_CANCELED
	else
		drawing = TRUE

	var/atom/movable/screen/plane_master/minimap/plane_master = source.hud_used.plane_masters["[TACMAP_PLANE]"]

	if(!plane_master)
		return

	var/list/modifiers = params2list(params)
	var/list/pixel_coords = params2screenpixel(modifiers["screen-loc"])
	pixel_coords = list(pixel_coords[1] + plane_master.cur_x_shift, pixel_coords[2] + plane_master.cur_y_shift)
	if(modifiers[BUTTON] == MIDDLE_CLICK)
		var/icon/mona_lisa = icon(drawn_image.icon)
		mona_lisa.DrawBox(color, pixel_coords[1], pixel_coords[2], ++pixel_coords[1], ++pixel_coords[2])
		drawn_image.icon = mona_lisa
		SSminimaps.refresh_cic_drawing_overlays(zlevel, minimap_flag)
		return COMSIG_MOB_CLICK_CANCELED
	starting_coords = pixel_coords
	return COMSIG_MOB_CLICK_CANCELED

/atom/movable/screen/minimap_tool/draw_tool/proc/draw_line_width(list/start_coords, list/end_coords, icon/slate, width, draw_color = color)
	var/half_width = floor(width / 2)
	var/x1 = start_coords[1]
	var/x2 = end_coords[1]
	var/y1 = start_coords[2]
	var/y2 = end_coords[2]

	if(abs(x2 - x1) > abs(y2 - y1))
		for(var/offset in -half_width to half_width)
			draw_line(list(x1, y1+offset), list(x2, y2+offset), slate, draw_color)
	else
		for(var/offset in -half_width to half_width)
			draw_line(list(x1+offset, y1), list(x2+offset, y2), slate, draw_color)

	return slate

/// proc for drawing a line from list(startx, starty) to list(endx, endy) on the screen. yes this is aa ripoff of [/proc/getline]
/atom/movable/screen/minimap_tool/draw_tool/proc/draw_line(list/start_coords, list/end_coords, icon/slate, draw_color = color)
	// converts these into the unscaled minimap version so we have to do less calculating
	var/start_x = FLOOR(start_coords[1]/2, 1)
	var/start_y = FLOOR(start_coords[2]/2, 1)
	var/end_x = FLOOR(end_coords[1]/2, 1)
	var/end_y = FLOOR(end_coords[2]/2, 1)

	//special case 1, straight line
	if(start_x == end_x)
		slate.DrawBox(draw_color, start_x*2, start_y*2, start_x*2 + 1, end_y*2 + 1)
		return slate
	if(start_y == end_y)
		slate.DrawBox(draw_color, start_x*2, start_y*2, end_x*2 + 1, start_y*2 + 1)
		return slate

	slate.DrawBox(draw_color, start_x*2, start_y*2, start_x*2 + 1, start_y*2 + 1)

	var/abs_dx = abs(end_x - start_x)
	var/abs_dy = abs(end_y - start_y)
	var/sign_dx = ( ((end_x - start_x) > 0) - ((end_x - start_x) < 0) )
	var/sign_dy = ( ((end_y - start_y) > 0) - ((end_y - start_y) < 0) )

	//special case 2, perfectly diagonal line
	if(abs_dx == abs_dy)
		for(var/j = 1 to abs_dx)
			start_x += sign_dx
			start_y += sign_dy
			slate.DrawBox(draw_color, start_x*2, start_y*2, start_x*2 + 1, start_y*2 + 1)
		return slate

	/*x_error and y_error represents how far we are from the ideal line.
	Initialized so that we will check these errors against 0, instead of 0.5 * abs_(dx/dy)*/
	//We multiply every check by the line slope denominator so that we only handles integers
	if(abs_dx > abs_dy)
		var/y_error = -(abs_dx >> 1)
		var/steps = abs_dx
		while(steps--)
			y_error += abs_dy
			if(y_error > 0)
				y_error -= abs_dx
				start_y += sign_dy
			start_x += sign_dx
			slate.DrawBox(draw_color, start_x*2, start_y*2, start_x*2 + 1, start_y*2 + 1)
	else
		var/x_error = -(abs_dy >> 1)
		var/steps = abs_dy
		while(steps--)
			x_error += abs_dx
			if(x_error > 0)
				x_error -= abs_dy
				start_x += sign_dx
			start_y += sign_dy
			slate.DrawBox(draw_color, start_x*2, start_y*2, start_x*2 + 1, start_y*2 + 1)
	return slate

/atom/movable/screen/minimap_tool/draw_tool/green
	screen_loc = "14,14"
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_green.dmi'
	color = MINIMAP_DRAWING_GREEN

/atom/movable/screen/minimap_tool/draw_tool/black
	screen_loc = "14,13"
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_black.dmi'
	color = MINIMAP_DRAWING_BLACK

/atom/movable/screen/minimap_tool/draw_tool/red
	screen_loc = "15,14"
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_red.dmi'
	color = MINIMAP_DRAWING_RED

/atom/movable/screen/minimap_tool/draw_tool/yellow
	screen_loc = "15,13"
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_yellow.dmi'
	color = MINIMAP_DRAWING_YELLOW

/atom/movable/screen/minimap_tool/draw_tool/purple
	screen_loc = "15,12"
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_purple.dmi'
	color = MINIMAP_DRAWING_PURPLE

/atom/movable/screen/minimap_tool/draw_tool/blue
	screen_loc = "15,11"
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_blue.dmi'
	color = MINIMAP_DRAWING_BLUE

/atom/movable/screen/minimap_tool/draw_tool/erase
	icon_state = "erase"
	desc = "Drag to erase freely, middle click to erase a dot. Middle click this button to unselect."
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/draw_erase.dmi'
	screen_loc = "15,10"
	color = null
	width = 5

/atom/movable/screen/minimap_tool/label
	icon_state = "label"
	desc = "Click to place a label. Middle click a label to remove it. Middle click this button to remove all labels on this view."
	active_mouse_icon = 'icons/ui_icons/minimap_mouse/label.dmi'
	screen_loc = "15,9"

/atom/movable/screen/minimap_tool/label/clicked(mob/user, list/mods)
	. = ..()
	if(LAZYACCESS(mods, MIDDLE_CLICK))
		clear_labels(user)

///Clears all labels
/atom/movable/screen/minimap_tool/label/proc/clear_labels(mob/user)
	// Clear all labels from the linked map's list
	linked_map.labelled_turfs.Cut()

	// Clear labels from CIC drawings system
	for(var/key in SSminimaps.cic_drawings)
		if(string_starts_with(key, "[zlevel]-[minimap_flag]label-"))
			SSminimaps.cic_drawings -= key

	SSminimaps.refresh_cic_drawing_overlays(zlevel, minimap_flag)

/atom/movable/screen/minimap_tool/label/on_mousedown(mob/source, atom/object, location, control, params)
	. = ..()
	if(!.)
		return

	// N.B. popup tacmap is a different control; we never want to receive drawing inputs from it.
	if (control != "mapwindow.map")
		return COMSIG_MOB_CLICK_CANCELED

	INVOKE_ASYNC(src, PROC_REF(async_mousedown), source, object, location, control, params)
	return COMSIG_MOB_CLICK_CANCELED

///async mousedown for the actual label placement handling
/atom/movable/screen/minimap_tool/label/proc/async_mousedown(mob/source, atom/object, location, control, params)
	var/atom/movable/screen/plane_master/minimap/plane_master = source.hud_used.plane_masters["[TACMAP_PLANE]"]

	if(!plane_master)
		return

	var/list/modifiers = params2list(params)
	var/list/pixel_coords = params2screenpixel(modifiers["screen-loc"])
	var/x = (pixel_coords[1] - x_offset + plane_master.cur_x_shift) / MINIMAP_SCALE
	var/y = (pixel_coords[2] - y_offset + plane_master.cur_y_shift) / MINIMAP_SCALE
	var/c_x = clamp(CEILING(x, 1), 1, world.maxx)
	var/c_y = clamp(CEILING(y, 1), 1, world.maxy)
	var/turf/target = locate(c_x, c_y, zlevel)
	if(modifiers[BUTTON] == MIDDLE_CLICK)
		var/curr_dist
		var/turf/nearest
		for(var/turf/label as anything in linked_map.labelled_turfs)
			var/dist = get_dist_euclidian(label, target)
			if(dist > LABEL_REMOVE_RANGE)
				continue
			if(!curr_dist || curr_dist > dist)
				curr_dist = dist
				nearest = label
		if(nearest)
			// Remove from labelled_turfs list
			linked_map.labelled_turfs -= nearest

			// Remove from CIC drawings system
			var/drawing_key = "[zlevel]-[minimap_flag]label-[nearest.x]-[nearest.y]"
			if(SSminimaps.cic_drawings[drawing_key])
				SSminimaps.cic_drawings -= drawing_key

			SSminimaps.refresh_cic_drawing_overlays(zlevel, minimap_flag)
		return
	var/label_text = MAPTEXT(tgui_input_text(source, title = "Label Name", max_length = 35))
	if(!label_text)
		return
	if(!(linked_map in source.client?.screen))
		return

	var/mutable_appearance/textbox = mutable_appearance(icon('icons/ui_icons/map_blips.dmi'), "label", ABOVE_FLOAT_LAYER, appearance_flags = KEEP_TOGETHER)
	textbox.maptext_x = 5
	textbox.maptext_y = 5
	textbox.maptext_width = 64
	textbox.maptext = label_text

	// Set proper positioning for the label on the minimap
	textbox.pixel_x = MINIMAP_PIXEL_FROM_WORLD(target.x) + SSminimaps.minimaps_by_z["[target.z]"].x_offset
	textbox.pixel_y = MINIMAP_PIXEL_FROM_WORLD(target.y) + SSminimaps.minimaps_by_z["[target.z]"].y_offset

	linked_map.labelled_turfs += target
	msg_admin_niche("[key_name(source)] has crated a label at ([target.x],[target.y]) with text: [label_text].")

	// Store label in CIC only drawings system
	var/drawing_key = "[zlevel]-[minimap_flag]label-[target.x]-[target.y]"
	SSminimaps.cic_drawings[drawing_key] = textbox

	SSminimaps.refresh_cic_drawing_overlays(zlevel, minimap_flag)

/atom/movable/screen/minimap_tool/clear
	icon_state = "clear"
	desc = "Remove all current labels and drawings on this view."
	screen_loc = "15,8"

/atom/movable/screen/minimap_tool/clear/clicked(mob/user, list/mods)
	drawn_image.icon = icon('icons/ui_icons/minimap.dmi')
	SSminimaps.refresh_cic_drawing_overlays(zlevel, minimap_flag)
	var/atom/movable/screen/minimap_tool/label/labels = locate() in user.client?.screen
	labels?.clear_labels(user)

/atom/movable/screen/minimap_tool/update
	icon_state = "update"
	desc = "Send a tacmap update."
	screen_loc = "15,7"

/atom/movable/screen/minimap_tool/update/Initialize(mapload, zlevel, minimap_flag, linked_map, owner)
	. = ..()
	var/time_left = get_cooldown_for_minimap_flag(minimap_flag) - world.time
	if(time_left > 0 && icon_state != "update_cooldown")
		icon_state = "update_cooldown"
		addtimer(CALLBACK(src, PROC_REF(cooldown_finished)), time_left, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)

/atom/movable/screen/minimap_tool/update/proc/cooldown_finished()
	icon_state = initial(icon_state)

/atom/movable/screen/minimap_tool/update/clicked(mob/user, list/mods)
#ifndef RUNTIME_MAP
	if(!is_ground_level(zlevel))
		to_chat(user, SPAN_WARNING("Submitting a tacmap here is not possible!")) // Mostly just Z selectors in interfaces need to know what are relevant Zs
		return
#endif // USS Runtime mode currently sees the shipmap as pseudo groundmap so its whatever

	var/time_left = get_cooldown_for_minimap_flag(minimap_flag) - world.time
	if(time_left > 0)
		to_chat(user, SPAN_WARNING("Wait another [DisplayTimeText(time_left)] before sending another update."))
		if(icon_state != "update_cooldown")
			icon_state = "update_cooldown"
			addtimer(CALLBACK(src, PROC_REF(cooldown_finished)), time_left, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)
		return

	set_cooldown_for_minimap_flag(minimap_flag, CANVAS_COOLDOWN_TIME)
	addtimer(CALLBACK(src, PROC_REF(cooldown_finished)), CANVAS_COOLDOWN_TIME, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)
	icon_state = "update_cooldown"

	announce(user)

/atom/movable/screen/minimap_tool/update/proc/announce(mob/user)
#ifndef RUNTIME_MAP
	ASSERT(is_ground_level(zlevel), "Submitting a tacmap on a non-ground z is not currently implemented!") // Mostly just Z selectors in interfaces need to know what are relevant Zs
#endif // USS Runtime mode currently sees the shipmap as pseudo groundmap so its whatever

	var/flags = linked_map.minimap_flags
	var/live = linked_map.live
	var/drawing = linked_map.drawing

	var/mob/living/carbon/xenomorph/queen/queen = user
	var/share_sightings = istype(queen) && queen.ovipositor && queen.hive?.minimap_type == minimap_flag && live
	SSminimaps.apply_drawings_to_live_minimaps(minimap_flag, share_sightings)

	// Figure out the recipients
	var/list/faction_clients = list()
	for(var/client/client as anything in GLOB.clients)
		if(!client || !client.mob)
			continue
		var/mob/client_mob = client.mob
		if(flags & get_minimap_flag_for_faction(client_mob.faction))
			faction_clients += client
		else if(client_mob.faction == FACTION_NEUTRAL && isobserver(client_mob))
			faction_clients += client
		else if(isxeno(client_mob))
			var/mob/living/carbon/xenomorph/xeno = client_mob
			if(flags & get_minimap_flag_for_faction(xeno.hivenumber))
				faction_clients += client

	// Figure out the lowest Z
	var/current_z = zlevel
	while(SSmapping.same_z_map(current_z, current_z - 1))
		current_z--

	// Draw all Zs
	var/alist/flat_maps = alist()
	var/alist/flat_drawings = alist()
	do
		var/atom/movable/screen/minimap/current_map = SSminimaps.fetch_minimap_object(current_z, flags, live, FALSE, drawing)
		var/icon/flat_map = current_map?.publication_icon(user.client)
		var/image/current_image = SSminimaps.get_drawing_image(current_z, minimap_flag)
		var/icon/flat_drawing = SSminimaps.get_drawing_snapshot(current_image)

		if(!flat_map || !flat_drawing)
			to_chat(user, SPAN_WARNING("A critical error has occurred!! Contact a coder."))
			return FALSE

		var/flat_tacmap_key = icon2html(flat_map, faction_clients, keyonly = TRUE)
		var/flat_drawing_key = icon2html(flat_drawing, faction_clients, keyonly = TRUE)
		if(!flat_tacmap_key || !flat_drawing_key)
			to_chat(user, SPAN_WARNING("A critical error has occurred! Contact a coder."))
			return FALSE

		var/flat_tacmap_png = SSassets.transport.get_asset_url(flat_tacmap_key)
		var/flat_drawing_png = SSassets.transport.get_asset_url(flat_drawing_key)
		var/datum/flattened_tacmap/new_flat = new(flat_tacmap_png, flat_tacmap_key, current_z)
		var/datum/drawing_data/new_drawing = new(flat_drawing_png, user, flat_drawing_key)

		flat_maps[current_z] = new_flat
		flat_drawings[current_z] = new_drawing
	while(SSmapping.same_z_map(current_z, ++current_z))

	if(flags & MINIMAP_FLAG_ALL_XENOS)
		// Store the data
		GLOB.xeno_flat_tacmap_data += list(flat_maps)
		GLOB.xeno_drawing_tacmap_data += list(flat_drawings)

		// Announce it
		playsound_client(user.client, get_sfx("queen"))
		xeno_maptext("The Queen has updated our hive mind map", "We sense something unusual...", XENO_HIVE_NORMAL)
		var/mutable_appearance/appearance = mutable_appearance(icon('icons/mob/hud/actions_xeno.dmi'), "toggle_queen_zoom")
		notify_ghosts(header = "Tactical Map", message = "The Xenomorph tactical map has been updated.", ghost_sound = "sound/voice/alien_distantroar_3.ogg", notify_volume = 50, action = NOTIFY_USCM_TACMAP, enter_link = "uscm_tacmap=1", enter_text = "View", source = user, alert_overlay = appearance)
	else
		// Store the data
		GLOB.uscm_flat_tacmap_data += list(flat_maps)
		GLOB.uscm_drawing_tacmap_data += list(flat_drawings)

		// Announce it
		playsound_client(user.client, "sound/effects/data-transmission.ogg")
		for(var/datum/squad/current_squad in GLOB.RoleAuthority.squads)
			current_squad.send_maptext("Tactical map update in progress...", "Tactical Map:")
		var/atom/source = owner?.parent || user
		notify_ghosts(header = "Tactical Map", message = "The USCM tactical map has been updated.", ghost_sound = "sound/effects/data-transmission.ogg", notify_volume = 80, action = NOTIFY_USCM_TACMAP, enter_link = "uscm_tacmap=1", enter_text = "View", source = source)

	message_admins("[key_name(user)] has updated the <a href='byond://?tacmaps_panel=1'>tactical map</a>.")
	return TRUE

/datum/flattened_tacmap
	var/flat_tacmap
	var/asset_key
	var/time
	var/zlevel

/datum/flattened_tacmap/New(flat_tacmap, asset_key, zlevel)
	src.zlevel = zlevel
	src.flat_tacmap = flat_tacmap
	src.asset_key = asset_key
	src.time = time_stamp()

/datum/drawing_data
	var/draw_data
	var/asset_key
	var/ckey
	var/name
	var/time

/datum/drawing_data/New(draw_data, mob/user, asset_key)
	src.draw_data = draw_data
	src.asset_key = asset_key
	src.ckey = user?.persistent_ckey
	src.name = user?.real_name
	src.time = time_stamp()

/atom/movable/screen/minimap_tool/up
	icon_state = "up"
	desc = "Move up a level."
	screen_loc = "15,6"

/atom/movable/screen/minimap_tool/up/clicked(mob/user, list/modifiers)
	if(!SSmapping.same_z_map(zlevel, zlevel+1))
		to_chat(user, SPAN_WARNING("This is already the highest Z-level."))
		return

	owner?.move_tacmap_up()
	return TRUE

/atom/movable/screen/minimap_tool/up/simple/clicked(mob/user, list/modifiers)
	if(QDELETED(src))
		return // Seemingly even if we're removed from user's screen its still possible for them to click the deleted button while its getting recreated
	if(!SSmapping.same_z_map(linked_map.target, linked_map.target+1))
		to_chat(user, SPAN_WARNING("This is already the highest Z-level."))
		return

	var/atom/movable/screen/minimap/new_linked_map = SSminimaps.fetch_viewer_minimap(user.client, linked_map.target+1, linked_map.minimap_flags, linked_map.live, linked_map.drawing)
	update_shown_map(user, new_linked_map)

/atom/movable/screen/minimap_tool/down
	icon_state = "down"
	desc = "Move down a level."
	screen_loc = "15,5"

/atom/movable/screen/minimap_tool/down/clicked(mob/user, list/modifiers)
	if(!SSmapping.same_z_map(zlevel, zlevel-1))
		to_chat(user, SPAN_WARNING("This is already the lowest Z-level."))
		return

	owner?.move_tacmap_down()
	return TRUE

/atom/movable/screen/minimap_tool/down/simple/clicked(mob/user, list/modifiers)
	if(QDELETED(src))
		return // Seemingly even if we're removed from user's screen its still possible for them to click the deleted button while its getting recreated
	if(!SSmapping.same_z_map(linked_map.target, linked_map.target-1))
		to_chat(user, SPAN_WARNING("This is already the lowest Z-level."))
		return

	var/atom/movable/screen/minimap/new_linked_map = SSminimaps.fetch_viewer_minimap(user.client, linked_map.target-1, linked_map.minimap_flags, linked_map.live, linked_map.drawing)
	update_shown_map(user, new_linked_map)

/atom/movable/screen/minimap_tool/proc/update_shown_map(mob/user, atom/movable/screen/minimap/new_linked_map)
	if(!user.client)
		return // Is this even possible?
	if(!new_linked_map)
		CRASH("update_shown_map called with a null new_linked_map!")

	var/datum/action/minimap/user_map = locate() in user.actions
	user_map?.change_map(new_linked_map)

/atom/movable/screen/minimap_tool/queen_draw
	name = "Edit tactical map"
	desc = "Open the drawing tools to mark and publish the minimap."
	icon_state = "erase"
	screen_loc = "15,8"

/atom/movable/screen/minimap_tool/queen_draw/clicked(mob/user, list/mods)
	var/mob/living/carbon/xenomorph/queen/queen = user
	if(!istype(queen) || !queen.ovipositor || !queen.tacmap || queen.tacmap.minimap_flag != minimap_flag)
		return TRUE
	var/datum/action/minimap/action = queen.minimap_ref?.resolve()
	if(!action?.minimap_displayed || action.map != linked_map)
		return TRUE
	queen.tacmap.targetted_zlevel = linked_map.target
	action.toggle_minimap(FALSE)
	queen.tacmap.show_tacmap(queen)
	return TRUE

/atom/movable/screen/minimap_tool/change_map
	desc = "Switch ground / ship map."
	screen_loc = "15,7"
	icon_state = "update"

/atom/movable/screen/minimap_tool/change_map/clicked(mob/user, list/mods)
	if(QDELETED(src))
		return // Seemingly even if we're removed from user's screen its still possible for them to click the deleted button while its getting recreated

	var/destination_trait = is_ground_level(linked_map.target) ? ZTRAIT_MARINE_MAIN_SHIP : ZTRAIT_GROUND
	var/turf/user_turf = get_turf(user)
	var/on_destination = SSmapping.level_trait(user_turf?.z, destination_trait)
	var/destination_z = user_turf?.z
	if(!on_destination)
		var/list/levels = SSmapping.levels_by_trait(destination_trait)
		if(!length(levels))
			return
		destination_z = levels[1]

	var/atom/movable/screen/minimap/new_linked_map = SSminimaps.fetch_viewer_minimap(user.client, destination_z, linked_map.minimap_flags, linked_map.live, linked_map.drawing)
	if(!new_linked_map)
		return
	for(var/datum/action/minimap/map in user.actions)
		if(on_destination)
			user.client.add_to_screen(map.locator)
		else
			user.client.remove_from_screen(map.locator)

	update_shown_map(user, new_linked_map)

/atom/movable/screen/minimap_tool/popout
	icon_state = "popout"
	desc = "Pop the minimap to a window."
	screen_loc = "15,4"

/atom/movable/screen/minimap_tool/popout/clicked(mob/user, list/modifiers)
	owner.popout(user)
	return TRUE

/atom/movable/screen/minimap_tool/popout/set_zlevel(zlevel, minimap_flag)
	x_offset = SSminimaps.minimaps_by_z["[zlevel]"] ? SSminimaps.minimaps_by_z["[zlevel]"].x_offset : 0
	y_offset = SSminimaps.minimaps_by_z["[zlevel]"] ? SSminimaps.minimaps_by_z["[zlevel]"].y_offset : 0

/datum/proc/send_tacmap_assets_latejoin(mob/user)
	if(!user.client)
		return

	var/is_observer = user.faction == FACTION_NEUTRAL && isobserver(user)
	if((is_observer || user.faction == FACTION_MARINE) && length(GLOB.uscm_flat_tacmap_data))
		// Send marine maps
		var/list/datum/flattened_tacmap/latest_flat_data = GLOB.uscm_flat_tacmap_data[length(GLOB.uscm_flat_tacmap_data)]
		for(var/current_z in latest_flat_data)
			SSassets.transport.send_assets(user.client, latest_flat_data[current_z].asset_key)
		var/list/datum/drawing_data/latest_draw_data = GLOB.uscm_drawing_tacmap_data[length(GLOB.uscm_drawing_tacmap_data)]
		for(var/current_z in latest_draw_data)
			SSassets.transport.send_assets(user.client, latest_draw_data[current_z].asset_key)

	var/mob/living/carbon/xenomorph/xeno = user
	if((is_observer || istype(xeno) && xeno.hivenumber == XENO_HIVE_NORMAL) && length(GLOB.xeno_flat_tacmap_data))
		// Send xeno maps
		var/list/datum/flattened_tacmap/latest_flat_data = GLOB.xeno_flat_tacmap_data[length(GLOB.xeno_flat_tacmap_data)]
		for(var/current_z in latest_flat_data)
			SSassets.transport.send_assets(user.client, latest_flat_data[current_z].asset_key)
		var/list/datum/drawing_data/latest_draw_data = GLOB.xeno_drawing_tacmap_data[length(GLOB.xeno_drawing_tacmap_data)]
		for(var/current_z in latest_draw_data)
			SSassets.transport.send_assets(user.client, latest_draw_data[current_z].asset_key)

/// Gets the MINIMAP_FLAG for the provided faction or hivenumber if one exists
/proc/get_minimap_flag_for_faction(faction)
	switch(faction)
		if(XENO_HIVE_NORMAL)
			return MINIMAP_FLAG_XENO
		if(FACTION_MARINE)
			return MINIMAP_FLAG_USCM
		if(FACTION_UPP)
			return MINIMAP_FLAG_UPP
		if(FACTION_WY)
			return MINIMAP_FLAG_USCM
		if(FACTION_CLF)
			return MINIMAP_FLAG_CLF
		if(FACTION_PMC)
			return MINIMAP_FLAG_PMC
		if(XENO_HIVE_CORRUPTED)
			return MINIMAP_FLAG_XENO_CORRUPTED
		if(XENO_HIVE_ALPHA)
			return MINIMAP_FLAG_XENO_ALPHA
		if(XENO_HIVE_BRAVO)
			return MINIMAP_FLAG_XENO_BRAVO
		if(XENO_HIVE_CHARLIE)
			return MINIMAP_FLAG_XENO_CHARLIE
		if(XENO_HIVE_DELTA)
			return MINIMAP_FLAG_XENO_DELTA
		if(XENO_HIVE_K_SERIES)
			return MINIMAP_FLAG_XENO_K_SERIES
		if(XENO_HIVE_FERAL)
			return MINIMAP_FLAG_XENO_FERAL
		if(XENO_HIVE_TAMED)
			return MINIMAP_FLAG_XENO_TAMED
		if(XENO_HIVE_MUTATED)
			return MINIMAP_FLAG_XENO_MUTATED
		if(XENO_HIVE_FORSAKEN)
			return MINIMAP_FLAG_XENO_FORSAKEN
		if(XENO_HIVE_RENEGADE)
			return MINIMAP_FLAG_XENO_RENEGADE
		if(FACTION_YAUTJA)
			return MINIMAP_FLAG_YAUTJA
		if(XENO_HIVE_YAUTJA)
			return MINIMAP_FLAG_YAUTJA
		if(FACTION_YAUTJA_BADBLOOD)
			return MINIMAP_FLAG_YAUTJA_BADBLOOD
		if(XENO_HIVE_YAUTJA_BADBLOOD)
			return MINIMAP_FLAG_YAUTJA_BADBLOOD
		if(XENO_HIVE_HUNTED)
			return MINIMAP_FLAG_XENO_HUNTED
	return 0

/// Returns the highest world.time for all minimap_flags passed
/proc/get_cooldown_for_minimap_flag(minimap_flag)
	var/cooldown = 0
	for(var/flag in bitfield2list(minimap_flag))
		cooldown = max(cooldown, GLOB.faction_tacmap_cooldown[flag])
	return cooldown

/// Sets the cooldown for all minimap_flags passed
/proc/set_cooldown_for_minimap_flag(minimap_flag, duration)
	duration += world.time
	for(var/flag in bitfield2list(minimap_flag))
		GLOB.faction_tacmap_cooldown[flag] = duration

#undef CANVAS_COOLDOWN_TIME
#undef LABEL_REMOVE_RANGE

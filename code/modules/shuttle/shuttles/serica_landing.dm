/obj/docking_port/mobile/marine_dropship/serica
	var/list/landing_footprint
	var/list/sensor_towers
	var/list/landing_sites = list()
	var/turf/landing_site
	var/skip_time_lock = FALSE

/obj/docking_port/mobile/marine_dropship/serica/proc/schedule_descent()
	var/until_unlock = SHUTTLE_TIME_LOCK - ROUND_TIME
	var/until_launch = SERICA_AUTO_LAUNCH_TIME - world.time
	if(until_unlock > 1 MINUTES)
		addtimer(CALLBACK(src, PROC_REF(warn_descent), FALSE), until_unlock - 1 MINUTES)
	if(until_launch > 1 MINUTES)
		addtimer(CALLBACK(src, PROC_REF(warn_descent), TRUE), until_launch - 1 MINUTES)
	addtimer(CALLBACK(src, PROC_REF(auto_launch)), max(1, until_launch))

/obj/docking_port/mobile/marine_dropship/serica/proc/prepare_landing_sites()
	sensor_towers = list()
	for(var/obj/structure/machinery/sensortower/tower in GLOB.machines)
		sensor_towers += tower
	landing_footprint = list()
	for(var/turf/tile as anything in return_turfs())
		if(!shuttle_areas[tile.loc])
			continue
		for(var/turf/nearby as anything in RANGE_TURFS(3, tile))
			landing_footprint[nearby] = TRUE

	var/list/empty_row = list()
	for(var/column in 1 to world.maxx)
		empty_row += "0"
	var/list/rows = new /list(world.maxy)
	for(var/turf/tile as anything in landing_candidates())
		CHECK_TICK
		// the hive can move in while we're on the way down
		if(get_site_error(tile, check_roof = FALSE))
			continue
		var/row = world.maxy - tile.y + 1
		var/list/mask = rows[row] || empty_row.Copy()
		mask[tile.x] = "1"
		rows[row] = mask
	var/empty_mask = jointext(empty_row, "")
	for(var/row in 1 to length(rows))
		rows[row] = rows[row] ? jointext(rows[row], "") : empty_mask
	landing_sites = rows
	var/obj/structure/machinery/computer/shuttle/console = getControlConsole()
	console?.update_static_data_for_all_viewers()

/obj/docking_port/mobile/marine_dropship/serica/proc/warn_descent(final_warning)
	if(!serica_deploying() || SSobjectives.first_drop_complete || mode != SHUTTLE_IDLE || SSticker.mode.round_finished)
		return
	if(final_warning)
		marine_announcement("Automatic descent scheduled in one minute. Command personnel, confirm landing coordinates or issue orbital holding orders. In the absence of valid coordinates, ARES will designate a suitable landing site.", MAIN_AI_SYSTEM, 'sound/AI/commandreport.ogg')
	else if(!skip_time_lock)
		marine_announcement("Descent clearance in one minute. Command personnel, designate a landing site or issue orbital holding orders via the landing computer in CIC", MAIN_AI_SYSTEM)

/obj/docking_port/mobile/marine_dropship/serica/proc/is_landing_area(area/zone)
	if(zone.linked_lz)
		return !istype(zone, /area/ice_colony/underground/hangar)
	return istype(zone, /area/fort_mcneil/outdoors) && !istype(zone, /area/fort_mcneil/outdoors/colony_exterior/west)

/obj/docking_port/mobile/marine_dropship/serica/proc/landing_candidates()
	. = list()
	for(var/area/zone as anything in GLOB.all_areas)
		if(!is_landing_area(zone))
			continue
		for(var/turf/tile in zone)
			if(tile.z == SSmapping.ground_surface)
				. += tile

/obj/docking_port/mobile/marine_dropship/serica/proc/random_landing_site()
	if(!serica_deploying() || !landing_footprint)
		return
	var/list/candidates = landing_candidates()
	while(length(candidates))
		var/turf/target = pick_n_take(candidates)
		if(!get_site_error(target))
			return target
		CHECK_TICK

/obj/docking_port/mobile/marine_dropship/serica/proc/auto_launch()
	if(!serica_deploying() || SSobjectives.first_drop_complete || mode != SHUTTLE_IDLE || SSticker.mode.round_finished)
		return
	if(!SSshuttle.lockdown && canMove())
		if(landing_site && !launch(landing_site))
			return
		var/turf/target = random_landing_site()
		if(target && !launch(target))
			return
	addtimer(CALLBACK(src, PROC_REF(auto_launch)), 10 SECONDS)

/obj/docking_port/mobile/marine_dropship/serica/proc/launch_delay()
	return skip_time_lock ? 0 : max(0, SHUTTLE_TIME_LOCK - ROUND_TIME)

/obj/docking_port/mobile/marine_dropship/serica/proc/get_site_error(turf/target, list/affected_lzs, check_roof = TRUE)
	var/area/landing_area = target?.loc
	if(!landing_area || target.z != SSmapping.ground_surface || istype(target, /turf/open/space) || landing_area.minimap_color == MINIMAP_AREA_OOB)
		return "Select a landing site on the colony."
	if(!is_landing_area(landing_area))
		return "Center the ship inside a highlighted landing zone."
	var/tower_error = get_tower_error(target)
	if(tower_error)
		return tower_error
	var/list/bounds = SSmapping.z_list[target.z].bounds
	var/left = target.x - dwidth
	var/right = target.x + dwidth
	var/bottom = target.y - dheight
	var/top = target.y + dheight
	if(hijack_wreck)
		var/list/wreck = hijack_wreck.return_coords(target.x + hijack_wreck.x - x, target.y + hijack_wreck.y - y)
		left = min(left, wreck[1])
		right = max(right, wreck[3])
		bottom = min(bottom, wreck[2])
		top = max(top, wreck[4])
	if(left < bounds[MAP_MINX] || right > bounds[MAP_MAXX] || bottom < bounds[MAP_MINY] || top > bounds[MAP_MAXY])
		return "Part of the hull would extend beyond the operational area. Move the landing site inward."
	for(var/turf/exit_tile as anything in exit_tiles)
		var/turf/ground = locate(target.x + exit_tile.x - x, target.y + exit_tile.y - y, target.z)
		if(is_exit_out_of_bounds(ground))
			return "A boarding ramp would open onto unsafe terrain. Select another site."
	for(var/obj/docking_port/stationary/port as anything in SSshuttle.stationary)
		if(port.z < target.z || port.z > target.z + zdepth)
			continue
		var/list/dock = port.return_coords(upper_level = !!port.width_upper)
		if(right < min(dock[1], dock[3]) || left > max(dock[1], dock[3]))
			continue
		if(top < min(dock[2], dock[4]) || bottom > max(dock[2], dock[4]))
			continue
		if(port.id != DROPSHIP_LZ1 && port.id != DROPSHIP_LZ2)
			return "The landing site overlaps another docking port."
		if(port.get_docked())
			return "A shuttle is docked at [port.name]."
		if(port.has_incoming())
			return "A shuttle is heading to [port.name]."
		if(affected_lzs && !port.disabled)
			affected_lzs += port
	if(check_roof)
		return get_roof_error(target)

/obj/docking_port/mobile/marine_dropship/serica/proc/overlaps_tower(turf/target, obj/structure/machinery/tower)
	if(tower.z != target.z)
		return FALSE
	for(var/turf/tile as anything in tower.locs)
		var/turf/source = locate(x + tile.x - target.x, y + tile.y - target.y, z)
		if(source && landing_footprint[source])
			return TRUE
	return FALSE

/obj/docking_port/mobile/marine_dropship/serica/proc/get_tower_error(turf/target)
	for(var/obj/structure/machinery/telecomms/relay/preset/tower/mapcomms/tower in GLOB.all_static_telecomms_towers)
		if(overlaps_tower(target, tower))
			return "Move the landing site clear of the communications tower."
	for(var/obj/structure/machinery/sensortower/tower as anything in sensor_towers)
		if(overlaps_tower(target, tower))
			return "Move the landing site clear of the sensor tower."

/obj/docking_port/mobile/marine_dropship/serica/proc/get_roof_error(turf/target)
	for(var/turf/tile as anything in landing_footprint)
		var/turf/ground = locate(target.x + tile.x - x, target.y + tile.y - y, target.z)
		if(ground?.linked_pylons && protected_by_pylon(TURF_PROTECTION_OB, ground))
			return "The target zone has strong biological protection. The Serica cannot land here."

/obj/docking_port/mobile/marine_dropship/serica/proc/is_exit_out_of_bounds(turf/tile)
	var/area/region = tile?.loc
	if(!region || region.minimap_color == MINIMAP_AREA_OOB || region.ceiling == CEILING_MAX || istype(region, /area/space))
		return TRUE
	if(istype(tile, /turf/open/space) || istype(tile, /turf/open_space) || istype(tile, /turf/closed/cordon))
		return TRUE
	if((tile.density && (tile.turf_flags & TURF_HULL)) || istype(region, /area/desert_dam/exterior/rock) || istype(region, /area/ice_colony/exterior/surface/cliff))
		return TRUE
	return istype(region, /area/varadero/exterior/farocean) || (locate(/obj/structure/blocker/invisible_wall) in tile)

/obj/docking_port/mobile/marine_dropship/serica/ripple_area(obj/docking_port/stationary/site)
	. = list()
	for(var/turf/tile as anything in return_turfs())
		if(shuttle_areas[tile.loc])
			. += locate(site.x + tile.x - x, site.y + tile.y - y, site.z)

/obj/docking_port/mobile/marine_dropship/serica/proc/clear_landing_zone()
	for(var/turf/tile as anything in landing_footprint)
		if(shuttle_areas[tile.loc])
			continue
		CHECK_TICK
		var/turf/site = locate(destination.x + tile.x - x, destination.y + tile.y - y, destination.z)
		if(is_exit_out_of_bounds(site) || (site.turf_flags & TURF_HULL))
			continue
		var/debris = (tile in exit_tiles) ? null : crushed_material(site)
		for(var/obj/obstacle in site)
			if(istype(obstacle, /obj/effect/landmark) || istype(obstacle, /obj/docking_port) || istype(obstacle, /obj/vis_contents_holder))
				continue
			qdel(obstacle)
		if(site.density || !istype(site, /turf/open))
			if(debris && istype(site, /turf/closed/wall) && prob(25))
				var/turf/closed/wall/wall = site
				wall.make_girder(TRUE)
			site.ChangeTurf(/turf/open/floor/plating, /turf/open/floor/plating)
		if(!debris || SSwater_overlays.is_water(site))
			continue
		if(istype(site, /turf/open/floor) && (debris == /obj/effect/decal/cleanable/serica_rubble || prob(35)))
			var/turf/open/floor/floor = site
			floor.break_tile()
		new debris(site)

/obj/docking_port/mobile/marine_dropship/serica/proc/crushed_material(turf/site)
	if(istype(site, /turf/closed/wall) || (locate(/obj/structure/girder) in site))
		return /obj/effect/decal/cleanable/serica_rubble
	if((locate(/obj/structure/window) in site) || (locate(/obj/structure/window_frame) in site))
		return /obj/effect/decal/cleanable/generic
	for(var/obj/structure/fixture in site)
		if(fixture.anchored && fixture.density && (istype(fixture, /obj/structure/machinery) || istype(fixture, /obj/structure/surface)))
			return /obj/effect/decal/cleanable/blood/gibs/robot

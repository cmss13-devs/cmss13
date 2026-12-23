/// Look up levels[z].traits[trait]
/datum/controller/subsystem/mapping/proc/level_trait(z, trait)
	if (!isnum(z) || z < 1)
		return null
	if (z_list)
		if (z > length(z_list))
			stack_trace("Unmanaged z-level [z]! maxz = [world.maxz], length(z_list) = [length(z_list)]")
			return list()
		var/datum/space_level/S = z_list[z]
		return S.traits[trait]
	else
		var/list/default = DEFAULT_MAP_TRAITS
		if (z > length(default))
			stack_trace("Unmanaged z-level [z]! maxz = [world.maxz], length(default) = [length(default)]")
			return list()
		return default[z][DL_TRAITS][trait]

/// Check if levels[z] has any of the specified traits
/datum/controller/subsystem/mapping/proc/level_has_any_trait(z, list/traits)
	for (var/I in traits)
		if (level_trait(z, I))
			return TRUE
	return FALSE

/// Check if levels[z] has all of the specified traits
/datum/controller/subsystem/mapping/proc/level_has_all_traits(z, list/traits)
	for (var/I in traits)
		if (!level_trait(z, I))
			return FALSE
	return TRUE

/// Get a list of all z which have the specified trait
/datum/controller/subsystem/mapping/proc/levels_by_trait(trait)
	var/list/retval = z_trait_levels[trait]
	if(!retval)
		return list()
	return retval.Copy()

/// Get a list of all z which have any of the specified traits
/datum/controller/subsystem/mapping/proc/levels_by_any_trait(list/traits)
	. = list()
	var/list/_z_list = z_list
	for(var/A in _z_list)
		var/datum/space_level/S = A
		for (var/trait in traits)
			if (S.traits[trait])
				. += S.z_value
				break

/// Attempt to get the turf below the provided one according to Z traits
/datum/controller/subsystem/mapping/proc/get_turf_below(turf/T)
	if (!T)
		return
	var/datum/turf_reservation/reservation = SSmapping.used_turfs[T]
	if(reservation)
		var/turf/below = reservation.get_turf_below(T)
		return below
	var/offset = level_trait(T.z, ZTRAIT_DOWN)
	if (!offset)
		return
	return locate(T.x, T.y, T.z + offset)

/// Attempt to get the turf above the provided one according to Z traits
/datum/controller/subsystem/mapping/proc/get_turf_above(turf/T)
	if (!T)
		return
	var/datum/turf_reservation/reservation = SSmapping.used_turfs[T]
	if(reservation)
		var/turf/above = reservation.get_turf_above(T)
		return above
	var/offset = level_trait(T.z, ZTRAIT_UP)
	if (!offset)
		return
	return locate(T.x, T.y, T.z + offset)

/// Attempt to get the turf below the provided one according to Z traits.alist.
/// NOTE: This does not account for reservations which may also shift x & y.
/datum/controller/subsystem/mapping/proc/get_turf_below_coord(x, y, z)
	var/offset = level_trait(z, ZTRAIT_DOWN)
	if(!offset)
		return
	return locate(x, y, z + offset)

/// Attempt to get the turf above the provided one according to Z traits.
/// NOTE: This does not account for reservations which may also shift x & y.
/datum/controller/subsystem/mapping/proc/get_turf_above_coord(x, y, z)
	var/offset = level_trait(z, ZTRAIT_UP)
	if(!offset)
		return
	return locate(x, y, z + offset)

/// Same as get_turf_below, but for multiple turfs from the same z level
/datum/controller/subsystem/mapping/proc/get_same_z_turfs_below(list/turf/turfs)
	if (turfs.len < 1)
		return list()
	var/turf/first_turf = turfs[1]
	var/offset = level_trait(first_turf.z, ZTRAIT_DOWN)
	if(!offset)
		return list()
	var/new_z = first_turf.z + offset
	var/list/turf/new_turfs = list()
	for(var/turf/T as anything in turfs)
		new_turfs += locate(T.x, T.y, new_z)
	return new_turfs

/// Same as get_turf_above, but for multiple turfs from the same z level
/datum/controller/subsystem/mapping/proc/get_same_z_turfs_above(list/turf/turfs)
	if (turfs.len < 1)
		return list()
	var/turf/first_turf = turfs[1]
	var/offset = level_trait(first_turf.z, ZTRAIT_UP)
	if(!offset)
		return list()
	var/new_z = first_turf.z + offset
	var/list/turf/new_turfs = list()
	for(var/turf/T as anything in turfs)
		new_turfs += locate(T.x, T.y, new_z)
	return new_turfs

// Prefer not to use this one too often
/datum/controller/subsystem/mapping/proc/get_station_center()
	var/station_z = levels_by_trait(ZTRAIT_STATION)[1]
	return locate(round(world.maxx * 0.5, 1), round(world.maxy * 0.5, 1), station_z)

// Prefer not to use this one too often
/datum/controller/subsystem/mapping/proc/get_mainship_center()
	var/mainship_z = levels_by_trait(ZTRAIT_MARINE_MAIN_SHIP)[1]
	return locate(round(world.maxx * 0.5, 1), round(world.maxy * 0.5, 1), mainship_z)

// Prefer not to use this one too often
/datum/controller/subsystem/mapping/proc/get_ground_center()
	var/ground_z = levels_by_trait(ZTRAIT_GROUND)[1]
	return locate(round(world.maxx * 0.5, 1), round(world.maxy * 0.5, 1), ground_z)

/// Returns true if they are on the same map if the map is multiz
/datum/controller/subsystem/mapping/proc/same_z_map(z1, z2)
	if(z1 == z2)
		return TRUE

	var/diff = z2 - z1
	var/direction = diff > 0 ? ZTRAIT_UP : ZTRAIT_DOWN

	for(var/step in 1 to abs(diff))
		if(!level_trait(z1, direction))
			return FALSE

		z1 += diff > 0 ? 1 : -1

		if(z1 == z2)
			return TRUE

	return FALSE


#define is_admin_level(z) SSmapping.level_trait(z, ZTRAIT_ADMIN)

#define is_ground_level(z) SSmapping.level_trait(z, ZTRAIT_GROUND)

#define is_mainship_level(z) SSmapping.level_trait(z, ZTRAIT_MARINE_MAIN_SHIP)

#define is_reserved_level(z) SSmapping.level_trait(z, ZTRAIT_RESERVED)

#define OBJECTS_CAN_REACH(Oa, Ob) (!(should_block_game_interaction(Oa) || should_block_game_interaction(Ob)) || Oa.z == Ob.z)

/proc/is_aboard_mainship(atom/location)
	var/turf/position = get_turf(location)
	if(SSshuttle.landed_serica)
		return position && !!SSshuttle.landed_serica.underlying_areas[position]
	return is_mainship_level(position?.z)

/proc/is_on_marine_base(atom/location)
	if(is_mainship_level(location?.z))
		return TRUE
	var/area/place = get_area(location)
	return istype(place, /area/forward_base) || istype(place, /area/shuttle/serica)

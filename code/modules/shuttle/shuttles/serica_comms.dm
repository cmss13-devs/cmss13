#define SERICA_RADIO_CLEAR_RANGE 15
#define SERICA_RADIO_MAX_RANGE 35

/obj/docking_port/mobile/marine_dropship/serica
	var/list/radio_perimeter
	var/list/radio_coverage
	var/obj/structure/machinery/telecomms/broadcaster/broadcaster

/obj/docking_port/mobile/marine_dropship/serica/proc/map_radio_perimeter()
	radio_perimeter = list()
	radio_coverage = list()
	for(var/turf/tile as anything in underlying_areas)
		radio_coverage[locate(tile.x, tile.y, z)] = 100
	for(var/turf/tile as anything in radio_coverage)
		for(var/direction in GLOB.cardinals)
			if(!radio_coverage[get_step(tile, direction)])
				radio_perimeter += tile
				break

/obj/docking_port/mobile/marine_dropship/serica/proc/radio_clarity(turf/position)
	if(!broadcaster?.on || !position || !is_ground_level(position.z) || abs(position.x - x) > dwidth + SERICA_RADIO_MAX_RANGE || abs(position.y - y) > dheight + SERICA_RADIO_MAX_RANGE)
		return 0
	var/turf/ground = locate(position.x, position.y, z)
	if(!isnull(radio_coverage[ground]))
		return radio_coverage[ground]

	var/nearest = INFINITY
	for(var/turf/edge as anything in radio_perimeter)
		nearest = min(nearest, get_dist_sqrd(edge, ground))
		if(nearest <= SERICA_RADIO_CLEAR_RANGE ** 2)
			break
	var/distance = sqrt(nearest)
	if(distance <= SERICA_RADIO_CLEAR_RANGE)
		. = 100
	else if(distance <= SERICA_RADIO_MAX_RANGE)
		. = floor(LERP(100, 15, SCALE(distance, SERICA_RADIO_CLEAR_RANGE, SERICA_RADIO_MAX_RANGE)))
	else
		. = 0
	radio_coverage[ground] = .

/obj/docking_port/mobile/marine_dropship/serica/proc/refresh_comms_and_minimaps()
	if(SSshuttle.landed_serica == src)
		broadcaster = locate() in GLOB.areas_by_type[/area/shuttle/serica/command/telecomms]
		if(broadcaster)
			broadcaster.tcomms_machine = FALSE
			SSradio.remove_tcomm_machine(broadcaster)
		map_radio_perimeter()
	else
		radio_perimeter = null
		radio_coverage = null
		if(broadcaster)
			broadcaster.tcomms_machine = TRUE
			if(broadcaster.on)
				SSradio.add_tcomm_machine(broadcaster)
	SSradio.update_cache()
	for(var/deck in 0 to zdepth)
		INVOKE_ASYNC(SSminimaps, TYPE_PROC_REF(/datum/controller/subsystem/minimaps, refresh_level), landing_site.z + deck)

#undef SERICA_RADIO_CLEAR_RANGE
#undef SERICA_RADIO_MAX_RANGE

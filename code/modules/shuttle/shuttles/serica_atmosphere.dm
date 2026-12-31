/obj/docking_port/mobile/marine_dropship/serica
	var/list/hyperspace_tiles

/obj/docking_port/mobile/marine_dropship/serica/proc/start_hyperspace()
	hyperspace_tiles = list()
	var/turf/center = get_turf(src)
	for(var/deck in 0 to zdepth)
		for(var/turf/open/space/tile in RECT_TURFS(dwidth + 15, dheight + 15, center))
			if(mode != SHUTTLE_CALL)
				return
			tile.icon_state = "speedspace_ns_[get_transit_state(tile)]"
			hyperspace_tiles += tile
			CHECK_TICK
		center = SSmapping.get_turf_above(center)

/obj/docking_port/mobile/marine_dropship/serica/proc/stop_hyperspace()
	for(var/turf/open/space/tile in hyperspace_tiles)
		SShijack.unset_ftl_turf(tile)
		tile.color = initial(tile.color)
		CHECK_TICK
	hyperspace_tiles = null

/obj/docking_port/mobile/marine_dropship/serica/proc/flash_colony()
	set waitfor = FALSE
	var/list/outdoors = list()
	for(var/area/exterior as anything in GLOB.all_areas)
		if(exterior.weather_enabled && exterior.ceiling == CEILING_NONE && is_ground_level(exterior.z))
			outdoors += exterior

	var/mutable_appearance/glow = mutable_appearance('icons/effects/alphacolors.dmi', "", LIGHTING_PRIMARY_LAYER, LIGHTING_PLANE)
	glow.blend_mode = BLEND_ADD
	glow.color = LIGHT_COLOR_TUNGSTEN
	for(var/intensity in list(255, 115, 30))
		glow.alpha = intensity
		for(var/area/exterior as anything in outdoors)
			exterior.overlays += glow
		sleep(0.4 SECONDS)
		for(var/area/exterior as anything in outdoors)
			exterior.overlays -= glow

/obj/docking_port/mobile/marine_dropship/serica/proc/shudder(steps, strength)
	for(var/mob/living/crew in GLOB.player_list)
		if(!is_in_shuttle_bounds(crew) || (crew.client?.prefs?.toggle_prefs & TOGGLE_ALT_SCREENSHAKE))
			continue
		shake_camera(crew, steps, crew.buckled ? strength * 0.5 : strength)

/obj/docking_port/mobile/marine_dropship/serica/proc/hull_shudder()
	if(mode != SHUTTLE_CALL)
		return
	var/groan = pick('sound/effects/metal_creaking.ogg', 'sound/effects/creak1.ogg', 'sound/effects/creak2.ogg')
	landing_audio(groan, 45, 0)
	shudder(5, 0.22)
	addtimer(CALLBACK(src, PROC_REF(hull_shudder)), rand(11, 17) SECONDS, TIMER_UNIQUE|TIMER_NO_HASH_WAIT)

/obj/docking_port/mobile/marine_dropship/serica/proc/breach_atmosphere()
	if(mode != SHUTTLE_CALL)
		return
	flash_colony()
	landing_audio('sound/weapons/dropship_sonic_boom.ogg', 0, 35)
	var/list/plasma = list("#ff7b32", "#ff8c35", "#ffba62", null, "#5c1306")
	for(var/turf/open/space/tile in hyperspace_tiles)
		tile.color = plasma
		CHECK_TICK

/obj/docking_port/mobile/marine_dropship/serica/proc/landing_audio(sound_file, ship_volume, colony_volume, turf/site, outside_sound)
	var/channel = get_free_channel()
	for(var/mob/listener as anything in GLOB.player_list)
		var/turf/position = SSinterior.get_exterior_turf(listener)
		if(!position)
			continue
		var/volume
		var/cue = sound_file
		if(is_in_shuttle_bounds(position))
			volume = ship_volume
		else if(is_ground_level(position.z))
			cue = outside_sound || sound_file
			volume = colony_volume
			if(site)
				var/distance = max(abs(position.x - site.x), abs(position.y - site.y))
				volume *= clamp(1 - (distance - dheight) / 100, 0.15, 1)
		if(volume)
			playsound_client(listener.client, cue, vol = volume, channel = channel)

/obj/docking_port/mobile/marine_dropship/serica/proc/deploy_gear()
	if(mode != SHUTTLE_PREARRIVAL)
		return
	for(var/obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/gear as anything in landing_gear)
		gear.pixel_z = world.icon_size
		animate(gear, pixel_z = 0, alpha = 255, time = 0.4 SECONDS, easing = QUAD_EASING|EASE_IN)
	landing_audio('sound/vehicles/Dropships/serica_gear.ogg', 65, 50, get_turf(destination))
	shudder(2, 0.35)

/obj/docking_port/mobile/marine_dropship/serica/proc/brake()
	if(mode != SHUTTLE_PREARRIVAL || abort_if_protected())
		return
	var/turf/site = get_turf(destination)
	landing_audio('sound/vehicles/Dropships/serica_brake_cabin.ogg', 65, 75, site, 'sound/vehicles/Dropships/serica_brake.ogg')
	shudder(20, 0.18)
	fire_braking_jets(site)

/obj/docking_port/mobile/marine_dropship/serica/proc/brace()
	if(mode != SHUTTLE_PREARRIVAL)
		return
	shipwide_ai_announcement("BRACE. BRACE. BRACE.", sound_to_play = landing_sound)
	shudder(20, 0.32)

/obj/docking_port/mobile/marine_dropship/serica/proc/settle()
	shudder(4, 0.55)
	landing_audio('sound/vehicles/Dropships/serica_gear.ogg', 60, 65, get_turf(src), 'sound/vehicles/Dropships/serica_rundown.ogg')
	cabin_sparks()
	for(var/obj/structure/shuttle/part/dropship_mohawk/landing_gear_big/gear as anything in landing_gear)
		gear.set_light(initial(gear.light_range))
		var/datum/effect_system/steam_spread/steam = new
		steam.set_up(5, FALSE, get_turf(gear))
		steam.start()
	if(length(landing_gear))
		playsound(landing_gear[1], 'sound/effects/pipe_hissing.ogg', 60)

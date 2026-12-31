/obj/docking_port/mobile/marine_dropship/serica
	var/static/list/engine_offsets = list(
		list(-4, 14), list(4, 14),
		list(-16, 6), list(16, 6),
		list(-16, -9), list(16, -9),
		list(-16, -20), list(16, -20),
		list(-7, -27), list(7, -27),
	)

/obj/docking_port/mobile/marine_dropship/serica/proc/fire_braking_jets(turf/site)
	var/list/cores = list()
	var/list/inner = list()
	var/list/edges = list()
	for(var/list/nozzle as anything in engine_offsets)
		var/turf/ground = locate(site.x + nozzle[1], site.y + nozzle[2], site.z)
		approach_effects += new /obj/effect/overlay/temp/serica_jet(ground)
		cores += ground
		inner += ORANGE_TURFS(1, ground)
		edges += RANGE_TURFS(2, ground) - RANGE_TURFS(1, ground)

	var/datum/cause_data/heat = create_cause_data("Serica engine exhaust")
	ignite_exhaust(cores, heat, BURN_LEVEL_TIER_9)
	addtimer(CALLBACK(src, PROC_REF(ignite_exhaust), inner, heat, BURN_LEVEL_TIER_7), 0.4 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(ignite_exhaust), edges, heat, BURN_LEVEL_TIER_4), 0.9 SECONDS)

/obj/docking_port/mobile/marine_dropship/serica/proc/ignite_exhaust(list/tiles, datum/cause_data/heat, intensity)
	if(mode != SHUTTLE_PREARRIVAL)
		return
	var/datum/reagent/napalm/ut/flame = new
	flame.durationfire = 4
	flame.intensityfire = intensity
	for(var/turf/tile as anything in tiles)
		if(tile.turf_flags & TURF_HULL || is_exit_out_of_bounds(tile))
			continue
		if(istype(tile, /turf/closed/wall))
			var/turf/closed/wall/wall = tile
			wall.dismantle_wall(devastated = TRUE)
		if(!istype(tile, /turf/open) || SSwater_overlays.is_water(tile))
			continue
		shatter_windows(tile)
		if(istype(tile, /turf/open/floor))
			var/turf/open/floor/floor = tile
			if(intensity >= BURN_LEVEL_TIER_7 && (floor.turf_flags & TURF_BREAKABLE))
				floor.break_tile_to_plating()
			else
				floor.burn_tile()
		if(!(locate(/obj/flamer_fire) in tile))
			approach_effects += new /obj/flamer_fire(tile, heat, flame)

/obj/docking_port/mobile/marine_dropship/serica/proc/can_sweep_tile(turf/tile)
	return istype(tile, /turf/open) && !shuttle_areas[tile.loc] && !isshuttleturf(tile) && !(tile.turf_flags & TURF_HULL) && !is_exit_out_of_bounds(tile)

/obj/docking_port/mobile/marine_dropship/serica/proc/launch_shockwave(turf/site)
	QDEL_LIST(approach_effects)
	var/list/swept = list()
	for(var/list/nozzle as anything in engine_offsets)
		var/turf/ground = locate(site.x + nozzle[1], site.y + nozzle[2], site.z)
		if(can_sweep_tile(ground))
			swept[ground] = TRUE
			launch_blast(ground, 1)

	for(var/turf/hull as anything in return_turfs())
		if(!shuttle_areas[hull.loc])
			continue
		for(var/outward in GLOB.cardinals)
			var/turf/tile = hull
			for(var/distance in 1 to 5)
				tile = get_step(tile, outward)
				if(!can_sweep_tile(tile))
					break
				if(!swept[tile])
					swept[tile] = TRUE
					launch_blast(tile, distance)
				if(is_blocked_turf(tile))
					break

/obj/docking_port/mobile/marine_dropship/serica/proc/launch_blast(turf/tile, distance)
	shatter_windows(tile)
	for(var/mob/living/bystander in tile)
		if(!bystander.buckled && !bystander.anchored && bystander.stat != DEAD)
			bystander.KnockDown(distance <= 3 ? 1 : 0.5)

/obj/docking_port/mobile/marine_dropship/serica/proc/shatter_windows(turf/tile)
	for(var/obj/structure/window/window in tile)
		if(!window.not_damageable)
			window.shatter_window(FALSE)
			new /obj/effect/decal/cleanable/generic(tile)

/obj/docking_port/mobile/marine_dropship/serica/proc/departure_wake(turf/site)
	show_flight_shadow(site, 7 SECONDS, departing = TRUE)
	for(var/list/nozzle as anything in engine_offsets)
		var/turf/open/floor/floor = locate(site.x + nozzle[1], site.y + nozzle[2], site.z)
		if(istype(floor) && can_sweep_tile(floor) && !SSwater_overlays.is_water(floor))
			floor.burn_tile()

/obj/effect/overlay/temp/serica_jet
	name = "braking jet"
	icon_state = "exhaust"
	effect_duration = 5.5 SECONDS
	explo_proof = TRUE
	blocks_emissive = EMISSIVE_BLOCK_NONE
	light_system = MOVABLE_LIGHT
	light_on = TRUE
	light_color = LIGHT_COLOR_FIRE
	light_range = 7
	light_power = 2
	blend_mode = BLEND_ADD

/obj/effect/overlay/temp/serica_jet/Initialize(mapload)
	. = ..()
	animate_jet()

/obj/effect/overlay/temp/serica_jet/proc/animate_jet()
	transform = matrix(1.5, 0, 0, 0, 6, 96)
	animate(src, transform = matrix(2.5, 0, 0, 0, 3, 48), time = 5 SECONDS, easing = SINE_EASING|EASE_OUT)
	animate(alpha = 0, time = 0.5 SECONDS)

/obj/effect/overlay/temp/serica_jet/launch
	name = "launch jet"
	effect_duration = 8 SECONDS

/obj/effect/overlay/temp/serica_jet/launch/animate_jet()
	transform = matrix(2, 0, 0, 0, 1, 16)
	animate(src, transform = matrix(2.5, 0, 0, 0, 3, 48), time = 0.4 SECONDS, easing = QUAD_EASING|EASE_OUT)
	animate(transform = matrix(1.5, 0, 0, 0, 6, 96), time = 4.5 SECONDS, easing = QUAD_EASING|EASE_IN)

/obj/effect/decal/cleanable/serica_rubble
	name = "shattered masonry"
	icon = 'icons/effects/32x32-hunter_effects.dmi'
	icon_state = "rubble0"
	random_icon_states = list("rubble0", "rubble1", "rubble2", "rubble3", "rubble4", "rubble5", "rubble6", "rubble7")

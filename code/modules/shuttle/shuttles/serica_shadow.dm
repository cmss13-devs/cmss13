#define SERICA_SHADOW_STRIP_HEIGHT 32

/obj/docking_port/mobile/marine_dropship/serica
	var/list/approach_effects = list()

/obj/docking_port/mobile/marine_dropship/serica/proc/show_flight_shadow(turf/site, duration, departing = FALSE)
	var/icon/hull = icon('icons/effects/serica_shadow.dmi', "serica_shadow")
	hull.Scale(width * world.icon_size, height * world.icon_size)

	var/list/bounds = SSmapping.z_list[site.z].bounds
	var/west = site.x - dwidth
	var/south_edge = departing ? site.y - dheight : bounds[MAP_MINY]
	var/north = departing ? bounds[MAP_MAXY] : site.y + dheight
	var/start_y = departing ? site.y : south_edge - dheight - 1
	var/end_y = departing ? north + dheight + 1 : site.y
	for(var/south = south_edge; south <= north; south += SERICA_SHADOW_STRIP_HEIGHT)
		var/rows = min(SERICA_SHADOW_STRIP_HEIGHT, north - south + 1)
		var/turf/origin = locate(west, south, site.z)
		var/turf/corner = locate(west + width - 1, south + rows - 1, site.z)
		var/icon/exposed_ground = icon('icons/effects/effects.dmi', "nothing")
		exposed_ground.Crop(1, 1, width, rows)
		var/has_exposed_ground = FALSE
		for(var/turf/ground as anything in block(origin, corner))
			var/area/ground_area = ground.loc
			if(ground_area.ceiling != CEILING_NONE && ground_area.ceiling != CEILING_GLASS)
				continue
			exposed_ground.DrawBox(COLOR_BLACK, ground.x - origin.x + 1, ground.y - origin.y + 1)
			has_exposed_ground = TRUE
		if(!has_exposed_ground)
			continue
		exposed_ground.Scale(width * world.icon_size, rows * world.icon_size)
		var/obj/effect/overlay/serica_shadow/shadow = new(origin)
		shadow.icon = exposed_ground
		shadow.bound_width = exposed_ground.Width()
		shadow.bound_height = exposed_ground.Height()
		var/center_y = (south + corner.y) / 2
		shadow.add_filter("hull", 1, alpha_mask_filter(icon = hull, y = (start_y - center_y) * world.icon_size))
		var/offset = (end_y - center_y) * world.icon_size
		if(departing)
			shadow.alpha = 115
			shadow.transition_filter("hull", list("y" = offset), duration, QUAD_EASING|EASE_IN)
			animate(shadow, alpha = 0, time = duration, easing = SINE_EASING|EASE_IN)
			QDEL_IN(shadow, duration)
		else
			approach_effects += shadow
			shadow.transition_filter("hull", list("y" = offset), duration * 0.9, SINE_EASING|EASE_OUT)
			animate(shadow, alpha = 100, time = duration, easing = SINE_EASING|EASE_IN)

/obj/effect/overlay/serica_shadow
	name = "USS Serica shadow"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blocks_emissive = EMISSIVE_BLOCK_NONE
	explo_proof = TRUE
	layer = FLY_LAYER
	alpha = 55

#undef SERICA_SHADOW_STRIP_HEIGHT

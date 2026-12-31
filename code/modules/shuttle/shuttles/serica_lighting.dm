/obj/docking_port/mobile/marine_dropship/serica
	var/list/descent_lights
	var/mutable_appearance/blackout

/obj/docking_port/mobile/marine_dropship/serica/proc/set_combat_lighting()
	descent_lights = list()
	for(var/area/deck as anything in shuttle_areas)
		for(var/obj/structure/machinery/light/fixture in deck)
			if(!fixture.on || !fixture.light_range || !fixture.light_power)
				continue
			descent_lights[WEAKREF(fixture)] = list("power" = fixture.light_power, "color" = fixture.light_color, "tint" = fixture.color)
	apply_descent_lighting(0.4)

/obj/docking_port/mobile/marine_dropship/serica/proc/cabin_sparks()
	for(var/datum/weakref/fixture_ref as anything in descent_lights)
		var/obj/structure/machinery/light/fixture = fixture_ref.resolve()
		if(!fixture?.on || !prob(12))
			continue
		var/obj/effect/overlay/temp/serica_sparks/sparks = new(get_turf(fixture))
		sparks.pixel_x = fixture.pixel_x
		sparks.pixel_y = fixture.pixel_y
		animate(sparks, pixel_y = sparks.pixel_y - 20, time = sparks.effect_duration, easing = QUAD_EASING|EASE_IN)

/obj/effect/overlay/temp/serica_sparks
	icon_state = "sparks"
	effect_duration = 0.7 SECONDS
	light_system = MOVABLE_LIGHT
	light_on = TRUE
	light_range = 2
	light_color = LIGHT_COLOR_FIRE

/obj/docking_port/mobile/marine_dropship/serica/proc/apply_descent_lighting(power_fraction)
	var/normal = power_fraction == 1
	if(blackout)
		for(var/area/deck as anything in shuttle_areas)
			deck.overlays -= blackout
		blackout = null
	if(!power_fraction)
		blackout = mutable_appearance('icons/effects/alphacolors.dmi', "", LIGHTING_PRIMARY_DIMMER_LAYER, LIGHTING_PLANE)
		blackout.color = COLOR_BLACK
		blackout.alpha = 210
		for(var/area/deck as anything in shuttle_areas)
			deck.overlays += blackout
	for(var/datum/weakref/fixture_ref as anything in descent_lights)
		var/obj/structure/machinery/light/fixture = fixture_ref.resolve()
		if(!fixture)
			continue
		var/list/original = descent_lights[fixture_ref]
		var/power = original["power"] * power_fraction
		fixture.set_light(l_power = power, l_color = normal ? original["color"] : LIGHT_COLOR_RED)
		fixture.color = normal ? original["tint"] : LIGHT_COLOR_RED
		if(!power_fraction && fixture.on)
			fixture.icon_state = "[fixture.base_state]0"
		else
			fixture.update_icon()
	if(normal)
		descent_lights = null

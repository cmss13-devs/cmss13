/obj/effect/alien/resin/special/antiair_pylon
	name = XENO_STRUCTURE_PYLON_ANTIAIR
	desc = "A tall, bulbous structure that pulses with acid, venting a steady stream of spores into the sky."
	icon_state = "pylon_antiair"
	light_system = MOVABLE_LIGHT
	health = 1000
	var/datum/antiair_field/xeno/spore_pylon/field

/obj/effect/alien/resin/special/antiair_pylon/Initialize(mapload, hive_ref)
	. = ..()
	var/turf/center = get_turf(src)
	if(. == INITIALIZE_HINT_QDEL || !center)
		return INITIALIZE_HINT_QDEL
	set_light(3, 3, COLOR_GREEN)
	field = new(center, linked_hive.hivenumber)
	SSminimaps.add_marker(src, get_minimap_flag_for_faction(linked_hive.hivenumber), image('icons/ui_icons/map_blips.dmi', null, "pylon_antiair"))

/obj/effect/alien/resin/special/antiair_pylon/Destroy()
	QDEL_NULL(field)
	SSminimaps.remove_marker(src)
	return ..()

/obj/effect/alien/resin/special/antiair_pylon/get_examine_text(mob/user)
	. = ..()
	if(!field || (!isxeno(user) && !isobserver(user)))
		return
	var/width = field.radius * 2 + 1
	. += SPAN_NOTICE("The spore cloud covers a [SPAN_BOLDNOTICE("[width]x[width]")] area.")
	if(field.radius < field.max_radius)
		. += SPAN_NOTICE("Its radius grows by one tile every [SPAN_BOLDNOTICE(DisplayTimeText(field.growth_interval))] until it reaches [SPAN_BOLDNOTICE("[field.max_radius] tiles")].")

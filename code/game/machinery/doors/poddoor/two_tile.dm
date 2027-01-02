/obj/structure/machinery/door/poddoor/two_tile
	dir = EAST
	icon = 'icons/obj/structures/doors/1x2blast_hor.dmi'
	/// Each tile has its own collision and door signal listeners, including the origin.
	var/panel_count = 2
	var/list/obj/structure/machinery/door/poddoor/filler_object/panels

/obj/structure/machinery/door/poddoor/two_tile/opened
	density = FALSE

/obj/structure/machinery/door/poddoor/two_tile/Initialize()
	. = ..()
	panels = list()
	var/turf/panel_tile = get_turf(src)
	for(var/index in 1 to panel_count)
		var/obj/structure/machinery/door/poddoor/filler_object/panel = new(panel_tile)
		panel.density = density
		panel.set_opacity(opacity)
		panels += panel
		panel_tile = get_step(panel_tile, dir)

/obj/structure/machinery/door/poddoor/two_tile/Destroy()
	QDEL_LIST(panels)
	return ..()

/obj/structure/machinery/door/poddoor/two_tile/start_opening(manual)
	set_opacity(FALSE)
	for(var/obj/structure/machinery/door/poddoor/filler_object/panel as anything in panels)
		panel.operating = DOOR_OPERATING_OPENING
		panel.set_opacity(FALSE)

/obj/structure/machinery/door/poddoor/two_tile/finish_open()
	if(operating != DOOR_OPERATING_OPENING || QDELETED(src))
		return
	for(var/obj/structure/machinery/door/poddoor/filler_object/panel as anything in panels)
		panel.finish_open()
	return ..(15 SECONDS)

/obj/structure/machinery/door/poddoor/two_tile/start_closing()
	for(var/obj/structure/machinery/door/poddoor/filler_object/panel as anything in panels)
		panel.operating = DOOR_OPERATING_CLOSING
		panel.density = TRUE
		panel.layer = panel.closed_layer

/obj/structure/machinery/door/poddoor/two_tile/finish_close()
	if(operating != DOOR_OPERATING_CLOSING || QDELETED(src))
		return
	set_opacity(initial(opacity))
	for(var/obj/structure/machinery/door/poddoor/filler_object/panel as anything in panels)
		panel.set_opacity(opacity)
		panel.finish_close()
	return ..()

/obj/structure/machinery/door/poddoor/two_tile/vertical
	dir = NORTH
	icon = 'icons/obj/structures/doors/1x2blast_vert.dmi'

/obj/structure/machinery/door/poddoor/two_tile/vertical/open
	density = FALSE

/obj/structure/machinery/door/poddoor/two_tile/four_tile
	icon = 'icons/obj/structures/doors/1x4blast_hor.dmi'
	panel_count = 4

/obj/structure/machinery/door/poddoor/two_tile/four_tile/open
	density = FALSE

/obj/structure/machinery/door/poddoor/two_tile/four_tile/vertical
	dir = NORTH
	icon = 'icons/obj/structures/doors/1x4blast_vert.dmi'

/obj/structure/machinery/door/poddoor/two_tile/four_tile/vertical/opened
	density = FALSE

/obj/structure/machinery/door/poddoor/two_tile/four_tile/secure
	icon = 'icons/obj/structures/doors/1x4blast_hor_secure.dmi'
	openspeed = 17
	unslashable = TRUE
	unacidable = TRUE

/obj/structure/machinery/door/poddoor/two_tile/four_tile/secure/opened
	density = FALSE

/obj/structure/machinery/door/poddoor/two_tile/four_tile/vertical/secure
	icon = 'icons/obj/structures/doors/1x4blast_vert_secure.dmi'
	openspeed = 17
	unslashable = TRUE
	unacidable = TRUE

/obj/structure/machinery/door/poddoor/two_tile/four_tile/vertical/secure/open
	density = FALSE

/obj/structure/machinery/door/poddoor/two_tile/secure
	icon = 'icons/obj/structures/doors/1x2blast_hor.dmi'
	openspeed = 17
	unslashable = TRUE
	unacidable = TRUE

/obj/structure/machinery/door/poddoor/two_tile/vertical/secure
	icon = 'icons/obj/structures/doors/1x2blast_vert.dmi'
	openspeed = 17
	unacidable = TRUE

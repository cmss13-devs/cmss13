/*
 * Tunnels
 */

#define TUNNEL_COLLAPSING_TIME (60 SECONDS)
#define TUNNEL_CAPACITY 3

/obj/structure/tunnel
	name = "tunnel"
	desc = "A tunnel entrance. Looks like it was dug by some kind of clawed beast."
	icon = 'icons/mob/xenos/effects.dmi'
	icon_state = "hole"

	density = FALSE
	opacity = FALSE
	anchored = TRUE
	unslashable = TRUE
	unacidable = TRUE
	layer = RESIN_STRUCTURE_LAYER
	plane = FLOOR_PLANE

	var/tunnel_desc = "" //description added by the hivelord.

	var/hivenumber = XENO_HIVE_NORMAL
	var/datum/hive_status/hive

	health = 140
	var/id = null //For mapping

/obj/structure/tunnel/Initialize(mapload, h_number)
	. = ..()
	var/turf/L = get_turf(src)
	tunnel_desc = L.loc.name + " ([loc.x], [loc.y]) [pick(GLOB.greek_letters)]"//Default tunnel desc is the <area name> (x, y) <Greek letter>

	if(h_number && GLOB.hive_datum[h_number])
		hivenumber = h_number
		hive = GLOB.hive_datum[h_number]

		set_hive_data(src, h_number)

		hive.tunnels += src

	if(!hive)
		hive = GLOB.hive_datum[hivenumber]

		hive.tunnels += src

	var/obj/effect/alien/resin/trap/resin_trap = locate() in L
	if(resin_trap)
		qdel(resin_trap)

	if(hivenumber == XENO_HIVE_NORMAL)
		RegisterSignal(SSdcs, COMSIG_GLOB_GROUNDSIDE_FORSAKEN_HANDLING, PROC_REF(forsaken_handling))

	add_minimap_marker()

/obj/structure/tunnel/proc/add_minimap_marker()
	SSminimaps.remove_marker(src)
	if(invisibility == INVISIBILITY_ABSTRACT)
		return
	var/image/hive_minimap_blip/tunnel/marker = new('icons/ui_icons/map_blips.dmi', null, "xenotunnel", VERY_HIGH_FLOAT_LAYER)
	marker.hive_target = WEAKREF(src)
	SSminimaps.add_marker(src, hive.minimap_type, marker)

/obj/structure/tunnel/proc/forsaken_handling()
	SIGNAL_HANDLER
	if(is_ground_level(z))
		hive.tunnels -= src
		hivenumber = XENO_HIVE_FORSAKEN
		set_hive_data(src, XENO_HIVE_FORSAKEN)
		hive = GLOB.hive_datum[XENO_HIVE_FORSAKEN]
		hive.tunnels += src
		add_minimap_marker()

	UnregisterSignal(SSdcs, COMSIG_GLOB_GROUNDSIDE_FORSAKEN_HANDLING)

/obj/structure/tunnel/Destroy()
	if(hive)
		hive.tunnels -= src

	for(var/mob/living/carbon/xenomorph/X in contents)
		X.forceMove(loc)
		to_chat(X, SPAN_DANGER("[src] suddenly collapses, forcing you out!"))
	. = ..()

/obj/structure/tunnel/proc/isfriendly(mob/target)
	var/mob/living/carbon/C = target
	if(istype(C) && C.ally_of_hivenumber(hivenumber))
		return TRUE

	return FALSE

/obj/structure/tunnel/get_examine_text(mob/user)
	. = ..()
	if(tunnel_desc && (isfriendly(user) || isobserver(user)))
		. += SPAN_INFO("The pheromone scent reads: \'[tunnel_desc]\'")

/obj/structure/tunnel/proc/healthcheck()
	if(health <= 0)
		visible_message(SPAN_DANGER("[src] suddenly collapses!"))
		qdel(src)

/obj/structure/tunnel/bullet_act(obj/projectile/Proj)
	return FALSE

/obj/structure/tunnel/ex_act(severity)
	health -= severity/2
	healthcheck()

/obj/structure/tunnel/attackby(obj/item/W as obj, mob/user as mob)
	if(!isxeno(user))
		if(istype(W, /obj/item/tool/shovel))
			var/obj/item/tool/shovel/destroying_shovel = W

			if(destroying_shovel.folded)
				return

			playsound(user.loc, 'sound/effects/thud.ogg', 40, 1, 6)

			user.visible_message(SPAN_NOTICE("[user] starts to collapse [src]!"), SPAN_NOTICE("You start collapsing [src]!"))

			if(user.action_busy || !do_after(user, TUNNEL_COLLAPSING_TIME * ((100 - destroying_shovel.shovelspeed) * 0.01), INTERRUPT_ALL, BUSY_ICON_BUILD))
				return

			playsound(loc, 'sound/effects/tunnel_collapse.ogg', 50)

			visible_message(SPAN_NOTICE("[src] collapses in on itself."))

			qdel(src)

		return ..()
	return attack_alien(user)

/obj/structure/tunnel/verb/use_tunnel()
	set name = "Use Tunnel"
	set category = "Object"
	set src in view(1)

	if(isxeno(usr) && isfriendly(usr) && (usr.loc == src))
		tgui_interact(usr)
	else
		to_chat(usr, "You stare into the dark abyss" + "[length(contents) ? ", making out what appears to be two little lights... almost like something is watching." : "."]")

/obj/structure/tunnel/verb/exit_tunnel_verb()
	set name = "Exit Tunnel"
	set category = "Object"
	set src in view(0)

	if(isxeno(usr) && (usr.loc == src))
		exit_tunnel(usr)

/obj/structure/tunnel/ui_status(mob/user, datum/ui_state/state)
	if(!isxeno(user) || user.loc != src || user.action_busy || user.is_mob_incapacitated(TRUE) || !hive || !isfriendly(user))
		return UI_CLOSE
	return UI_INTERACTIVE

/obj/structure/tunnel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		if(ui_status(user) != UI_INTERACTIVE)
			return FALSE
		ui = new(user, src, "Tunnel", "Hive Tunnels")
		return ui.open()
	return TRUE

/obj/structure/tunnel/ui_static_data(mob/user)
	// Only share the terrain image. Live contacts and hive overlays belong to the tactical map.
	var/list/maps = list()
	for(var/level in SSmapping.levels_by_trait(ZTRAIT_GROUND))
		var/datum/hud_displays/display = SSminimaps.minimaps_by_z["[level]"]
		if(!display?.hud_image)
			continue
		var/asset_name = "tunnel_map_[level].png"
		if(!SSassets.cache[asset_name])
			SSassets.transport.register_asset(asset_name, display.hud_image)
		if(SSassets.transport.send_assets(user, asset_name))
			user.client?.browse_queue_flush()
		maps["[level]"] = SSassets.transport.get_asset_url(asset_name)
	return list(
		"maps" = maps,
		"marker" = GLOB.minimap_icons["xenotunnel"],
		"map_size" = MINIMAP_PIXEL_SIZE,
	)

/obj/structure/tunnel/proc/map_position()
	RETURN_TYPE(/list)
	var/datum/hud_displays/display = SSminimaps.minimaps_by_z["[z]"]
	return list(
		"name" = html_decode(tunnel_desc),
		"z" = z,
		"x" = x * MINIMAP_SCALE + display?.x_offset,
		"y" = y * MINIMAP_SCALE + display?.y_offset,
	)

/obj/structure/tunnel/ui_data(mob/user)
	var/list/destinations = list()
	var/list/sorted_tunnels = sort_list_dist(hive.tunnels, src)
	for(var/obj/structure/tunnel/tunnel as anything in sorted_tunnels)
		if(!valid_destination(tunnel))
			continue
		var/list/exit_data = tunnel.map_position()
		exit_data["ref"] = REF(tunnel)
		exit_data["distance"] = round(get_dist_euclidian(src, tunnel))
		destinations += list(exit_data)
	return list(
		"origin" = map_position(),
		"hive_color" = hive.ui_color,
		"destinations" = destinations,
	)

/obj/structure/tunnel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "travel")
		var/obj/structure/tunnel/destination = locate(params["destination"]) in hive.tunnels
		if(istype(destination))
			INVOKE_ASYNC(src, PROC_REF(travel_to), ui.user, destination)
		return TRUE

/obj/structure/tunnel/proc/valid_destination(obj/structure/tunnel/destination)
	return !QDELETED(destination) && destination.loc && destination != src && hive && destination.hive == hive && (destination in hive.tunnels) && is_ground_level(destination.z)

/// The minimap and the destination picker share the same trip and arrival checks.
/obj/structure/tunnel/proc/travel_to(mob/living/carbon/xenomorph/user, obj/structure/tunnel/destination)
	if(user.loc != src || user.action_busy || user.is_mob_incapacitated(TRUE) || !isfriendly(user) || !valid_destination(destination))
		return FALSE

	var/datum/tgui/picker = SStgui.get_open_ui(user, src)
	picker?.close()
	to_chat(user, SPAN_XENONOTICE("We begin moving to our destination."))
	var/tunnel_time = TUNNEL_MOVEMENT_XENO_DELAY
	if(user.mob_size >= MOB_SIZE_BIG)
		tunnel_time = TUNNEL_MOVEMENT_BIG_XENO_DELAY
	else if(islarva(user))
		tunnel_time = TUNNEL_MOVEMENT_LARVA_DELAY

	if(!do_after(user, tunnel_time, INTERRUPT_NO_NEEDHAND, target = src))
		return FALSE
	if(QDELETED(src) || user.loc != src || !isfriendly(user))
		return FALSE
	if(!valid_destination(destination))
		to_chat(user, SPAN_WARNING("The tunnel has collapsed before we reached its exit!"))
		return FALSE
	if(length(destination.contents) >= TUNNEL_CAPACITY)
		to_chat(user, SPAN_WARNING("The tunnel is too crowded, wait for others to exit!"))
		return FALSE

	user.forceMove(destination)
	to_chat(user, SPAN_XENONOTICE("We have reached our destination."))
	return TRUE

/obj/structure/tunnel/proc/exit_tunnel(mob/living/carbon/xenomorph/X)
	. = FALSE //For peace of mind when it comes to dealing with unintended proc failures
	if(X in contents)
		X.forceMove(loc)
		visible_message(SPAN_XENONOTICE("\The [X] pops out of the tunnel!"),
		SPAN_XENONOTICE("We pop out through the other side!"))
		return TRUE

//Used for controling tunnel exiting and returning
/obj/structure/tunnel/clicked(mob/user, list/mods)
	if(!isxeno(user))
		return ..()

	var/mob/living/carbon/xenomorph/xeno_user = user

	if(!isfriendly(user))
		if(mods[ALT_CLICK] && exit_tunnel(xeno_user))
			return TRUE
		return ..()

	if(mods[CTRL_CLICK] && tgui_interact(xeno_user))
		return TRUE
	else if(mods[ALT_CLICK] && exit_tunnel(xeno_user))//Exiting the tunnel
		return TRUE

	return ..()

/obj/structure/tunnel/attack_larva(mob/living/carbon/xenomorph/M)
	. = attack_alien(M)

/obj/structure/tunnel/attack_alien(mob/living/carbon/xenomorph/user)
	if(!istype(user) || user.is_mob_incapacitated(TRUE))
		return XENO_NO_DELAY_ACTION

	if(user.hivenumber != hivenumber)
		if(user.mob_size < MOB_SIZE_BIG)
			to_chat(user, SPAN_XENOWARNING("We aren't large enough to collapse this tunnel!"))
			return XENO_NO_DELAY_ACTION

		user.visible_message(SPAN_XENODANGER("[user] begins to fill [src] with dirt."),
		SPAN_XENONOTICE("We begin to fill [src] with dirt using our massive claws."), max_distance = 3)
		xeno_attack_delay(user)

		if(!do_after(user, 10 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE, src, INTERRUPT_ALL_OUT_OF_RANGE, max_dist = 1))
			to_chat(user, SPAN_XENOWARNING("We decide not to cave the tunnel in."))
			return XENO_NO_DELAY_ACTION

		src.visible_message(SPAN_XENODANGER("[src] caves in!"), max_distance = 3)
		qdel(src)

		return XENO_NO_DELAY_ACTION

	if(user.action_busy)
		to_chat(user, SPAN_WARNING("We are already busy with something."))
		return XENO_NO_DELAY_ACTION

	if(user.anchored)
		to_chat(user, SPAN_XENOWARNING("We can't climb through a tunnel while immobile."))
		return XENO_NO_DELAY_ACTION

	if(user.hauled_mob)
		to_chat(user, SPAN_WARNING("We can't tunnel and haul someone at the same time."))
		user.balloon_alert(user, "we're hauling someone!", text_color = "#7d32bb", delay = 1 SECONDS)
		return XENO_NO_DELAY_ACTION

	if(!length(hive.tunnels))
		to_chat(user, SPAN_WARNING("[src] doesn't seem to lead anywhere."))
		return XENO_NO_DELAY_ACTION

	if(length(contents) >= TUNNEL_CAPACITY)
		to_chat(user, SPAN_WARNING("The tunnel is too crowded, wait for others to exit!"))
		return XENO_NO_DELAY_ACTION

	if(user.banished)
		return XENO_NO_DELAY_ACTION

	var/is_queen = isqueen(user)
	var/tunnel_time = TUNNEL_ENTER_XENO_DELAY

	if(is_queen && istype(SSticker.mode, /datum/game_mode/survive))
		var/datum/game_mode/survive/survive_mode = SSticker.mode
		if(!survive_mode.is_queen_released)
			to_chat(user, SPAN_WARNING("It is too early to tunnel out yet."))
			return XENO_NO_DELAY_ACTION

	if(user.mob_size >= MOB_SIZE_BIG) //Big xenos take WAY longer
		tunnel_time = TUNNEL_ENTER_BIG_XENO_DELAY
	else if(islarva(user)) //Larva can zip through near-instantly, they are wormlike after all
		tunnel_time = TUNNEL_ENTER_LARVA_DELAY

	if(user.mob_size >= MOB_SIZE_BIG)
		user.visible_message(SPAN_XENONOTICE("[user] begins heaving their huge bulk down into [src]."),
			SPAN_XENONOTICE("We begin heaving our monstrous bulk into [src] (<i>[tunnel_desc]</i>)."))
	else
		user.visible_message(SPAN_XENONOTICE("[user] begins crawling down into [src]."),
			SPAN_XENONOTICE("We begin crawling down into [src] (<i>[tunnel_desc]</i>)."))

	xeno_attack_delay(user)
	if(!do_after(user, tunnel_time, INTERRUPT_NO_NEEDHAND, BUSY_ICON_GENERIC, target = src))
		to_chat(user, SPAN_WARNING("Our crawling was interrupted!"))
		return XENO_NO_DELAY_ACTION

	if(user.hauled_mob)
		to_chat(user, SPAN_WARNING("We can't tunnel and haul someone at the same time."))
		user.balloon_alert(user, "we're hauling someone!", text_color = "#7d32bb", delay = 1 SECONDS)
		return XENO_NO_DELAY_ACTION

	if(length(contents) >= TUNNEL_CAPACITY)
		to_chat(user, SPAN_WARNING("The tunnel is too crowded, wait for others to exit!"))
		return XENO_NO_DELAY_ACTION

	user.forceMove(src) //become one with the tunnel

	if(is_queen)
		var/mob/living/carbon/xenomorph/queen/queen_user = user
		queen_user.end_temporary_maturity()

	to_chat(user, SPAN_HIGHDANGER("Ctrl + Click another tunnel on the minimap to travel, Ctrl + Click this tunnel to choose from a list, or Alt + Click it to exit."))
	tgui_interact(user)
	return XENO_NO_DELAY_ACTION

/obj/structure/tunnel/hive_core
	name = "hive core"
	invisibility = INVISIBILITY_ABSTRACT
	flags_atom = NOINTERACT

/obj/structure/tunnel/hive_core/Initialize(mapload, h_number)
	. = ..()
	tunnel_desc = "Hive core - [tunnel_desc]"

/obj/structure/tunnel/hive_core/ex_act(severity)
	return

#undef TUNNEL_CAPACITY
#undef TUNNEL_COLLAPSING_TIME

/obj/structure/tunnel/maint_tunnel
	name = "\improper Maintenance Hatch"
	desc = "An entrance to a maintenance tunnel. You can see bits of slime and resin within. Pieces of debris keep you from getting a closer look."
	icon = 'icons/obj/structures/ladders.dmi'
	icon_state = "hatchclosed"

/obj/structure/tunnel/maint_tunnel/no_xeno_desc
	desc = "An entrance to a maintenance tunnel. Pieces of debris keep you from getting a closer look."

// Hybrisa tunnels
/obj/structure/tunnel/maint_tunnel/hybrisa
	name = "\improper Maintenance Hatch"
	desc = "An entrance to a maintenance tunnel. You can see bits of slime and resin within. Pieces of debris keep you from getting a closer look."
	icon = 'icons/obj/structures/ladders.dmi'
	icon_state = "maintenancehatch_alt"

/obj/structure/tunnel/maint_tunnel/hybrisa/no_xeno_desc
	desc = "An entrance to a maintenance tunnel. Pieces of debris keep you from getting a closer look."

/obj/structure/tunnel/maint_tunnel/hybrisa/grate
	name = "\improper Sewer Manhole"
	desc = "An entrance to a sewage maintenance tunnel. You can see bits of slime and resin within. Pieces of debris keep you from getting a closer look."
	icon = 'icons/obj/structures/ladders.dmi'
	icon_state = "wymanhole"

/obj/structure/tunnel/maint_tunnel/hybrisa/grate/no_xeno_desc
	desc = "An entrance to a sewage maintenance tunnel. Pieces of debris keep you from getting a closer look."

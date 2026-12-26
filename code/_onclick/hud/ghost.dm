/atom/movable/screen/ghost
	icon = 'icons/mob/hud/cm_hud/cm_hud_ghost_objects.dmi'

/atom/movable/screen/ghost/MouseEntered()
	. = ..()
	flick(icon_state + "_anim", src)
	apply_outline()


/atom/movable/screen/ghost/MouseExited(location, control, params)
	. = ..()
	remove_outline()

/atom/movable/screen/attack_ghost(mob/dead/observer/user)
	Click()

/atom/movable/screen/ghost/follow_ghosts
	name = "Follow"
	icon_state = "orbit"

/atom/movable/screen/ghost/follow_ghosts/Click()
	var/mob/dead/observer/ghost = usr
	ghost.follow()

/atom/movable/screen/ghost/reenter_corpse
	name = "Reenter corpse"
	icon_state = "return_to_body"

/atom/movable/screen/ghost/reenter_corpse/Click()
	var/mob/dead/observer/G = usr
	G.reenter_corpse()

/atom/movable/screen/ghost/toggle_huds
	name = "Toggle HUDs"
	icon_state = "hud_prefs"

/atom/movable/screen/ghost/toggle_huds/Click()
	var/client/client = usr.client
	client.toggle_ghost_hud()

/atom/movable/screen/ghost/move_up
	icon = 'icons/mob/hud/cm_hud/cm_hud_ghost_objects.dmi'
	icon_state = "z_level_up"

/atom/movable/screen/ghost/move_up/Click()
	var/mob/dead/observer/ghost = usr

	ghost.teleport_z_up()
	return

/atom/movable/screen/ghost/move_down
	icon = 'icons/mob/hud/cm_hud/cm_hud_ghost_objects.dmi'
	icon_state = "z_level_down"

/atom/movable/screen/ghost/move_down/Click()
	var/mob/dead/observer/ghost = usr

	ghost.teleport_z_down()
	return

/datum/hud/ghost
	var/datum/custom_hud/ghost/ghost_ui_datum

/datum/hud/ghost/New(mob/owner)
	. = ..()
	ui_datum = GLOB.custom_huds_list[HUD_GHOST]
	ghost_ui_datum = ui_datum

	var/atom/movable/screen/using

	using = new /atom/movable/screen/ghost/follow_ghosts()
	using.screen_loc = ghost_ui_datum.ui_ghost_orbit
	static_inventory += using

	using = new /atom/movable/screen/ghost/reenter_corpse()
	using.screen_loc = ghost_ui_datum.ui_ghost_return_to_body
	static_inventory += using

	using = new /atom/movable/screen/ghost/toggle_huds()
	using.screen_loc = ghost_ui_datum.ui_ghost_hud_prefs
	static_inventory += using

	// Using the same slot because they are two parts of the same slot
	using = new /atom/movable/screen/ghost/move_up()
	using.screen_loc = ghost_ui_datum.ui_ghost_moveupdown
	static_inventory += using

	using = new /atom/movable/screen/ghost/move_down()
	using.screen_loc = ghost_ui_datum.ui_ghost_moveupdown
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_as_joe()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_as_joe
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_as_pred()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_as_pred
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_as_xeno()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_as_xeno
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_as_responder()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_as_responder
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_as_hugger()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_as_hugger
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_as_colony_joe()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_as_colony_joe
	static_inventory += using

	using = new /atom/movable/screen/ghost/view_crew_manifest()
	using.screen_loc = ghost_ui_datum.ui_ghost_view_crew_manifest
	static_inventory += using

	using = new /atom/movable/screen/ghost/view_hive_status()
	using.screen_loc = ghost_ui_datum.ui_ghost_view_hive_status
	static_inventory += using

	using = new /atom/movable/screen/ghost/join_ert()
	using.screen_loc = ghost_ui_datum.ui_ghost_join_ert
	static_inventory += using

	draw_backhud(ui_datum)
	draw_screen_border(ui_datum)


/datum/hud/ghost/draw_backhud(datum/custom_hud/ui_datum)
	. = ..()
	backhud = new /atom/movable/screen/backhud/ghost()
	// backhud.icon = 'icons/mob/hud/cm_hud/cmhud_marine_background.dmi'
	backhud.screen_loc = ui_datum.ui_backhud
	infodisplay += backhud


/datum/hud/ghost/show_hud(version = 0, mob/viewmob)
	// don't show this HUD if observing; show the HUD of the observee
	var/mob/dead/observer/O = mymob
	if (istype(O) && O.observe_target_mob)
		plane_masters_update()
		return FALSE

	. = ..()
	if(!.)
		return
	var/mob/screenmob = viewmob || mymob

	if(!hud_shown)
		screenmob.client.remove_from_screen(static_inventory)
	else
		screenmob.client.add_to_screen(static_inventory)

/atom/movable/screen/ghost/join_as_joe
	name = "Join as Working Joe"
	icon_state = "join_as_joe"

/atom/movable/screen/ghost/join_as_joe/Click()
	var/mob/dead/observer/ghost = usr
	ghost.join_as_joe()

/atom/movable/screen/ghost/join_as_pred
	name = "Join the Hunt"
	icon_state = "join_as_pred"

/atom/movable/screen/ghost/join_as_pred/Click()
	var/mob/dead/observer/ghost = usr
	ghost.join_as_yautja()

/atom/movable/screen/ghost/join_as_xeno
	name = "Join as Xeno"
	icon_state = "join_as_xeno"

/atom/movable/screen/ghost/join_as_xeno/Click()
	var/mob/dead/observer/ghost = usr

	. = ..()
	if(!ghost.client)
		return

	if(SSticker.current_state < GAME_STATE_PLAYING || !SSticker.mode)
		to_chat(ghost, SPAN_BOLDNOTICE("The game hasn't started yet!"))
		ghost.balloon_alert(ghost, "game must start!")
		return

	if(SSticker.mode.check_xeno_late_join(ghost))
		SSticker.mode.attempt_to_join_as_xeno(ghost)

/atom/movable/screen/ghost/join_as_responder
	name = "Join as a Fax Responder"
	icon_state = "join_as_faxrspnd"

/atom/movable/screen/ghost/join_as_responder/Click()
	var/mob/dead/observer/ghost = usr
	ghost.join_as_responder()

/atom/movable/screen/ghost/join_as_colony_joe
	name = "Join as a Colony Synth"
	icon_state = "join_as_synth"

/atom/movable/screen/ghost/join_as_colony_joe/Click()
	var/mob/dead/observer/ghost = usr
	ghost.join_as_colony_joe()

/atom/movable/screen/ghost/join_as_hugger
	name = "Join as a Facehugger"
	icon_state = "join_as_hugger"

/atom/movable/screen/ghost/join_as_hugger/Click()
	var/mob/dead/observer/ghost = usr
	ghost.join_as_facehugger()

/atom/movable/screen/ghost/view_hive_status
	name = "View Hive Status"
	icon_state = "hive_status"

/atom/movable/screen/ghost/view_hive_status/Click()
	var/mob/dead/observer/ghost = usr
	ghost.hive_status()

/atom/movable/screen/ghost/view_crew_manifest
	name = "View Crew Manifest"
	icon_state = "crew_manifest"

/atom/movable/screen/ghost/view_crew_manifest/Click()
	var/mob/dead/observer/ghost = usr
	GLOB.crew_manifest.open_ui(ghost)

/atom/movable/screen/ghost/join_ert
	name = "Join Response Team"
	icon_state = "join_as_ert"

/atom/movable/screen/ghost/join_ert/New()
	. = ..()
	RegisterSignal(SSdcs, list(COMSIG_GLOB_ERT_CALLED, COMSIG_GLOB_ERT_SPAWNED), PROC_REF(check_button))

/atom/movable/screen/ghost/join_ert/proc/check_button()
	SIGNAL_HANDLER
	icon_state = length(SSticker.mode?.picked_calls) ? "join_as_ert_active" : "join_as_ert"

/atom/movable/screen/ghost/join_ert/Click()
	var/mob/dead/observer/ghost = usr
	ghost.do_join_response_team()

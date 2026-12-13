/obj/vehicle/multitile/arc
	name = "\improper M540-B Armored Recon Carrier"
	desc = "An M540-B Armored Recon Carrier. A lightly armored reconnaissance and intelligence vehicle. Entrances on the sides."

	icon = 'icons/obj/vehicles/arc.dmi'
	icon_state = "arc_base"
	pixel_x = -48
	pixel_y = -48

	bound_width = 96
	bound_height = 96

	bound_x = -32
	bound_y = -32

	health = 800

	interior_map = /datum/map_template/interior/arc

	passengers_slots = 2 // 5 total. Reserved slots are added to passenger slots.
	xenos_slots = 4

	entrances = list(
		"right" = list(-2, 0),
	)

	entrance_speed = 0.5 SECONDS

	required_skill = SKILL_VEHICLE_LARGE

	uses_rubber_tires = TRUE
	movement_sound = 'sound/vehicles/tank_driving.ogg'

	luminosity = 7

	hardpoints_allowed = list(
		/obj/item/hardpoint/locomotion/arc_wheels,
		/obj/item/hardpoint/primary/arc_sentry,
		/obj/item/hardpoint/support/arc_antenna,
	)

	seats = list(
		VEHICLE_DRIVER = null,
	)

	active_hp = list(
		VEHICLE_DRIVER = null,
	)

	vehicle_flags = VEHICLE_CLASS_LIGHT

	mob_size_required_to_hit = MOB_SIZE_XENO

	dmg_multipliers = list(
		"all" = 1,
		"acid" = 1.8,
		"slash" = 1.1,
		"bullet" = 0.6,
		"explosive" = 0.8,
		"blunt" = 0.8,
		"abstract" = 1,
	)

	move_max_momentum = 2.2
	move_momentum_build_factor = 1.5
	move_turn_momentum_loss_factor = 0.8

	vehicle_ram_multiplier = VEHICLE_TRAMPLE_DAMAGE_APC_REDUCTION
	minimap_icon_state = "arc"

	/// If the ARC has its antenna up, making it unable to move but enabling the turret and sensor wallhack
	var/antenna_deployed = FALSE
	/// How long it takes to deploy or retract the antenna
	var/antenna_toggle_time = 10 SECONDS
	/// Range of the ARC's xenomorph wallhacks
	var/sensor_radius = 45
	/// weakrefs of xenos temporarily added to the marine minimap
	var/list/minimap_added = list()

/obj/vehicle/multitile/arc/Initialize()
	. = ..()
	RegisterSignal(src, COMSIG_ARC_ANTENNA_TOGGLED, PROC_REF(on_antenna_toggle))

/obj/vehicle/multitile/arc/Destroy()
	remove_xenos_from_minimap()
	minimap_added = null
	return ..()

/obj/vehicle/multitile/arc/update_minimap_icon(modules_broken)
	. = ..()
	if(modules_broken)
		remove_xenos_from_minimap()

/obj/vehicle/multitile/arc/crew_mousedown(datum/source, atom/object, turf/location, control, params)
	var/list/modifiers = params2list(params)
	if(modifiers[SHIFT_CLICK] || modifiers[MIDDLE_CLICK] || modifiers[RIGHT_CLICK] || modifiers[BUTTON4] || modifiers[BUTTON5]) //don't step on examine, point, etc
		return

	switch(get_mob_seat(source))
		if(VEHICLE_DRIVER)
			if(modifiers[LEFT_CLICK] && modifiers[CTRL_CLICK])
				activate_horn()

/obj/vehicle/multitile/arc/get_examine_text(mob/user)
	. = ..()
	if(!isxeno(user))
		return

	if(health > 0)
		. += SPAN_XENO("[src] can be crawled under once destroyed.")
	else
		. += SPAN_XENO("[src] can be crawled under by <b>dragging our sprite</b> to it.")

/obj/vehicle/multitile/arc/proc/on_antenna_toggle(datum/source)
	SIGNAL_HANDLER

	if(antenna_deployed)
		START_PROCESSING(SSslowobj, src)
	else
		STOP_PROCESSING(SSslowobj, src)
		remove_xenos_from_minimap()

/obj/vehicle/multitile/arc/proc/remove_xenos_from_minimap()
	for(var/datum/weakref/xeno_weakref as anything in minimap_added)
		var/mob/living/carbon/xenomorph/current_xeno = xeno_weakref.resolve()
		current_xeno?.add_minimap_marker() // Resets their flags
	minimap_added.Cut()

/obj/vehicle/multitile/arc/proc/update_xenos_on_minimap()
	var/turf/my_turf = get_turf(src)
	var/is_ground = is_ground_level(my_turf.z)
	if(!is_ground && !is_mainship_level(my_turf.z))
		remove_xenos_from_minimap()
		return

	for(var/mob/living/carbon/xenomorph/current_xeno as anything in GLOB.living_xeno_list)
		var/turf/xeno_turf = get_turf(current_xeno)
		var/datum/weakref/xeno_weakref = WEAKREF(current_xeno)
		var/matching_z = xeno_turf && is_ground ? is_ground_level(xeno_turf.z) : is_mainship_level(xeno_turf.z)
		if(!matching_z || get_dist(current_xeno, src) > sensor_radius)
			if(xeno_weakref in minimap_added)
				current_xeno.add_minimap_marker() // Resets their flags
				minimap_added -= xeno_weakref
			continue

		if(xeno_weakref in minimap_added)
			continue

		current_xeno.add_minimap_marker(MINIMAP_FLAG_USCM|get_minimap_flag_for_faction(current_xeno.hivenumber))
		minimap_added += xeno_weakref

/obj/vehicle/multitile/arc/process()
	if(health <= 0 || !visible_in_tacmap)
		return

	var/obj/item/hardpoint/support/arc_antenna/antenna = locate() in hardpoints
	if(!antenna || antenna.health <= 0 || !antenna_deployed)
		remove_xenos_from_minimap()
		return

	update_xenos_on_minimap()

/obj/vehicle/multitile/arc/relaymove(mob/user, direction)
	if(antenna_deployed)
		return FALSE

	return ..()

/obj/vehicle/multitile/arc/load_role_reserved_slots()
	var/datum/role_reserved_slots/RRS = new
	RRS.category_name = "CIC Officer"
	RRS.roles = list(JOB_SO, JOB_SEA, JOB_XO, JOB_CO, JOB_GENERAL)
	RRS.total = 2
	role_reserved_slots += RRS

	RRS = new
	RRS.category_name = "Intelligence Officer"
	RRS.roles = list(JOB_INTEL)
	RRS.total = 1
	role_reserved_slots += RRS

/obj/vehicle/multitile/arc/set_seated_mob(seat, mob/living/M)
	. = ..()
	if(!.)
		return

	give_action(M, /datum/action/human_action/toggle_arc_antenna)

/obj/vehicle/multitile/arc/add_seated_verbs(mob/living/M, seat)
	if(!M.client)
		return
	add_verb(M.client, list(
		/obj/vehicle/multitile/proc/get_status_info,
		/obj/vehicle/multitile/arc/proc/open_arc_controls_guide,
		/obj/vehicle/multitile/proc/toggle_door_lock,
		/obj/vehicle/multitile/proc/activate_horn,
		/obj/vehicle/multitile/proc/name_vehicle,
		/obj/vehicle/multitile/arc/proc/toggle_antenna,
	))

/obj/vehicle/multitile/arc/remove_seated_verbs(mob/living/M, seat)
	if(!M.client)
		return
	remove_verb(M.client, list(
		/obj/vehicle/multitile/proc/get_status_info,
		/obj/vehicle/multitile/arc/proc/open_arc_controls_guide,
		/obj/vehicle/multitile/proc/toggle_door_lock,
		/obj/vehicle/multitile/proc/activate_horn,
		/obj/vehicle/multitile/proc/name_vehicle,
		/obj/vehicle/multitile/arc/proc/toggle_antenna,
	))
	SStgui.close_user_uis(M, src)

/obj/vehicle/multitile/arc/initialize_cameras(change_tag = FALSE)
	if(!camera)
		camera = new /obj/structure/machinery/camera/vehicle(src)
	if(change_tag)
		camera.c_tag = "#[rand(1,100)] M540-B \"[nickname]\" ARC"
		if(camera_int)
			camera_int.c_tag = camera.c_tag + " interior"
	else
		camera.c_tag = "#[rand(1,100)] M540-B ARC"
		if(camera_int)
			camera_int.c_tag = camera.c_tag + " interior"

/obj/vehicle/multitile/arc/MouseDrop_T(mob/M, mob/user)
	. = ..()
	if((M != user) || !isxeno(user))
		return

	if(health > 0)
		to_chat(user, SPAN_XENO("We can't go under [src] until it is destroyed!"))
		return

	var/turf/current_turf = get_turf(user)
	var/dir_to_go = get_dir(current_turf, src)
	for(var/i in 1 to 3)
		current_turf = get_step(current_turf, dir_to_go)
		if(!(current_turf in locs))
			break

		if(current_turf.density)
			to_chat(user, SPAN_XENO("The path under [src] is obstructed!"))
			return

	// Now we check to make sure the turf on the other side of the ARC isn't dense too
	current_turf = get_step(current_turf, dir_to_go)
	if(current_turf.density)
		to_chat(user, SPAN_XENO("The path under [src] is obstructed!"))
		return

	to_chat(user, SPAN_XENO("We begin to crawl under [src]..."))
	if(!do_after(user, 3 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE))
		to_chat(user, SPAN_XENO("We stop crawling under [src]."))
		return

	user.forceMove(current_turf)
	to_chat(user, SPAN_XENO("We crawl to the other side of [src]."))

/*
** PRESETS SPAWNERS
*/
/obj/effect/vehicle_spawner/arc
	name = "ARC Transport Spawner"
	icon = 'icons/obj/vehicles/apc.dmi'
	icon_state = "apc_base"
	pixel_x = -48
	pixel_y = -48

/obj/effect/vehicle_spawner/arc/Initialize()
	. = ..()
	spawn_vehicle()
	return INITIALIZE_HINT_QDEL

/obj/effect/vehicle_spawner/arc/spawn_vehicle()
	var/obj/vehicle/multitile/arc/ARC = new (loc)

	load_misc(ARC)
	load_hardpoints(ARC)
	handle_direction(ARC)
	ARC.update_icon()
	return ARC

/obj/effect/vehicle_spawner/arc/load_hardpoints(obj/vehicle/multitile/arc/vehicle)
	vehicle.add_hardpoint(new /obj/item/hardpoint/locomotion/arc_wheels)
	vehicle.add_hardpoint(new /obj/item/hardpoint/primary/arc_sentry)
	vehicle.add_hardpoint(new /obj/item/hardpoint/support/arc_antenna)

/obj/effect/vehicle_spawner/arc/broken/spawn_vehicle()
	var/obj/vehicle/multitile/arc/vehicle = ..()
	load_damage(vehicle)
	vehicle.update_icon()

/obj/effect/vehicle_spawner/arc/broken/load_hardpoints(obj/vehicle/multitile/arc/vehicle)
	return

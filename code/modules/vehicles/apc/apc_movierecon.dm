/obj/vehicle/multitile/apc/command/movierecon
	name = "M577A3-REC Armored Personnel Carrier"
	desc = "A modification of the M577 Armored Personnel Carrier designed to act as an all in one command, surgical, and transport vehicle specifically made for Force Reconnaissance units. An armored transport with four big wheels. Has inbuilt sensor tower and a field command and surgical station installed inside. Entrances on the sides."

	icon = 'icons/obj/vehicles/movieapc.dmi'
	icon_state = "apc_base_movie"
	pixel_x = -64
	pixel_y = -64

	health = 800

	bound_width = 96
	bound_height = 96

	interior_map = /datum/map_template/interior/apc_movierecon

	hardpoints_allowed = list(
		/obj/item/hardpoint/primary/dualcannon,
		/obj/item/hardpoint/secondary/frontalcannon,
		/obj/item/hardpoint/support/flare_launcher,
		/obj/item/hardpoint/locomotion/apc_wheels,
	)

	entrances = list(
		"right rear" = list(-2, 1),
		"right front" = list(-2, 0),
	)

	var/camera_model = "M577A3-REC"
	COOLDOWN_DECLARE(core_weed_warning)

/obj/vehicle/multitile/apc/command/movierecon/Initialize()
	. = ..()
	if(SSticker.bug_hunt_platoon)
		RegisterSignal(src, COMSIG_MOVABLE_TURF_ENTER, PROC_REF(block_core_weeds))

/obj/vehicle/multitile/apc/command/movierecon/proc/block_core_weeds(atom/movable/source, turf/target_turf)
	SIGNAL_HANDLER
	for(var/obj/effect/alien/resin/special/pylon/core/bug_hunt/core in target_turf.linked_pylons)
		if(QDELETED(core) || !core.node?.is_in_range(target_turf))
			continue
		// Let a vehicle caught inside a newly placed core's range drive out.
		if(z == core.z && get_dist(target_turf, core) > get_dist(loc, core))
			continue
		if(seats[VEHICLE_DRIVER] && COOLDOWN_FINISHED(src, core_weed_warning))
			to_chat(seats[VEHICLE_DRIVER], SPAN_WARNING("The massive sprawl of resin from the hive core prevents you from driving any farther!"))
			COOLDOWN_START(src, core_weed_warning, 3 SECONDS)
		return COMPONENT_TURF_DENY_MOVEMENT

/obj/vehicle/multitile/apc/command/movierecon/add_seated_verbs(mob/living/M, seat)
	if(!M.client)
		return
	add_verb(M.client, list(
		/obj/vehicle/multitile/proc/get_status_info,
		/obj/vehicle/multitile/proc/open_controls_guide,
		/obj/vehicle/multitile/proc/name_vehicle,
	))
	if(seat == VEHICLE_DRIVER)
		add_verb(M.client, list(
			/obj/vehicle/multitile/proc/toggle_door_lock,
			/obj/vehicle/multitile/proc/switch_hardpoint,
			/obj/vehicle/multitile/proc/cycle_hardpoint,
			/obj/vehicle/multitile/proc/activate_horn,
		))
	else if(seat == VEHICLE_GUNNER)
		add_verb(M.client, list(
			/obj/vehicle/multitile/proc/switch_hardpoint,
			/obj/vehicle/multitile/proc/cycle_hardpoint,
		))

/obj/vehicle/multitile/apc/command/movierecon/remove_seated_verbs(mob/living/M, seat)
	if(!M.client)
		return
	remove_verb(M.client, list(
		/obj/vehicle/multitile/proc/get_status_info,
		/obj/vehicle/multitile/proc/open_controls_guide,
		/obj/vehicle/multitile/proc/name_vehicle,
	))
	SStgui.close_user_uis(M, src)
	if(seat == VEHICLE_DRIVER)
		remove_verb(M.client, list(
			/obj/vehicle/multitile/proc/toggle_door_lock,
			/obj/vehicle/multitile/proc/switch_hardpoint,
			/obj/vehicle/multitile/proc/cycle_hardpoint,
			/obj/vehicle/multitile/proc/activate_horn,
		))
	else if(seat == VEHICLE_GUNNER)
		remove_verb(M.client, list(
			/obj/vehicle/multitile/proc/switch_hardpoint,
			/obj/vehicle/multitile/proc/cycle_hardpoint,
		))

/obj/vehicle/multitile/apc/command/movierecon/initialize_cameras(change_tag = FALSE)
	if(!camera)
		camera = new /obj/structure/machinery/camera/vehicle(src)
	camera.c_tag = "#[rand(1,100)] [camera_model]"
	if(change_tag)
		camera.c_tag += " \"[nickname]\""
	camera.c_tag += " APC"
	if(camera_int)
		camera_int.c_tag = camera.c_tag + " interior"

/obj/vehicle/multitile/apc/command/movierecon/load_hardpoints()
	add_hardpoint(new /obj/item/hardpoint/primary/dualcannon)
	add_hardpoint(new /obj/item/hardpoint/secondary/frontalcannon)
	add_hardpoint(new /obj/item/hardpoint/support/flare_launcher)
	add_hardpoint(new /obj/item/hardpoint/locomotion/apc_wheels)

/obj/vehicle/multitile/apc/command/movierecon/proc/load_fpw(obj/vehicle/multitile/apc/V)
	var/obj/item/hardpoint/special/firing_port_weapon/FPW = new
	FPW.allowed_seat = VEHICLE_DRIVER
	V.add_hardpoint(FPW)
	FPW.dir = turn(V.dir, 90)
	FPW.name = "Left "+ initial(FPW.name)
	FPW.origins = list(1, 0)
	FPW.muzzle_flash_pos = list(
		"1" = list(-18, 14),
		"2" = list(18, -42),
		"4" = list(34, 3),
		"8" = list(-32, -34)
	)

	FPW = new
	FPW.allowed_seat = VEHICLE_DRIVER
	V.add_hardpoint(FPW)
	FPW.dir = turn(V.dir, -90)
	FPW.name = "Right "+ initial(FPW.name)
	FPW.origins = list(-1, 0)
	FPW.muzzle_flash_pos = list(
		"1" = list(16, 14),
		"2" = list(-18, -42),
		"4" = list(34, -34),
		"8" = list(-32, 2)
	)

/*
** PRESETS SPAWNERS
*/
/obj/effect/vehicle_spawner/apc_movierecon
	name = "Movie Recon APC Spawner"
	icon = 'icons/obj/vehicles/movieapc.dmi'
	icon_state = "apc_base_movie"
	pixel_x = -64
	pixel_y = -64

/obj/effect/vehicle_spawner/apc_movierecon/Initialize()
	. = ..()
	spawn_vehicle()
	qdel(src)

//PRESET: no hardpoints
/obj/effect/vehicle_spawner/apc_movierecon/spawn_vehicle(vehicle_type = /obj/vehicle/multitile/apc/command/movierecon)
	var/obj/vehicle/multitile/apc/command/movierecon/vehicle = new vehicle_type(loc)

	load_misc(vehicle)
	load_hardpoints(vehicle)
	handle_direction(vehicle)
	vehicle.update_icon()

//PRESET: only wheels installed
/obj/effect/vehicle_spawner/apc_movierecon/plain/load_hardpoints(obj/vehicle/multitile/apc/movie/V)
	V.add_hardpoint(new /obj/item/hardpoint/locomotion/apc_wheels)

//PRESET: default hardpoints, destroyed
/obj/effect/vehicle_spawner/apc_movierecon/decrepit/spawn_vehicle()
	var/obj/vehicle/multitile/apc/command/movierecon/APC = new (loc)

	load_misc(APC)
	APC.load_hardpoints()
	handle_direction(APC)
	load_damage(APC)
	APC.update_icon()

//PRESET: default hardpoints
/obj/effect/vehicle_spawner/apc_movierecon/fixed/spawn_vehicle()
	if(SSticker.bug_hunt_platoon == FACTION_UPP && is_mainship_level(z))
		return ..(/obj/vehicle/multitile/apc/command/movierecon/upp)
	return ..()

/obj/effect/vehicle_spawner/apc_movierecon/fixed/load_hardpoints(obj/vehicle/multitile/apc/command/movierecon/vehicle)
	vehicle.load_hardpoints()
	for(var/obj/item/hardpoint/hardpoint as anything in vehicle.get_hardpoints_with_ammo())
		for(var/i in 1 to hardpoint.max_clips)
			LAZYADD(hardpoint.backup_clips, new hardpoint.ammo.type(hardpoint))

/obj/structure/droppod/container/personnel
	name = "\improper DDR-E3 Dead Drop Re-Entry Insertion Vehicle" //Actual canon btw
	desc = "A single-person orbital insertion pod. Drag yourself onto the open pod to board, then select a deployment target on its control panel."
	icon = 'icons/halo/obj/structures/drop_pod.dmi'
	icon_state = "drop_pod"
	layer = 5.1
	pixel_x = -16
	climbable = FALSE
	wrenchable = FALSE
	droppod_flags = DROPPOD_DROPPED|DROPPOD_OPEN
	drop_time = 30 SECONDS
	dropping_time = 1 SECONDS
	open_time = 1 SECONDS
	max_hold_items = 0
	open_sound = 'sound/effects/odst_pod/pod_door_open.ogg'
	close_sound = 'sound/effects/odst_pod/pod_door_close.ogg'
	landing_sound = 'sound/effects/odst_pod/pod_jet.ogg'
	land_sound = 'sound/effects/odst_pod/pod_land_1.ogg'
	var/landing_scatter = 5
	var/mob/living/carbon/human/occupant
	var/datum/turf_reservation/reservation
	var/atom/movable/overlay/door

/obj/structure/droppod/container/personnel/Initialize(mapload)
	. = ..()
	door = new
	door.icon = icon
	door.icon_state = "pod_door_open"
	door.pixel_y = 24
	door.layer = 5.8
	door.vis_flags = VIS_INHERIT_ID|VIS_INHERIT_PLANE
	vis_contents += door
	update_icon()

/obj/structure/droppod/container/personnel/Destroy()
	if(reservation)
		forceMove(get_turf(warning_zone))
	for(var/atom/movable/content in contents)
		content.forceMove(get_turf(src))
	QDEL_NULL(reservation)
	QDEL_NULL(door)
	return ..()

/obj/structure/droppod/container/personnel/return_temperature()
	return T20C

/obj/structure/droppod/container/personnel/update_icon()
	overlays.Cut()
	overlays += image(icon, null, "pod_overlay", 5.4)
	var/door_offset = droppod_flags & DROPPOD_OPEN ? 24 : 0
	if(door.pixel_y != door_offset)
		door.icon_state = "pod_door_open"
		animate(door, pixel_y = door_offset, time = 1 SECONDS, easing = SINE_EASING)
		if(!door_offset)
			animate(icon_state = "pod_door", time = 0)
	if(!(droppod_flags & DROPPOD_DROPPED))
		var/image/chute = image(icon, null, droppod_flags & DROPPOD_DROPPING ? "chute_open" : "chute", 5.7)
		if(droppod_flags & DROPPOD_DROPPING)
			chute.pixel_y = 32
		overlays += chute
	if(occupant)
		var/image/occupant_image = image(occupant.appearance, layer = 5.2)
		occupant_image.pixel_x = 16
		occupant_image.pixel_y = 10
		occupant_image.dir = SOUTH
		if(occupant.body_position == LYING_DOWN)
			occupant_image.transform = occupant.transform.Turn(-90)
		overlays += occupant_image

/obj/structure/droppod/container/personnel/open(mob/user)
	if(!can_be_opened || (droppod_flags & DROPPOD_OPEN))
		return
	can_be_opened = FALSE
	door.icon_state = "pod_door_open"
	animate(door, pixel_y = 24, time = open_time, easing = SINE_EASING)
	sleep(open_time)
	if(QDELETED(src))
		return
	can_be_opened = TRUE
	var/mob/living/carbon/human/passenger = occupant
	..()
	set_density(FALSE)
	if(!passenger)
		return
	for(var/exit_direction in list(SOUTH, EAST, WEST, NORTH))
		var/turf/exit = get_step(src, exit_direction)
		if(!istype(exit, /turf/open) || istype(exit, /turf/open/space) || is_blocked_turf(exit) || (locate(/obj/structure/droppod) in exit))
			continue
		passenger.forceMove(exit)
		passenger.setDir(exit_direction)
		break

/obj/structure/droppod/container/personnel/attack_hand(mob/user)
	if(!occupant)
		return ..()

/obj/structure/droppod/container/personnel/MouseDrop_T(atom/movable/target, mob/user)
	if(target != user || !ishuman(user) || !user.Adjacent(src) || user.is_mob_incapacitated())
		return
	if(occupant || !(droppod_flags & DROPPOD_OPEN))
		return
	if(!do_after(user, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_GENERIC, src))
		return
	if(user.buckled || user.is_mob_incapacitated() || !user.Adjacent(src))
		return
	if(occupant || !(droppod_flags & DROPPOD_OPEN))
		return
	occupant = user
	close()
	user.forceMove(src)
	tgui_interact(user)

/obj/structure/droppod/container/personnel/Exited(atom/movable/gone, direction)
	..()
	if(gone == occupant)
		occupant.client?.soundOutput?.update_ambience()
		occupant = null
		update_icon()

/obj/structure/droppod/container/personnel/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "PersonnelDropPod", name)
		ui.open()

/obj/structure/droppod/container/personnel/ui_state(mob/user)
	return GLOB.contained_state

/obj/structure/droppod/container/personnel/ui_status(mob/user, datum/ui_state/state)
	if(user != occupant)
		return UI_CLOSE
	return ..()

/obj/structure/droppod/container/personnel/proc/get_target_turf(atom/target)
	var/turf/location = get_turf(target)
	if(location && SSinterior.in_interior(location))
		var/datum/interior/interior = SSinterior.get_interior_by_coords(location.x, location.y, location.z)
		location = get_turf(interior?.exterior)
	return location

/obj/structure/droppod/container/personnel/proc/get_targets()
	var/list/targets = list()
	for(var/obj/item/storage/backpack/marine/satchel/rto/pack in GLOB.radio_packs)
		var/mob/living/carbon/human/carrier = pack.loc
		if(!istype(carrier) || carrier.stat == DEAD)
			continue
		var/turf/location = get_target_turf(carrier)
		if(is_ground_level(location?.z))
			targets[carrier] = "RTO: [carrier.real_name] ([get_area_name(location)])"
	for(var/obj/vehicle/multitile/apc/apc in GLOB.all_multi_vehicles)
		if(is_ground_level(apc.z))
			targets[apc] = "APC: [apc.name] ([get_area_name(apc)])"
	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[FACTION_MARINE]
	for(var/datum/cas_signal/signal in cas_group.cas_signals)
		if(!signal.valid_signal() || signal.obstructed_signal())
			continue
		if(!istype(signal.signal_loc, /obj/item/device/flashlight/flare/signal) && !istype(signal.signal_loc, /obj/effect/overlay/temp/laser_target))
			continue
		var/turf/location = get_turf(signal.signal_loc)
		if(is_ground_level(location.z))
			targets[signal.signal_loc] = signal.get_name()
	return targets

/obj/structure/droppod/container/personnel/ui_data(mob/user)
	var/list/data = list()
	data["inflight"] = !(droppod_flags & DROPPOD_DROPPED)
	data["ready"] = can_deploy()
	data["first_drop"] = SSobjectives.first_drop_complete
	data["targets"] = list()
	var/list/targets = get_targets()
	for(var/atom/target as anything in targets)
		data["targets"] += list(list("name" = targets[target], "id" = REF(target)))
	return data

/obj/structure/droppod/container/personnel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return
	switch(action)
		if("exit")
			if(droppod_flags & DROPPOD_DROPPED)
				open(usr)
				return TRUE
		if("launch")
			var/atom/target = locate(params["target"]) in get_targets()
			if(target)
				return start_launch_pod(get_target_turf(target))

/obj/structure/droppod/container/personnel/proc/can_deploy()
	return can_be_opened && (droppod_flags & DROPPOD_DROPPED) && is_mainship_level(z) && SSobjectives.first_drop_complete

/obj/structure/droppod/container/personnel/proc/checklanding(turf/target)
	if(!istype(target, /turf/open) || istype(target, /turf/open/space) || target.density)
		return FALSE
	var/area/landing_area = get_area(target)
	if(landing_area.ceiling > CEILING_METAL || target.get_pylon_protection_level() >= TURF_PROTECTION_CAS)
		return FALSE
	for(var/atom/movable/blocker in target)
		if(blocker == src)
			continue
		if(blocker.density || isliving(blocker) || istype(blocker, /obj/structure/droppod))
			return FALSE
	return TRUE

/obj/structure/droppod/container/personnel/proc/find_new_target(turf/center)
	for(var/turf/candidate in shuffle(RANGE_TURFS(landing_scatter, center)))
		if(checklanding(candidate))
			return candidate

/obj/structure/droppod/container/personnel/proc/start_launch_pod(turf/target)
	if(!can_deploy())
		return FALSE
	var/turf/landing = find_new_target(target)
	if(!landing)
		to_chat(occupant, SPAN_WARNING("No clear landing site is available near that target."))
		return FALSE
	var/turf/berth = get_turf(src)
	log_game("[key_name(occupant)] launched [src] towards [AREACOORD(landing)].")
	set_density(FALSE)
	droppod_flags &= ~DROPPOD_DROPPED
	reservation = SSmapping.request_turf_block_reservation(17, 17, turf_type_override = /turf/open/space/transit/south)
	if(!reservation)
		droppod_flags |= DROPPOD_DROPPED
		open()
		return FALSE
	launch(landing)
	var/turf/bottom_left = reservation.bottom_left_turfs[1]
	forceMove(locate(bottom_left.x + 8, bottom_left.y + 8, bottom_left.z))
	invisibility = 0
	playsound_client(occupant.client, 'sound/effects/escape_pod_launch.ogg', null, 70)
	occupant.client?.soundOutput?.update_ambience(ambience_override = 'sound/ambience/shuttle_fly_loop.ogg')
	addtimer(CALLBACK(src, PROC_REF(play_travel_sound)), drop_time - 6 SECONDS)
	shake_camera(occupant, drop_time, 0.1)
	new type(berth)
	return TRUE

/obj/structure/droppod/container/personnel/proc/play_travel_sound()
	playsound_client(occupant?.client, 'sound/effects/odst_pod/pod_jet.ogg', null, 50)

/obj/structure/droppod/container/personnel/drop_on_target(turf/target)
	forceMove(target)
	occupant?.client?.soundOutput?.update_ambience()
	QDEL_NULL(reservation)
	..()
	update_icon()

/obj/structure/droppod/container/personnel/land(turf/target)
	if(!checklanding(target))
		target = find_new_target(target)
		if(!target)
			to_chat(occupant, SPAN_WARNING("The landing site is obstructed."))
			open()
			qdel(src)
			return
	return ..(target)

/obj/structure/droppod/container/personnel/post_land()
	return

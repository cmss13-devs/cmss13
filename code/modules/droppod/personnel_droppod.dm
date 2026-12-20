/obj/structure/droppod/container/personnel
	name = "\improper DDR-E3 Dead Drop Re-Entry Insertion Vehicle"
	desc = "A single-use orbital insertion pod. Drag yourself onto the open pod to board, then select a deployment target on its control panel."
	icon = 'icons/obj/structures/droppod_64x96.dmi'
	icon_state = "drop_pod"
	layer = FLY_LAYER + 0.1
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
	var/spent = FALSE
	var/mob/living/carbon/human/occupant
	var/datum/turf_reservation/reservation
	var/atom/movable/overlay/door

/obj/structure/droppod/container/personnel/Initialize(mapload)
	. = ..()
	door = new
	door.icon = icon
	door.icon_state = "pod_door_open"
	door.pixel_y = 24
	door.layer = FLY_LAYER + 0.8
	door.vis_flags = VIS_INHERIT_ID|VIS_INHERIT_PLANE
	vis_contents += door
	update_icon()

/obj/structure/droppod/container/personnel/Destroy()
	if(reservation)
		forceMove(get_turf(warning_zone))
	for(var/atom/movable/content as anything in contents)
		content.forceMove(get_turf(src))
	QDEL_NULL(reservation)
	QDEL_NULL(door)
	return ..()

/obj/structure/droppod/container/personnel/return_temperature()
	return T20C

/obj/structure/droppod/container/personnel/update_icon()
	var/static/image/pod_overlay
	if(!pod_overlay)
		pod_overlay = image(icon, icon_state = "pod_overlay", layer = FLY_LAYER + 0.4)
	overlays.Cut()
	overlays += pod_overlay
	var/door_offset = droppod_flags & DROPPOD_OPEN ? 24 : 0
	if(door.pixel_y != door_offset)
		door.icon_state = "pod_door_open"
		animate(door, pixel_y = door_offset, time = open_time, easing = SINE_EASING)
		if(!door_offset)
			animate(icon_state = "pod_door", time = 0)
	if(!(droppod_flags & DROPPOD_DROPPED))
		var/image/chute = image(icon, null, droppod_flags & DROPPOD_DROPPING ? "chute_open" : "chute", FLY_LAYER + 0.7)
		if(droppod_flags & DROPPOD_DROPPING)
			chute.pixel_y = 32
		overlays += chute
	if(occupant)
		var/image/occupant_image = image(occupant.appearance, layer = FLY_LAYER + 0.2)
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
	if(!occupant && !spent)
		return ..()

/obj/structure/droppod/container/personnel/MouseDrop_T(atom/movable/target, mob/user)
	if(target != user || !ishuman(user) || !user.Adjacent(src) || user.is_mob_incapacitated())
		return
	if(spent || occupant || !(droppod_flags & DROPPOD_OPEN))
		return
	if(!do_after(user, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_GENERIC, src))
		return
	if(user.buckled || user.is_mob_incapacitated() || !user.Adjacent(src))
		return
	if(spent || occupant || !(droppod_flags & DROPPOD_OPEN))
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

/obj/structure/droppod/container/personnel/proc/get_targets()
	var/list/targets = list()
	if(spent)
		return targets
	for(var/obj/item/storage/backpack/marine/satchel/rto/pack in GLOB.radio_packs)
		var/mob/living/carbon/human/carrier = pack.loc
		if(!istype(carrier) || carrier.stat == DEAD)
			continue
		var/turf/location = SSinterior.get_exterior_turf(carrier)
		if(is_ground_level(location?.z))
			targets[REF(carrier)] = "RTO: [carrier.real_name] ([get_area_name(location)])"
	for(var/obj/vehicle/multitile/apc/apc in GLOB.all_multi_vehicles)
		if(is_ground_level(apc.z))
			targets[REF(apc)] = "APC: [apc.name] ([get_area_name(apc)])"
	var/datum/cas_iff_group/cas_group = GLOB.cas_groups[occupant?.faction]
	for(var/datum/cas_signal/signal as anything in cas_group?.cas_signals)
		var/obj/target = signal.signal_loc
		if(!istype(target, /obj/item/device/flashlight/flare/signal) && !istype(target, /obj/effect/overlay/temp/laser_target))
			continue
		if(!is_ground_level(target.z) || !signal.valid_signal() || signal.obstructed_signal())
			continue
		targets[REF(target)] = signal.get_name()
	return targets

/obj/structure/droppod/container/personnel/ui_data(mob/user)
	return list(
		"inflight" = !(droppod_flags & DROPPOD_DROPPED),
		"ready" = can_deploy(),
		"first_drop" = SSobjectives.first_drop_complete,
		"targets" = get_targets(),
	)

/obj/structure/droppod/container/personnel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || usr != occupant)
		return
	switch(action)
		if("exit")
			if(droppod_flags & DROPPOD_DROPPED)
				open(usr)
				return TRUE
		if("launch")
			return start_launch_pod(params["target"])

/obj/structure/droppod/container/personnel/proc/can_deploy()
	return occupant && !spent && can_be_opened && is_mainship_level(z) && SSobjectives.first_drop_complete

/obj/structure/droppod/container/personnel/proc/can_land(turf/target)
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

/obj/structure/droppod/container/personnel/proc/find_landing_site(turf/center)
	var/list/candidates = RANGE_TURFS(landing_scatter, center)
	shuffle_inplace(candidates)
	for(var/turf/candidate as anything in candidates)
		if(can_land(candidate))
			return candidate

/obj/structure/droppod/container/personnel/proc/start_launch_pod(target_ref)
	if(!can_deploy() || !(target_ref in get_targets()))
		return FALSE
	var/atom/target = locate(target_ref)
	var/turf/landing = find_landing_site(SSinterior.get_exterior_turf(target))
	if(!landing)
		to_chat(occupant, SPAN_WARNING("No clear landing site is available near that target."))
		return FALSE
	can_be_opened = FALSE
	var/const/transit_radius = 8
	var/const/transit_size = transit_radius * 2 + 1
	reservation = SSmapping.request_turf_block_reservation(transit_size, transit_size, turf_type_override = /turf/open/space/transit/south)
	can_be_opened = TRUE
	if(QDELETED(src) || !occupant)
		QDEL_NULL(reservation)
		return FALSE
	if(!reservation)
		open()
		return FALSE
	spent = TRUE
	log_game("[key_name(occupant)] launched [src] towards [AREACOORD(landing)].")
	set_density(FALSE)
	launch(landing)
	var/turf/bottom_left = reservation.bottom_left_turfs[1]
	forceMove(locate(bottom_left.x + transit_radius, bottom_left.y + transit_radius, bottom_left.z))
	invisibility = 0
	playsound_client(occupant.client, 'sound/effects/escape_pod_launch.ogg', null, 70)
	occupant.client?.soundOutput?.update_ambience(ambience_override = 'sound/ambience/shuttle_fly_loop.ogg')
	addtimer(CALLBACK(src, PROC_REF(play_travel_sound)), drop_time - 6 SECONDS)
	shake_camera(occupant, drop_time, 0.1)
	return TRUE

/obj/structure/droppod/container/personnel/proc/play_travel_sound()
	playsound_client(occupant?.client, landing_sound, null, 50)

/obj/structure/droppod/container/personnel/drop_on_target(turf/target)
	forceMove(target)
	occupant?.client?.soundOutput?.update_ambience()
	QDEL_NULL(reservation)
	..()
	update_icon()

/obj/structure/droppod/container/personnel/land(turf/target)
	if(!can_land(target))
		target = find_landing_site(target)
		if(!target)
			to_chat(occupant, SPAN_WARNING("The landing site is obstructed."))
			open()
			qdel(src)
			return
	return ..(target)

/obj/structure/droppod/container/personnel/post_land()
	desc = "A spent orbital insertion pod. It can't be launched again."

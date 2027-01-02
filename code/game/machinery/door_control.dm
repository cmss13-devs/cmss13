/obj/structure/machinery/door_control
	name = "remote door-control"
	desc = "It controls doors, remotely."
	icon = 'icons/obj/structures/props/stationobjs.dmi'
	icon_state = "doorctrl"
	desc = "A remote control-switch for a door."
	power_channel = POWER_CHANNEL_ENVIRON
	unslashable = TRUE
	unacidable = TRUE
	explo_proof = TRUE
	var/id = null
	var/range = 10
	var/normaldoorcontrol = CONTROL_POD_DOORS
	var/desiredstate = CONTROL_STATE_CLOSED
	var/specialfunctions = 1
	/*
	Bitflag, 1= open
				2= idscan,
				4= bolts
				8= shock
				16= door safties

	*/

	var/exposedwires = 0
	var/wires = 3
	/*
	Bitflag, 1=checkID
				2=Network Access
	*/

	anchored = TRUE
	use_power = USE_POWER_IDLE
	idle_power_usage = 2
	active_power_usage = 4

	appearance_flags = TILE_BOUND

/obj/structure/machinery/door_control/attack_remote(mob/user)
	if(wires & 2)
		return attack_hand(user)
	else
		to_chat(user, "Error, no route to host.")

/obj/structure/machinery/door_control/attack_alien(mob/user)
	return

/obj/structure/machinery/door_control/handle_tail_stab(mob/living/carbon/xenomorph/xeno, blunt_stab)
	return TAILSTAB_COOLDOWN_NONE

/obj/structure/machinery/door_control/attackby(obj/item/W, mob/user)
	return attack_hand(user)

/obj/structure/machinery/door_control/ex_act(severity)
	if(explo_proof)
		return FALSE
	..()

/obj/structure/machinery/door_control/proc/handle_dropship(ship_id)
	var/obj/docking_port/mobile/shuttle = SSshuttle.getShuttle(ship_id)

	if(istype(shuttle, /obj/docking_port/mobile/marine_dropship))
		var/obj/docking_port/mobile/marine_dropship/marine_shuttle = shuttle
		var/obj/structure/machinery/computer/shuttle/dropship/flight/comp = marine_shuttle.getControlConsole()
		if(comp?.dropship_control_lost)
			return
		if(is_mainship_level(z)) // on the almayer
			return
		marine_shuttle.control_doors("force-lock", "all", force=FALSE)

	if(istype(shuttle, /obj/docking_port/mobile/emergency_response))
		var/obj/docking_port/mobile/emergency_response/ert_shuttle = shuttle
		ert_shuttle.control_doors("force-lock", force=FALSE, external_only=TRUE)

/obj/structure/machinery/door_control/proc/handle_door()
	for(var/obj/structure/machinery/door/airlock/target_door in range(range))
		if(target_door.id_tag == id)
			if(specialfunctions & OPEN)
				if (target_door.density)
					INVOKE_ASYNC(target_door, TYPE_PROC_REF(/obj/structure/machinery/door, open))
				else
					INVOKE_ASYNC(target_door, TYPE_PROC_REF(/obj/structure/machinery/door, close))
			if(desiredstate == CONTROL_STATE_OPEN)
				if(specialfunctions & IDSCAN)
					target_door.remoteDisabledIdScanner = 1
				if(specialfunctions & BOLTS)
					if(target_door.density)
						target_door.lock()
					else
						INVOKE_ASYNC(target_door, TYPE_PROC_REF(/obj/structure/machinery/door, close))
						addtimer(CALLBACK(target_door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock, lock)), 1 SECONDS)
				if(specialfunctions & SHOCK)
					target_door.secondsElectrified = -1
				if(specialfunctions & SAFE)
					target_door.safe = 0
			else
				if(specialfunctions & IDSCAN)
					target_door.remoteDisabledIdScanner = 0
				if(specialfunctions & BOLTS)
					if(!target_door.isWireCut(4) && target_door.arePowerSystemsOn())
						target_door.unlock()
				if(specialfunctions & SHOCK)
					target_door.secondsElectrified = 0
				if(specialfunctions & SAFE)
					target_door.safe = 1

/obj/structure/machinery/door_control/proc/handle_cell_divider()
	for(var/turf/closed/wall/almayer/research/containment/wall/divide/wall in range(range))
		if(wall.remote_id == id)
			if(wall.density)
				wall.open()
			else
				wall.close()

/obj/structure/machinery/door_control/proc/handle_pod()
	for(var/obj/structure/machinery/door/poddoor/M in GLOB.machines)
		if(M.id == id)
			if(M.density)
				INVOKE_ASYNC(M, TYPE_PROC_REF(/obj/structure/machinery/door, open))
			else
				INVOKE_ASYNC(M, TYPE_PROC_REF(/obj/structure/machinery/door, close))

/obj/structure/machinery/door_control/verb/push_button()
	set name = "Push Button"
	set category = "Object"
	if(isliving(usr))
		var/mob/living/L = usr
		attack_hand(L)

/obj/structure/machinery/door_control/attack_hand(mob/living/user)
	add_fingerprint(user)
	if(istype(user,/mob/living/carbon/xenomorph))
		return
	use_button(user)

/obj/structure/machinery/door_control/proc/use_button(mob/living/user, force = FALSE)
	if(inoperable())
		to_chat(user, SPAN_WARNING("[src] doesn't seem to be working."))
		return

	if(!allowed(user) && (wires & 1) && !force )
		to_chat(user, SPAN_DANGER("Access Denied."))
		flick(initial(icon_state) + "-denied",src)
		return

	use_power(5)
	icon_state = initial(icon_state) + "1"
	add_fingerprint(user)
	to_chat(user, SPAN_NOTICE("You press \the [name] button."))

	switch(normaldoorcontrol)
		if(CONTROL_NORMAL_DOORS)
			handle_door()
		if(CONTROL_POD_DOORS)
			handle_pod()
		if(CONTROL_DROPSHIP)
			handle_dropship(id)
		if(CONTROL_CELL_DIVIDER)
			handle_cell_divider()

	desiredstate = !desiredstate
	spawn(15)
		if(!(stat & NOPOWER))
			icon_state = initial(icon_state) + "0"

/obj/structure/machinery/door_control/power_change()
	..()
	if(stat & NOPOWER)
		icon_state = initial(icon_state) + "-p"
	else
		icon_state = initial(icon_state) + "0"

// Controls elevator railings
/obj/structure/machinery/door_control/railings
	name = "railing controls"
	desc = "Allows for raising and lowering the guard rails on the vehicle ASRS elevator when it's raised."
	id = "vehicle_elevator_railing_aux"
	gender = PLURAL
	var/busy = FALSE

/obj/structure/machinery/door_control/railings/use_button(mob/living/user, force = FALSE)
	if(inoperable())
		to_chat(user, SPAN_WARNING("[src] doesn't seem to be working."))
		return

	if(busy)
		flick(initial(icon_state) + "-denied",src)
		return

	if(!allowed(user) && (wires & 1) && !force)
		to_chat(user, SPAN_DANGER("Access Denied."))
		flick(initial(icon_state) + "-denied",src)
		return

	if(!SSshuttle.vehicle_elevator)
		flick(initial(icon_state) + "-denied",src)
		return

	if(istype(get_area(src), /area/shuttle/serica))
		if(!SSshuttle.vehicle_elevator.is_raised() || SSshuttle.vehicle_elevator.mode != SHUTTLE_IDLE)
			flick(initial(icon_state) + "-denied", src)
			return
	// If someone's trying to lower the railings but the elevator isn't in the vehicle bay.
	else if(desiredstate == CONTROL_STATE_CLOSED && !is_mainship_level(SSshuttle.vehicle_elevator.z))
		flick(initial(icon_state) + "-denied", src) // Safety first!
		return

	use_power(5)
	icon_state = initial(icon_state) + "1"
	busy = TRUE
	add_fingerprint(user)

	var/effective = 0
	for(var/obj/structure/machinery/door/poddoor/pod in GLOB.machines)
		if(pod.id == id)
			effective = 1
			spawn()
				if(desiredstate == CONTROL_STATE_OPEN)
					pod.open()
				else
					pod.close()
	if(effective)
		playsound(get_turf(SSshuttle.vehicle_elevator), 'sound/machines/elevator_openclose.ogg', 50, 0)

	desiredstate = !desiredstate
	spawn(15)
		busy = FALSE
		if(!(stat & NOPOWER))
			icon_state = initial(icon_state) + "0"

/obj/structure/machinery/door_control/yautja
	icon = 'icons/obj/structures/machinery/yautja_machines.dmi'

/obj/structure/machinery/door_control/brbutton
	icon_state = "big_red_button_wallv"

/obj/structure/machinery/door_control/brbutton/alt
	icon_state = "big_red_button_tablev"

/obj/structure/machinery/door_control/single_use/yautja
	icon = 'icons/obj/structures/machinery/yautja_machines.dmi'

/obj/structure/machinery/door_control/single_use/brbutton
	icon_state = "big_red_button_wallv"

/obj/structure/machinery/door_control/single_use/brbutton/alt
	icon_state = "big_red_button_tablev"

/obj/structure/machinery/door_control/single_use/temporary_lockdown/yautja
	icon = 'icons/obj/structures/machinery/yautja_machines.dmi'

/obj/structure/machinery/door_control/single_use/temporary_lockdown/brbutton
	icon_state = "big_red_button_wallv"

/obj/structure/machinery/door_control/single_use/temporary_lockdown/brbutton/alt
	icon_state = "big_red_button_tablev"

/obj/structure/machinery/door_control/airlock
	icon = 'icons/obj/structures/machinery/computer.dmi'
	icon_state = "elevator_screen"

/obj/structure/machinery/door_control/airlock/use_button(mob/living/user, force = FALSE)
	if(inoperable())
		to_chat(user, SPAN_WARNING("\The [src] doesn't seem to be working."))
		return

	use_power(5)
	add_fingerprint(user)
	to_chat(user, SPAN_NOTICE("You press \the [name] button."))

	switch(normaldoorcontrol)
		if(CONTROL_NORMAL_DOORS)
			handle_door()
		if(CONTROL_POD_DOORS)
			handle_pod()
		if(CONTROL_DROPSHIP)
			handle_dropship(id)
		if(CONTROL_CELL_DIVIDER)
			handle_cell_divider()

	desiredstate = !desiredstate

/obj/structure/machinery/door_control/cl
	req_access_txt = "200"
	needs_power = FALSE
	use_power = FALSE

// seperating quarter and office because we might want to allow more access to the office than quarter in the future.
/obj/structure/machinery/door_control/cl/office

/obj/structure/machinery/door_control/cl/office/lobby_door
	name = "Lobby Door Shutter"
	id = "cl_lobby_door"

/obj/structure/machinery/door_control/cl/office/office_door
	name = "Office Door Shutter"
	id = "cl_office_door_s"

/obj/structure/machinery/door_control/cl/office/office_door_remote
	name = "Office Door Control"
	id = "cl_office_door"
	normaldoorcontrol = TRUE


/obj/structure/machinery/door_control/cl/office/lobby_window
	name = "Lobby Windows Shutters"
	id = "cl_lobby_windows"

/obj/structure/machinery/door_control/cl/office/office_window
	name = "Office Windows Shutters"
	id = "cl_office_windows"

/obj/structure/machinery/door_control/cl/office/divider
	name = "Room Divider"
	id = "RoomDivider"

//special button that unlock the cl lock on is evac pod door bypassing general lockdown.
/obj/structure/machinery/door_control/cl/office/evac
	name = "Evac Pod Door Control"
	id = "cl_evac"
	normaldoorcontrol = 1

/obj/structure/machinery/door_control/cl/quarter

/obj/structure/machinery/door_control/cl/quarter/office_door
	name = "Quarter Door Shutter"
	id = "cl_quarter_door"

/obj/structure/machinery/door_control/cl/quarter/backdoor
	name = "Maintenance Door Shutter"
	id = "cl_quarter_maintenance"

/obj/structure/machinery/door_control/cl/quarter/windows
	name = "Quarter Windows Shutters"
	id = "cl_quarter_windows"

// Hybrisa lockdown announcements

/obj/structure/machinery/door_control/colony_lockdown
	tacmap_icon = "button"
	var/used = FALSE
	var/colony_lockdown_time = 25 MINUTES

/obj/structure/machinery/door_control/colony_lockdown/use_button(mob/living/user,force)
	if(world.time < SSticker.mode.round_time_lobby + colony_lockdown_time)
		to_chat(user, SPAN_WARNING("The colony-wide lockdown cannot be lifted yet. Please wait another [floor((SSticker.mode.round_time_lobby + colony_lockdown_time-world.time) DECISECONDS_TO_MINUTES)] minutes before trying again."))
		return
	if(used)
		to_chat(user, SPAN_WARNING("The colony-wide lockdown has already been lifted."))
		return
	. = ..()
	marine_announcement("The colony-wide lockdown protocols have been lifted.")
	used = TRUE

// Research

/obj/structure/machinery/door_control/research_lockdown
	tacmap_icon = "button"
	var/used = FALSE
	var/colony_lockdown_time = 10 MINUTES

/obj/structure/machinery/door_control/research_lockdown/use_button(mob/living/user,force)
	if(world.time < SSticker.mode.round_time_lobby + colony_lockdown_time)
		to_chat(user, SPAN_WARNING("The WY-Research-Facility lockdown cannot be lifted yet. Please wait another [floor((SSticker.mode.round_time_lobby + colony_lockdown_time-world.time) DECISECONDS_TO_MINUTES)] minutes before trying again."))
		return
	if(used)
		to_chat(user, SPAN_WARNING("The WY-Research-Facility lockdown has already been lifted."))
		return
	. = ..()
	marine_announcement("The WY-Research-Facility lockdown protocols have been lifted.")
	used = TRUE

/// Automatic door control that doesn't act as a button but instead searches for mobs every process in its own area
/obj/structure/machinery/door_control/automatic
	name = "automatic door-control"
	desc = "It controls doors, automatically."
	icon_state = "launcherbtt"
	/// The faction to open for (or none for any)
	var/faction_to_monitor
	/// Any optional delay between triggering and opening
	var/open_delay = 0 SECONDS
	/// Any optional delay between untriggering and closing
	var/close_delay = 0 SECONDS
	/// timer_id for any change_state(TRUE) timer
	var/timer_id_open = TIMER_ID_NULL
	/// timer_id for any change_state(FALSE) timer
	var/timer_id_close = TIMER_ID_NULL

/obj/structure/machinery/door_control/automatic/Initialize(mapload, ...)
	. = ..()
	start_processing()

/obj/structure/machinery/door_control/automatic/use_button(mob/living/user, force)
	return

/obj/structure/machinery/door_control/automatic/power_change()
	..()
	icon_state = desiredstate ? "launcheract" : "launcherbtt"

/obj/structure/machinery/door_control/automatic/process()
	var/area/my_area = get_area(src)
	for(var/mob/creature in my_area)
		if(creature.stat == DEAD)
			continue
		if(!faction_to_monitor || creature.faction == faction_to_monitor || (faction_to_monitor in creature.faction_group))
			change_state(TRUE)
			return
	change_state(FALSE)

/obj/structure/machinery/door_control/automatic/proc/change_state(triggered, immediate)
	icon_state = triggered ? "launcheract" : "launcherbtt"

	if(triggered == desiredstate)
		// Cancel any timers if needed
		if(triggered)
			if(timer_id_close != TIMER_ID_NULL)
				deltimer(timer_id_close)
				timer_id_close = TIMER_ID_NULL
		else
			if(timer_id_open != TIMER_ID_NULL)
				deltimer(timer_id_open)
				timer_id_open = TIMER_ID_NULL
		return

	if(!immediate)
		// Open/Close w/ delay?
		if(triggered)
			if(open_delay > 0)
				if(timer_id_open == TIMER_ID_NULL)
					timer_id_open = addtimer(CALLBACK(src, PROC_REF(change_state), TRUE, TRUE), open_delay, TIMER_UNIQUE|TIMER_NO_HASH_WAIT|TIMER_STOPPABLE)
				return
		else
			if(close_delay > 0)
				if(timer_id_close == TIMER_ID_NULL)
					timer_id_close = addtimer(CALLBACK(src, PROC_REF(change_state), FALSE, TRUE), close_delay, TIMER_UNIQUE|TIMER_NO_HASH_WAIT|TIMER_STOPPABLE)
				return
	else
		if(triggered)
			timer_id_open = TIMER_ID_NULL
		else
			timer_id_close = TIMER_ID_NULL

	use_power(5)

	switch(normaldoorcontrol)
		if(CONTROL_NORMAL_DOORS)
			handle_door()
		if(CONTROL_POD_DOORS)
			handle_pod()
		if(CONTROL_DROPSHIP)
			handle_dropship(id)

	desiredstate = !desiredstate

/obj/structure/machinery/door_control/single_use
	/// Whether this button has been pressed and is now non-functional
	var/used = FALSE

/obj/structure/machinery/door_control/single_use/handle_dropship(ship_id, force)
	if(used && !force)
		return
	used = TRUE
	return ..()

/obj/structure/machinery/door_control/single_use/handle_door(force)
	if(used && !force)
		return
	used = TRUE
	return ..()

/obj/structure/machinery/door_control/single_use/handle_cell_divider(force)
	if(used && !force)
		return
	used = TRUE
	return ..()

/obj/structure/machinery/door_control/single_use/handle_pod(force)
	if(used && !force)
		return
	used = TRUE
	return ..()

/obj/structure/machinery/door_control/single_use/temporary_lockdown
	/// How long before the door is toggled again automatically
	var/release_delay = 2 MINUTES

/obj/structure/machinery/door_control/single_use/temporary_lockdown/handle_dropship(ship_id, force)
	if(!used)
		addtimer(CALLBACK(src, PROC_REF(handle_dropship), ship_id, TRUE), release_delay)
		visible_message(SPAN_WARNING("<b>[src] beeps:</b> Automatic door lockdown [desiredstate == CONTROL_STATE_OPEN ? "begins" : "ends"] in [release_delay DECISECONDS_TO_MINUTES] minutes."))
	return ..()

/obj/structure/machinery/door_control/single_use/temporary_lockdown/handle_door(force)
	if(!used)
		addtimer(CALLBACK(src, PROC_REF(handle_door), TRUE), release_delay)
		visible_message(SPAN_WARNING("<b>[src] beeps:</b> Automatic door lockdown [desiredstate == CONTROL_STATE_OPEN ? "begins" : "ends"] in [release_delay DECISECONDS_TO_MINUTES] minutes."))
	return ..()

/obj/structure/machinery/door_control/single_use/temporary_lockdown/handle_cell_divider(force)
	if(!used)
		addtimer(CALLBACK(src, PROC_REF(handle_cell_divider), TRUE), release_delay)
		visible_message(SPAN_WARNING("<b>[src] beeps:</b> Automatic door lockdown [desiredstate == CONTROL_STATE_OPEN ? "begins" : "ends"] in [release_delay DECISECONDS_TO_MINUTES] minutes."))
	return ..()

/obj/structure/machinery/door_control/single_use/temporary_lockdown/handle_pod(force)
	if(!used)
		addtimer(CALLBACK(src, PROC_REF(handle_pod), TRUE), release_delay)
		visible_message(SPAN_WARNING("<b>[src] beeps:</b> Automatic door lockdown [desiredstate == CONTROL_STATE_OPEN ? "begins" : "ends"] in [release_delay DECISECONDS_TO_MINUTES] minutes."))
	return ..()

/obj/structure/machinery/door_control/hatch_ladder
	name = "Hatch Ladder Access"
	desc = "Looks intimaditing enough to challenge non-humans to use it."
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "doorctrl"
	dir = EAST
	normaldoorcontrol = CONTROL_NORMAL_DOORS
	var/obj/structure/ladder/multiz/dropship/linked_ladder
	var/obj/structure/machinery/door_control/hatch_ladder_dummy/ground_button
	id = ""

/obj/structure/machinery/door_control/hatch_ladder/Destroy()
	QDEL_NULL(ground_button)
	linked_ladder = null
	return ..()

/obj/structure/machinery/door_control/hatch_ladder/inoperable(additional_flags)
	return (stat & (BROKEN|additional_flags)) // Power not required

/obj/structure/machinery/door_control/hatch_ladder/omaha
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	id = "omaha_cockpit_ladder"

/obj/structure/machinery/door_control/hatch_ladder/midway
	icon = 'icons/obj/structures/machinery/midway/interior_item.dmi'
	id = "midway_cockpit_ladder"

/obj/structure/machinery/door_control/hatch_ladder/attack_hand(mob/living/user)
	add_fingerprint(user)
	if(isxeno(user) && !isqueen(user))
		return
	if(!linked_ladder)
		for(var/obj/structure/ladder/multiz/dropship/target_ladder in range(1, loc))
			if(target_ladder.id == id)
				linked_ladder = target_ladder
				break
	if(is_reserved_level(z))
		to_chat(user, SPAN_NOTICE("You almost press \the [name] button, but then reconsider killing yourself by venting atmo."))
		return
	if(linked_ladder)
		use_button(user)

/obj/structure/machinery/door_control/hatch_ladder/attack_alien(mob/living/carbon/xenomorph/xeno)
	if(!isqueen(xeno))
		return
	attack_hand(xeno)
	return XENO_NO_DELAY_ACTION

/obj/structure/machinery/door_control/hatch_ladder/handle_door()
	if(linked_ladder.deployed)
		linked_ladder.undeploy()
	else
		linked_ladder.deploy()

/obj/structure/machinery/door_control/hatch_ladder/beforeShuttleMove(turf/newT, rotation, move_mode, obj/docking_port/mobile/moving_dock)
	. = ..()
	if(istype(moving_dock, /obj/docking_port/mobile/marine_dropship/serica))
		return
	var/obj/docking_port/mobile/marine_dropship/dropship = moving_dock
	if(istype(dropship) && dropship.is_serica_hijack())
		stat |= BROKEN
	ground_button?.moveToNullspace()

/obj/structure/machinery/door_control/hatch_ladder/lateShuttleMove(turf/oldT, list/movement_force, move_dir)
	. = ..()
	var/turf/turf_below = SSmapping.get_turf_below(get_turf(src))
	if((stat & BROKEN) || is_reserved_level(z) || !turf_below)
		return
	if(!ground_button)
		ground_button = new(turf_below)
		ground_button.linked_control = src
	else
		ground_button.forceMove(turf_below)
	ground_button.icon = icon
	ground_button.dir = dir
	ground_button.pixel_x = pixel_x
	ground_button.pixel_y = pixel_y

/obj/structure/machinery/door_control/hatch_ladder_dummy
	name = "Hatch Ladder Access"
	desc = "Deploys or retracts the cockpit access ladder."
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "doorctrl"
	layer = FLY_LAYER
	var/obj/structure/machinery/door_control/hatch_ladder/linked_control

/obj/structure/machinery/door_control/hatch_ladder_dummy/Destroy()
	linked_control = null
	return ..()

/obj/structure/machinery/door_control/hatch_ladder_dummy/attack_hand(mob/living/user)
	return linked_control.attack_hand(user)

/obj/structure/machinery/door_control/hatch_ladder_dummy/attack_alien(mob/living/carbon/xenomorph/xeno)
	return linked_control.attack_alien(xeno)

/obj/structure/machinery/door_control/side_hatch
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "doorctrl"
	var/obj/structure/machinery/door/airlock/hatch/side_hatch/linked_hatch
	normaldoorcontrol = CONTROL_NORMAL_DOORS
	var/obj/docking_port/mobile/marine_dropship/linked_dropship
	var/datum/door_controller/single/linked_single_controller
	var/direction

/obj/structure/machinery/door_control/side_hatch/Destroy()
	linked_hatch = null
	linked_dropship = null
	linked_single_controller = null
	return ..()

/obj/structure/machinery/door_control/side_hatch/omaha_hatch_left
	name = "Port Hatch Access"
	id = "port_door"
	dir = WEST
	direction = "port"

/obj/structure/machinery/door_control/side_hatch/omaha_hatch_right
	name = "Starboard Hatch Access"
	id = "starboard_door"
	dir = EAST
	direction = "starboard"

/obj/structure/machinery/door_control/side_hatch/midway_hatch_left
	name = "Port Hatch Access"
	icon = 'icons/obj/structures/machinery/midway/interior_item.dmi'
	id = "port_door"
	dir = WEST
	direction = "port"

/obj/structure/machinery/door_control/side_hatch/midway_hatch_right
	name = "Starboard Hatch Access"
	icon = 'icons/obj/structures/machinery/midway/interior_item.dmi'
	id = "starboard_door"
	dir = EAST
	direction = "starboard"

/obj/structure/machinery/door_control/side_hatch/proc/link_dropship(obj/docking_port/mobile/marine_dropship/dropship, list/obj_shuttle_contents)
	linked_dropship = dropship

	for(var/direction in linked_dropship.door_control.door_controllers)
		var/datum/door_controller/single/controller = linked_dropship.door_control.door_controllers[direction]
		if(direction == src.direction)
			linked_single_controller = controller

	for(var/obj/structure/machinery/door/airlock/hatch/side_hatch/target_hatch in range(1, loc))
		if(target_hatch.id == id)
			linked_hatch = target_hatch
			break

/obj/structure/machinery/door_control/side_hatch/attack_hand(mob/living/user)
	add_fingerprint(user)
	if(istype(user,/mob/living/carbon/xenomorph))
		return
	if(is_reserved_level(z))
		to_chat(user, SPAN_NOTICE("You almost press \the [name] button, but then reconsider killing yourself by venting atmo."))
		return
	else
		use_button(user)

/obj/structure/machinery/door_control/side_hatch/handle_door()
	if(linked_single_controller.status == SHUTTLE_DOOR_LOCKED)
		linked_single_controller.control_doors("unlock")
	else
		linked_single_controller.control_doors("lock")

/obj/structure/machinery/door_control/side_hatch/attackby(obj/item/item, mob/user)
	if(HAS_TRAIT(item, TRAIT_TOOL_MULTITOOL))
		var/datum/door_controller/single/control = linked_single_controller
		if (control.status != SHUTTLE_DOOR_BROKEN)
			return ..()
		if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED) && !skillcheck(user, SKILL_PILOT, SKILL_PILOT_TRAINED))
			to_chat(user, SPAN_WARNING("You don't seem to understand how to restore a remote connection to [src]."))
			return
		if(user.action_busy)
			return

		to_chat(user, SPAN_WARNING("You begin to restore the remote connection to [src]."))
		if(!do_after(user, (skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED) ? 5 SECONDS : 8 SECONDS), INTERRUPT_ALL, BUSY_ICON_BUILD))
			to_chat(user, SPAN_WARNING("You fail to restore a remote connection to [src]."))
			return
		control.status = SHUTTLE_DOOR_UNLOCKED
		control.control_doors("lower")
		to_chat(user, SPAN_WARNING("You successfully restored the remote connection to [src]."))
		return
	. = ..()

#define RAMP_MOVEMENT_WARNING_DELAY (2 SECONDS)

/obj/structure/machinery/door_control/shuttle_ramp
	name = "Ramp Access"
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "ramp_control"
	id = "aft_ramp"
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_MARINE_SENIOR)
	var/dropship_id
	var/obj/docking_port/mobile/marine_dropship/linked_dropship
	var/list/first_ramps = list()
	var/list/second_ramps = list()
	var/list/third_ramps = list()
	var/list/fourth_ramps = list()
	var/list/fifth_ramps = list()
	var/list/linked_railings = list()
	normaldoorcontrol = CONTROL_NORMAL_DOORS
	var/datum/door_controller/single/linked_single_controller
	var/direction = "aft"
	var/busy = FALSE
	var/broken = FALSE
	var/list/ramp_timers = list()
	var/list/transition_stairs = list()
	var/list/ramp_hit_mobs = list()
	var/list/ramp_warnings = list()
	var/obj/effect/drosphip_ramp_shadow/linked_shadow
	COOLDOWN_DECLARE(ramp_movement)

/obj/structure/machinery/door_control/shuttle_ramp/Initialize(mapload, ...)
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_HIJACK_LANDED, PROC_REF(on_hijack_imapct))

/obj/structure/machinery/door_control/shuttle_ramp/Destroy()
	for(var/timer_id in ramp_timers)
		deltimer(timer_id)
	QDEL_LIST(transition_stairs)
	QDEL_LIST_ASSOC_VAL(ramp_warnings)
	ramp_hit_mobs = null
	linked_dropship = null
	first_ramps = null
	second_ramps = null
	third_ramps = null
	fourth_ramps = null
	fifth_ramps = null
	linked_railings = null
	linked_single_controller = null
	linked_shadow = null
	return ..()

/obj/structure/machinery/door_control/shuttle_ramp/omaha_aft
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "ramp_control"
	id = "aft_ramp"
	dropship_id = DROPSHIP_OMAHA

/obj/structure/machinery/door_control/shuttle_ramp/midway_aft
	icon = 'icons/obj/structures/machinery/midway/interior_item.dmi'
	icon_state = "ramp_control"
	id = "aft_ramp"
	dropship_id = DROPSHIP_MIDWAY

/obj/structure/machinery/door_control/shuttle_ramp/proc/borders_space()
	return is_reserved_level(z)

/obj/structure/machinery/door_control/shuttle_ramp/handle_door()
	if(is_reserved_level(z))
		return
	if(linked_single_controller.status == SHUTTLE_DOOR_UNLOCKED)
		linked_single_controller.control_doors("close")
	else if(linked_single_controller.status == SHUTTLE_DOOR_LOCKED)
		linked_single_controller.control_doors("open")

/obj/structure/machinery/door_control/shuttle_ramp/proc/on_hijack_imapct(datum/controller/subsystem/processing/dcs/source, obj/docking_port/mobile/shuttle)
	SIGNAL_HANDLER
	if(shuttle != linked_dropship)
		return // Not us

	// Only if theres 2 zs below crash site do we bother
	var/count = 0
	var/turf/crash_site_turf = get_turf(shuttle)
	while(crash_site_turf)
		crash_site_turf = SSmapping.get_turf_below(crash_site_turf)
		count++
	if(count < 3)
		return

	// Only if it is also not deadly/space
	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part as anything in second_ramps + third_ramps + fourth_ramps)
		var/turf/cabin_turf = get_turf(ramp_part)
		if(!cabin_turf)
			return
		var/turf/closed/turf_below = SSmapping.get_turf_below(cabin_turf)
		if(istype(turf_below) && turf_below.check_blocked())
			return
		if(istype(turf_below, /turf/open/space))
			return

	warn_ramp_movement(below=FALSE)
	addtimer(CALLBACK(src, PROC_REF(blow_up_ramp)), 7 SECONDS)

/obj/structure/machinery/door_control/shuttle_ramp/proc/blow_up_ramp()
	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part as anything in second_ramps + third_ramps + fourth_ramps)
		var/turf/cabin_turf = get_turf(ramp_part)
		if(cabin_turf && prob(50))
			cell_explosion(cabin_turf, 20, 10, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data("ramp explosion"))
	addtimer(CALLBACK(src, PROC_REF(open_up_ramp)), 2 DECISECONDS) // Just so we experience the explosion

/obj/structure/machinery/door_control/shuttle_ramp/proc/open_up_ramp()
	QDEL_LIST_ASSOC_VAL(ramp_warnings)
	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part as anything in second_ramps + third_ramps + fourth_ramps)
		var/turf/cabin_turf = get_turf(ramp_part)
		cabin_turf?.ChangeTurf(/turf/open_space)
		qdel(ramp_part)
		second_ramps -= ramp_part
		third_ramps -= ramp_part
		fourth_ramps -= ramp_part

/obj/structure/machinery/door_control/shuttle_ramp/proc/raise(forced = FALSE)
	if(forced)
		for(var/timer_id in ramp_timers)
			deltimer(timer_id)
		ramp_timers.Cut()
		QDEL_LIST_ASSOC_VAL(ramp_warnings)
		if(!linked_single_controller)
			return
		COOLDOWN_RESET(src, ramp_movement)
	else
		if(linked_single_controller?.status == SHUTTLE_DOOR_LOCKED || busy || !COOLDOWN_FINISHED(src, ramp_movement))
			return
		COOLDOWN_START(src, ramp_movement, max(5 SECONDS, CEILING(rustg_sound_length('sound/machines/omaha_ramp.ogg'), 1 SECONDS)))
	busy = TRUE
	if(!forced)
		warn_ramp_movement("The dropship ramp is about to retract!")

	playsound(src, 'sound/machines/omaha_ramp.ogg', vol = 60, vary = FALSE, falloff = 8)

	if(forced)
		start_raising_ramp(forced = TRUE)
	else
		ramp_timers += addtimer(CALLBACK(src, PROC_REF(start_raising_ramp)), RAMP_MOVEMENT_WARNING_DELAY, TIMER_STOPPABLE)

/obj/structure/machinery/door_control/shuttle_ramp/proc/start_raising_ramp(forced = FALSE)
	linked_shadow?.set_icon_state(raise = TRUE, forced = forced)
	for(var/obj/structure/machinery/door/poddoor/railing/railing as anything in linked_railings)
		railing.open(forced = forced)
		if(forced)
			railing.finish_open()
	if(forced)
		set_ramp_stage(0)
	else
		set_ramp_stage(4)
		ramp_timers += addtimer(CALLBACK(src, PROC_REF(set_ramp_stage), 3), 1 SECONDS, TIMER_STOPPABLE)
		ramp_timers += addtimer(CALLBACK(src, PROC_REF(set_ramp_stage), 0), 2 SECONDS, TIMER_STOPPABLE)

/obj/structure/machinery/door_control/shuttle_ramp/proc/raise_forced()
	raise(forced = TRUE)

/obj/structure/machinery/door_control/shuttle_ramp/proc/move_ramp_riders(turf/origin, turf/destination)
	for(var/atom/movable/rider as anything in origin.contents)
		if(rider.loc != origin || (rider.anchored && !istype(rider, /obj/vehicle)))
			continue
		var/mob/passenger = rider
		if(istype(passenger) && passenger.buckled)
			continue
		rider.forceMove(destination)

/obj/structure/machinery/door_control/shuttle_ramp/proc/raise_ramp(list/ramp_group)
	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part as anything in ramp_group)
		if(!ramp_part.lowered)
			continue
		var/turf/cabin_turf = get_turf(ramp_part)
		var/turf/lower_turf = SSmapping.get_turf_below(cabin_turf)
		clear_ramp_warning(ramp_part)
		QDEL_NULL(ramp_part.linked_deployable)
		if(ramp_part.mode == SHUTTLE_RAMP_FIFTH)
			lower_turf.ScrapeAway()
		else
			cabin_turf = cabin_turf.ScrapeAway()
			if(ramp_part.deployable2 || istype(lower_turf, /turf/open/shuttle/dropship/ramp_support))
				move_ramp_riders(lower_turf, cabin_turf)
			if(istype(lower_turf, /turf/open/shuttle/dropship/ramp_support))
				lower_turf.ScrapeAway()
		ramp_part.lowered = FALSE
		cabin_turf.update_vis_contents()

/obj/structure/machinery/door_control/shuttle_ramp/proc/lower()
	if(linked_single_controller?.status == SHUTTLE_DOOR_UNLOCKED || busy || linked_dropship.is_hijacked || !COOLDOWN_FINISHED(src, ramp_movement))
		return
	if(is_reserved_level(z) && (linked_dropship.mode != SHUTTLE_CALL || !linked_dropship.paradrop_signal))
		return
	var/turf/controller_lower_turf = SSmapping.get_turf_below(get_turf(src))
	if(!controller_lower_turf)
		return

	COOLDOWN_START(src, ramp_movement, max(5 SECONDS, CEILING(rustg_sound_length('sound/machines/omaha_ramp.ogg'), 1 SECONDS)))
	busy = TRUE
	warn_ramp_movement("The dropship ramp above you is about to lower! Move out of the way!")

	playsound(src, 'sound/machines/omaha_ramp.ogg', vol = 50, vary = FALSE, falloff = 8)
	playsound(controller_lower_turf, 'sound/machines/omaha_ramp.ogg', vol = 60, vary = FALSE, falloff = 8)

	linked_shadow?.set_icon_state(raise = FALSE)
	for(var/obj/structure/machinery/door/poddoor/railing/railing as anything in linked_railings)
		railing.close(forced = TRUE)
	ramp_timers += addtimer(CALLBACK(src, PROC_REF(set_ramp_stage), 3), RAMP_MOVEMENT_WARNING_DELAY, TIMER_STOPPABLE)
	ramp_timers += addtimer(CALLBACK(src, PROC_REF(set_ramp_stage), 4), RAMP_MOVEMENT_WARNING_DELAY + 1 SECONDS, TIMER_STOPPABLE)
	ramp_timers += addtimer(CALLBACK(src, PROC_REF(set_ramp_stage), 5), RAMP_MOVEMENT_WARNING_DELAY + 2 SECONDS, TIMER_STOPPABLE)
	return TRUE

#undef RAMP_MOVEMENT_WARNING_DELAY

/obj/structure/machinery/door_control/shuttle_ramp/proc/warn_ramp_movement(warning_message, below=TRUE)
	warning_message = SPAN_HIGHDANGER(warning_message)
	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part as anything in second_ramps + third_ramps + fourth_ramps)
		var/turf/target_turf = get_turf(ramp_part)
		if(below)
			target_turf = SSmapping.get_turf_below(target_turf)
		if(!target_turf)
			continue
		ramp_warnings[ramp_part] = new /obj/effect/warning/dropship_ramp(target_turf)
		if(below)
			for(var/mob/living/rider in target_turf)
				if(!rider.anchored && !rider.buckled)
					to_chat(rider, warning_message)

/obj/structure/machinery/door_control/shuttle_ramp/proc/clear_ramp_warning(obj/deployer/shuttle/dropship/dummy_part/ramp_part)
	qdel(ramp_warnings[ramp_part])
	ramp_warnings -= ramp_part

/obj/structure/machinery/door_control/shuttle_ramp/proc/set_ramp_stage(lowered_row_count)
	QDEL_LIST(transition_stairs)
	// The mapped rows are numbered from the tip back to the cabin.
	var/list/ramp_rows = list(fifth_ramps, fourth_ramps, third_ramps, second_ramps, first_ramps)
	for(var/row_index = length(ramp_rows); row_index > lowered_row_count; row_index--)
		raise_ramp(ramp_rows[row_index])
	for(var/row_index in 1 to lowered_row_count)
		lower_ramp(ramp_rows[row_index])
	if(lowered_row_count != 0 && lowered_row_count != length(ramp_rows))
		if(lowered_row_count >= 3)
			connect_ramp_rows(ramp_rows[lowered_row_count], ramp_rows[lowered_row_count + 1])
		return
	busy = FALSE
	ramp_timers.Cut()
	ramp_hit_mobs.Cut()
	QDEL_LIST_ASSOC_VAL(ramp_warnings)
	if(!lowered_row_count)
		linked_single_controller.status = SHUTTLE_DOOR_LOCKED
	else
		linked_single_controller.status = broken ? SHUTTLE_DOOR_BROKEN : SHUTTLE_DOOR_UNLOCKED

/obj/structure/machinery/door_control/shuttle_ramp/proc/connect_ramp_rows(list/lower_row, list/upper_row)
	for(var/obj/deployer/shuttle/dropship/dummy_part/lower_part as anything in lower_row)
		var/turf/above_ramp = get_turf(lower_part)
		var/turf/ramp_floor = SSmapping.get_turf_below(above_ramp)
		for(var/obj/deployer/shuttle/dropship/dummy_part/upper_part as anything in upper_row)
			var/turf/cabin_turf = get_turf(upper_part)
			var/stair_direction = get_dir(above_ramp, cabin_turf)
			if(!(stair_direction in GLOB.cardinals) || get_step(above_ramp, stair_direction) != cabin_turf)
				continue
			transition_stairs += new /obj/structure/stairs/multiz/up/dropship_ramp/transition(ramp_floor, stair_direction)
			transition_stairs += new /obj/structure/stairs/multiz/down/dropship_ramp/transition(cabin_turf, stair_direction)
			break

/obj/structure/machinery/door_control/shuttle_ramp/proc/lower_ramp(list/ramp_group)
	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part as anything in ramp_group)
		if(ramp_part.lowered)
			continue
		var/turf/cabin_turf = get_turf(ramp_part)
		var/turf/lower_turf = SSmapping.get_turf_below(cabin_turf)
		if(!lower_turf)
			continue

		if(!ramp_part.cached_icon)
			ramp_part.cached_icon = cabin_turf.icon
			ramp_part.cached_icon_state = "[cabin_turf.icon_state]-low"

		if(ramp_part.mode == SHUTTLE_RAMP_FIFTH)
			move_ramp_riders(lower_turf, cabin_turf)
			var/list/preserved_baseturfs = list()
			preserved_baseturfs.Add(lower_turf.baseturfs)
			preserved_baseturfs += lower_turf.type
			lower_turf.ChangeTurf(ramp_part.deployable, preserved_baseturfs)
			ramp_part.linked_deployable = new ramp_part.deployable2(cabin_turf)
		else
			if(istype(lower_turf, /turf/open/space/transit) || istype(lower_turf, /turf/open_space))
				lower_turf = lower_turf.place_on_top(/turf/open/shuttle/dropship/ramp_support)
				if(ramp_part.mode == SHUTTLE_RAMP_FIRST)
					lower_turf.icon = cabin_turf.icon
					lower_turf.icon_state = cabin_turf.icon_state
			if(ramp_part.deployable2)
				for(var/mob/living/victim in lower_turf)
					if(victim.anchored || victim.buckled || (victim in ramp_hit_mobs))
						continue
					ramp_hit_mobs += victim
					to_chat(victim, SPAN_DANGER("The lowering ramp strikes you!"))
					playsound(victim, prob(1) ? get_sfx("pipe_crash") : "bonk", vol = 75, vary = FALSE)
					victim.apply_damage(40, BRUTE)
					victim.KnockDown((5 SECONDS) / GLOBAL_STATUS_MULTIPLIER)
				ramp_part.linked_deployable = new ramp_part.deployable2(lower_turf)
			move_ramp_riders(cabin_turf, lower_turf)
			cabin_turf.place_on_top(/turf/open_space/dropship_ramp)
		ramp_part.lowered = TRUE
		clear_ramp_warning(ramp_part)

		if(ramp_part.linked_deployable)
			ramp_part.linked_deployable.icon = ramp_part.cached_icon
			ramp_part.linked_deployable.icon_state = ramp_part.cached_icon_state

/obj/structure/machinery/door_control/shuttle_ramp/proc/link_dropship(obj/docking_port/mobile/marine_dropship/dropship, list/obj_shuttle_contents)
	linked_dropship = dropship

	for(var/obj/deployer/shuttle/dropship/dummy_part/ramp_part in obj_shuttle_contents)
		switch(ramp_part.mode)
			if(SHUTTLE_RAMP_FIRST)
				first_ramps += ramp_part
			if(SHUTTLE_RAMP_SECOND)
				second_ramps += ramp_part
			if(SHUTTLE_RAMP_THIRD)
				third_ramps += ramp_part
			if(SHUTTLE_RAMP_FOURTH)
				fourth_ramps += ramp_part
			if(SHUTTLE_RAMP_FIFTH)
				fifth_ramps += ramp_part

	for(var/obj/structure/machinery/door/poddoor/railing/railing in obj_shuttle_contents)
		if(railing.id == dropship_id)
			linked_railings += railing

	linked_single_controller = linked_dropship.door_control.door_controllers[direction]

	linked_shadow = locate(/obj/effect/drosphip_ramp_shadow) in obj_shuttle_contents

/obj/structure/machinery/door_control/shuttle_ramp/attackby(obj/item/item, mob/user)
	if(HAS_TRAIT(item, TRAIT_TOOL_MULTITOOL))
		var/datum/door_controller/single/control = linked_single_controller
		if (control.status != SHUTTLE_DOOR_BROKEN)
			return ..()
		if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED) && !skillcheck(user, SKILL_PILOT, SKILL_PILOT_TRAINED))
			to_chat(user, SPAN_WARNING("You don't seem to understand how to restore a remote connection to [src]."))
			return
		if(user.action_busy)
			return

		to_chat(user, SPAN_WARNING("You begin to restore the remote connection to [src]."))
		if(!do_after(user, (skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED) ? 5 SECONDS : 8 SECONDS), INTERRUPT_ALL, BUSY_ICON_BUILD))
			to_chat(user, SPAN_WARNING("You fail to restore a remote connection to [src]."))
			return
		control.status = SHUTTLE_DOOR_UNLOCKED
		control.control_doors("lower")
		to_chat(user, SPAN_WARNING("You successfully restored the remote connection to [src]."))
		return
	. = ..()

/obj/structure/machinery/door_control/shuttle_ramp/attack_alien(mob/living/carbon/xenomorph/xeno)
	. = ..()
	if(xeno.hive_pos != XENO_QUEEN)
		return ..()

	if(xeno.action_busy || is_reserved_level(z) || linked_single_controller.status == SHUTTLE_DOOR_UNLOCKED)
		return

	if(linked_single_controller && linked_single_controller.status == SHUTTLE_DOOR_BROKEN)
		to_chat(xeno, SPAN_NOTICE("The door is already disabled."))
		return

	to_chat(xeno, SPAN_WARNING("You start messing with the ramp controls!"))
	if(do_after(xeno, 5 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE))
		if(!lower())
			to_chat(xeno, SPAN_WARNING("The ramp cannot be lowered yet."))
			return
		if(linked_single_controller)
			linked_single_controller.status = SHUTTLE_DOOR_BROKEN
			broken = TRUE

/obj/structure/machinery/door_control/dropship_ramp_dummy
	name = "Ramp Access"
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "ramp_control"
	id = "aft_ramp"
	req_one_access = list(ACCESS_MARINE_LEADER, ACCESS_MARINE_DROPSHIP, ACCESS_MARINE_SENIOR)
	normaldoorcontrol = CONTROL_NORMAL_DOORS
	var/obj/docking_port/mobile/marine_dropship/linked_dropship
	var/obj/structure/machinery/door_control/shuttle_ramp/linked_ramp_control
	var/datum/door_controller/single/linked_single_controller
	var/direction = "aft"
	var/broken = FALSE

/obj/structure/machinery/door_control/dropship_ramp_dummy/Destroy()
	linked_dropship = null
	linked_ramp_control = null
	linked_single_controller = null
	return ..()

/obj/structure/machinery/door_control/dropship_ramp_dummy/inoperable(additional_flags)
	return (stat & (BROKEN|additional_flags)) // Power not required

/obj/structure/machinery/door_control/dropship_ramp_dummy/omaha_aft
	name = "Ramp Access"
	icon = 'icons/obj/structures/machinery/omaha/interior_item.dmi'
	icon_state = "ramp_control"
	id = "aft_ramp"

/obj/structure/machinery/door_control/dropship_ramp_dummy/midway_aft
	name = "Ramp Access"
	icon = 'icons/obj/structures/machinery/midway/interior_item.dmi'
	icon_state = "ramp_control"
	id = "aft_ramp"

/obj/structure/machinery/door_control/dropship_ramp_dummy/handle_door()
	return linked_ramp_control.handle_door()

/obj/structure/machinery/door_control/dropship_ramp_dummy/attackby(obj/item/item, mob/user)
	return linked_ramp_control.attackby(item, user)

/obj/structure/machinery/door_control/dropship_ramp_dummy/attack_alien(mob/living/carbon/xenomorph/xeno)
	return linked_ramp_control.attack_alien(xeno)

/obj/structure/machinery/door_control/abyssal_lockdown
	var/used = FALSE
	var/colony_lockdown_time = 5 MINUTES

/obj/structure/machinery/door_control/abyssal_lockdown/use_button(mob/living/user,force)
	if(world.time < SSticker.mode.round_time_lobby + colony_lockdown_time)
		to_chat(user, SPAN_WARNING("The station-wide emergency lockdown cannot be lifted yet. Please wait another [floor((SSticker.mode.round_time_lobby + colony_lockdown_time-world.time)/600)] minutes before trying again."))
		return
	if(used)
		to_chat(user, SPAN_WARNING("The station-wide emergency lockdown has already been lifted."))
		return
	. = ..()
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_ABYSSAL_LOCKDOWN)
	marine_announcement("The station-wide emergency lockdown has been lifted.")
	xeno_announcement("We sense the encroachment of new hosts upon our metal hive.")
	used = TRUE

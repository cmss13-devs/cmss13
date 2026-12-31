/datum/game_mode/bug_hunt/proc/setup_platoon_equipment()
	if(human_faction != FACTION_UPP)
		return

	for(var/obj/docking_port/mobile/marine_dropship/dropship in SSshuttle.mobile)
		if(dropship.faction == FACTION_MARINE)
			dropship.faction = human_faction
	for(var/obj/docking_port/stationary/marine_dropship/dock in SSshuttle.stationary)
		if(dock.faction == FACTION_MARINE)
			dock.faction = human_faction

	for(var/obj/structure/machinery/computer/console in GLOB.machines)
		if(istype(console, /obj/structure/machinery/computer/shuttle/dropship/flight))
			var/obj/structure/machinery/computer/shuttle/dropship/flight/flight = console
			if(flight.faction == FACTION_MARINE)
				flight.faction = human_faction
				flight.compatible_landing_zones = flight.get_landing_zones()
		else if(istype(console, /obj/structure/machinery/computer/dropship_weapons))
			var/obj/structure/machinery/computer/dropship_weapons/weapons = console
			if(weapons.faction == FACTION_MARINE)
				weapons.faction = human_faction
				weapons.minimap_flag = MINIMAP_FLAG_UPP
		else if(istype(console, /obj/structure/machinery/computer/cameras/dropship))
			var/datum/component/tacmap/tacmap = console.GetComponent(/datum/component/tacmap)
			tacmap.minimap_flag = MINIMAP_FLAG_UPP
	for(var/obj/structure/machinery/prop/almayer/CICmap/table in GLOB.machines)
		if(table.minimap_flag != MINIMAP_FLAG_USCM)
			continue
		table.minimap_flag = MINIMAP_FLAG_UPP
		table.tacmap.minimap_flag = MINIMAP_FLAG_UPP
	for(var/obj/structure/machinery/computer/overwatch/console as anything in GLOB.active_overwatch_consoles)
		console.faction = human_faction
		console.freq = UPP_FREQ
		console.command_channel_key = /obj/structure/machinery/computer/overwatch/upp::command_channel_key
		console.announcement_faction = human_faction
		console.announcement_title = UPP_COMMAND_ANNOUNCE
		console.minimap_flag = MINIMAP_FLAG_UPP
		console.tacmap.minimap_flag = MINIMAP_FLAG_UPP

	for(var/obj/vehicle/multitile/apc/apc in GLOB.all_multi_vehicles)
		if(!is_mainship_level(apc.z) || (apc.vehicle_faction == human_faction && apc.minimap_flags == MINIMAP_FLAG_UPP))
			continue
		apc.vehicle_faction = human_faction
		apc.minimap_flags = MINIMAP_FLAG_UPP
		apc.update_minimap_icon()

	for(var/obj/structure/machinery/defenses/defense in GLOB.machines)
		if(length(defense.faction_group) == 1 && (FACTION_MARINE in defense.faction_group))
			defense.handle_iff(human_faction)
	for(var/obj/structure/machinery/sensortower/sensor in GLOB.machines)
		sensor.minimap_flags = MINIMAP_FLAG_UPP

	// Shuttle intercoms can initialize before the dropship reaches its hangar.
	for(var/obj/item/device/radio/intercom/intercom in SSobj.processing)
		if(is_mainship_level(intercom.z))
			intercom.set_frequency(UPP_FREQ)

/datum/action/minimap/marine/upp/bug_hunt/give_to(mob/user)
	live = SSticker.bug_hunt_platoon == FACTION_UPP && (user.job == JOB_CO || user.job == JOB_XO)
	return ..()

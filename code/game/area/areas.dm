// Areas.dm

// ===

///define used to mute an area base_muffle = AREA_MUTED
#define AREA_MUTED -10000

/area
	var/atmosalm = 0
	var/poweralm = 1

	level = null
	name = "Unknown"
	icon = 'icons/turf/areas.dmi'
	icon_state = "unknown"
	layer = AREAS_LAYER
	plane = BLACKNESS_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	invisibility = INVISIBILITY_LIGHTING
	minimap_color = null
	var/lightswitch = 1

	/// Bitfield of special area features
	var/flags_area = NO_FLAGS

	var/flags_alarm_state = NO_FLAGS

	var/unique = TRUE

// var/list/lights // list of all lights on this area
	var/list/all_doors = list() //Added by Strumpetplaya - Alarm Change - Contains a list of doors adjacent to this area
	var/air_doors_activated = 0
	var/statistic_exempt = FALSE

	var/global/global_uid = 0
	var/uid
	var/ceiling = CEILING_NONE //the material the ceiling is made of. Used for debris from airstrikes and orbital beacons in ceiling_debris()
	var/fake_zlevel // for multilevel maps in the same z level
	var/gas_type = GAS_TYPE_AIR
	var/temperature = T20C
	var/pressure = ONE_ATMOSPHERE
	var/can_build_special = FALSE
	/// can xenos weed, place resin holes or dig tunnels at said areas
	var/is_resin_allowed = TRUE
	/// whether or not you can build things like barricades in this area
	var/allow_construction = TRUE
	/// primarily used to prevent mortars from hitting this location
	var/is_landing_zone = FALSE
	/// Allow construction of resin walls, and other special
	var/resin_construction_allowed = TRUE

	// Weather
	var/weather_enabled = TRUE // Manual override for weather if set to false

	// Fishing
	var/fishing_loot = /datum/fish_loot_table

	// Ambience sounds
	var/list/soundscape_playlist = list() //Clients in this area will hear one of the sounds in this list from time to time
	var/soundscape_interval = INITIAL_SOUNDSCAPE_COOLDOWN //The base interval between each soundscape.
	var/ceiling_muffle = TRUE //If true, this area's ceiling type will alter the muffling of the ambience sound
	var/base_muffle = 0 //Ambience will always be muffled by this ammount at minimum
						//NOTE: Values from 0 to -10000 ONLY. The rest won't work
	/// Default sound to play as ambience for clients entering the area
	VAR_PROTECTED/ambience_exterior
	/// Default sound environment to use for the area, as list or int BYOND preset: http://www.byond.com/docs/ref/#/sound/var/environment
	var/sound_environment = SOUND_ENVIRONMENT_ROOM

	//Power stuff
	var/powernet_name = "default" //Default powernet name. Change to something else to make completely separate powernets
	var/requires_power = 1
	var/unlimited_power = 0
	var/always_unpowered = 0 //this gets overridden to 1 for space in area/New()

	//which channels are powered
	var/power_equip = TRUE
	var/power_light = TRUE
	var/power_environ = TRUE

	//how much each channel is draining power
	var/used_equip = 0
	var/used_light = 0
	var/used_environ = 0
	var/used_oneoff = 0 //one-off power usage

	/// If this area is outside the game's normal interactivity and should be excluded from things like EOR reports and crew monitors.
	/// Doesn't need to be set for areas/Z levels that are marked as admin-only
	var/block_game_interaction = FALSE

	/// Which, if any, LZ this area belongs to. If an area belongs to an LZ, if that LZ is designated as the primary
	/// LZ, all weeds will be destroyed and further weed placement disabled
	var/linked_lz = FALSE

	/// How long this area should be un-oviable
	var/unoviable_timer = 25 MINUTES

	/// How many potentially open turfs can exist in this area
	var/openable_turf_count = 0
	/// How much destroyable resin currently exists in this area
	var/current_resin_count = 0

	var/hijack_evacuation_area = FALSE
	///The weight this area gives towards hijack evacuation progress
	var/hijack_evacuation_weight = 0
	///Whether this area is additive or multiplicative towards evacuation progress
	var/hijack_evacuation_type = EVACUATION_TYPE_NONE

/area/New()
	// This interacts with the map loader, so it needs to be set immediately
	// rather than waiting for atoms to initialize.
	if(unique)
		GLOB.areas_by_type[type] = src
	..()

	initialize_power()

/area/Initialize(mapload, ...)
	icon = null
	layer = AREAS_LAYER
	uid = ++global_uid
	. = ..()
	GLOB.active_areas += src
	GLOB.all_areas += src
	reg_in_areas_in_z()
	if(is_mainship_level(z))
		GLOB.ship_areas += src
	if(hijack_evacuation_area)
		SShijack.progress_areas[src] = TRUE

	update_base_lighting()

	if(unoviable_timer)
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(handle_ovi_timer)))

	if((flags_area & AREA_UNWEEDABLE) && is_resin_allowed)
		is_resin_allowed = FALSE
		log_mapping("[src] has AREA_UNWEEDABLE flag but has is_resin_allowed as true! Forcing is_resin_allowed false...")

	if(!(flags_area & AREA_UNWEEDABLE))
		for(var/turf/current in src)
			if(!current.density)
				openable_turf_count++
				continue
			if(istype(current, /turf/closed/wall))
				var/turf/closed/wall/current_wall = current
				if(!(current_wall.turf_flags & TURF_HULL))
					openable_turf_count++
					continue

	// If map_holder exists for SSweather, its already done its one-time setup
	if(weather_enabled && SSweather.map_holder?.should_affect_area(src))
		SSweather.weather_areas += src
		if(SSweather.is_weather_event)
			overlays += SSweather.curr_master_turf_overlay

/area/proc/initialize_power(override_power)
	if(requires_power)
		if(override_power) //Reset everything if you want to override.
			power_light = TRUE
			power_equip = TRUE
			power_environ = TRUE
	else
		power_light = FALSE //rastaf0
		power_equip = FALSE //rastaf0
		power_environ = FALSE //rastaf0

	power_change() // all machines set to current power level, also updates lighting icon

/// Returns the correct ambience sound track for a client in this area
/area/proc/get_sound_ambience(client/target)
	if(SSweather.is_weather_event && SSweather.map_holder.should_affect_area(src) && weather_enabled)
		return SSweather.weather_event_instance.ambience
	return ambience_exterior

/area/proc/poweralert(state, obj/source as obj)
	if (state != poweralm)
		poweralm = state
		if(istype(source)) //Only report power alarms on the z-level where the source is located.
			var/list/cameras = list()
			for (var/obj/structure/machinery/camera/C in src)
				cameras += C
				if(state == 1)
					C.network.Remove(CAMERA_NET_POWER_ALARMS)
				else
					C.network.Add(CAMERA_NET_POWER_ALARMS)
			for(var/obj/structure/machinery/computer/station_alert/a in GLOB.machines)
				if(a.z == source.z)
					if(state == 1)
						a.cancelAlarm("Power", src, source)
					else
						a.triggerAlarm("Power", src, cameras, source)
	return

/area/proc/atmosalert(danger_level)
// if(type==/area) //No atmos alarms in space
// return 0 //redudant

	//Check all the alarms before lowering atmosalm. Raising is perfectly fine.
	for (var/obj/structure/machinery/alarm/AA in src)
		if ( !(AA.inoperable()) && !AA.shorted)
			danger_level = max(danger_level, AA.danger_level)

	if(danger_level != atmosalm)
		if (danger_level < 1 && atmosalm >= 1)
			//closing the doors on red and opening on green provides a bit of hysteresis that will hopefully prevent fire doors from opening and closing repeatedly due to noise
			air_doors_open()

		if (danger_level < 2 && atmosalm >= 2)
			for(var/obj/structure/machinery/camera/C in src)
				C.network.Remove(CAMERA_NET_ATMOSPHERE_ALARMS)
			for(var/obj/structure/machinery/computer/station_alert/a in GLOB.machines)
				a.cancelAlarm("Atmosphere", src, src)

		if (danger_level >= 2 && atmosalm < 2)
			var/list/cameras = list()
			//updateicon()
			for(var/obj/structure/machinery/camera/C in src)
				cameras += C
				C.network.Add(CAMERA_NET_ATMOSPHERE_ALARMS)
			for(var/obj/structure/machinery/computer/station_alert/a in GLOB.machines)
				a.triggerAlarm("Atmosphere", src, cameras, src)
			air_doors_close()

		atmosalm = danger_level
		for (var/obj/structure/machinery/alarm/AA in src)
			AA.update_icon()

		return 1
	return 0

/area/proc/air_doors_close()
	for(var/obj/structure/machinery/door/firedoor/E in all_doors)
		if(E.blocked)
			continue

		if(E.operating)
			E.nextstate = OPEN
		else if(!E.density)
			E.close()


/area/proc/air_doors_open()
	for(var/obj/structure/machinery/door/firedoor/E in all_doors)
		if(E.blocked)
			continue

		if(E.operating)
			E.nextstate = OPEN
		else if(E.density)
			E.open()

/area/proc/firealert()
	if(name == "Space") //no fire alarms in space
		return
	if(!(flags_alarm_state & ALARM_WARNING_FIRE))
		flags_alarm_state |= ALARM_WARNING_FIRE //used for firedoor checks
		updateicon()
		mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		for(var/obj/structure/machinery/door/firedoor/D in all_doors)
			if(!D.blocked)
				if(D.operating)
					D.nextstate = CLOSED
				else if(!D.density)
					INVOKE_ASYNC(D, TYPE_PROC_REF(/obj/structure/machinery/door, close))
		var/list/cameras = list()
		for (var/obj/structure/machinery/camera/C in src)
			cameras.Add(C)
			C.network.Add(CAMERA_NET_FIRE_ALARMS)
		for (var/obj/structure/machinery/computer/station_alert/a in GLOB.machines)
			a.triggerAlarm("Fire", src, cameras, src)

/area/proc/firereset()
	if(flags_alarm_state & ALARM_WARNING_FIRE)
		flags_alarm_state &= ~ALARM_WARNING_FIRE //used for firedoor checks
		mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		updateicon()
		for(var/obj/structure/machinery/door/firedoor/D in all_doors)
			if(!D.blocked)
				if(D.operating)
					D.nextstate = OPEN
				else if(D.density)
					INVOKE_ASYNC(D, TYPE_PROC_REF(/obj/structure/machinery/door, open))
		for (var/obj/structure/machinery/camera/C in src)
			C.network.Remove(CAMERA_NET_FIRE_ALARMS)
		for (var/obj/structure/machinery/computer/station_alert/a in GLOB.machines)
			a.cancelAlarm("Fire", src, src)

/area/proc/readyalert()
	if(!(flags_alarm_state & ALARM_WARNING_READY))
		flags_alarm_state |= ALARM_WARNING_READY
		updateicon()

/area/proc/readyreset()
	if(flags_alarm_state & ALARM_WARNING_READY)
		flags_alarm_state &= ~ALARM_WARNING_READY
		updateicon()
/*
/area/proc/toggle_evacuation() //toggles lights and creates an overlay.
	flags_alarm_state ^= ALARM_WARNING_EVAC
	flags_alarm_state ^= ALARM_WARNING_EVAC
	//if(flags_alarm_state & ALARM_WARNING_EVAC)
	// lightswitch = FALSE
		//lightswitch = FALSE //Lights going off.
// else
	// lightswitch = TRUE
		//lightswitch = TRUE //Coming on.
	updateicon()

	//power_change()


/area/proc/toggle_shut_down()
	flags_alarm_state ^= ALARM_WARNING_DOWN
	updateicon()

/area/proc/destroy_area() //Just overlays for now to make it seem like nothing is left.
	flags_alarm_state = NO_FLAGS
	active_areas -= src //So it doesn't process anymore.
	icon_state = "area_destroyed"
*/

/area/proc/updateicon()
	var/I //More important == bottom. Fire normally takes priority over everything.
	if(flags_alarm_state && (!requires_power || power_environ)) //It either doesn't require power or the environment is powered. And there is an alarm.
		if(flags_alarm_state & ALARM_WARNING_READY)
			I = "alarm_ready" //Area is ready for something.
		if(flags_alarm_state & ALARM_WARNING_EVAC)
			I = "alarm_evac" //Evacuation happening.
		if(flags_alarm_state & ALARM_WARNING_ATMOS)
			I = "alarm_atmos" //Atmos breach.
		if(flags_alarm_state & ALARM_WARNING_FIRE)
			I = "alarm_fire" //Fire happening.
		if(flags_alarm_state & ALARM_WARNING_DOWN)
			I = "alarm_down" //Area is shut down.

	if(icon_state != I)
		icon_state = I //If the icon state changed, change it. Otherwise do nothing.

/area/proc/powered(chan) // return true if the area has power to given channel
	if(!requires_power)
		return 1
	if(always_unpowered)
		return 0
	switch(chan)
		if(POWER_CHANNEL_EQUIP)
			return power_equip
		if(POWER_CHANNEL_LIGHT)
			return power_light
		if(POWER_CHANNEL_ENVIRON)
			return power_environ

	return 0

/area/proc/update_power_channels(equip, light, environ)
	var/changed = FALSE
	if(power_equip != equip)
		power_equip = equip
		changed = TRUE
	if(power_light != light)
		power_light = light
		changed = TRUE
	if(power_environ != environ)
		power_environ = environ
		changed = TRUE
	if(changed) //Something got changed power-wise, time for an update!
		power_change()

// called when power status changes
/area/proc/power_change()
	for(var/obj/structure/machinery/M in src) // for each machine in the area
		if(!M.gc_destroyed)
			M.power_change() // reverify power status (to update icons etc.)
	if(flags_alarm_state)
		updateicon()

/area/proc/usage(chan, reset_oneoff = FALSE)
	var/used = 0
	switch(chan)
		if(POWER_CHANNEL_LIGHT)
			used += used_light
		if(POWER_CHANNEL_EQUIP)
			used += used_equip
		if(POWER_CHANNEL_ENVIRON)
			used += used_environ
		if(POWER_CHANNEL_ONEOFF)
			used += used_oneoff
			if(reset_oneoff)
				used_oneoff = 0
		if(POWER_CHANNEL_TOTAL)
			used += used_light + used_equip + used_environ + used_oneoff
			if(reset_oneoff)
				used_oneoff = 0

	return used

/area/proc/use_power(amount, chan = POWER_CHANNEL_ONEOFF)
	switch(chan)
		if(POWER_CHANNEL_EQUIP)
			used_equip += amount
		if(POWER_CHANNEL_LIGHT)
			used_light += amount
		if(POWER_CHANNEL_ENVIRON)
			used_environ += amount
		if(POWER_CHANNEL_ONEOFF)
			used_oneoff += amount

#if defined(UNIT_TESTS)
	switch(chan)
		if(POWER_CHANNEL_EQUIP)
			if(used_equip < 0)
				stack_trace("[src] ([type]) now has [used_equip] used_equip after use_power([amount],...)!")
		if(POWER_CHANNEL_LIGHT)
			if(used_light < 0)
				stack_trace("[src] ([type]) now has [used_light] used_light after use_power([amount],...)!")
		if(POWER_CHANNEL_ENVIRON)
			if(used_environ < 0)
				stack_trace("[src] ([type]) now has [used_environ] used_environ after use_power([amount],...)!")
		if(POWER_CHANNEL_ONEOFF)
			if(used_oneoff < 0)
				stack_trace("[src] ([type]) now has [used_oneoff] used_oneoff after use_power([amount],...)!")
#endif

/area/Entered(atom/movable/thing, atom/OldLoc)
	if(ismob(thing))
		if(!OldLoc)
			return
		var/mob/mob_thing = thing
		var/area/new_area = get_area(mob_thing)
		var/area/old_area = null
		if(!isarea(OldLoc))
			old_area = get_area(OldLoc)
		else
			old_area = OldLoc

		if(old_area == src || !old_area)
			return
		SEND_SIGNAL(mob_thing, COMSIG_MOVABLE_ENTERED_AREA, old_area, new_area)

		mob_thing?.client?.soundOutput?.update_ambience(src, null, TRUE)
	else if(istype(thing, /obj/structure/machinery))
		add_machine(thing)

/area/Exited(atom/movable/thing, atom/newloc)
	if(istype(thing, /obj/structure/machinery))
		remove_machine(thing)
	else if(ismob(thing))
		var/area/new_area = get_area(newloc)
		if(new_area == src)
			return
		var/mob/exiting_mob = thing
		SEND_SIGNAL(src, COMSIG_AREA_MOB_EXITED, exiting_mob, new_area)
		exiting_mob?.client?.soundOutput?.update_ambience(target_area = null, ambience_override = null, force_update = TRUE)

/area/proc/add_machine(obj/structure/machinery/machine)
	SHOULD_NOT_SLEEP(TRUE)
	if(!machine.last_power_usage)
		machine.update_use_power(-1)
	else
		use_power(machine.last_power_usage, machine.power_channel)
	machine.power_change()

/area/proc/remove_machine(obj/structure/machinery/machine)
	SHOULD_NOT_SLEEP(TRUE)
	use_power(-machine.last_power_usage, machine.power_channel)

//atmos related procs

/area/return_air()
	return list(gas_type, temperature, pressure)

/area/return_pressure()
	return pressure

/area/return_temperature()
	return temperature

/area/return_gas()
	return gas_type


// A hook so areas can modify the incoming args
/area/proc/PlaceOnTopReact(list/new_baseturfs, turf/fake_turf_type, flags)
	return flags

/area/proc/reg_in_areas_in_z()
	if(!SSmapping.areas_in_z["[z]"])
		SSmapping.areas_in_z["[z]"] = list()
	SSmapping.areas_in_z["[z]"] += src

/**
 * Purges existing weeds, and prevents future weeds from being placed.
 */
/area/proc/purge_weeds()
	SEND_SIGNAL(src, COMSIG_AREA_RESIN_DISALLOWED)

	is_resin_allowed = FALSE

/// From roundstart, sets a timer to make an area oviable.
/area/proc/handle_ovi_timer()
	addtimer(VARSET_CALLBACK(src, unoviable_timer, FALSE), unoviable_timer)

/area/sky
	name = "Lower Sky"
	icon_state = "lv-626"
	flags_area = AREA_UNWEEDABLE
	is_resin_allowed = FALSE

/area/sky/level4
	name = "Sky"

/area/sky/level5
	name = "Upper Sky"

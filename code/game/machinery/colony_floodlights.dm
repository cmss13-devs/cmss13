GLOBAL_LIST_INIT(all_breaker_switches, list())

/obj/structure/machinery/colony_floodlight_switch // TODO: Repath to just breaker_switch
	name = "colony floodlight switch"
	icon = 'icons/obj/structures/machinery/power.dmi'
	icon_state = "panelnopower"
	desc = "This switch controls the floodlights surrounding the archaeology complex. It only functions when there is power."
	density = FALSE
	anchored = TRUE
	use_power = USE_POWER_IDLE
	unslashable = TRUE
	unacidable = TRUE
	explo_proof = TRUE
	power_machine = TRUE
	idle_power_usage = 0
	is_on = FALSE
	tacmap_icon = "light_switch"
	var/ispowered = FALSE
	///All machinery under our control
	var/list/machinery_list = list()
	///The types of machinery we control (define this)
	var/list/machinery_type_whitelist = list(/obj/structure/machinery/colony_floodlight)
	///The types of machinery we don't control (generated automatically)
	var/list/machinery_type_blacklist = list()
	///Possible lightswitch links in the case multiple switches control the same machines
	var/list/linked_switches = list()

/obj/structure/machinery/colony_floodlight_switch/update_icon()
	if(!ispowered)
		icon_state = "panelnopower"
	else if(is_on)
		icon_state = "panelon"
	else
		icon_state = "paneloff"

/obj/structure/machinery/colony_floodlight_switch/Initialize(mapload, ...)
	. = ..()
	for(var/obj/structure/machinery/colony_floodlight_switch/other_switch as anything in GLOB.all_breaker_switches)
		// check if the whitelists are the same
		var/whitelist_size = length(machinery_type_whitelist)
		var/duplicate = whitelist_size != 0 && whitelist_size == length(other_switch.machinery_type_whitelist)
		if(duplicate)
			for(var/i in 1 to whitelist_size)
				if(machinery_type_whitelist[i] != other_switch.machinery_type_whitelist[i])
					duplicate = FALSE
					break

		if(duplicate)
			// We're assuming the role of master switch
			linked_switches |= other_switch
			other_switch.linked_switches |= src
			other_switch.machinery_type_blacklist |= machinery_type_whitelist
		else
			// blacklist anything other switches whitelist if theres subtype overlap
			for(var/other_whitelisted in other_switch.machinery_type_whitelist)
				if(is_path_in_list(other_whitelisted, machinery_type_whitelist))
					machinery_type_blacklist |= other_whitelisted
			for(var/our_whitelisted in machinery_type_whitelist)
				if(is_path_in_list(our_whitelisted, other_switch.machinery_type_whitelist))
					other_switch.machinery_type_blacklist |= our_whitelisted

	GLOB.all_breaker_switches += src
	return INITIALIZE_HINT_ROUNDSTART

/obj/structure/machinery/colony_floodlight_switch/LateInitialize()
	. = ..()
	if(length(machinery_type_whitelist))
		for(var/obj/structure/machinery/machine as anything in GLOB.machines)
			if(machine.breaker_switch != null)
				continue
			if(!is_type_in_list(machine, machinery_type_whitelist))
				continue
			if(is_type_in_list(machine, machinery_type_blacklist))
				continue
			machinery_list += machine
			machine.breaker_switch = src
	start_processing()

/obj/structure/machinery/colony_floodlight_switch/Destroy()
	// Find a new master
	var/obj/structure/machinery/colony_floodlight_switch/new_master_switch = null
	if(length(linked_switches))
		new_master_switch = linked_switches[1]

	// Assign new master
	for(var/obj/structure/machinery/machine as anything in machinery_list)
		if(machine.breaker_switch == src)
			machine.breaker_switch = new_master_switch

	// Clear any linked switches
	for(var/obj/structure/machinery/colony_floodlight_switch/linked_switch as anything in linked_switches)
		linked_switch.linked_switches -= src

	// Update machines
	if(length(machinery_list))
		if(new_master_switch)
			new_master_switch.machinery_list = machinery_list
			new_master_switch.update_machines()
		else
			is_on = FALSE
			update_machines()

	linked_switches = null
	machinery_list = null
	GLOB.all_breaker_switches -= src
	return ..()

/obj/structure/machinery/colony_floodlight_switch/process()
	var/machinepower = calculate_current_power_usage()

	if(is_on)
		// Make sure any linked switch isn't on simultaneously with us
		for(var/obj/structure/machinery/colony_floodlight_switch/linked_switch as anything in linked_switches)
			if(linked_switch.is_on)
				linked_switch.set_is_on(FALSE)

		// Calculate power from all machines
		for(var/obj/structure/machinery/machine as anything in machinery_list)
			machinepower += machine.idle_power_usage
			if(machine.is_on && machine.operable())
				machinepower += machine.active_power_usage
		for(var/obj/structure/machinery/colony_floodlight_switch/linked_switch as anything in linked_switches)
			for(var/obj/structure/machinery/machine as anything in linked_switch.machinery_list)
				machinepower += machine.idle_power_usage
				if(machine.is_on && machine.operable())
					machinepower += machine.active_power_usage

	use_power(machinepower)

/obj/structure/machinery/colony_floodlight_switch/power_change()
	..()
	if((stat & NOPOWER))
		var/was_on = is_on
		ispowered = FALSE
		set_is_on(FALSE)
		if(was_on)
			update_machines()
	else
		ispowered = TRUE
		update_icon()

/// Reads the current is_on setting, toggles off linked switches if on, and sets all machines to the new state if needed
/obj/structure/machinery/colony_floodlight_switch/proc/update_machines()
	for(var/obj/structure/machinery/machine as anything in machinery_list)
		if(machine.is_on != is_on)
			machine.set_is_on(is_on)
	for(var/obj/structure/machinery/colony_floodlight_switch/linked_switch as anything in linked_switches)
		if(linked_switch.is_on && is_on)
			linked_switch.set_is_on(!is_on)
		for(var/obj/structure/machinery/machine as anything in linked_switch.machinery_list)
			if(machine.is_on != is_on)
				machine.set_is_on(is_on)

/obj/structure/machinery/colony_floodlight_switch/proc/toggle_machines()
	for(var/obj/structure/machinery/machine as anything in machinery_list)
		addtimer(CALLBACK(machine, TYPE_PROC_REF(/obj/structure/machinery, toggle_is_on)), rand(0, 5 SECONDS))

/obj/structure/machinery/colony_floodlight_switch/attack_hand(mob/user as mob)
	if(!ishuman(user))
		to_chat(user, "Nice try.")
		return FALSE
	if(!ispowered)
		to_chat(user, "Nothing happens.")
		return FALSE
	playsound(src,'sound/items/Deconstruct.ogg', 30, 1)
	use_power(5)
	toggle_is_on()
	update_machines()
	return TRUE


#define FLOODLIGHT_REPAIR_UNSCREW 0
#define FLOODLIGHT_REPAIR_CROWBAR 1
#define FLOODLIGHT_REPAIR_WELD 2
#define FLOODLIGHT_REPAIR_CABLE 3
#define FLOODLIGHT_REPAIR_SCREW 4

/obj/structure/machinery/colony_floodlight
	name = "colony floodlight"
	icon = 'icons/obj/structures/machinery/big_floodlight.dmi'
	icon_state = "flood_s_mapping"
	density = TRUE
	anchored = TRUE
	layer = ABOVE_XENO_LAYER
	unslashable = TRUE
	unacidable = TRUE
	use_power = USE_POWER_NONE //It's the switch that uses the actual power, not the lights
	needs_power = FALSE
	is_on = FALSE //Whether the floodlight is switched to on or off. Does not necessarily mean it emits light.
	health = 150
	active_power_usage = 50 //The power each floodlight takes up per process
	///Whether it has been smashed by xenos
	var/damaged = FALSE
	var/lum_value = 7
	var/repair_state = FLOODLIGHT_REPAIR_UNSCREW
	/// streamlines update_icon, just the root of the iconstate naming scheme
	var/icon_key = "flood_s"

/obj/structure/machinery/colony_floodlight/Initialize(mapload, ...)
	. = ..()
	update_icon()

/obj/structure/machinery/colony_floodlight/update_icon()
	underlays.Cut()
	if(damaged)
		icon_state = "[icon_key]_dmg"
	else if(is_on)
		icon_state = "[icon_key]_on"
		if(SSmapping.configs[GROUND_MAP].camouflage_type == "jungle")
			icon_state = "[icon_state]_buggy"
	else
		icon_state = "[icon_key]_off"
	underlays += mutable_appearance(icon, "[icon_state]_base", layer = WALL_OBJ_LAYER)

/obj/structure/machinery/colony_floodlight/attackby(obj/item/I, mob/user)
	if(damaged)
		if(HAS_TRAIT(I, TRAIT_TOOL_SCREWDRIVER))
			if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
				to_chat(user, SPAN_WARNING("You have no clue how to repair [src]."))
				return FALSE

			if(repair_state == FLOODLIGHT_REPAIR_UNSCREW)
				playsound(loc, 'sound/items/Screwdriver.ogg', 25, 1)
				user.visible_message(SPAN_NOTICE("[user] starts unscrewing [src]'s maintenance hatch."),
				SPAN_NOTICE("You start unscrewing [src]'s maintenance hatch."))
				if(do_after(user, 2 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
					if(QDELETED(src) || repair_state != FLOODLIGHT_REPAIR_UNSCREW)
						return
					playsound(loc, 'sound/items/Screwdriver.ogg', 25, 1)
					repair_state = FLOODLIGHT_REPAIR_CROWBAR
					user.visible_message(SPAN_NOTICE("[user] unscrews [src]'s maintenance hatch."),
					SPAN_NOTICE("You unscrew [src]'s maintenance hatch."))

			else if(repair_state == FLOODLIGHT_REPAIR_SCREW)
				playsound(loc, 'sound/items/Screwdriver.ogg', 25, 1)
				user.visible_message(SPAN_NOTICE("[user] starts screwing [src]'s maintenance hatch closed."),
				SPAN_NOTICE("You start screwing [src]'s maintenance hatch closed."))
				if(do_after(user, 2 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
					if(QDELETED(src) || repair_state != FLOODLIGHT_REPAIR_SCREW)
						return
					playsound(loc, 'sound/items/Screwdriver.ogg', 25, 1)
					damaged = FALSE
					repair_state = FLOODLIGHT_REPAIR_UNSCREW
					health = initial(health)
					user.visible_message(SPAN_NOTICE("[user] screws [src]'s maintenance hatch closed."),
					SPAN_NOTICE("You screw [src]'s maintenance hatch closed."))
					if(is_on)
						set_light(lum_value)
					update_icon()
			return TRUE

		else if(HAS_TRAIT(I, TRAIT_TOOL_CROWBAR))
			if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
				to_chat(user, SPAN_WARNING("You have no clue how to repair [src]."))
				return FALSE

			if(repair_state == FLOODLIGHT_REPAIR_CROWBAR)
				playsound(loc, 'sound/items/Crowbar.ogg', 25, 1)
				user.visible_message(SPAN_NOTICE("[user] starts prying [src]'s damaged lighting assembly out."),
				SPAN_NOTICE("You start prying [src]'s damaged lighting assembly out."))
				if(do_after(user, 2 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
					if(QDELETED(src) || repair_state != FLOODLIGHT_REPAIR_CROWBAR)
						return
					playsound(loc, 'sound/items/Crowbar.ogg', 25, 1)
					repair_state = FLOODLIGHT_REPAIR_WELD
					user.visible_message(SPAN_NOTICE("[user] pries [src]'s damaged lighting assembly out."),
					SPAN_NOTICE("You pry [src]'s damaged lighting assembly out."))
			return TRUE

		else if(iswelder(I))
			if(!HAS_TRAIT(I, TRAIT_TOOL_BLOWTORCH))
				to_chat(user, SPAN_WARNING("You need a stronger blowtorch!"))
				return
			var/obj/item/tool/weldingtool/welder = I

			if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
				to_chat(user, SPAN_WARNING("You have no clue how to repair [src]."))
				return FALSE

			if(repair_state == FLOODLIGHT_REPAIR_WELD)
				if(welder.remove_fuel(1, user))
					playsound(loc, 'sound/items/weldingtool_weld.ogg', 25)
					user.visible_message(SPAN_NOTICE("[user] starts welding [src]'s damage."),
					SPAN_NOTICE("You start welding [src]'s damage."))
					if(do_after(user, 4 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
						if(QDELETED(src) || !welder.isOn() || repair_state != FLOODLIGHT_REPAIR_WELD)
							return
						playsound(loc, 'sound/items/Welder2.ogg', 25, 1)
						repair_state = FLOODLIGHT_REPAIR_CABLE
						user.visible_message(SPAN_NOTICE("[user] welds [src]'s damage."),
						SPAN_NOTICE("You weld [src]'s damage."))
						return TRUE
				else
					to_chat(user, SPAN_WARNING("You need more welding fuel to complete this task."))
			return TRUE

		else if(iswire(I))
			var/obj/item/stack/cable_coil/coil = I
			if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
				to_chat(user, SPAN_WARNING("You have no clue how to repair [src]."))
				return FALSE

			if(repair_state == FLOODLIGHT_REPAIR_CABLE)
				if(coil.get_amount() < 2)
					to_chat(user, SPAN_WARNING("You need two coils of wire to replace the damaged cables."))
					return
				playsound(loc, 'sound/items/Deconstruct.ogg', 25, 1)
				user.visible_message(SPAN_NOTICE("[user] starts replacing [src]'s damaged cables."),
				SPAN_NOTICE("You start replacing [src]'s damaged cables."))
				if(do_after(user, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC))
					if(QDELETED(src) || repair_state != FLOODLIGHT_REPAIR_CABLE)
						return
					if(coil.use(2))
						playsound(loc, 'sound/items/Deconstruct.ogg', 25, 1)
						repair_state = FLOODLIGHT_REPAIR_SCREW
						user.visible_message(SPAN_NOTICE("[user] replaces [src]'s damaged cables."),
						SPAN_NOTICE("You replace [src]'s damaged cables."))
			return TRUE

		else if(istype(I, /obj/item/device/lightreplacer))
			if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
				to_chat(user, SPAN_WARNING("You have no clue how to repair [src]."))
				return FALSE

			if(repair_state == FLOODLIGHT_REPAIR_UNSCREW)
				to_chat(user, SPAN_WARNING("You need to unscrew [src]'s maintenance hatch."))
				return FALSE
			if(repair_state == FLOODLIGHT_REPAIR_SCREW)
				to_chat(user, SPAN_WARNING("You need to screw [src]'s maintenance hatch."))
				return FALSE

			var/obj/item/device/lightreplacer/replacer = I
			if(!replacer.CanUse(user))
				to_chat(user, replacer.failmsg)
				return FALSE
			playsound(loc, 'sound/items/Crowbar.ogg', 25, 1)
			user.visible_message(SPAN_NOTICE("[user] starts replacing [src]'s damaged lighting assembly."),
			SPAN_NOTICE("You start replacing [src]'s damaged lighting assembly."))
			if(do_after(user, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC))
				if(QDELETED(src) || repair_state == FLOODLIGHT_REPAIR_SCREW)
					return
				replacer.Use(user)
				repair_state = FLOODLIGHT_REPAIR_SCREW
				user.visible_message(SPAN_NOTICE("[user] replaces [src]'s damaged lighting assembly."),
				SPAN_NOTICE("You replace [src]'s damaged lighting assembly."))
			return TRUE

	return ..()

/obj/structure/machinery/colony_floodlight/attack_hand(mob/user)
	if(ishuman(user))
		if(damaged)
			to_chat(user, SPAN_WARNING("[src] is damaged."))
		else if(!is_on)
			to_chat(user, SPAN_WARNING("Nothing happens. Looks like it's powered elsewhere."))
		return FALSE
	return ..()

/obj/structure/machinery/colony_floodlight/get_examine_text(mob/user)
	. = ..()
	if(ishuman(user))
		if(damaged)
			. += SPAN_WARNING("It is damaged.")
			if(skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
				switch(repair_state)
					if(FLOODLIGHT_REPAIR_UNSCREW) . += SPAN_INFO("You must first unscrew its maintenance hatch.")
					if(FLOODLIGHT_REPAIR_CROWBAR) . += SPAN_INFO("You must crowbar its lighting assembly out or use a light replacer.")
					if(FLOODLIGHT_REPAIR_WELD) . += SPAN_INFO("You must weld the damage to it.")
					if(FLOODLIGHT_REPAIR_CABLE) . += SPAN_INFO("You must replace its damaged cables.")
					if(FLOODLIGHT_REPAIR_SCREW) . += SPAN_INFO("You must screw its maintenance hatch closed.")
		else if(!is_on)
			. += SPAN_INFO("It doesn't seem powered.")

/obj/structure/machinery/colony_floodlight/ex_act(severity)
	switch(severity)
		if(0 to EXPLOSION_THRESHOLD_LOW)
			if(prob(25))
				set_damaged()
				return
		if(EXPLOSION_THRESHOLD_LOW to EXPLOSION_THRESHOLD_MEDIUM)
			if(prob(50))
				set_damaged()
				return
		if(EXPLOSION_THRESHOLD_MEDIUM to INFINITY)
			set_damaged()
			return

/obj/structure/machinery/colony_floodlight/proc/set_damaged()
	playsound(src, "glassbreak", 70, 1)
	damaged = TRUE
	if(is_on)
		set_light(0)
	update_icon()

/obj/structure/machinery/colony_floodlight/set_is_on(is_on)
	// intentionally not calling parent to delay update_icon call
	src.is_on = is_on
	addtimer(CALLBACK(src, PROC_REF(actually_change_light)), rand(0, 5 SECONDS), TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)

/obj/structure/machinery/colony_floodlight/proc/actually_change_light()
	if(is_on && !damaged)
		set_light(lum_value)
	else
		set_light(0)
	update_icon()

/obj/structure/machinery/colony_floodlight/inoperable(additional_flags)
	return damaged

/obj/structure/machinery/colony_floodlight_switch/containment

/obj/structure/machinery/colony_floodlight_switch/containment/LateInitialize()
	. = ..()
	toggle_is_on()
	toggle_machines()
	update_icon()

/obj/structure/machinery/colony_floodlight/venir_wall_light
	name = "wall mounted containment floodlight"
	desc = "Powerful wall-mounted lights. Designed to survive xenomorph attacks and acid. Powered externally."
	icon = 'icons/obj/items/lighting.dmi'
	icon_state = "slight0"
	density = FALSE
	health = 999999
	light_range = 14
	lum_value = 14
	needs_power = TRUE
	light_color = "#FFEFD2"

/obj/structure/machinery/colony_floodlight/venir_wall_light/LateInitialize()
	. = ..()
	toggle_is_on()
	update_icon()

/obj/structure/machinery/colony_floodlight/venir_wall_light/update_icon()
	if(damaged)
		icon_state = "slight-burned"
	else if(is_on)
		icon_state = "slight1"
	else
		icon_state = "slight0"

#undef FLOODLIGHT_REPAIR_UNSCREW
#undef FLOODLIGHT_REPAIR_CROWBAR
#undef FLOODLIGHT_REPAIR_WELD
#undef FLOODLIGHT_REPAIR_CABLE
#undef FLOODLIGHT_REPAIR_SCREW

/obj/structure/machinery/colony_floodlight/alt
	icon_state = "alt_flood_s_off"

/obj/structure/machinery/colony_floodlight/alt/update_icon()
	if(damaged)
		icon_state = "alt_flood_s_dmg"
	else if(is_on)
		icon_state = "alt_flood_s_on"
	else
		icon_state = "alt_flood_s_off"

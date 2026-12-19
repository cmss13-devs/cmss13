/obj/vehicle/multitile/apc/command/movierecon/upp
	name = "ZSL-68 'Pilgrim' Armored Personnel Carrier"
	desc = "The ZSL-68 'Pilgrim' was developed jointly by Ukraine and China under the New Arms Cooperative initiative of 2165. This command variant carries a field surgical station and a remotely operated turret. Entrances on both sides and at the rear."
	icon = 'icons/obj/vehicles/uppapc.dmi'
	icon_state = "uppapc_base"
	pixel_x = -65
	pixel_y = -65

	camera_model = "ZSL-68"
	vehicle_faction = FACTION_UPP
	techpod_faction_requirement = FACTION_UPP
	minimap_flags = MINIMAP_FLAG_UPP
	vehicle_light_range = 7

	interior_map = /datum/map_template/interior/uppapc
	passengers_slots = 20
	revivable_dead_slots = 3
	entrances = list(
		"left" = list(2, 0),
		"right" = list(-2, 0),
		"rear center" = list(0, 2),
	)

	seats = list(VEHICLE_DRIVER = null)
	active_hp = list(VEHICLE_DRIVER = null)
	hardpoints_allowed = list(
		/obj/item/hardpoint/holder/tank_turret/upp,
		/obj/item/hardpoint/locomotion/apc_wheels/upp,
		/obj/item/hardpoint/support/flare_launcher/upp,
	)

	dmg_multipliers = list(
		"all" = 1,
		"acid" = 2.9,
		"slash" = 0.6,
		"bullet" = 0.6,
		"explosive" = 0.6,
		"blunt" = 0.6,
		"abstract" = 1,
	)
	explosive_resistance = 150
	wall_ram_damage = 150

/obj/vehicle/multitile/apc/command/movierecon/upp/load_hardpoints()
	add_hardpoint(new /obj/item/hardpoint/locomotion/apc_wheels/upp)
	var/obj/item/hardpoint/holder/tank_turret/upp/turret = new
	add_hardpoint(turret)
	turret.add_hardpoint(new /obj/item/hardpoint/primary/minigun/gshk)
	turret.add_hardpoint(new /obj/item/hardpoint/secondary/towlauncher/hj35)
	add_hardpoint(new /obj/item/hardpoint/support/flare_launcher/upp)

/obj/vehicle/multitile/apc/command/movierecon/upp/add_seated_verbs(mob/living/user, seat)
	..()
	to_chat(user, SPAN_NOTICE("You control both the vehicle and its weapons. Alt-click to turn the turret. Use Change Active Hardpoint to select a weapon, then click to fire."))

/obj/vehicle/multitile/apc/command/movierecon/upp/crew_mousedown(datum/source, atom/object, turf/location, control, params)
	SIGNAL_HANDLER
	var/list/modifiers = params2list(params)
	if(!modifiers[ALT_CLICK] || !modifiers[LEFT_CLICK] || modifiers[SHIFT_CLICK] || modifiers[CTRL_CLICK])
		return ..()

	if(source == seats[VEHICLE_DRIVER] && location?.z == z)
		INVOKE_ASYNC(src, PROC_REF(aim_turret), source, get_cardinal_dir(src, location))
	return COMSIG_MOB_CLICK_HANDLED

/obj/vehicle/multitile/apc/command/movierecon/upp/proc/aim_turret(mob/user, direction)
	var/obj/item/hardpoint/holder/tank_turret/turret = locate() in hardpoints
	if(!turret || !direction || direction == turret.dir)
		return

	turret.user_rotation(user, turning_angle(turret.dir, direction))
	update_icon()

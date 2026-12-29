
/// Dropship equipment, mainly weaponry but also utility implements
/obj/structure/dropship_equipment
	density = TRUE
	anchored = TRUE
	icon = 'icons/obj/structures/props/dropship/dropship_equipment.dmi'
	climbable = TRUE
	layer = ABOVE_OBJ_LAYER //so they always appear above attach points when installed
	var/shorthand

	/// Bitflags for the categories of attach point on which this equipment can be installed
	var/compatible_category_flags = NONE
	var/obj/effect/attach_point/ship_base //the ship base the equipment is currently installed on.
	var/uses_ammo = FALSE //whether it uses ammo
	var/obj/structure/ship_ammo/ammo_equipped //the ammo currently equipped.
	var/is_weapon = FALSE //whether the equipment is a weapon usable for dropship bombardment.
	var/obj/structure/machinery/computer/dropship_weapons/linked_console //the weapons console of the dropship we're installed on.
	var/is_interactable = FALSE //whether they get a button when shown on the shuttle console's equipment list.
	/// Whether this equipment fires missiles.
	var/is_missile = FALSE
	var/obj/docking_port/mobile/marine_dropship/linked_shuttle
	var/screen_mode = 0 //used by the dropship console code when this equipment is selected
	var/point_cost = 0 //how many points it costs to build this with the fabricator, set to 0 if unbuildable.
	/// Brief description of the equipment for the dropship fabricator
	var/fabricator_summary
	var/skill_required = SKILL_PILOT_TRAINED
	var/combat_equipment = TRUE
	var/detachable = TRUE
	var/faction_exclusive //if null all factions can print it
	/// Whether installed ammo can be replenished without first being unloaded.
	var/stackable_ammo = FALSE

/obj/structure/dropship_equipment/Destroy()
	QDEL_NULL(ammo_equipped)
	if(linked_shuttle)
		SEND_SIGNAL(linked_shuttle, COMSIG_DROPSHIP_REMOVE_EQUIPMENT, src)
		linked_shuttle = null
	if(ship_base)
		ship_base.installed_equipment = null
		ship_base.linked_bottom_point?.update_icon()
		ship_base = null
	if(linked_console)
		if(linked_console.selected_equipment && linked_console.selected_equipment == src)
			linked_console.selected_equipment = null
		linked_console = null
	. = ..()

/obj/structure/dropship_equipment/get_examine_text(mob/user)
	. = ..()
	if(stackable_ammo)
		. += SPAN_NOTICE("Can be reloaded without needing to replace the cartridge.")

/// Returns the equipment data shared by dropship console interfaces.
/obj/structure/dropship_equipment/proc/get_console_data(mob/user)
	var/list/data = list(
		"name" = name,
		"shorthand" = shorthand,
		"eqp_tag" = ref(src),
		"is_weapon" = is_weapon,
		"is_interactable" = is_interactable,
		"mount_point" = ship_base.attach_id,
		"is_missile" = is_missile,
		"ammo_name" = ammo_equipped?.name,
		"ammo" = ammo_equipped?.ammo_count,
		"max_ammo" = ammo_equipped?.max_ammo_count,
		"firemission_delay" = ammo_equipped?.fire_mission_delay,
		"burst" = ammo_equipped?.ammo_used_per_firing,
		"icon_state" = icon_state,
		"data" = ui_data(user),
	)
	return data

/obj/structure/dropship_equipment/weapon/get_console_data(mob/user)
	. = ..()
	.["last_fired"] = last_fired
	.["damaged"] = has_antiair_damage()
	.["firing_blocked"] = !can_fire()
	.["firing_delay"] = firing_delay

/obj/structure/dropship_equipment/medevac_system/get_console_data(mob/user)
	. = ..()
	.["medevac_cooldown"] = medevac_cooldown

/obj/structure/dropship_equipment/paradrop_system/get_console_data(mob/user)
	. = ..()
	.["system_cooldown"] = system_cooldown

/obj/structure/dropship_equipment/sentry_holder/get_console_data(mob/user)
	. = ..()
	.["deployment_cooldown"] = deployment_cooldown

/obj/structure/dropship_equipment/mg_holder/get_console_data(mob/user)
	. = ..()
	.["deployment_cooldown"] = deployment_cooldown

/obj/structure/dropship_equipment/electronics/spotlights/get_console_data(mob/user)
	. = ..()
	.["spotlights_cooldown"] = spotlights_cooldown

/obj/structure/dropship_equipment/fulton_system/get_console_data(mob/user)
	. = ..()
	.["fulton_cooldown"] = fulton_cooldown

/obj/structure/dropship_equipment/update_health(damage)
	health = min(initial(health), health-damage)
	if(health <= 0)
		visible_message(SPAN_DANGER("[src] is destroyed!"))
		qdel(src)

/obj/structure/dropship_equipment/attack_alien(mob/living/carbon/xenomorph/current_xenomorph)
	if(unslashable)
		return XENO_NO_DELAY_ACTION
	current_xenomorph.animation_attack_on(src)
	playsound(src, 'sound/effects/metalhit.ogg', 25, 1)
	current_xenomorph.visible_message(SPAN_DANGER("[current_xenomorph] slashes at [src]!"),
	SPAN_DANGER("You slash at [src]!"), null, 5, CHAT_TYPE_XENO_COMBAT)
	update_health(rand(current_xenomorph.melee_damage_lower, current_xenomorph.melee_damage_upper))
	return XENO_ATTACK_ACTION

/obj/structure/dropship_equipment/handle_tail_stab(mob/living/carbon/xenomorph/xeno, blunt_stab)
	if(unslashable || health <= 0)
		return TAILSTAB_COOLDOWN_NONE
	playsound(src, 'sound/effects/metalhit.ogg', 25, 1)
	update_health(xeno.melee_damage_upper)
	if(health <= 0)
		xeno.visible_message(SPAN_DANGER("[xeno] smashes [src] with its tail!"),
		SPAN_DANGER("We smash [src] with our tail!"), null, 5, CHAT_TYPE_XENO_COMBAT)
	else
		xeno.visible_message(SPAN_DANGER("[xeno] strikes [src] with its tail!"),
		SPAN_DANGER("We strike [src] with our tail!"), null, 5, CHAT_TYPE_XENO_COMBAT)
	xeno.tail_stab_animation(src, blunt_stab)
	return TAILSTAB_COOLDOWN_NORMAL

/obj/structure/dropship_equipment/attackby(obj/item/item, mob/user)
	if(istype(item, /obj/item/powerloader_clamp))
		if(check_pickup_blocked(user) & COMPONENT_PICKUP_CANCELED_ACID) //acided
			to_chat(user, SPAN_WARNING("[src] is covered in acid!"))
			balloon_alert(user, "its covered in acid!")
			return

		var/obj/item/powerloader_clamp/powerloader_clamp = item
		if(powerloader_clamp.loaded)
			if(!can_reload(user))
				return TRUE
			if(ammo_equipped)
				if(stackable_ammo && istype(powerloader_clamp.loaded, /obj/structure/ship_ammo) && ammo_equipped.type == powerloader_clamp.loaded.type && ammo_equipped.ammo_count < ammo_equipped.max_ammo_count)
					var/obj/structure/ship_ammo/powerloader_ammo = powerloader_clamp.loaded
					var/obj/structure/ship_ammo/loaded_ammo = ammo_equipped
					if(!do_after(user, 1 DECISECONDS * user.get_skill_duration_multiplier(SKILL_ENGINEER), INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
						to_chat(user, SPAN_WARNING("You stop topping off [src] with the ammo."))
						return TRUE
					if(!can_reload(user) || powerloader_clamp.loaded != powerloader_ammo || ammo_equipped != loaded_ammo || loaded_ammo.ammo_count >= loaded_ammo.max_ammo_count)
						return TRUE
					var/ammo_to_add = min(powerloader_ammo.ammo_count, loaded_ammo.max_ammo_count - loaded_ammo.ammo_count)
					loaded_ammo.ammo_count += ammo_to_add
					powerloader_ammo.ammo_count -= ammo_to_add
					playsound(src, 'sound/machines/hydraulics_1.ogg', 40, TRUE)
					if(powerloader_ammo.ammo_count <= 0)
						powerloader_clamp.loaded = null
						powerloader_clamp.update_icon()
						qdel(powerloader_ammo)
					else
						powerloader_ammo.update_icon()
						if(powerloader_ammo.ammo_name == "rocket")
							powerloader_clamp.update_icon("ds_rocket")
						else
							powerloader_clamp.update_icon("ds_ammo")
					to_chat(user, SPAN_NOTICE("You top off [src] with the ammo."))
					update_equipment()
					return TRUE
				to_chat(user, SPAN_WARNING("You need to unload \the [ammo_equipped] from \the [src] first!"))
				return TRUE
			if(uses_ammo)
				load_ammo(powerloader_clamp, user) //it handles on it's own whether the ammo fits
				return

		else
			if(uses_ammo && ammo_equipped)
				unload_ammo(powerloader_clamp, user)
			else
				if(detachable)
					grab_equipment(powerloader_clamp, user)
		return TRUE

	if(iswelder(item))
		try_repair(item, user, -50)

/obj/structure/dropship_equipment/proc/try_repair(obj/item/tool/weldingtool/welder, mob/user, amount)
	if(health == initial(health))
		to_chat(user, SPAN_WARNING("[src] is in working condition."))
		return FALSE
	if(!HAS_TRAIT(welder, TRAIT_TOOL_BLOWTORCH))
		to_chat(user, SPAN_WARNING("You need a stronger blowtorch!"))
		return FALSE
	if(user.action_busy)
		return FALSE
	if(!skillcheck(user, SKILL_CONSTRUCTION, SKILL_CONSTRUCTION_TRAINED))
		to_chat(user, SPAN_WARNING("You are not trained to fix [src]..."))
		return FALSE
	if(!(welder.remove_fuel(2, user)))
		return FALSE
	playsound(loc, 'sound/items/Welder.ogg', 25, 1)
	if(!do_after(user, 5 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, src))
		return FALSE
	update_health(amount)
	user.visible_message(SPAN_NOTICE("[user] repairs parts of [src]."),
	SPAN_NOTICE("You repair damaged parts of [src]."))

	return TRUE

/obj/structure/dropship_equipment/proc/can_reload(mob/user)
	return TRUE

/obj/structure/dropship_equipment/proc/load_ammo(obj/item/powerloader_clamp/powerloader_clamp, mob/living/user)
	if(!uses_ammo || ammo_equipped || !istype(powerloader_clamp.loaded, /obj/structure/ship_ammo))
		return
	if(detachable && !ship_base)
		to_chat(user, SPAN_WARNING("Install [src.name] onto the dropship first."))
		return
	var/obj/structure/ship_ammo/ship_ammo = powerloader_clamp.loaded
	if(ship_ammo.equipment_type != type)
		to_chat(user, SPAN_WARNING("[ship_ammo] doesn't fit in [src]."))
		return
	playsound(src, 'sound/machines/hydraulics_1.ogg', 40, 1)
	var/point_loc
	if(detachable)
		point_loc = ship_base.loc
	if(!do_after(user, 3 SECONDS * user.get_skill_duration_multiplier(SKILL_ENGINEER), INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		return
	if(detachable)
		if(!ship_base || ship_base.loc != point_loc)
			return
	if(can_reload(user) && !ammo_equipped && powerloader_clamp.loaded == ship_ammo && powerloader_clamp.linked_powerloader && powerloader_clamp.linked_powerloader.buckled_mob == user)
		ship_ammo.forceMove(src)
		powerloader_clamp.loaded = null
		playsound(src, 'sound/machines/hydraulics_2.ogg', 40, 1)
		powerloader_clamp.update_icon()
		to_chat(user, SPAN_NOTICE("You load [ship_ammo] into [src]."))
		ammo_equipped = ship_ammo
		update_equipment()

/obj/structure/dropship_equipment/proc/unload_ammo(obj/item/powerloader_clamp/powerloader_clamp, mob/living/user)
	playsound(src, 'sound/machines/hydraulics_2.ogg', 40, 1)
	var/point_loc = ship_base ? ship_base.loc : null
	if(!do_after(user, 3 SECONDS * user.get_skill_duration_multiplier(SKILL_ENGINEER), INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		return
	if(point_loc && ship_base?.loc != point_loc) // The dropship moved or the weapon expired during unloading.
		return
	if(!ammo_equipped || !powerloader_clamp.linked_powerloader || powerloader_clamp.linked_powerloader.buckled_mob != user)
		return
	if(!ammo_equipped.ammo_count)
		ammo_equipped.moveToNullspace()
		to_chat(user, SPAN_NOTICE("You discard the empty [ammo_equipped.name] in \the [src]."))
		qdel(ammo_equipped)
	else
		if(ammo_equipped.ammo_name == "rocket")
			powerloader_clamp.grab_object(user, ammo_equipped, "ds_rocket")
		else
			powerloader_clamp.grab_object(user, ammo_equipped, "ds_ammo")
	ammo_equipped = null
	update_icon()

/obj/structure/dropship_equipment/proc/grab_equipment(obj/item/powerloader_clamp/powerloader_clamp, mob/living/user)
	playsound(loc, 'sound/machines/hydraulics_2.ogg', 40, 1)
	var/duration_time = 10
	var/point_loc
	flags_atom &= ~NO_ZFALL
	if(ship_base)
		duration_time = 70 //uninstalling equipment takes more time
		point_loc = ship_base.loc
	if(user.action_busy)
		return
	if(!do_after(user, duration_time * user.get_skill_duration_multiplier(SKILL_ENGINEER), INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, target_flags = INTERRUPT_DIFF_LOC, target = src))
		return
	if(point_loc && ship_base && ship_base.loc != point_loc) //dropship flew away
		return
	if(!powerloader_clamp.linked_powerloader || powerloader_clamp.loaded || powerloader_clamp.linked_powerloader.buckled_mob != user)
		return
	powerloader_clamp.grab_object(user, src, "ds_gear", 'sound/machines/hydraulics_1.ogg')
	if(ship_base)
		ship_base.installed_equipment = null
		ship_base.linked_bottom_point?.update_icon()
		if(linked_shuttle)
			on_removed_from_shuttle()
			SEND_SIGNAL(linked_shuttle, COMSIG_DROPSHIP_REMOVE_EQUIPMENT, src)
			linked_shuttle = null
			if(linked_console && linked_console.selected_equipment == src)
				linked_console.selected_equipment = null
		if(ship_base.category_flag == DROPSHIP_CATEGORY_CREW_WEAPON)
			pixel_x = initial(pixel_x)
			pixel_y = initial(pixel_y)
		ship_base = null
	update_equipment()

/obj/structure/dropship_equipment/update_icon()
	return

/// Damage overlay shown on the linked hardpoint one deck below.
/obj/structure/dropship_equipment/proc/get_damage_overlay()
	return null

/obj/structure/dropship_equipment/proc/update_equipment()
	return

//things to do when the shuttle this equipment is attached to is about to launch.
/obj/structure/dropship_equipment/proc/on_launch()
	return

//things to do when the shuttle this equipment is attached to land.
/obj/structure/dropship_equipment/proc/on_arrival()
	return

/obj/structure/dropship_equipment/proc/on_removed_from_shuttle()
	return

/obj/structure/dropship_equipment/proc/equipment_interact(mob/user)
	if(is_interactable)
		if(linked_console.selected_equipment)
			return
		linked_console.selected_equipment = src
		to_chat(user, SPAN_NOTICE("You select [src]."))



/// Turret holder for dropship automated sentries
/obj/structure/dropship_equipment/sentry_holder
	compatible_category_flags = DROPSHIP_CATEGORY_WEAPON|DROPSHIP_CATEGORY_CREW_WEAPON
	name = "\improper A/A-32-P Sentry Defense System"
	fabricator_summary = "Deploys an automated turret to defend the dropship on the ground."
	desc = "A box that deploys a sentry turret. Fits on both the external weapon and crew compartment attach points of dropships. You need a powerloader to lift it."
	density = FALSE
	icon_state = "sentry_system"
	is_interactable = TRUE
	point_cost = 200
	shorthand = "Sentry"
	var/deployment_cooldown
	var/obj/structure/machinery/defenses/sentry/premade/dropship/deployed_turret
	combat_equipment = FALSE
	var/auto_deploy = FALSE // allows dropship turrets to be auto deployed, a toggle

/obj/structure/dropship_equipment/sentry_holder/Initialize()
	. = ..()

	if(!deployed_turret)
		deployed_turret = new(src)
		deployed_turret.deployment_system = src
	deployed_turret.flags_atom |= NO_ZFALL
	health = deployed_turret.health

/obj/structure/dropship_equipment/sentry_holder/update_health(damage, pass_forward = FALSE)
	pass_forward = !pass_forward
	if(pass_forward)
		deployed_turret.update_health(damage, pass_forward)
	health = min(initial(deployed_turret.health), health-damage)
	if(health <= 0)
		visible_message(SPAN_DANGER("[src] is destroyed!"))
		qdel(src)

/obj/structure/dropship_equipment/sentry_holder/try_repair(obj/item/tool/weldingtool/welder, mob/user, amount)
	. = ..()
	if(.)
		deployed_turret.update_health(amount)

/obj/structure/dropship_equipment/sentry_holder/get_examine_text(mob/user)
	. = ..()
	if(!deployed_turret)
		. += "Its turret is missing."

/obj/structure/dropship_equipment/sentry_holder/ui_data(mob/user)
	var/obj/structure/machinery/defenses/defense = deployed_turret
	. = list()
	var/is_deployed = deployed_turret.loc != src
	.["name"] = defense.name
	.["area"] = get_area(defense)
	.["active"] = defense.turned_on
	.["nickname"] = defense.nickname
	.["camera_available"] = defense.has_camera && is_deployed
	.["selection_state"] = list()
	.["kills"] = defense.kills
	.["iff_status"] = defense.faction_group
	.["health"] = defense.health
	.["health_max"] = defense.health_max
	.["deployed"] = is_deployed
	.["auto_deploy"] = auto_deploy

	if(istype(defense, /obj/structure/machinery/defenses/sentry))
		var/obj/structure/machinery/defenses/sentry/sentrygun = defense
		.["rounds"] = sentrygun.ammo.current_rounds
		.["max_rounds"] = sentrygun.ammo.max_rounds
		.["engaged"] = length(sentrygun.targets)

/obj/structure/dropship_equipment/sentry_holder/on_launch()
	if(ship_base && ship_base.base_category == DROPSHIP_WEAPON) //only external sentries are automatically undeployed
		undeploy_sentry()

/obj/structure/dropship_equipment/sentry_holder/on_arrival()
	if(ship_base && auto_deploy && ship_base.base_category == DROPSHIP_WEAPON) //only external sentries are automatically deployed
		deploy_sentry()

/obj/structure/dropship_equipment/sentry_holder/equipment_interact(mob/user)
	if(deployed_turret)
		if(deployment_cooldown > world.time)
			to_chat(user, SPAN_WARNING("[src] is busy."))
			return //prevents spamming deployment/undeployment
		if(deployed_turret.loc == src) //not deployed
			if(is_reserved_level(z) && ship_base.base_category == DROPSHIP_WEAPON)
				to_chat(user, SPAN_WARNING("[src] can't deploy mid-flight."))
			else
				to_chat(user, SPAN_NOTICE("You deploy [src]."))
				deploy_sentry()
		else
			to_chat(user, SPAN_NOTICE("You retract [src]."))
			undeploy_sentry()
	else
		to_chat(user, SPAN_WARNING("[src] is unresponsive."))

/obj/structure/dropship_equipment/sentry_holder/update_equipment()
	if(ship_base)
		setDir(ship_base.dir)
		icon_state = "sentry_system_installed"
		if(deployed_turret)
			deployed_turret.setDir(dir)
			if(ship_base.base_category == DROPSHIP_WEAPON)
				switch(dir)
					if(SOUTH)
						deployed_turret.pixel_x = 0
						deployed_turret.pixel_y = 8
					if(NORTH)
						deployed_turret.pixel_x = 0
						deployed_turret.pixel_y = -8
					if(EAST)
						deployed_turret.pixel_x = -8
						deployed_turret.pixel_y = 0
					if(WEST)
						deployed_turret.pixel_x = 8
						deployed_turret.pixel_y = 0
	else
		setDir(initial(dir))
		if(deployed_turret)
			icon_state = "sentry_system"
			deployed_turret.pixel_y = 0
			deployed_turret.pixel_x = 0
			deployed_turret.forceMove(src)
			deployed_turret.setDir(dir)
			deployed_turret.turned_on = 0
		else
			icon_state = "sentry_system_destroyed"

/obj/structure/dropship_equipment/sentry_holder/proc/deploy_sentry()
	if(!deployed_turret)
		return

	playsound(loc, 'sound/machines/hydraulics_1.ogg', 40, 1)
	deployment_cooldown = world.time + 50
	deployed_turret.turned_on = TRUE

	if(ship_base.base_category == DROPSHIP_WEAPON)
		if(ship_base.linked_bottom_point)
			deployed_turret.forceMove(get_step(SSmapping.get_turf_below(loc), dir))
			deployed_turret.setDir(dir)
			deployed_turret.pixel_x = 0
			deployed_turret.pixel_y = 0
		else
			deployed_turret.forceMove(get_step(src, dir))
	else
		deployed_turret.forceMove(src.loc)
		deployed_turret.pixel_x = ship_base.pixel_x
		deployed_turret.pixel_y = ship_base.pixel_y

	icon_state = "sentry_system_deployed"

	for(var/mob/M in deployed_turret.loc)
		if(deployed_turret.loc == src.loc)
			step(M, deployed_turret.dir)
		else
			step(M, get_dir(src,deployed_turret))

	deployed_turret.start_processing()
	deployed_turret.set_range()

	deployed_turret.linked_cam = new(deployed_turret.loc, "[capitalize_first_letters(ship_base.name)] [capitalize_first_letters(name)]")
	if (linked_shuttle.id == DROPSHIP_ALAMO)
		deployed_turret.linked_cam.network = list(CAMERA_NET_ALAMO)
	else if (linked_shuttle.id == DROPSHIP_OMAHA)
		deployed_turret.linked_cam.network = list(CAMERA_NET_OMAHA)
	else if (linked_shuttle.id == DROPSHIP_MIDWAY)
		deployed_turret.linked_cam.network = list(CAMERA_NET_MIDWAY)
	else if (linked_shuttle.id == DROPSHIP_NORMANDY)
		deployed_turret.linked_cam.network = list(CAMERA_NET_NORMANDY)
	else if (linked_shuttle.id == DROPSHIP_SAIPAN)
		deployed_turret.linked_cam.network = list(CAMERA_NET_SAIPAN)
	else if (linked_shuttle.id == DROPSHIP_MORANA)
		deployed_turret.linked_cam.network = list(CAMERA_NET_MORANA)
	else if (linked_shuttle.id == DROPSHIP_DEVANA)
		deployed_turret.linked_cam.network = list(CAMERA_NET_DEVANA)



/obj/structure/dropship_equipment/sentry_holder/proc/undeploy_sentry()
	if(!deployed_turret)
		return

	playsound(loc, 'sound/machines/hydraulics_2.ogg', 40, 1)
	deployment_cooldown = world.time + 50
	deployed_turret.forceMove(src)
	deployed_turret.turned_on = FALSE
	deployed_turret.stop_processing()
	deployed_turret.unset_range()
	icon_state = "sentry_system_installed"
	QDEL_NULL(deployed_turret.linked_cam)

/obj/structure/dropship_equipment/sentry_holder/Destroy()
	if(deployed_turret)
		deployed_turret.deployment_system = null
		QDEL_NULL(deployed_turret)
	. = ..()


/// Holder for the dropship mannable machinegun system
/obj/structure/dropship_equipment/mg_holder
	name = "\improper MTU-4B Door Gunner Hardpoint System"
	fabricator_summary = "Deploys a crew operated M56D heavy machine gun."
	desc = "A box that deploys a crew-served scoped M56D heavy machine gun. Fits on both the external weapon and crew compartment attach points of dropships. You need a powerloader to lift it."
	density = FALSE
	compatible_category_flags = DROPSHIP_CATEGORY_WEAPON|DROPSHIP_CATEGORY_CREW_WEAPON
	icon_state = "mg_system"
	point_cost = 50
	shorthand = "MG"
	var/deployment_cooldown
	var/obj/structure/machinery/m56d_hmg/mg_turret/dropship/deployed_mg
	combat_equipment = FALSE
	var/auto_deploy = FALSE

/obj/structure/dropship_equipment/mg_holder/Initialize()
	. = ..()
	if(!deployed_mg)
		deployed_mg = new(src)
		deployed_mg.deployment_system = src
	deployed_mg.flags_atom |= NO_ZFALL
	health = deployed_mg.health

/obj/structure/dropship_equipment/mg_holder/update_health(damage, pass_forward = FALSE)
	pass_forward = !pass_forward
	if(pass_forward)
		deployed_mg.update_health(damage, pass_forward)
	health = min(initial(deployed_mg.health), health-damage)
	if(health <= 0)
		visible_message(SPAN_DANGER("[src] is destroyed!"))
		qdel(src)

/obj/structure/dropship_equipment/mg_holder/try_repair(obj/item/tool/weldingtool/welder, mob/user, amount)
	. = ..()
	if(.)
		deployed_mg.update_health(amount)

/obj/structure/dropship_equipment/mg_holder/Destroy()
	QDEL_NULL(deployed_mg)
	. = ..()

/obj/structure/dropship_equipment/mg_holder/ui_data(mob/user)
	. = list()
	var/is_deployed = deployed_mg.loc != src
	.["name"] = name
	.["selection_state"] = list()
	.["health"] = health
	.["health_max"] = initial(health)
	.["rounds"] = deployed_mg.rounds
	.["max_rounds"] = deployed_mg.rounds_max
	.["deployed"] = is_deployed
	.["auto_deploy"] = auto_deploy

/obj/structure/dropship_equipment/mg_holder/get_examine_text(mob/user)
	. = ..()
	if(!deployed_mg)
		. += "Its machine gun is missing."

/obj/structure/dropship_equipment/mg_holder/on_launch()
	if(ship_base && ship_base.base_category == DROPSHIP_WEAPON) //only external mgs are automatically undeployed
		undeploy_mg()

/obj/structure/dropship_equipment/mg_holder/on_arrival()
	if(ship_base && auto_deploy && ship_base.base_category == DROPSHIP_WEAPON) //only external mgs are automatically deployed
		deploy_mg(null)

/obj/structure/dropship_equipment/mg_holder/attack_hand(user as mob)
	if(ship_base)
		if(deployed_mg)
			if(deployment_cooldown > world.time)
				to_chat(user, SPAN_WARNING("[src] is not ready."))
				return //prevents spamming deployment/undeployment
			if(deployed_mg.loc == src) //not deployed
				if(is_reserved_level(z) && ship_base.base_category == DROPSHIP_WEAPON)
					to_chat(user, SPAN_WARNING("[src] can't be deployed mid-flight."))
				else
					to_chat(user, SPAN_NOTICE("You pull out [deployed_mg]."))
					deploy_mg(user)
			else
				to_chat(user, SPAN_NOTICE("You stow [deployed_mg]."))
				undeploy_mg()
		else
			to_chat(user, SPAN_WARNING("[src] is empty."))
		return

	..()

/obj/structure/dropship_equipment/mg_holder/equipment_interact(mob/user)
	attack_hand(user)

/obj/structure/dropship_equipment/mg_holder/update_equipment()
	if(ship_base)
		setDir(ship_base.dir)
		icon_state = "mg_system_installed"
		if(deployed_mg)
			deployed_mg.setDir(dir)
			if(ship_base.base_category == DROPSHIP_WEAPON)
				switch(dir)
					if(NORTH)
						var/step_contents = get_step(src, EAST).contents
						if(locate(/obj/structure) in step_contents)
							deployed_mg.pixel_x = 5
						else
							deployed_mg.pixel_x = -5
					if(EAST)
						deployed_mg.pixel_y = 9
					if(WEST)
						deployed_mg.pixel_y = 9
	else
		setDir(initial(dir))
		if(deployed_mg)
			icon_state = "mg_system"
			deployed_mg.pixel_y = 0
			deployed_mg.pixel_x = 0
			deployed_mg.forceMove(src)
			deployed_mg.setDir(dir)
		else
			icon_state = "sentry_system_destroyed"

/obj/structure/dropship_equipment/mg_holder/proc/deploy_mg(mob/user)
	if(deployed_mg)
		playsound(loc, 'sound/machines/hydraulics_1.ogg', 40, 1)
		deployment_cooldown = world.time + 20
		if(ship_base.base_category == DROPSHIP_WEAPON)
			if(ship_base.linked_bottom_point)
				deployed_mg.forceMove(get_step(SSmapping.get_turf_below(loc), dir))
				deployed_mg.setDir(dir)
				deployed_mg.pixel_x = 0
				deployed_mg.pixel_y = 0
			else
				switch(dir)
					if(NORTH)
						var/step_contents = get_step(src, EAST).contents
						if(locate(/obj/structure) in step_contents)
							deployed_mg.forceMove(get_step(src, WEST))
						else
							deployed_mg.forceMove(get_step(src, EAST))
					if(EAST)
						deployed_mg.forceMove(get_step(src, SOUTH))
					if(WEST)
						deployed_mg.forceMove(get_step(src, SOUTH))
		else
			deployed_mg.forceMove(src.loc)
			deployed_mg.pixel_x = ship_base.pixel_x
			deployed_mg.pixel_y = ship_base.pixel_y
		icon_state = "mg_system_deployed"

		for(var/mob/M in deployed_mg.loc)
			if(M == user || deployed_mg.loc == src.loc)
				step( M, turn(deployed_mg.dir,180) )
			else
				step( M, get_dir(src,deployed_mg) )

/obj/structure/dropship_equipment/mg_holder/proc/undeploy_mg()
	if(deployed_mg)
		if(deployed_mg.operator)
			deployed_mg.operator.unset_interaction()
		playsound(loc, 'sound/machines/hydraulics_2.ogg', 40, 1)
		deployment_cooldown = world.time + 10
		deployed_mg.forceMove(src)
		icon_state = "mg_system_installed"


//================= FUEL EQUIPMENT =================//

/obj/structure/dropship_equipment/fuel
	icon = 'icons/obj/structures/props/dropship/dropship_equipment64.dmi'
	compatible_category_flags = DROPSHIP_CATEGORY_FUEL


/obj/structure/dropship_equipment/fuel/update_equipment()
	if(ship_base)
		pixel_x = ship_base.pixel_x
		pixel_y = ship_base.pixel_y
		if(ship_base.round_slot)
			icon = 'icons/obj/structures/props/dropship/dropship_equipment.dmi'
			icon_state = "[initial(icon_state)]_mohawk"
		else
			icon_state = "[initial(icon_state)]_installed"
	else
		pixel_x = initial(pixel_x)
		pixel_y = initial(pixel_y)
		bound_width = initial(bound_width)
		bound_height = initial(bound_height)
		icon_state = initial(icon_state)
		icon = initial(icon)


/obj/structure/dropship_equipment/fuel/fuel_enhancer
	name = "\improper fuel enhancer"
	fabricator_summary = "Shortens dropship travel time and increases flyby time. Stacks with itself."
	desc = "A fuel enhancement system for dropships. It improves the thrust produced by the fuel combustion for faster travels. Fits inside the engine attach points. Stacks with itself. You need a powerloader to lift it."
	icon_state = "fuel_enhancer"
	point_cost = 800

/obj/structure/dropship_equipment/fuel/cooling_system
	name = "\improper cooling system"
	fabricator_summary = "Shortens the wait between dropship launches. Stacks with itself."
	desc = "A cooling system for dropships. It produces additional cooling reducing delays between launch. Fits inside the engine attach points. Stackswith itself. You need a powerloader to lift it."
	icon_state = "cooling_system"
	point_cost = 800


//================= ELECTRONICS =================//

/obj/structure/dropship_equipment/electronics
	compatible_category_flags = DROPSHIP_CATEGORY_ELECTRONICS

/obj/structure/dropship_equipment/electronics/chaff_launcher
	name = "\improper AN/ALE-203 Chaff Launcher"
	icon_state = "chaff_launcher"
	point_cost = 0


/obj/structure/dropship_equipment/electronics/spotlights
	name = "\improper AN/LEN-15 Spotlight"
	fabricator_summary = "Lights up an area on the ground."
	shorthand = "Spotlight"
	icon_state = "spotlights"
	desc = "A set of high-powered spotlights to illuminate large areas. Fits on electronics attach points of dropships. Moving this will require a powerloader."
	is_interactable = TRUE
	point_cost = 50
	var/spotlights_cooldown
	var/brightness = 14

/obj/structure/dropship_equipment/electronics/spotlights/equipment_interact(mob/user)
	if(spotlights_cooldown > world.time)
		to_chat(user, SPAN_WARNING("[src] is busy."))
		return //prevents spamming deployment/undeployment
	if(!light_on)
		set_light(brightness)
		icon_state = "spotlights_on"
		to_chat(user, SPAN_NOTICE("You turn on [src]."))
	else
		set_light(0)
		icon_state = "spotlights_off"
		to_chat(user, SPAN_NOTICE("You turn off [src]."))
	spotlights_cooldown = world.time + 50

/obj/structure/dropship_equipment/electronics/spotlights/update_equipment()
	..()
	if(ship_base)
		if(!light_on)
			icon_state = "spotlights_off"
		else
			icon_state = "spotlights_on"
	else
		icon_state = "spotlights"
		if(light_on)
			set_light(0)

/obj/structure/dropship_equipment/electronics/spotlights/ui_data(mob/user)
	. = list()
	var/is_deployed = light_on
	.["name"] = name
	.["health"] = health
	.["health_max"] = initial(health)
	.["deployed"] = is_deployed



/obj/structure/dropship_equipment/electronics/flare_launcher
	name = "\improper AN/ALE-557 Flare Launcher"
	icon_state = "flare_launcher"
	point_cost = 0

/obj/structure/dropship_equipment/electronics/targeting_system
	name = "\improper AN/AAQ-178 Weapon Targeting System"
	fabricator_summary = "Improves weapon accuracy and reduces direct fire travel time while enabled. Does not stack with itself."
	shorthand = "Targeting"
	icon_state = "targeting_system"
	desc = "A targeting system for dropships. It improves firing accuracy on laser targets. Fits on electronics attach points. Does not stack with itself. You need a powerloader to lift this."
	point_cost = 800
	is_interactable = TRUE
	var/system_enabled = FALSE

/obj/structure/dropship_equipment/electronics/targeting_system/equipment_interact(mob/user)
	if(!ship_base)
		to_chat(user, SPAN_WARNING("[src] must be installed before it can be operated."))
		return

	system_enabled = !system_enabled
	if(system_enabled)
		to_chat(user, SPAN_NOTICE("You activate [src]."))
		icon_state = "targeting_system_on"
	else
		to_chat(user, SPAN_NOTICE("You deactivate [src]."))
		icon_state = "targeting_system_installed"

/obj/structure/dropship_equipment/electronics/targeting_system/update_equipment()
	if(ship_base)
		system_enabled = TRUE
		icon_state = "targeting_system_on"
	else
		system_enabled = FALSE
		icon_state = initial(icon_state)

/obj/structure/dropship_equipment/electronics/targeting_system/ui_data(mob/user)
	. = list()
	.["name"] = name
	.["enabled"] = system_enabled

/obj/structure/dropship_equipment/electronics/landing_zone_detector
	name = "\improper AN/AVD-60 LZ detector"
	fabricator_summary = "Adds a camera view of the landing zone during flight."
	shorthand = "LZ Detector"
	desc = "An electronic device linked to the dropship's camera system that lets you observe your landing zone mid-flight."
	icon_state = "lz_detector"
	point_cost = 50
	var/obj/structure/machinery/computer/cameras/dropship/linked_cam_console

/obj/structure/dropship_equipment/electronics/landing_zone_detector/proc/connect_cameras() //searches for dropship_camera_console and connects with it
	if(linked_cam_console)
		return
	var/obj/structure/machinery/computer/cameras/dropship/dropship_camera_console = locate() in range(5, loc)
	linked_cam_console = dropship_camera_console
	linked_cam_console.network.Add(CAMERA_NET_LANDING_ZONES)

/obj/structure/dropship_equipment/electronics/landing_zone_detector/proc/disconnect_cameras() //clears up vars and updates users
	if(!linked_cam_console)
		return
	linked_cam_console.network.Remove(CAMERA_NET_LANDING_ZONES)
	for(var/datum/weakref/ref as anything in linked_cam_console.concurrent_users)
		var/mob/user = ref.resolve()
		if(user)
			linked_cam_console.update_static_data(user)
	linked_cam_console = null

/obj/structure/dropship_equipment/electronics/landing_zone_detector/update_equipment()
	if(ship_base)
		connect_cameras()
		icon_state = "[initial(icon_state)]_installed"
	else
		disconnect_cameras()
		icon_state = initial(icon_state)

/obj/structure/dropship_equipment/electronics/landing_zone_detector/Destroy()
	disconnect_cameras()
	return ..()

/////////////////////////////////// COMPUTERS //////////////////////////////////////

/obj/structure/dropship_equipment/adv_comp
	name = "advanced computer"
	compatible_category_flags = DROPSHIP_CATEGORY_COMPUTER
	point_cost = 0

/obj/structure/dropship_equipment/adv_comp/update_equipment()
	if(ship_base)
		icon_state = "[initial(icon_state)]_installed"
	else
		icon_state = initial(icon_state)


/obj/structure/dropship_equipment/adv_comp/docking
	name = "\improper AN/AKW-222 Docking Computer"
	icon_state = "docking_comp"
	point_cost = 0


/obj/structure/dropship_equipment/adv_comp/motion
	name = "\improper APQ-1178 Radar"
	fabricator_summary = "Highlights moving contacts through roof obstructions on the weapon camera."
	shorthand = "Motion Radar"
	desc = "An advanced radar computer capable of detecting movement behind obstructed material. 15,000 MHz pulse waves transmit live information to the weapon camera's tactical target identification feed, rhymthically outlining moving targets. Fits only on dropship computer attach points. A powerloader is required to move it."
	icon_state = "sensor_comp"
	point_cost = 800
	/// Time between radar pings
	var/pulse_interval = 2 SECONDS
	/// Duration of a fading ping
	var/reveal_duration = 1 SECONDS


/obj/structure/dropship_equipment/adv_comp/offensive
	name = "\improper AN/ALQ-2005O Offensive System"
	fabricator_summary = "Unlocks direct fire with compatible weapons during transport flights."
	shorthand = "Offensive Computer"
	desc = "An advanced fire control computer that permits the use of additional weaponry during suborbital bombardment while in a transport flight. Fits only on dropship computer attach points. A powerloader is required to move it."
	icon_state = "offensive_comp"
	point_cost = 800


/obj/structure/dropship_equipment/adv_comp/meson
	name = "\improper EDS-1361 Radar"
	fabricator_summary = "Shows terrain behind roof obstructions on the weapon camera."
	shorthand = "Meson Radar"
	desc = "An advanced emission detection computer capable of mapping terrain behind obscured material. Electromagnetic emitters are detected and used to feed terrain data to the weapon camera. Fits only on dropship computer attach points. A powerloader is required to move it."
	icon_state = "meson_comp"
	point_cost = 800


/obj/structure/dropship_equipment/adv_comp/avionic
	name = "AN/ALQ-1630 Avionics System"
	fabricator_summary = "Enables firemissions during transport flights when enough flight time remains. Transport weapon restrictions still apply."
	shorthand = "Avionics Computer"
	desc = "An advanced fire control computer that permits the use of firemission maneuvers during standard transport flight, provided enough flight time remains to complete the run. Transport weapon restrictions still apply. Fits only on dropship computer attach points. A powerloader is required to move it."
	icon_state = "docking_comp"
	point_cost = 800


/// CAS Dropship weaponry, used for aerial bombardment
/obj/structure/dropship_equipment/weapon
	name = "abstract weapon"
	icon = 'icons/obj/structures/props/dropship/dropship_equipment64.dmi'
	compatible_category_flags = DROPSHIP_CATEGORY_WEAPON
	bound_width = 32
	bound_height = 64
	uses_ammo = TRUE
	is_weapon = TRUE
	screen_mode = 1
	is_interactable = TRUE
	skill_required = SKILL_PILOT_EXPERT
	/// Time last fired, for weapon firing cooldown
	var/last_fired
	var/firing_sound
	/// Delay between firing, in deciseconds
	var/firing_delay = 20
	/// True if this weapon can only be fired in Fire Missions (not Direct)
	var/fire_mission_only = TRUE
	var/gunnery_only = FALSE
	/// Only these weapons may fire in transport firemissions
	var/transport_firemission_allowed = FALSE
	/// Unlocks transport direct fire for a flyby only weapon
	var/transport_fire_required_equipment = null

/// Whether this weapon can be direct fired outside a flyby.
/obj/structure/dropship_equipment/weapon/proc/can_fire_during_transport()
	if(!fire_mission_only)
		return TRUE
	if(!transport_fire_required_equipment || !linked_shuttle)
		return FALSE
	return !!(locate(transport_fire_required_equipment) in linked_shuttle.equipments)

/obj/structure/dropship_equipment/weapon/update_equipment()
	if(ship_base)
		setDir(ship_base.dir)
		bound_width = 32
		bound_height = 32
	else
		setDir(initial(dir))
		bound_width = initial(bound_width)
		bound_height = initial(bound_height)
	update_icon()

/obj/structure/dropship_equipment/weapon/equipment_interact(mob/user)
	if(is_interactable)
		if(linked_console.selected_equipment == src)
			linked_console.selected_equipment = null
		else
			linked_console.selected_equipment = src

/obj/structure/dropship_equipment/weapon/get_examine_text(mob/user)
	. = ..()
	var/datum/dropship_antiair_damage/next = get_next_repair()
	if(next)
		var/list/warnings = list("[src] has [length(antiair_damage)] damaged section(s). Next repair: [next.name].")
		if(!can_reload())
			warnings += "It cannot be reloaded."
		if(!can_fire())
			warnings += "It cannot fire."
		var/deadline = get_earliest_damage_deadline()
		if(!isnull(deadline))
			warnings += "It will be destroyed unless repaired."
		. += SPAN_DANGER(jointext(warnings, " "))
	if(fire_mission_only && transport_fire_required_equipment)
		var/obj/structure/dropship_equipment/required_equipment = transport_fire_required_equipment
		. += SPAN_NOTICE("Can be direct fired during <b>transport</b> runs with an installed <b>[initial(required_equipment.name)]</b>.")
	if(ammo_equipped)
		. += SPAN_NOTICE(ammo_equipped.show_loaded_desc())
	else
		. += "It's empty."



/obj/structure/dropship_equipment/weapon/proc/deplete_ammo()
	if(ammo_equipped)
		ammo_equipped.ammo_count = max(ammo_equipped.ammo_count-ammo_equipped.ammo_used_per_firing, 0)
	update_icon()

/obj/structure/dropship_equipment/weapon/proc/can_direct_fire(mob/user)
	if(!skillcheck(user, SKILL_PILOT, skill_required))
		to_chat(user, SPAN_WARNING("You don't have the training to fire this weapon!"))
		return FALSE
	if(ishuman(user))
		if(HAS_TRAIT_FROM(user, TRAIT_HUMAN_DISABLE_GUNS, TRAIT_SOURCE_SPECIES))
			to_chat(user, SPAN_WARNING("Your programming prevents you from operating dropship weaponry!"))
			return FALSE
		if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/ceasefire))
			to_chat(user, SPAN_WARNING("You will not break the ceasefire by doing that!"))
			return FALSE
	if(linked_shuttle?.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("Dropship can only fire while in flight."))
		return FALSE
	if(!linked_shuttle.in_flyby && !can_fire_during_transport())
		to_chat(user, SPAN_WARNING("[src] requires a Fire Mission flight type to be fired."))
		return FALSE
	if(!ammo_equipped || ammo_equipped.ammo_count <= 0)
		to_chat(user, SPAN_WARNING("[src] has no ammo."))
		return FALSE
	if(last_fired > world.time - firing_delay)
		to_chat(user, SPAN_WARNING("[src] just fired, wait for it to cool down."))
		return FALSE
	return can_fire(user)

/obj/structure/dropship_equipment/weapon/proc/can_direct_fire_at(turf/target, mob/user)
	var/area/target_area = get_area(target)
	if(!target_area || !is_ground_level(target.z) || !ammo_equipped.can_penetrate_ceiling(target_area.ceiling))
		to_chat(user, SPAN_WARNING("INVALID TARGET: target must be visible from high altitude."))
		return FALSE
	if(protected_by_pylon(TURF_PROTECTION_CAS, target))
		to_chat(user, SPAN_WARNING("INVALID TARGET: biological-pattern interference with signal."))
		return FALSE
	if(target.blocks_direct_fire())
		to_chat(user, SPAN_WARNING("INVALID TARGET: interference obscures the signal."))
		return FALSE
	return ammo_equipped.can_fire_at(target, user)

/// Both the selected signal and the offset aim point must be valid for this round.
/obj/structure/dropship_equipment/weapon/proc/direct_fire_target(turf/target, mob/user)
	if(!target || !can_direct_fire_at(target, user))
		return null
	if(!linked_console || (!linked_console.direct_x_offset_value && !linked_console.direct_y_offset_value))
		return target
	if(!linked_console.valid_direct_fire_offsets(linked_console.direct_x_offset_value, linked_console.direct_y_offset_value))
		to_chat(user, SPAN_WARNING("INVALID TARGET: aim point outside the firing envelope."))
		return null
	var/turf/aim = locate(target.x + linked_console.direct_x_offset_value, target.y + linked_console.direct_y_offset_value, target.z)
	if(!aim)
		to_chat(user, SPAN_WARNING("INVALID TARGET: aim point out of bounds."))
		return null
	if(!can_direct_fire_at(aim, user))
		return null
	return aim

/obj/structure/dropship_equipment/weapon/proc/open_fire(atom/selected_target, mob/user = usr, datum/component/camera_manager/impact_camera)
	if(!can_direct_fire(user))
		return FALSE
	var/turf/target_turf = direct_fire_target(get_turf(selected_target), user)
	if(!target_turf)
		return FALSE
	fire_direct_shot(selected_target, target_turf, user, impact_camera)
	return TRUE

/obj/structure/dropship_equipment/weapon/proc/fire_direct_shot(atom/selected_target, turf/target_turf, mob/user, datum/component/camera_manager/impact_camera)
	set waitfor = FALSE

	if(firing_sound)
		playsound(loc, firing_sound, 70, 1)
	var/obj/structure/ship_ammo/SA = ammo_equipped //necessary because we nullify ammo_equipped when firing big rockets
	var/ammo_max_inaccuracy = SA.max_inaccuracy
	var/ammo_accuracy_range = SA.accuracy_range
	var/ammo_travelling_time = SA.travelling_time //how long the rockets/bullets take to reach the ground target.
	var/ammo_warn_sound = SA.warning_sound
	var/ammo_warn_sound_volume = SA.warning_sound_volume
	deplete_ammo()
	last_fired = world.time

	if(targeting_system_enabled())
		ammo_accuracy_range = max(ammo_accuracy_range-2, 0) //targeting system increase accuracy and reduce travelling time.
		ammo_max_inaccuracy = max(ammo_max_inaccuracy -3, 1)
		ammo_travelling_time = max(ammo_travelling_time - 20, 10)

	var/list/possible_turfs = RANGE_TURFS(ammo_accuracy_range, target_turf)
	var/turf/impact = pick(possible_turfs)
	var/obj/effect/overlay/temp/dropship_reticle/direct/impact_overlay = null
	if(impact)
		impact_overlay = new /obj/effect/overlay/temp/dropship_reticle/direct(impact)
		impact_camera?.show_impact_reticle(impact_overlay)
		if(GLOB.huds[MOB_HUD_DROPSHIP])
			for(var/mob/pilot as anything in GLOB.huds[MOB_HUD_DROPSHIP].hudusers)
				if(pilot)
					impact_overlay.update_visibility_for_mob(pilot)

	msg_admin_niche("[key_name(user)] is direct-firing [SA] onto [selected_target] at ([target_turf.x],[target_turf.y],[target_turf.z]) [ADMIN_JMP(target_turf)]")
	if(SA.laser_guided && istype(selected_target, /obj/effect/overlay/temp/laser_target/tactical))
		var/obj/effect/overlay/temp/laser_target/tactical/mark = selected_target
		if(mark.marked_target)
			guide_missile(mark, SA, user, ammo_travelling_time, ammo_max_inaccuracy, impact, impact_overlay)
			return
	if(ammo_travelling_time)
		var/total_seconds = max(floor(ammo_travelling_time/10),1)
		for(var/i = 0 to total_seconds)
			sleep(10)
			if(!selected_target || !selected_target.loc)//if laser disappeared before we reached the target,
				ammo_accuracy_range++ //accuracy decreases
				ammo_accuracy_range = min(ammo_accuracy_range, ammo_max_inaccuracy)
				if(impact_overlay)
					impact_overlay.remove_from_all_clients()
					qdel(impact_overlay)
					impact_overlay = null
				possible_turfs = RANGE_TURFS(ammo_accuracy_range, target_turf)
				impact = pick(possible_turfs)
				if(impact)
					impact_overlay = new /obj/effect/overlay/temp/dropship_reticle/direct(impact)
					if(GLOB.huds[MOB_HUD_DROPSHIP])
						for(var/mob/pilot as anything in GLOB.huds[MOB_HUD_DROPSHIP].hudusers)
							if(pilot)
								impact_overlay.update_visibility_for_mob(pilot)

	// clamp back to maximum inaccuracy
	ammo_accuracy_range = min(ammo_accuracy_range, ammo_max_inaccuracy)
	if(!impact)
		possible_turfs = RANGE_TURFS(ammo_accuracy_range, target_turf)
		impact = pick(possible_turfs)

	if(ammo_warn_sound)
		playsound(impact, ammo_warn_sound, ammo_warn_sound_volume, TRUE, 15)
	new /obj/effect/overlay/temp/blinking_laser(impact)

	SA.create_impact_visual(impact)

	sleep(1 SECONDS)
	SA.source_mob = user
	SA.detonate_on(impact, src, user)
	QDEL_NULL(impact_overlay)

/// Reacquire only the original mark. Losing it sends the missile toward its last known position.
/obj/structure/dropship_equipment/weapon/proc/guide_missile(obj/effect/overlay/temp/laser_target/tactical/mark, obj/structure/ship_ammo/ammo, mob/user, travel_time, lost_accuracy, turf/impact, obj/effect/overlay/temp/dropship_reticle/direct/impact_overlay)
	var/mob/living/target = mark.marked_target
	var/turf/last_target_turf = get_turf(mark)
	// Preserve the initial scatter
	var/offset_x = impact.x - last_target_turf.x
	var/offset_y = impact.y - last_target_turf.y
	mark.change_incoming_missiles(1)
	to_chat(target, SPAN_HIGHDANGER("Something is incoming from above! Find cover quickly!"))
	playsound(target, 'sound/effects/IncomingRocket.ogg', 70, TRUE)
	var/lock_lost = FALSE
	var/warning_time = world.time + travel_time
	var/arrival_time = warning_time + 1 SECONDS
	var/obj/effect/overlay/temp/blinking_laser/impact_warning
	var/warning_started = FALSE
	while(TRUE)
		if(!lock_lost)
			if(QDELETED(mark) || !mark.can_track_target() || !mark.signal?.valid_signal() || !cas_direct_fire_visible(target))
				lock_lost = TRUE
				impact = pick(RANGE_TURFS(lost_accuracy, last_target_turf))
				if(!QDELETED(mark))
					mark.change_incoming_missiles(-1)
			else
				last_target_turf = get_turf(target)
				impact = locate(clamp(last_target_turf.x + offset_x, 1, world.maxx), clamp(last_target_turf.y + offset_y, 1, world.maxy), last_target_turf.z)
		if(!QDELETED(impact_overlay))
			impact_overlay.update_guidance(impact, !lock_lost)
		if(!warning_started && world.time >= warning_time && !QDELETED(ammo))
			warning_started = TRUE
			if(ammo.warning_sound)
				playsound(impact, ammo.warning_sound, ammo.warning_sound_volume, TRUE, 15)
			impact_warning = new(impact)
		if(!QDELETED(impact_warning))
			impact_warning.forceMove(impact)
		if(world.time >= arrival_time)
			break
		sleep(min(0.2 SECONDS, arrival_time - world.time))
	QDEL_NULL(impact_warning)
	QDEL_NULL(impact_overlay)
	if(!lock_lost && !QDELETED(mark))
		mark.change_incoming_missiles(-1)
	if(QDELETED(ammo) || !impact || !cas_direct_fire_visible(impact) || protected_by_pylon(TURF_PROTECTION_CAS, impact))
		return
	ammo.source_mob = user
	ammo.detonate_on(impact, src)

/obj/structure/dropship_equipment/weapon/proc/open_fire_firemission(obj/selected_target, mob/user = usr)
	set waitfor = 0
	if(!can_fire(user))
		return
	var/turf/target_turf = get_turf(selected_target)
	if(firing_sound)
		playsound(loc, firing_sound, 70, 1)
		playsound(target_turf, firing_sound, 70, 1)
	var/obj/structure/ship_ammo/SA = ammo_equipped //necessary because we nullify ammo_equipped when firing big rockets
	var/ammo_accuracy_range = SA.accuracy_range
	// no warning sound and no travel time
	deplete_ammo()
	last_fired = world.time
	if(targeting_system_enabled())
		ammo_accuracy_range = max(ammo_accuracy_range - 2, 0)

	ammo_accuracy_range /= 2 //buff for basically pointblanking the ground

	var/list/possible_turfs = RANGE_TURFS(ammo_accuracy_range, target_turf)
	var/turf/impact = pick(possible_turfs)

	SA.create_impact_visual(impact)

	sleep(0.3 SECONDS)
	SA.source_mob = user
	SA.detonate_on(impact, src, user)

/obj/structure/dropship_equipment/weapon/heavygun
	name = "\improper GAU-21 30mm cannon"
	fabricator_summary = "Fires bursts of 30mm cannon rounds across the target area."
	desc = "A dismounted GAU-21 'Rattler' 30mm rotary cannon. It seems to be missing its feed links and has exposed connection wires. Capable of firing 5200 rounds a minute, feared by many for its power. Earned the nickname 'Rattler' from the vibrations it would cause on dropships in its initial production run. Accepts PGU-100/PGU-105 ammo crates."
	icon_state = "30mm_cannon"
	firing_sound = 'sound/effects/gau_incockpit.ogg'
	point_cost = 400
	skill_required = SKILL_PILOT_TRAINED
	fire_mission_only = FALSE
	shorthand = "GAU"
	transport_firemission_allowed = TRUE

/obj/structure/dropship_equipment/weapon/heavygun/update_icon()
	if(ammo_equipped)
		icon_state = "30mm_cannon_loaded[ammo_equipped.ammo_count?"1":"0"]"
	else
		if(ship_base)
			icon_state = "30mm_cannon_installed"
		else
			icon_state = "30mm_cannon"


/obj/structure/dropship_equipment/weapon/rocket_pod
	name = "\improper LAU-444 Guided Missile Launcher"
	fabricator_summary = "Fires a single missile before it needs reloading."
	icon_state = "rocket_pod" //I want to force whoever used rocket and missile interchangeably to come back and look at this god damn mess.
	desc = "A missile pod weapon system capable of launching a single laser-guided missile. Moving this will require some sort of lifter. Accepts AGM, AIM, BLU, and GBU missile systems."
	firing_sound = 'sound/effects/rocketpod_fire.ogg'
	firing_delay = 5
	point_cost = 600
	shorthand = "MSL"
	is_missile = TRUE

/obj/structure/dropship_equipment/weapon/rocket_pod/deplete_ammo()
	ammo_equipped = null //nothing left to empty after firing
	update_icon()

/obj/structure/dropship_equipment/weapon/rocket_pod/update_icon()
	if(ammo_equipped && ammo_equipped.ammo_count)
		icon_state = "rocket_pod_loaded[ammo_equipped.ammo_id]"
	else
		if(ship_base)
			icon_state = "rocket_pod_installed"
		else
			icon_state = "rocket_pod"


/obj/structure/dropship_equipment/weapon/minirocket_pod
	name = "\improper LAU-229 Rocket Pod"
	fabricator_summary = "Fires minirockets from a cartridge that can be reloaded without needing to replace it."
	icon_state = "minirocket_pod"
	desc = "A rocket pod capable of launching six laser-guided mini rockets. Moving this will require some sort of lifter. Accepts the AGR-59 series of minirockets."
	firing_sound = 'sound/effects/rocketpod_fire.ogg'
	firing_delay = 10 //1 seconds
	point_cost = 600
	shorthand = "RKT"
	transport_fire_required_equipment = /obj/structure/dropship_equipment/adv_comp/offensive
	stackable_ammo = TRUE

/obj/structure/dropship_equipment/weapon/minirocket_pod/update_icon()
	if(ammo_equipped && ammo_equipped.ammo_count)
		var/ammo_stage = ammo_equipped.ammo_count / ammo_equipped.ammo_used_per_firing
		icon_state = "[initial(icon_state)]_loaded_[ammo_stage]"

		if (ammo_equipped.ammo_count == ammo_equipped.max_ammo_count)
			icon_state = "[initial(icon_state)]_loaded"
	else
		if(ship_base)
			icon_state = "minirocket_pod_installed"
		else
			icon_state = "minirocket_pod"

/obj/structure/dropship_equipment/weapon/minirocket_pod/deplete_ammo()
	..()
	if(ammo_equipped && !ammo_equipped.ammo_count) //fired last minirocket
		ammo_equipped = null

/obj/structure/dropship_equipment/weapon/laser_beam_gun
	name = "\improper LWU-6B Laser Cannon"
	fabricator_summary = "Fires battery powered laser strikes that ignite the target area."
	icon_state = "laser_beam"
	desc = "State of the art technology recently acquired by the USCM, it fires a battery-fed pulsed laser beam at near lightspeed setting on fire everything it touches. Moving this will require some sort of lifter. Accepts the BTU-17/LW Hi-Cap Laser Batteries."
	firing_sound = 'sound/effects/phasein.ogg'
	firing_delay = 50 //5 seconds
	point_cost = 500
	skill_required = SKILL_PILOT_TRAINED
	fire_mission_only = FALSE
	shorthand = "LZR"
	transport_firemission_allowed = TRUE

/obj/structure/dropship_equipment/weapon/laser_beam_gun/update_icon()
	if(ammo_equipped && ammo_equipped.ammo_count)
		icon_state = "laser_beam_loaded"
	else
		if(ship_base)
			icon_state = "laser_beam_installed"
		else
			icon_state = "laser_beam"

/obj/structure/dropship_equipment/weapon/launch_bay
	name = "\improper LAG-14 Internal Sentry Launcher"
	fabricator_summary = "Drops an automated sentry at a ground target."
	icon_state = "launch_bay"
	desc = "A launch bay to drop special ordnance. Fits inside the dropship's crew weapon emplacement. Moving this will require some sort of lifter. Accepts the A/C-49-P Air Deployable Sentry as ammunition."
	icon = 'icons/obj/structures/props/dropship/dropship_equipment.dmi'
	firing_sound = 'sound/weapons/gun_flare_explode.ogg'
	firing_delay = 10 //1 seconds
	bound_height = 32
	compatible_category_flags = DROPSHIP_CATEGORY_CREW_WEAPON //fits inside the central spot of the dropship
	point_cost = 200
	fire_mission_only = FALSE
	shorthand = "LCH"

/obj/structure/dropship_equipment/weapon/launch_bay/update_equipment()
	if(ship_base)
		icon_state = "launch_bay_deployed"
	else
		icon_state = "launch_bay"

/obj/structure/dropship_equipment/weapon/heavygun/m90_minigun
	name = "\improper Twin-linked M90 rotary cannons"
	fabricator_summary = "Twin miniguns operated from the gunnery console."
	desc = "A pair of rotary cannons built into the Midway's nose. Accepts PGU-27A1 ammo crates."
	icon = 'icons/obj/structures/machinery/midway/misc_96x96.dmi'
	icon_state = "m90_minigun"
	layer = FLY_LAYER
	alpha = 225
	density = FALSE
	point_cost = 0
	gunnery_only = TRUE
	transport_firemission_allowed = FALSE
	is_interactable = FALSE
	firing_sound = 'sound/effects/gau_incockpit.ogg'
	detachable = FALSE
	firing_delay = 10
	shorthand = "M90"

/obj/structure/dropship_equipment/weapon/heavygun/m90_minigun/update_icon()
	icon_state = initial(icon_state)

/obj/structure/dropship_equipment/weapon/heavygun/m90_minigun/get_examine_text(mob/user)
	. = ..()
	. += SPAN_NOTICE("Use an empty hand to unload its ammunition.")

/obj/structure/dropship_equipment/weapon/heavygun/m90_minigun/attack_hand(mob/user)
	if(!ishuman(user) || !ship_base || !ammo_equipped || check_pickup_blocked(user))
		return ..()
	if(user.buckled || user.is_mob_restrained() || user.is_mob_incapacitated(TRUE))
		return TRUE

	var/obj/structure/ship_ammo/heavygun/m90_minigun/loaded_ammo = ammo_equipped
	var/obj/effect/attach_point/original_base = ship_base
	if(!do_after(user, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, src))
		return TRUE
	if(ship_base != original_base || ammo_equipped != loaded_ammo || QDELETED(loaded_ammo))
		return TRUE

	var/obj/item/m35_ammo_crate/crate = new(get_turf(user))
	crate.desc = loaded_ammo.desc
	if(!user.put_in_hands(crate, drop_on_fail = FALSE))
		qdel(crate)
		to_chat(user, SPAN_WARNING("You need a free hand to unload [src]."))
		return TRUE
	ammo_equipped = null
	crate.stored_ammo = loaded_ammo
	loaded_ammo.forceMove(crate)
	playsound(src, 'sound/machines/hydraulics_2.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE("You unload [loaded_ammo] from [src]."))
	update_equipment()
	return TRUE

/obj/structure/dropship_equipment/weapon/heavygun/m90_minigun/attackby(obj/item/item, mob/user)
	if(!istype(item, /obj/item/m35_ammo_crate))
		return ..()

	var/obj/item/m35_ammo_crate/crate = item
	if(!ship_base || !crate.stored_ammo?.ammo_count || user.get_active_hand() != crate || !can_reload(user))
		return TRUE
	if(ammo_equipped?.ammo_count)
		to_chat(user, SPAN_WARNING("Unload [ammo_equipped] first."))
		return TRUE
	if(!do_after(user, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, src))
		return TRUE
	if(!ship_base || ammo_equipped?.ammo_count || !crate.stored_ammo?.ammo_count || user.get_active_hand() != crate || !can_reload(user))
		return TRUE
	if(!user.drop_inv_item_to_loc(crate, src))
		return TRUE

	QDEL_NULL(ammo_equipped)
	ammo_equipped = crate.stored_ammo
	crate.stored_ammo = null
	ammo_equipped.forceMove(src)
	qdel(crate)
	playsound(src, 'sound/machines/hydraulics_2.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE("You load [ammo_equipped] into [src]."))
	update_equipment()
	return TRUE

//================= OTHER EQUIPMENT =================//



/obj/structure/dropship_equipment/medevac_system
	name = "\improper RMU-4M Medevac System"
	fabricator_summary = "Winches occupied medevac stretchers aboard the dropship."
	shorthand = "Medevac"
	desc = "A winch system to lift injured marines on medical stretchers onto the dropship. Acquire lift target through the dropship equipment console."
	compatible_category_flags = DROPSHIP_CATEGORY_CREW_WEAPON
	icon_state = "medevac_system"
	point_cost = 300
	is_interactable = TRUE
	var/obj/structure/bed/medevac_stretcher/linked_stretcher
	var/medevac_cooldown
	var/busy_winch
	combat_equipment = FALSE
	faction_exclusive = FACTION_MARINE
	var/list/datum/weakref/known_stretchers = list()

/obj/structure/dropship_equipment/medevac_system/upp
	name = "\improper RMU-4M Medevac System UPP"
	faction_exclusive = FACTION_UPP

/obj/structure/dropship_equipment/medevac_system/Destroy()
	if(linked_stretcher)
		linked_stretcher.linked_medevac = null
		linked_stretcher = null
	. = ..()

/obj/structure/dropship_equipment/medevac_system/update_equipment()
	if(ship_base)
		icon_state = "medevac_system_deployed"
	else
		if(linked_stretcher)
			linked_stretcher.linked_medevac = null
			linked_stretcher = null
		icon_state = "medevac_system"

/obj/structure/dropship_equipment/medevac_system/proc/get_targets()
	. = list()

	for(var/obj/structure/bed/medevac_stretcher/MS in GLOB.activated_medevac_stretchers)
		if(MS.faction != faction_exclusive)
			continue
		var/area/AR = get_area(MS)
		var/evaccee_name
		var/evaccee_triagecard_color
		if(MS.buckled_mob)
			evaccee_name = MS.buckled_mob.real_name
			if (ishuman(MS.buckled_mob))
				var/mob/living/carbon/human/H = MS.buckled_mob
				evaccee_triagecard_color = H.holo_card_color
		else if(MS.buckled_bodybag)
			for(var/atom/movable/AM in MS.buckled_bodybag)
				if(isliving(AM))
					var/mob/living/L = AM
					evaccee_name = "[MS.buckled_bodybag.name]: [L.real_name]"
					if (ishuman(L))
						var/mob/living/carbon/human/H = L
						evaccee_triagecard_color = H.holo_card_color
					break
			if(!evaccee_name)
				evaccee_name = "Empty [MS.buckled_bodybag.name]"
		else
			evaccee_name = "Empty"

		if (evaccee_triagecard_color && evaccee_triagecard_color == "none")
			evaccee_triagecard_color = null

		var/key_name = strip_improper("[evaccee_name] [evaccee_triagecard_color ? "\[" + uppertext(evaccee_triagecard_color) + "\]" : ""] ([AR.name])")
		.[key_name] = MS

/// Notifies the installed system when an active stretcher gains a patient.
/obj/structure/dropship_equipment/medevac_system/proc/notify_new_stretcher(obj/structure/bed/medevac_stretcher/new_stretcher)
	if(!ship_base)
		return
	if(faction_exclusive != new_stretcher.faction)
		return
	if(!linked_shuttle || linked_shuttle.mode != SHUTTLE_CALL)
		return

	var/datum/weakref/stretcher_ref = WEAKREF(new_stretcher)
	if(stretcher_ref in known_stretchers)
		return

	known_stretchers += stretcher_ref
	playsound(src, 'sound/CPRbot/CPRbot_beep.ogg', 75, TRUE, 20, falloff = 20)
	visible_message(SPAN_NOTICE("[src] beeps as it detects a new medevac stretcher beacon!"), null, 20)

/obj/structure/dropship_equipment/medevac_system/proc/forget_stretcher(obj/structure/bed/medevac_stretcher/stretcher)
	known_stretchers -= WEAKREF(stretcher)

/obj/structure/dropship_equipment/medevac_system/proc/can_medevac(mob/user)
	if(!linked_shuttle)
		return FALSE

	if(linked_shuttle.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("[src] can only be used while in flight."))
		return FALSE

	if(busy_winch)
		to_chat(user, SPAN_WARNING("The winch is already in motion."))
		return FALSE

	if(world.time < medevac_cooldown)
		to_chat(user, SPAN_WARNING("[src] was just used, you need to wait a bit before using it again."))
		return FALSE

	var/list/possible_stretchers = get_targets()

	if(!length(possible_stretchers))
		to_chat(user, SPAN_WARNING("No active medevac stretcher detected."))
		return FALSE
	return TRUE

/obj/structure/dropship_equipment/medevac_system/proc/position_dropship(mob/user, obj/structure/bed/medevac_stretcher/selected_stretcher)
	if(!ship_base) //system was uninstalled midway
		return

	if(!selected_stretcher.stretcher_activated)//stretcher beacon was deactivated midway
		return

	if(!is_ground_level(selected_stretcher.z)) //in case the stretcher was on a groundside dropship that flew away during our input()
		return

	if(!selected_stretcher.buckled_mob && !selected_stretcher.buckled_bodybag)
		to_chat(user, SPAN_WARNING("This medevac stretcher is empty."))
		return

	if(selected_stretcher.linked_medevac && selected_stretcher.linked_medevac != src)
		to_chat(user, SPAN_WARNING("There's another dropship hovering over that medevac stretcher."))
		return

	if(!linked_shuttle)
		return

	if(linked_shuttle.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("[src] can only be used while in flight."))
		return

	if(busy_winch)
		to_chat(user, SPAN_WARNING("The winch is already in motion."))
		return

	if(world.time < medevac_cooldown)
		to_chat(user, SPAN_WARNING("[src] was just used, you need to wait a bit before using it again."))
		return

	if(selected_stretcher == linked_stretcher) //already linked to us, unlink it
		to_chat(user, SPAN_NOTICE("You move your dropship away from that stretcher's beacon."))
		linked_stretcher.visible_message(SPAN_NOTICE("[linked_stretcher] detects a dropship is no longer overhead."))
		linked_stretcher.linked_medevac = null
		linked_stretcher = null
		return

	to_chat(user, SPAN_NOTICE("You move your dropship above the selected stretcher's beacon. You can now manually activate the medevac system to hoist the patient up."))

	if(linked_stretcher)
		linked_stretcher.linked_medevac = null
		linked_stretcher.visible_message(SPAN_NOTICE("[linked_stretcher] detects a dropship is no longer overhead."))

	linked_stretcher = selected_stretcher
	linked_stretcher.linked_medevac = src
	linked_stretcher.visible_message(SPAN_NOTICE("[linked_stretcher] detects a dropship overhead."))

/obj/structure/dropship_equipment/medevac_system/proc/automate_interact(mob/user, stretcher_choice)
	if(!can_medevac(user))
		return

	var/list/possible_stretchers = get_targets()

	var/obj/structure/bed/medevac_stretcher/selected_stretcher = possible_stretchers[stretcher_choice]
	if(!selected_stretcher)
		return
	position_dropship(user, selected_stretcher)

/obj/structure/dropship_equipment/medevac_system/equipment_interact(mob/user)
	if(!can_medevac(user))
		return

	var/list/possible_stretchers = get_targets()

	var/stretcher_choice = tgui_input_list(usr, "Which emitting stretcher would you like to link with?", "Available stretchers", possible_stretchers)
	if(!stretcher_choice)
		return

	var/obj/structure/bed/medevac_stretcher/selected_stretcher = possible_stretchers[stretcher_choice]
	if(!selected_stretcher)
		return
	position_dropship(user, selected_stretcher)


//on arrival we break any link
/obj/structure/dropship_equipment/medevac_system/on_arrival()
	if(linked_stretcher)
		linked_stretcher.linked_medevac = null
		linked_stretcher = null


/obj/structure/dropship_equipment/medevac_system/attack_hand(mob/user)
	if(!ishuman(user))
		return
	if(!ship_base) //not installed
		return
	if(!skillcheck(user, SKILL_PILOT, SKILL_PILOT_TRAINED) && !skillcheck(user, SKILL_MEDICAL, SKILL_MEDICAL_DOCTOR))
		to_chat(user, SPAN_WARNING("You don't know how to use [src]."))
		return

	if(!linked_shuttle)
		return

	if(linked_shuttle.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("[src] can only be used while in flight."))
		return

	if(busy_winch)
		to_chat(user, SPAN_WARNING("The winch is already in motion."))
		return

	if(!linked_stretcher)
		equipment_interact(user)
		return

	if(!is_ground_level(linked_stretcher.z))
		linked_stretcher.linked_medevac = null
		linked_stretcher = null
		to_chat(user, SPAN_WARNING("There seems to be no medevac stretcher connected to [src]."))
		return

	if(world.time < medevac_cooldown)
		to_chat(user, SPAN_WARNING("[src] was just used, you need to wait a bit before using it again."))
		return

	activate_winch(user)

/obj/structure/dropship_equipment/medevac_system/ui_data(mob/user)
	var/list/stretchers = get_targets()

	. = list()
	for(var/stretcher_ref in stretchers)
		var/obj/structure/bed/medevac_stretcher/stretcher = stretchers[stretcher_ref]

		var/area/AR = get_area(stretcher)
		var/list/target_data = list()
		target_data["area"] = AR
		target_data["ref"] = stretcher_ref

		var/mob/living/carbon/human/occupant = stretcher.buckled_mob
		var/obj/structure/closet/bodybag/cryobag = stretcher.buckled_bodybag
		if(!occupant && cryobag)
			occupant = locate(/mob/living/carbon/human) in cryobag
			target_data["occupant"] = "(Empty stasis bag)"
		if(occupant)
			if(cryobag)
				target_data["occupant"] = "(Stasis bag) " + occupant.name
			else
				target_data["occupant"] = occupant.name
			target_data["time_of_death"] = occupant.tod
			target_data["damage"] = list(
				"hp" = occupant.health,
				"brute" = occupant.bruteloss,
				"oxy" = occupant.oxyloss,
				"tox" = occupant.toxloss,
				"fire" = occupant.fireloss
			)
			if(ishuman(occupant))
				target_data["damage"]["undefib"] = occupant.undefibbable
				target_data["triage_card"] = occupant.holo_card_color

		. += list(target_data)

/obj/structure/dropship_equipment/medevac_system/proc/activate_winch(mob/user)
	set waitfor = 0
	var/old_stretcher = linked_stretcher
	busy_winch = TRUE
	playsound(loc, 'sound/machines/medevac_extend.ogg', 40, 1)
	flick("medevac_system_active", src)
	user.visible_message(SPAN_NOTICE("[user] activates [src]'s winch."),
						SPAN_NOTICE("You activate [src]'s winch."))
	sleep(30)

	busy_winch = FALSE
	var/fail
	if(!linked_stretcher || linked_stretcher != old_stretcher || !is_ground_level(linked_stretcher.z))
		fail = TRUE

	else if(!ship_base) //uninstalled midway
		fail = TRUE

	else if(!linked_shuttle || linked_shuttle.mode != SHUTTLE_CALL)
		fail = TRUE

	if(fail)
		if(linked_stretcher)
			linked_stretcher.linked_medevac = null
			linked_stretcher = null
		to_chat(user, SPAN_WARNING("The winch finishes lifting but there seems to be no medevac stretchers connected to [src]."))
		return

	var/atom/movable/lifted_object
	if(linked_stretcher.buckled_mob)
		lifted_object = linked_stretcher.buckled_mob
	else if(linked_stretcher.buckled_bodybag)
		lifted_object = linked_stretcher.buckled_bodybag

	if(lifted_object)
		var/turf/T = get_turf(lifted_object)
		T.ceiling_debris_check(2)
		lifted_object.forceMove(loc)
	else
		to_chat(user, SPAN_WARNING("The winch finishes lifting the medevac stretcher but it's empty!"))
		linked_stretcher.linked_medevac = null
		linked_stretcher = null
		return

	flick("winched_stretcher", linked_stretcher)
	linked_stretcher.visible_message(SPAN_NOTICE("A winch hook falls from the sky and starts lifting [linked_stretcher] up."))

	medevac_cooldown = world.time + DROPSHIP_MEDEVAC_COOLDOWN
	linked_stretcher.linked_medevac = null
	linked_stretcher = null

// Fulton extraction system

/obj/structure/dropship_equipment/fulton_system
	name = "\improper RMU-19 Fulton Recovery System"
	fabricator_summary = "Recovers fulton balloons while the dropship is airborne."
	shorthand = "Fulton"
	desc = "A winch system to collect any fulton recovery balloons in high altitude. Make sure you turn it on!"
	compatible_category_flags = DROPSHIP_CATEGORY_CREW_WEAPON
	icon_state = "fulton_system"
	point_cost = 200
	is_interactable = TRUE
	var/fulton_cooldown
	var/busy_winch
	var/list/datum/weakref/known_fultons = list()
	combat_equipment = FALSE
	faction_exclusive = FACTION_MARINE

/obj/structure/dropship_equipment/fulton_system/upp
	name = "\improper UPP RMU-19 Fulton Recovery System"
	faction_exclusive = FACTION_UPP

/obj/structure/dropship_equipment/fulton_system/Destroy()
	GLOB.active_fulton_systems -= src
	. = ..()

/obj/structure/dropship_equipment/fulton_system/update_equipment()
	if(ship_base)
		icon_state = "fulton_system_deployed"
		monitor_existing_fultons()
		GLOB.active_fulton_systems |= src
	else
		icon_state = "fulton_system"
		known_fultons.Cut()
		GLOB.active_fulton_systems -= src


/obj/structure/dropship_equipment/fulton_system/proc/automate_interact(mob/user, fulton_choice)
	if(!can_fulton(user))
		return

	var/list/possible_fultons = get_targets()

	if(!fulton_choice)
		return
	// Strip any \proper or \improper in order to match the entry in possible_fultons.
	fulton_choice = strip_improper(fulton_choice)
	var/obj/item/stack/fulton/fult = possible_fultons[fulton_choice]

	if(!ship_base) //system was uninstalled midway
		return

	if(is_ground_level(fult.z)) //in case the fulton popped during our input()
		return

	if(!fult.attached_atom)
		to_chat(user, SPAN_WARNING("This balloon stretcher is empty."))
		return

	if(!linked_shuttle)
		return

	if(linked_shuttle.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("[src] can only be used while in flight."))
		return

	if(busy_winch)
		to_chat(user, SPAN_WARNING("The winch is already in motion."))
		return

	if(world.time < fulton_cooldown)
		to_chat(user, SPAN_WARNING("[src] was just used, you need to wait a bit before using it again."))
		return

	to_chat(user, SPAN_NOTICE("You move your dropship above the selected balloon's beacon."))

	activate_winch(user, fult)


/obj/structure/dropship_equipment/fulton_system/proc/can_fulton(mob/user)
	if(!linked_shuttle)
		return FALSE

	if(linked_shuttle.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("[src] can only be used while in flight."))
		return FALSE

	if(busy_winch)
		to_chat(user, SPAN_WARNING("The winch is already in motion."))
		return FALSE

	if(world.time < fulton_cooldown)
		to_chat(user, SPAN_WARNING("[src] was just used, you need to wait a bit before using it again."))
		return FALSE
	return TRUE

/obj/structure/dropship_equipment/fulton_system/ui_data(mob/user)
	var/list/targets = get_targets()
	. = list()
	for(var/i in targets)
		. += list(i)


/obj/structure/dropship_equipment/fulton_system/proc/get_targets()
	. = list()
	for(var/obj/item/stack/fulton/fulton in GLOB.deployed_fultons)
		if(faction_exclusive != fulton.faction)
			continue
		var/recovery_object
		if(fulton.attached_atom)
			recovery_object = strip_improper(fulton.attached_atom.name)
		else
			recovery_object = "Empty"
		.["[recovery_object]"] = fulton

/// Records fultons which were deployed before this system was installed.
/obj/structure/dropship_equipment/fulton_system/proc/monitor_existing_fultons()
	known_fultons.Cut()
	for(var/obj/item/stack/fulton/fulton in GLOB.deployed_fultons)
		if(faction_exclusive == fulton.faction)
			known_fultons += WEAKREF(fulton)

/// Notifies the installed system when a new compatible fulton is deployed.
/obj/structure/dropship_equipment/fulton_system/proc/notify_new_fulton(obj/item/stack/fulton/new_fulton)
	if(!ship_base)
		return
	if(faction_exclusive != new_fulton.faction)
		return
	if(!linked_shuttle || linked_shuttle.mode != SHUTTLE_CALL)
		return

	var/datum/weakref/fulton_ref = WEAKREF(new_fulton)
	if(fulton_ref in known_fultons)
		return

	known_fultons += fulton_ref
	playsound(src, 'sound/machines/ping.ogg', 50, TRUE, 20, falloff = 20)
	visible_message(SPAN_NOTICE("[src] pings as it detects a retrievable fulton recovery device!"), null, 20)

/obj/structure/dropship_equipment/fulton_system/equipment_interact(mob/user)
	if(!can_fulton(user))
		return

	var/list/possible_fultons = get_targets()

	if(!length(possible_fultons))
		to_chat(user, SPAN_WARNING("No active balloons detected."))
		return

	var/fulton_choice = tgui_input_list(usr, "Which balloon would you like to link with?", "Available balloons", possible_fultons)
	if(!fulton_choice)
		return

	var/obj/item/stack/fulton/fulton = possible_fultons[fulton_choice]
	if(!fulton_choice)
		return

	if(!ship_base) //system was uninstalled midway
		return

	if(is_ground_level(fulton.z)) //in case the fulton popped during our input()
		return

	if(!fulton.attached_atom)
		to_chat(user, SPAN_WARNING("This balloon stretcher is empty."))
		return

	if(!linked_shuttle)
		return

	if(linked_shuttle.mode != SHUTTLE_CALL)
		to_chat(user, SPAN_WARNING("[src] can only be used while in flight."))
		return

	if(busy_winch)
		to_chat(user, SPAN_WARNING("The winch is already in motion."))
		return

	if(world.time < fulton_cooldown)
		to_chat(user, SPAN_WARNING("[src] was just used, you need to wait a bit before using it again."))
		return

	to_chat(user, SPAN_NOTICE("You move your dropship above the selected balloon's beacon."))

	activate_winch(user, fulton)

/obj/structure/dropship_equipment/fulton_system/proc/activate_winch(mob/user, obj/item/stack/fulton/linked_fulton)
	set waitfor = 0
	busy_winch = TRUE
	playsound(loc, 'sound/machines/medevac_extend.ogg', 40, 1)
	flick("fulton_system_active", src)
	user.visible_message(SPAN_NOTICE("[user] activates [src]'s winch."),
						SPAN_NOTICE("You activate [src]'s winch."))
	sleep(30)

	busy_winch = FALSE
	var/fail
	if(!linked_fulton || is_ground_level(linked_fulton.z))
		fail = TRUE

	else if(!ship_base) //uninstalled midway
		fail = TRUE

	else if(!linked_shuttle || linked_shuttle.mode != SHUTTLE_CALL)
		fail = TRUE

	if(fail)
		to_chat(user, SPAN_WARNING("The winch finishes lifting but there seems to be no balloon connected to [src]."))
		return

	if(linked_fulton.attached_atom)
		linked_fulton.return_fulton(get_turf(src))
	else
		to_chat(user, SPAN_WARNING("The winch finishes lifting the medevac stretcher but it's empty!"))
		return

	fulton_cooldown = world.time + 50

// Rappel deployment system
/obj/structure/dropship_equipment/paradrop_system
	name = "\improper HPU-1 Paradrop Deployment System"
	fabricator_summary = "Opens the paradrop hatch when the dropship locks onto a ground signal."
	shorthand = "PDS"
	compatible_category_flags = DROPSHIP_CATEGORY_CREW_WEAPON
	icon_state = "paradrop_module_packaged"
	point_cost = 150
	combat_equipment = FALSE
	var/system_cooldown
	var/signal_registered = FALSE

/obj/structure/dropship_equipment/paradrop_system/Destroy()
	if(linked_shuttle && signal_registered)
		UnregisterSignal(linked_shuttle, COMSIG_SHUTTLE_SETMODE)
		signal_registered = FALSE
	. = ..()

/obj/structure/dropship_equipment/paradrop_system/proc/on_shuttle_mode_change(source, new_mode)
	SIGNAL_HANDLER
	update_icon_for_mode(new_mode)

/obj/structure/dropship_equipment/paradrop_system/on_removed_from_shuttle()
	if(!signal_registered)
		return
	UnregisterSignal(linked_shuttle, COMSIG_SHUTTLE_SETMODE)
	signal_registered = FALSE

/obj/structure/dropship_equipment/paradrop_system/proc/update_icon_for_mode(shuttle_mode)
	if(!ship_base)
		return

	switch(shuttle_mode)
		if(SHUTTLE_IDLE, SHUTTLE_RECHARGING, SHUTTLE_IGNITING)
			icon_state = "paradrop_hatch_idle"
		if(SHUTTLE_CALL, SHUTTLE_RECALL, SHUTTLE_PREARRIVAL)
			if(linked_shuttle?.paradrop_signal)
				icon_state = "paradrop_hatch_open"
			else
				icon_state = "paradrop_hatch_closed"

/obj/structure/dropship_equipment/paradrop_system/ui_data(mob/user)
	. = list()
	.["signal"] = "[linked_shuttle.paradrop_signal]"
	.["locked"] = !!linked_shuttle.paradrop_signal

/obj/structure/dropship_equipment/paradrop_system/update_equipment()
	if(ship_base)
		if(linked_shuttle && !signal_registered)
			RegisterSignal(linked_shuttle, COMSIG_SHUTTLE_SETMODE, PROC_REF(on_shuttle_mode_change))
			signal_registered = TRUE
		if(linked_shuttle)
			update_icon_for_mode(linked_shuttle.mode)
		else
			icon_state = "paradrop_hatch_idle"
		density = FALSE
	else
		icon_state = "paradrop_module_packaged"

/obj/structure/dropship_equipment/paradrop_system/proc/on_signal_lock()
	if(!(linked_shuttle?.mode in list(SHUTTLE_CALL, SHUTTLE_RECALL, SHUTTLE_PREARRIVAL)))
		return
	icon_state = "paradrop_hatch_open"
	playsound(src, 'sound/machines/chime.ogg', 25, TRUE)
	visible_message(SPAN_NOTICE("[src] chimes as the paradrop hatch opens."))

/obj/structure/dropship_equipment/paradrop_system/proc/on_signal_lost()
	if(!(linked_shuttle?.mode in list(SHUTTLE_CALL, SHUTTLE_RECALL, SHUTTLE_PREARRIVAL)))
		return
	icon_state = "paradrop_hatch_closed"
	playsound(src, 'sound/machines/ding_short.ogg', 25, TRUE)
	visible_message(SPAN_WARNING("[src] alerts as the paradrop hatch closes."))

/obj/structure/dropship_equipment/paradrop_system/attack_hand(mob/living/carbon/human/user)
	return

// used in the simulation room for cas runs, removed the sound and ammo depletion methods.
// copying code is definitely bad, but adding an unnecessary sim or not sim boolean check in the open_fire_firemission just doesn't seem right.
/obj/structure/dropship_equipment/weapon/proc/open_simulated_fire_firemission(obj/selected_target, mob/user = usr)
	set waitfor = FALSE
	var/turf/target_turf = get_turf(selected_target)
	var/obj/structure/ship_ammo/SA = ammo_equipped //necessary because we nullify ammo_equipped when firing big rockets
	var/ammo_accuracy_range = SA.accuracy_range
	// no warning sound and no travel time
	last_fired = world.time

	if(targeting_system_enabled())
		ammo_accuracy_range = max(ammo_accuracy_range - 2, 0)

	ammo_accuracy_range /= 2 //buff for basically pointblanking the ground

	var/list/possible_turfs = RANGE_TURFS(ammo_accuracy_range, target_turf)
	var/turf/impact = pick(possible_turfs)

	SA.create_impact_visual(impact)

	sleep(0.3 SECONDS)
	SA.source_mob = user
	SA.detonate_on(impact, src, user)

/obj/structure/dropship_equipment/weapon/proc/targeting_system_enabled()
	if(!linked_shuttle)
		return FALSE
	for(var/obj/structure/dropship_equipment/electronics/targeting_system/TS in linked_shuttle.equipments)
		if(TS.system_enabled)
			return TRUE
	return FALSE

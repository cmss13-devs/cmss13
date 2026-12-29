/// The bases onto which you attach dropship equipments.
/obj/effect/attach_point
	name = "equipment attach point"
	desc = "A place where heavy equipment can be installed with a powerloader."
	icon = 'icons/obj/structures/props/almayer/almayer_props.dmi'
	icon_state = "equip_base"
	unacidable = TRUE
	anchored = TRUE
	layer = ABOVE_TURF_LAYER
	plane = GAME_PLANE
	/// The currently installed equipment, if any
	var/obj/structure/dropship_equipment/installed_equipment
	/// What kind of equipment this base accepts
	var/base_category
	/// Bitflag representing the equipment category accepted by this attach point
	var/category_flag = NONE
	/// Identifier used to refer to the dropship it belongs to
	var/ship_tag
	/// Static numbered identifier for singular attach points
	var/attach_id
	/// Relative position of the attach_point alongside dropship transverse
	var/transverse = NONE
	/// Relative position alongside longitudinal axis
	var/long = NONE
	var/round_slot = FALSE
	var/obj/effect/attach_point_dummy/linked_bottom_point

/obj/effect/attach_point/Destroy()
	QDEL_NULL(installed_equipment)
	linked_bottom_point = null
	return ..()

/obj/effect/attach_point/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/powerloader_clamp))
		var/obj/item/powerloader_clamp/clamp = I
		install_equipment(clamp, user)
		return TRUE
	return ..()

/// Called when a real user with a powerloader attempts to install an equipment on the attach point
/obj/effect/attach_point/proc/install_equipment(obj/item/powerloader_clamp/clamp, mob/living/user)
	if(!istype(clamp.loaded, /obj/structure/dropship_equipment))
		return
	var/obj/structure/dropship_equipment/ds_equipment = clamp.loaded
	if(!(category_flag & ds_equipment.compatible_category_flags))
		to_chat(user, SPAN_WARNING("[ds_equipment] doesn't fit on [src]."))
		return
	if(installed_equipment)
		return
	playsound(loc, 'sound/machines/hydraulics_1.ogg', 40, TRUE)
	var/point_loc = loc
	if(!user || !do_after(user, (7 SECONDS) * user.get_skill_duration_multiplier(SKILL_ENGINEER), INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		return
	if(loc != point_loc)//dropship flew away
		return
	if(installed_equipment || clamp.loaded != ds_equipment)
		return
	to_chat(user, SPAN_NOTICE("You install [ds_equipment] on [src]."))
	ds_equipment.flags_atom |= NO_ZFALL //naturally have to make it not fall thru zlevel before its moved onto openspace turf
	ds_equipment.forceMove(loc)
	clamp.loaded = null
	playsound(loc, 'sound/machines/hydraulics_2.ogg', 40, TRUE)
	clamp.update_icon()
	installed_equipment = ds_equipment
	ds_equipment.ship_base = src
	ds_equipment.plane = plane
	ds_equipment.setDir(src.dir)
	ds_equipment.layer = src.layer + 0.01
	if(round_slot || category_flag == DROPSHIP_CATEGORY_CREW_WEAPON)
		ds_equipment.pixel_x = src.pixel_x
		ds_equipment.pixel_y = src.pixel_y
	linked_bottom_point?.update_icon()

	for(var/obj/docking_port/mobile/marine_dropship/shuttle in SSshuttle.mobile)
		if(shuttle.id == ship_tag)
			ds_equipment.linked_shuttle = shuttle
			SEND_SIGNAL(shuttle, COMSIG_DROPSHIP_ADD_EQUIPMENT, ds_equipment)
			break

	ds_equipment.update_equipment()

/obj/effect/attach_point/weapon/dropship_midway/nose/install_equipment(obj/structure/dropship_equipment/our_equipment)
	var/obj/structure/dropship_equipment/ds_equipment = our_equipment
	if(!(category_flag & ds_equipment.compatible_category_flags))
		CRASH("Tried installing [our_equipment.name] on [src.name] -- wrong catergory")

	ds_equipment.flags_atom |= NO_ZFALL
	ds_equipment.forceMove(loc)
	installed_equipment = ds_equipment
	ds_equipment.ship_base = src
	ds_equipment.plane = plane
	ds_equipment.setDir(src.dir)
	ds_equipment.layer = src.layer + 0.01

	for(var/obj/docking_port/mobile/marine_dropship/shuttle in SSshuttle.mobile)
		if(shuttle.id == ship_tag)
			ds_equipment.linked_shuttle = shuttle
			SEND_SIGNAL(shuttle, COMSIG_DROPSHIP_ADD_EQUIPMENT, ds_equipment)
			break

	ds_equipment.update_equipment()

/// Weapon specific attachment point
/obj/effect/attach_point/weapon
	name = "weapon system attach point"
	icon_state = "equip_base_front"
	base_category = DROPSHIP_WEAPON
	category_flag = DROPSHIP_CATEGORY_WEAPON
	layer = ABOVE_OBJ_LAYER
	var/firing_arc_min
	var/firing_arc_max

/// Get base allowed offsets for the attach point
/obj/effect/attach_point/weapon/proc/get_offsets()
	return list(
		"min" = transverse + firing_arc_min,
		"max" = transverse + firing_arc_max
	)

// used to pass mob interactions to the linked_attach_point, aka our xeno clicks on this dummy item
// and then that click interaction gets passed directly to the linked_attach_point
// for example, our normal attach point is on z-level 4, whereas our dummy attach point is on z-level 3
// if we click the dummy item on level 3, we basically have clicked the item on z-level 4, front-end wise
/obj/effect/attach_point_dummy
	name = "equipment attach point"
	desc = "A place where heavy equipment can be installed with a powerloader."
	icon = 'icons/obj/structures/machinery/omaha/misc.dmi'
	icon_state = "hardpoint_empty"
	unacidable = TRUE
	anchored = TRUE
	layer = ABOVE_TURF_LAYER
	var/obj/effect/attach_point/linked_attach_point
	/// Mirrors the installed equipment's damage without copying its other overlays.
	var/mutable_appearance/damage_overlay

/obj/effect/attach_point_dummy/omaha
	icon = 'icons/obj/structures/machinery/omaha/misc.dmi'

/obj/effect/attach_point_dummy/midway
	icon = 'icons/obj/structures/machinery/midway/misc.dmi'

/obj/effect/attach_point_dummy/Destroy()
	damage_overlay = null
	QDEL_NULL(linked_attach_point)
	return ..()

/// Equipment may already be damaged when the lower hardpoint first deploys.
/obj/effect/attach_point_dummy/proc/link_to_mount(obj/effect/attach_point/mount)
	linked_attach_point = mount
	mount.linked_bottom_point = src
	name = mount.name
	update_icon()

/obj/effect/attach_point_dummy/get_examine_text(mob/user)
	if(linked_attach_point?.installed_equipment)
		return linked_attach_point.installed_equipment.get_examine_text(user)
	if(linked_attach_point)
		return linked_attach_point.get_examine_text(user)
	return ..()

/obj/effect/attach_point_dummy/update_icon()
	var/obj/structure/dropship_equipment/equipment = linked_attach_point?.installed_equipment
	icon_state = equipment ? "hardpoint_closed" : initial(icon_state)
	var/mutable_appearance/new_overlay = equipment?.get_damage_overlay()
	if(damage_overlay == new_overlay)
		return
	if(damage_overlay)
		overlays -= damage_overlay
	damage_overlay = new_overlay
	if(damage_overlay)
		overlays += damage_overlay

/obj/effect/attach_point_dummy/attack_hand(mob/user)
	if(linked_attach_point.installed_equipment)
		return linked_attach_point.installed_equipment.attack_hand(user)
	return ..()

/obj/effect/attach_point_dummy/attackby(obj/item/I, mob/user)
	if(linked_attach_point.installed_equipment)
		if(isxeno(user))
			return linked_attach_point.installed_equipment.attack_alien(user)
		linked_attach_point.installed_equipment.attackby(I, user)
	else
		return linked_attach_point.attackby(I, user)

/obj/effect/attach_point_dummy/attack_alien(mob/living/carbon/xenomorph/current_xenomorph)
	if(linked_attach_point.installed_equipment)
		return linked_attach_point.installed_equipment.attack_alien(current_xenomorph)
	else
		return ..()

/obj/effect/attach_point_dummy/handle_tail_stab(mob/living/carbon/xenomorph/xeno, blunt_stab)
	if(linked_attach_point.installed_equipment)
		linked_attach_point.installed_equipment.handle_tail_stab(xeno, blunt_stab)
	else
		return ..()

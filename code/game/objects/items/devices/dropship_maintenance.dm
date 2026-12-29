/proc/can_service_dropship(mob/user)
	return skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED) || skillcheck(user, SKILL_PILOT, SKILL_PILOT_TRAINED)

/obj/item/device/dropship_handheld
	name = "aircraft maintenance tuner"
	desc = "Switch it on, scan damaged weapons and link it to a dropship maintenance computer. Use a screwdriver to clear stored scans."
	icon_state = "dropship_tuner"
	item_state = "dropship_tuner"
	pickup_sound = 'sound/handling/wrench_pickup.ogg'
	drop_sound = 'sound/handling/wrench_drop.ogg'
	flags_atom = FPRINT|CONDUCT
	flags_equip_slot = SLOT_WAIST
	flags_item = NOBLUDGEON
	w_class = SIZE_SMALL
	var/on = FALSE
	/// Only damage present at scan time is uploaded. Later hits need a fresh scan.
	var/list/scans

/obj/item/device/dropship_handheld/Initialize(mapload)
	. = ..()
	item_icons[WEAR_L_HAND] = 'icons/mob/humans/onmob/inhands/equipment/tools_lefthand.dmi'
	item_icons[WEAR_R_HAND] = 'icons/mob/humans/onmob/inhands/equipment/tools_righthand.dmi'
	scans = list()

/obj/item/device/dropship_handheld/Destroy()
	scans = null
	return ..()

/obj/item/device/dropship_handheld/update_icon()
	. = ..()
	overlays.Cut()
	icon_state = on ? "dropship_tuner_on" : "dropship_tuner"
	if(on && length(scans))
		var/static/mutable_appearance/scan_overlay
		if(!scan_overlay)
			scan_overlay = mutable_appearance(icon, icon_state = "+dropship_tuner_scan")
		overlays += scan_overlay

/obj/item/device/dropship_handheld/attack_self(mob/user)
	if(..())
		return TRUE
	on = !on
	to_chat(user, SPAN_NOTICE("You turn [on ? "on" : "off"] [src]."))
	playsound(src, 'sound/machines/click.ogg', 15, TRUE)
	update_icon()

/obj/item/device/dropship_handheld/attackby(obj/item/item, mob/user)
	if(!istype(item, /obj/item/tool/screwdriver))
		return ..()
	for(var/datum/dropship_antiair_damage/damage as anything in scans)
		UnregisterSignal(damage, COMSIG_PARENT_QDELETING)
	scans.Cut()
	update_icon()
	to_chat(user, SPAN_NOTICE("You clear the scans from [src]."))
	return TRUE

/obj/item/device/dropship_handheld/proc/scan(obj/structure/dropship_equipment/weapon/weapon, mob/living/user)
	if(!on)
		to_chat(user, SPAN_WARNING("Switch [src] on first."))
		return
	if(!can_service_dropship(user))
		to_chat(user, SPAN_WARNING("You don't know how to scan dropship equipment."))
		return
	if(!weapon.has_antiair_damage())
		to_chat(user, SPAN_NOTICE("No damage detected on [weapon]."))
		return
	var/obj/effect/attach_point/mount = weapon.ship_base
	var/atom/movable/target = mount?.linked_bottom_point && user.z != weapon.z ? mount.linked_bottom_point : weapon
	if(!do_after(user, 1 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, target))
		return
	if(QDELETED(weapon) || !on || weapon.ship_base != mount || user.get_active_hand() != src)
		return
	store_scan(weapon)
	playsound(src, 'sound/mecha/lowpower.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("Scan complete. [length(scans)] faults stored. Link [src] to a maintenance computer to view the repair sequence."))

/obj/item/device/dropship_handheld/proc/store_scan(obj/structure/dropship_equipment/weapon/weapon)
	for(var/datum/dropship_antiair_damage/damage as anything in weapon.antiair_damage)
		if(damage in scans)
			continue
		scans[damage] = weapon
		RegisterSignal(damage, COMSIG_PARENT_QDELETING, PROC_REF(remove_scan))
	update_icon()

/obj/item/device/dropship_handheld/proc/remove_scan(datum/dropship_antiair_damage/damage)
	SIGNAL_HANDLER
	scans -= damage
	update_icon()

/obj/item/device/dropship_handheld/proc/get_repair_data()
	var/list/repairs = list()
	for(var/datum/dropship_antiair_damage/damage as anything in scans)
		var/obj/structure/dropship_equipment/weapon/weapon = scans[damage]
		repairs += list(weapon.get_repair_data(damage))
	return repairs

/obj/item/device/dropship_computer
	name = "dropship maintenance computer"
	desc = "A portable laptop for diagnosing dropship weapon damage. Connect a powered aircraft maintenance tuner to view its scans."
	icon = 'icons/obj/structures/props/dropshipcomp.dmi'
	icon_state = "dropshipcomp_cl"
	w_class = SIZE_LARGE
	has_special_table_placement = TRUE
	var/on = FALSE
	var/datum/weakref/linked_tuner
	var/obj/item/cell/cell

/obj/item/device/dropship_computer/Initialize(mapload)
	. = ..()
	cell = new /obj/item/cell/super(src)
	if(mapload && (locate(/obj/structure/surface/table) in loc))
		table_setup = TRUE
		icon_state = "dropshipcomp_op"

/obj/item/device/dropship_computer/Destroy()
	STOP_PROCESSING(SSobj, src)
	QDEL_NULL(cell)
	linked_tuner = null
	return ..()

/obj/item/device/dropship_computer/set_to_table(obj/structure/surface/target, mob/user)
	. = ..()
	if(table_setup)
		icon_state = "dropshipcomp_op"

/obj/item/device/dropship_computer/Moved(atom/old_loc, movement_dir, forced)
	. = ..()
	if(table_setup && isturf(old_loc))
		teardown()

/obj/item/device/dropship_computer/teardown()
	. = ..()
	on = FALSE
	linked_tuner = null
	icon_state = "dropshipcomp_cl"
	set_light(0)
	STOP_PROCESSING(SSobj, src)
	playsound(src, 'sound/machines/terminal_off.ogg', 25, FALSE)

/obj/item/device/dropship_computer/process(delta_time)
	if(!cell.use(delta_time * CELLRATE))
		teardown()
		return PROCESS_KILL

/obj/item/device/dropship_computer/get_examine_text(mob/user)
	. = ..()
	. += table_setup ? "Drag it onto yourself to pack it up." : "Set it on a table to use it."
	. += "Its battery has [round(cell.percent())]% charge remaining."

/obj/item/device/dropship_computer/attack_hand(mob/living/user)
	if(!table_setup)
		return ..()
	if(!can_service_dropship(user))
		to_chat(user, SPAN_WARNING("You don't know how to use the maintenance computer."))
		return TRUE
	if(!on)
		if(!cell.charge)
			to_chat(user, SPAN_WARNING("The battery is empty."))
			return TRUE
		on = TRUE
		icon_state = "dropshipcomp_on"
		set_light(2, 2, COLOR_GREEN)
		START_PROCESSING(SSobj, src)
		playsound(src, 'sound/machines/terminal_on.ogg', 25, FALSE)
	tgui_interact(user)
	return TRUE

/obj/item/device/dropship_computer/attackby(obj/item/item, mob/user)
	if(istype(item, /obj/item/cell))
		var/obj/item/cell/replacement = item
		if(!user.drop_inv_item_to_loc(replacement, src))
			return TRUE
		cell.forceMove(get_turf(src))
		cell = replacement
		playsound(src, 'sound/machines/click.ogg', 25, TRUE)
		return TRUE
	if(!istype(item, /obj/item/device/dropship_handheld))
		return ..()
	var/obj/item/device/dropship_handheld/tuner = item
	if(!can_service_dropship(user))
		to_chat(user, SPAN_WARNING("You don't know how to transfer the scans."))
		return TRUE
	if(!on || !tuner.on)
		to_chat(user, SPAN_WARNING("Turn on both devices before linking them."))
		return TRUE
	linked_tuner = WEAKREF(tuner)
	to_chat(user, SPAN_NOTICE("You link [tuner] to [src]."))
	playsound(src, 'sound/machines/terminal_success.ogg', 50, TRUE)
	SStgui.update_uis(src)
	return TRUE

/obj/item/device/dropship_computer/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DropshipMaintenanceUI", name)
		ui.open()

/obj/item/device/dropship_computer/ui_state(mob/user)
	return GLOB.not_incapacitated_and_adjacent_state

/obj/item/device/dropship_computer/ui_status(mob/user, datum/ui_state/state)
	if(!on || !table_setup || !can_service_dropship(user))
		return UI_CLOSE
	return ..()

/obj/item/device/dropship_computer/ui_data(mob/user)
	var/obj/item/device/dropship_handheld/tuner = linked_tuner?.resolve()
	return list(
		"charge" = cell.percent(),
		"linked" = !!tuner?.on,
		"repair_list" = tuner?.on ? tuner.get_repair_data() : list(),
	)

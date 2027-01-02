// Anti air damage and repairs for dropship weapons. Field coverage and markers live in antiair_field.dm.

/// Roll once per firemission and select distinct weapons from the eligible mounts.
/datum/cas_fire_mission/proc/damage_weapons(datum/dropship_antiair_damage/damage_type)
	var/list/candidates = list()
	for(var/datum/cas_fire_mission_record/record as anything in records)
		var/obj/structure/dropship_equipment/weapon/weapon = record.weapon
		if(!QDELETED(weapon) && weapon.ship_base && weapon.can_take_antiair_damage(damage_type))
			candidates |= weapon

	if(!length(candidates))
		return FALSE
	var/hits = min(length(candidates), rand(initial(damage_type.min_weapons_hit), initial(damage_type.max_weapons_hit)))
	var/damaged = FALSE
	for(var/index in 1 to hits)
		var/obj/structure/dropship_equipment/weapon/weapon = pick_n_take(candidates)
		if(weapon.apply_antiair_damage(damage_type))
			damaged = TRUE
	return damaged

/obj/structure/dropship_equipment/weapon
	/// Oldest damage is repaired first. Each hit keeps its own deadline.
	var/list/datum/dropship_antiair_damage/antiair_damage
	/// Current damage overlay shared by the weapon and its lower mount point.
	var/mutable_appearance/antiair_overlay

/obj/structure/dropship_equipment/weapon/Destroy()
	QDEL_LIST(antiair_damage)
	antiair_overlay = null
	return ..()

/obj/structure/dropship_equipment/weapon/get_damage_overlay()
	return antiair_overlay

/// Fixed guns can only receive faults that can be serviced in place.
/obj/structure/dropship_equipment/weapon/proc/can_take_antiair_damage(datum/dropship_antiair_damage/damage_type)
	return ispath(damage_type, /datum/dropship_antiair_damage) && (detachable || !initial(damage_type.requires_dismount))

/// Apply a repairable hit directly, regardless of the firing weapon, field or faction.
/obj/structure/dropship_equipment/weapon/proc/apply_antiair_damage(damage_type)
	if(!can_take_antiair_damage(damage_type))
		return
	var/datum/dropship_antiair_damage/damage = new damage_type(src)
	if(QDELETED(damage))
		return
	LAZYADD(antiair_damage, damage)
	update_antiair_overlay()
	damage.on_hit(src)
	return damage

/obj/structure/dropship_equipment/weapon/proc/finish_repair(datum/dropship_antiair_damage/damage)
	LAZYREMOVE(antiair_damage, damage)
	qdel(damage)
	update_antiair_overlay()

/// Both hardpoints show the strongest outstanding hit with a visible effect.
/obj/structure/dropship_equipment/weapon/proc/update_antiair_overlay()
	var/datum/dropship_antiair_damage/strongest
	for(var/datum/dropship_antiair_damage/damage as anything in antiair_damage)
		if(damage.overlay_state && (!strongest || damage.overlay_priority > strongest.overlay_priority))
			strongest = damage
	var/mutable_appearance/new_overlay = strongest?.get_overlay()
	if(antiair_overlay == new_overlay)
		return
	if(antiair_overlay)
		overlays -= antiair_overlay
	antiair_overlay = new_overlay
	if(antiair_overlay)
		overlays += antiair_overlay
	ship_base?.linked_bottom_point?.update_icon()

/obj/structure/dropship_equipment/weapon/proc/has_antiair_damage()
	return !!length(antiair_damage)

/obj/structure/dropship_equipment/weapon/proc/get_next_repair()
	return LAZYACCESS(antiair_damage, 1)

/// Repair order is FIFO, but a later fault may destroy the weapon sooner.
/obj/structure/dropship_equipment/weapon/proc/get_earliest_damage_deadline()
	var/deadline
	for(var/datum/dropship_antiair_damage/damage as anything in antiair_damage)
		if(!isnull(damage.expires_at) && (isnull(deadline) || damage.expires_at < deadline))
			deadline = damage.expires_at
	return deadline

/obj/structure/dropship_equipment/weapon/can_reload(mob/user)
	for(var/datum/dropship_antiair_damage/damage as anything in antiair_damage)
		if(damage.blocks_reload)
			if(user)
				to_chat(user, SPAN_WARNING("Repair the damage on [src] before reloading it!"))
			return FALSE
	return ..()

/obj/structure/dropship_equipment/weapon/proc/can_fire(mob/user)
	for(var/datum/dropship_antiair_damage/damage as anything in antiair_damage)
		if(damage.blocks_firing)
			if(user)
				to_chat(user, SPAN_WARNING("Repair the damage on [src] before firing it!"))
			return FALSE
	return TRUE

/obj/structure/dropship_equipment/weapon/proc/get_repair_data(datum/dropship_antiair_damage/damage)
	var/list/steps = list()
	for(var/datum/dropship_repair_step/step as anything in damage.repair_steps)
		steps += step.get_description()
	return list(
		"id" = REF(damage),
		"damage_name" = damage.name,
		"shuttle_name" = linked_shuttle?.name || damage.shuttle_name,
		"equipment_name" = name,
		"mount_point" = ship_base?.attach_id,
		"original_mount_point" = damage.original_mount,
		"steps" = steps,
		"completed_steps" = damage.completed_steps,
		"remaining" = isnull(damage.expires_at) ? null : max(0, damage.expires_at - world.time),
		"next_repair" = get_next_repair() == damage,
		"requires_dismount" = damage.requires_dismount,
		"blocks_reload" = damage.blocks_reload,
		"blocks_firing" = damage.blocks_firing,
	)

/obj/structure/dropship_equipment/weapon/attackby(obj/item/item, mob/living/user)
	if(istype(item, /obj/item/device/dropship_handheld))
		var/obj/item/device/dropship_handheld/tuner = item
		tuner.scan(src, user)
		return TRUE
	var/datum/dropship_antiair_damage/damage = get_next_repair()
	if(!damage || !damage.accepts_tool(item))
		return ..()
	// Keep ordinary hull welding available unless this weld can advance the repair sequence.
	if(iswelder(item) && health < initial(health) && !damage.can_advance(src, item))
		return ..()
	if(ship_base && damage.requires_dismount)
		to_chat(user, SPAN_WARNING("You must uninstall [src] before attempting repairs."))
		return TRUE
	if(!can_service_dropship(user))
		to_chat(user, SPAN_WARNING("You lack the training to repair dropship equipment."))
		return TRUE
	damage.repair(src, item, user)
	return TRUE

/datum/dropship_antiair_damage
	/// Damage name shown in maintenance scans.
	var/name = "Anti-air damage"
	/// Minimum number of weapons hit per firemission, limited by eligible mounts.
	var/min_weapons_hit = 1
	/// Maximum number of weapons hit. Set equal to min_weapons_hit for a fixed count.
	var/max_weapons_hit = 2
	/// Icon state in dropship_damage.dmi. Leave null for damage with no visible effect.
	var/overlay_state
	/// Higher values take precedence when several faults have visible effects.
	var/overlay_priority = 0
	/// Time from impact until the weapon is destroyed. Leave null for faults without a deadline.
	var/lifetime
	/// Time added to this fault's deadline after any successful repair step on the weapon.
	var/repair_extension = 0
	/// Requires removal before repair and prevents fixed weapons from receiving this fault.
	var/requires_dismount = TRUE
	/// Prevents reloading until this fault is repaired.
	var/blocks_reload = TRUE
	/// Prevents firing until this fault is repaired.
	var/blocks_firing = FALSE
	/// Number of distinct steps drawn from get_repair_options().
	var/step_count = 3
	/// Ordered sequence chosen once when this fault is applied.
	var/list/repair_steps
	/// Number of steps already completed in this sequence.
	var/completed_steps = 0
	/// Prevents two technicians from attempting the same step at once.
	var/repairing = FALSE
	/// Deadline in world.time, including any time gained through repairs.
	var/expires_at
	/// Mount ID at impact so scans can identify the original hardpoint after removal.
	var/original_mount
	/// Dropship name at impact, used when the weapon is no longer linked to a shuttle.
	var/shuttle_name

/datum/dropship_antiair_damage/New(obj/structure/dropship_equipment/weapon/weapon)
	. = ..()
	original_mount = weapon.ship_base?.attach_id
	shuttle_name = weapon.linked_shuttle?.name
	repair_steps = build_repair_steps()
	if(!length(repair_steps))
		stack_trace("[type] requires a positive whole step_count no greater than the available repair options (got [step_count]).")
		qdel(src)
		return
	if(!isnull(lifetime))
		expires_at = world.time + lifetime
		addtimer(CALLBACK(src, PROC_REF(expire), weapon), lifetime)

// REPAIR OPTIONS AND SEQUENCES FOR ANTI AIR DAMAGE

/// Override this to customize the pool of repair steps for a damage type.
/// Pool of available tools that is selected from for repair steps. The amount selected is determined by step_count.
/datum/dropship_antiair_damage/proc/get_repair_options()
	RETURN_TYPE(/list)
	var/static/list/options = list(
		new /datum/dropship_repair_step/welding,
		new /datum/dropship_repair_step/screwdriver,
		new /datum/dropship_repair_step/wrench,
		new /datum/dropship_repair_step/wiring,
		new /datum/dropship_repair_step/crowbar,
	)
	return options

/datum/dropship_antiair_damage/proc/build_repair_steps()
	var/list/options = get_repair_options()
	if(!isnum(step_count) || step_count < 1 || step_count > length(options) || step_count != round(step_count))
		return null
	var/list/choices = options.Copy()
	var/list/steps = list()
	for(var/index in 1 to step_count)
		steps += pick_n_take(choices)
	return steps

/datum/dropship_antiair_damage/proc/accepts_tool(obj/item/tool)
	for(var/datum/dropship_repair_step/step as anything in get_repair_options())
		if(istype(tool, step.tool_type))
			return TRUE
	return FALSE

/datum/dropship_antiair_damage/proc/can_advance(obj/structure/dropship_equipment/weapon/weapon, obj/item/tool)
	var/datum/dropship_repair_step/step = repair_steps[completed_steps + 1]
	return (!requires_dismount || !weapon.ship_base) && istype(tool, step.tool_type)

/datum/dropship_antiair_damage/proc/get_overlay()
	var/static/list/damage_overlays = list()
	if(!damage_overlays[overlay_state])
		var/mutable_appearance/effect = mutable_appearance('icons/obj/structures/props/dropship/dropship_damage.dmi', overlay_state)
		effect.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		damage_overlays[overlay_state] = effect
	return damage_overlays[overlay_state]

/datum/dropship_antiair_damage/proc/on_hit(obj/structure/dropship_equipment/weapon/weapon)
	weapon.visible_message(SPAN_DANGER("[weapon] is hit by anti-air fire!"))

/datum/dropship_antiair_damage/proc/on_destruction(obj/structure/dropship_equipment/weapon/weapon)
	weapon.visible_message(SPAN_DANGER("[weapon] falls apart from the damage!"))

/datum/dropship_antiair_damage/proc/expire(obj/structure/dropship_equipment/weapon/weapon)
	if(isnull(expires_at) || QDELETED(weapon) || !(src in weapon.antiair_damage))
		return
	// Successful repairs may have extended the deadline since this timer started.
	if(world.time < expires_at)
		addtimer(CALLBACK(src, PROC_REF(expire), weapon), expires_at - world.time)
		return
	if(istype(weapon.loc, /obj/item/powerloader_clamp))
		var/obj/item/powerloader_clamp/clamp = weapon.loc
		clamp.loaded = null
		clamp.update_icon()
	on_destruction(weapon)
	qdel(weapon)

/datum/dropship_antiair_damage/proc/repair(obj/structure/dropship_equipment/weapon/weapon, obj/item/tool, mob/living/user)
	if(repairing || user.action_busy || weapon.get_next_repair() != src || (requires_dismount && weapon.ship_base))
		return
	var/datum/dropship_repair_step/step = repair_steps[completed_steps + 1]
	var/obj/effect/attach_point/mount = weapon.ship_base
	repairing = TRUE
	var/success = do_after(user, step.duration * user.get_skill_duration_multiplier(SKILL_ENGINEER), INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, weapon)
	repairing = FALSE
	if(!success || QDELETED(src) || QDELETED(weapon) || weapon.ship_base != mount || weapon.get_next_repair() != src || user.get_active_hand() != tool)
		return
	if(!can_advance(weapon, tool))
		to_chat(user, SPAN_WARNING("That's the wrong tool for this step."))
		return
	if(!step.complete(weapon, tool, user))
		return
	playsound(weapon, step.tool_sound, 25, TRUE)
	completed_steps++
	// Every timed fault decides how much time it gains, even while another fault is being repaired.
	for(var/datum/dropship_antiair_damage/damage as anything in weapon.antiair_damage)
		if(!isnull(damage.expires_at))
			damage.expires_at += damage.repair_extension
	to_chat(user, SPAN_NOTICE("You complete repair step [completed_steps] of [length(repair_steps)] on [weapon]."))
	if(completed_steps == length(repair_steps))
		weapon.finish_repair(src)
		to_chat(user, SPAN_NOTICE(weapon.has_antiair_damage() ? "Another section still needs repairs." : "All damage has been repaired."))

// DAMAGE TYPES FOR ANTI AIR

/datum/dropship_antiair_damage/corrosion
	name = "Corrosive acid"
	lifetime = 3 MINUTES
	repair_extension = 10 SECONDS
	overlay_state = "acid_normal"
	overlay_priority = CORROSION_REGULAR

/datum/dropship_antiair_damage/corrosion/weak
	overlay_state = "acid_weak"
	overlay_priority = CORROSION_WEAK

/datum/dropship_antiair_damage/corrosion/strong
	overlay_state = "acid_strong"
	overlay_priority = CORROSION_STRONG

/datum/dropship_antiair_damage/corrosion/on_hit(obj/structure/dropship_equipment/weapon/weapon)
	weapon.visible_message(SPAN_DANGER("Acid begins eating through [weapon]!"))

/datum/dropship_antiair_damage/corrosion/on_destruction(obj/structure/dropship_equipment/weapon/weapon)
	playsound(get_turf(weapon), "acid_hit", 25, TRUE)
	weapon.visible_message(SPAN_DANGER("[weapon] crumbles as the acid eats through its frame!"))

/// Tool requirements and safety checks are shared by all damage types using this step.
/datum/dropship_repair_step
	/// Required tool type. Its initial name is the default description in maintenance scans.
	var/obj/item/tool_type
	/// Sound played when the technician completes this step.
	var/tool_sound
	/// Base time to perform this step before applying the technician's engineering skill.
	var/duration = 5 SECONDS

/datum/dropship_repair_step/proc/get_description()
	return initial(tool_type.name)

/datum/dropship_repair_step/proc/complete(obj/structure/dropship_equipment/weapon/weapon, obj/item/tool, mob/living/user)
	return TRUE

/datum/dropship_repair_step/screwdriver
	tool_type = /obj/item/tool/screwdriver
	tool_sound = 'sound/items/Screwdriver.ogg'

/datum/dropship_repair_step/wrench
	tool_type = /obj/item/tool/wrench
	tool_sound = 'sound/items/Ratchet.ogg'

/datum/dropship_repair_step/crowbar
	tool_type = /obj/item/tool/crowbar
	tool_sound = 'sound/items/Crowbar.ogg'

/datum/dropship_repair_step/welding
	tool_type = /obj/item/tool/weldingtool
	tool_sound = 'sound/items/Welder.ogg'

/datum/dropship_repair_step/welding/get_description()
	return "[..()] (wear eye protection)"

/datum/dropship_repair_step/welding/complete(obj/structure/dropship_equipment/weapon/weapon, obj/item/tool/weldingtool/welder, mob/living/user)
	if(!welder.welding)
		to_chat(user, SPAN_WARNING("Activate the welder first!"))
		return FALSE
	welder.eyecheck(user)
	return TRUE

/datum/dropship_repair_step/wiring
	tool_type = /obj/item/tool/wirecutters
	tool_sound = 'sound/items/Wirecutter.ogg'

/datum/dropship_repair_step/wiring/complete(obj/structure/dropship_equipment/weapon/weapon, obj/item/tool, mob/living/user)
	if(user.electrocute_act(10, weapon))
		to_chat(user, SPAN_DANGER("The exposed wiring shocks you!"))
		return FALSE
	var/datum/effect_system/spark_spread/sparks = new
	sparks.set_up(5, TRUE, weapon.loc)
	sparks.start()
	return TRUE

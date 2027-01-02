/obj/effect/firemission_guidance
	invisibility = 101
	var/list/mob/users
	var/camera_width = 11
	var/camera_height = 11
	var/view_range = 7

/obj/effect/firemission_guidance/New()
	..()
	users = list()

/obj/effect/firemission_guidance/Destroy(force)
	. = ..()
	users = null

/obj/effect/firemission_guidance/proc/can_use()
	return TRUE

/obj/effect/firemission_guidance/proc/isXRay()
	return FALSE

/obj/effect/firemission_guidance/proc/updateCameras(atom/target)
	SEND_SIGNAL(target, COMSIG_CAMERA_SET_TARGET, src, camera_width, camera_height)

/obj/effect/firemission_guidance/proc/clearCameras(atom/target)
	SEND_SIGNAL(target, COMSIG_CAMERA_CLEAR)

/datum/cas_fire_mission
	var/mission_length = 3 //can be 3,4,6 or 12
	var/list/datum/cas_fire_mission_record/records = list()
	var/obj/structure/dropship_equipment/weapon/error_weapon
	var/name = "Unnamed Firemission"

/datum/cas_fire_mission/ui_data(mob/user)
	. = list()
	.["name"] = sanitize(copytext(name, 1, MAX_MESSAGE_LEN))
	.["mission_length"] = mission_length
	.["records"] = list()
	for(var/datum/cas_fire_mission_record/record as anything in records)
		.["records"] += list(record.ui_data(user))

/datum/cas_fire_mission/proc/clear_firemission_reticles(list/firemission_reticles)
	for(var/obj/effect/overlay/temp/dropship_reticle/firemission/reticle as anything in firemission_reticles)
		if(reticle)
			qdel(reticle)
	firemission_reticles.Cut()

/datum/cas_fire_mission/proc/build_new_record(obj/structure/dropship_equipment/weapon/weapon, fire_length, list/saved_equipment_configs = null)
	var/datum/cas_fire_mission_record/record = new()
	record.weapon = weapon
	record.offsets = new /list(fire_length)

	var/list/mission_configs = saved_equipment_configs?[src]
	var/list/saved_offsets = mission_configs?[get_equipment_config_key(weapon)]
	if(!saved_offsets)
		saved_offsets = mission_configs?[get_equipment_config_key(weapon, fallback = TRUE)]

	for(var/idx = 1; idx <= fire_length; idx++)
		if(saved_offsets && idx <= length(saved_offsets))
			record.offsets[idx] = saved_offsets[idx]
		else
			record.offsets[idx] = "-"
	records += record

/datum/cas_fire_mission/proc/update_weapons(list/obj/structure/dropship_equipment/weapon/weapons, fire_length, list/saved_equipment_configs = null)
	var/list/datum/cas_fire_mission_record/bad_records = list()
	var/list/obj/structure/dropship_equipment/weapon/missing_weapons = list()

	var/list/mission_configs = saved_equipment_configs?[src]
	if(saved_equipment_configs)
		for(var/datum/cas_fire_mission_record/record as anything in records)
			if(record.weapon?.ship_base?.attach_id)
				var/record_attach_id = record.weapon.ship_base.attach_id
				for(var/obj/structure/dropship_equipment/weapon/weapon as anything in weapons)
					if(weapon?.ship_base?.attach_id == record_attach_id)
						var/old_ammo = record.weapon?.ammo_equipped?.name || "No Ammo"
						var/new_ammo = weapon?.ammo_equipped?.name || "No Ammo"
						if(old_ammo != new_ammo)
							if(!mission_configs)
								mission_configs = list()
								saved_equipment_configs[src] = mission_configs
							mission_configs[get_equipment_config_key(record.weapon, old_ammo)] = record.offsets.Copy()
						break

	for(var/datum/cas_fire_mission_record/record as anything in records)
		var/found = FALSE
		if(record.weapon?.ship_base?.attach_id)
			var/record_attach_id = record.weapon.ship_base.attach_id
			for(var/obj/structure/dropship_equipment/weapon/weapon as anything in weapons)
				if(weapon?.ship_base?.attach_id == record_attach_id)
					var/old_ammo = record.weapon?.ammo_equipped?.name || "No Ammo"
					var/new_ammo = weapon?.ammo_equipped?.name || "No Ammo"
					record.weapon = weapon
					if(old_ammo != new_ammo && saved_equipment_configs)
						var/list/saved_offsets = mission_configs?[get_equipment_config_key(weapon, new_ammo)]
						if(!saved_offsets)
							saved_offsets = mission_configs?[get_equipment_config_key(weapon, fallback = TRUE)]

						if(saved_offsets)
							for(var/idx = 1; idx <= length(record.offsets); idx++)
								if(idx <= length(saved_offsets))
									record.offsets[idx] = saved_offsets[idx]
								else
									record.offsets[idx] = "-"
						else
							for(var/idx = 1; idx <= length(record.offsets); idx++)
								record.offsets[idx] = "-"

					found = TRUE
					break
		if(!found)
			bad_records.Add(record)
	for(var/obj/structure/dropship_equipment/weapon/weapon as anything in weapons)
		var/found = FALSE
		if(weapon?.ship_base?.attach_id)
			var/weapon_attach_id = weapon.ship_base.attach_id
			for(var/datum/cas_fire_mission_record/record as anything in records)
				if(record.weapon?.ship_base?.attach_id == weapon_attach_id)
					found = TRUE
					break
		if(!found)
			missing_weapons.Add(weapon)
	for(var/datum/cas_fire_mission_record/record as anything in bad_records)
		records -= record
	for(var/obj/structure/dropship_equipment/weapon/weapon as anything in missing_weapons)
		build_new_record(weapon, fire_length, saved_equipment_configs)

/datum/cas_fire_mission/proc/get_equipment_config_key(obj/structure/dropship_equipment/weapon/weapon, ammo_name, fallback = FALSE)
	if(fallback)
		return "[weapon.type]_[weapon.ship_base.attach_id]_fallback"
	return "[weapon.type]_[weapon.ship_base.attach_id]_[ammo_name || weapon.ammo_equipped?.name || "No Ammo"]"

/datum/cas_fire_mission/proc/record_for_weapon(weapon_id)
	for(var/datum/cas_fire_mission_record/record as anything in records)
		if(record.weapon.ship_base.attach_id == weapon_id)
			return record
	return null

/datum/cas_fire_mission/proc/check(obj/structure/machinery/computer/dropship_weapons/linked_console)
	error_weapon = null
	if(length(records) == 0)
		return FIRE_MISSION_ALL_GOOD //I mean yes... but why?

	for(var/datum/cas_fire_mission_record/record in records)
		error_weapon = record.weapon
		if(!istype(record))
			return FIRE_MISSION_CODE_ERROR //What the fuck?
		if(!record.weapon.ship_base)
			return FIRE_MISSION_WEAPON_REMOVED //Someone disconnected it
		if(record.weapon.linked_console != linked_console)
			return FIRE_MISSION_WEAPON_REMOVED //Someone installed it on a different dropship

		var/limits = record.get_offsets()
		var/min
		var/max
		if(limits)
			min = limits["min"]
			max = limits["max"]
		var/cd = 0
		var/ammo_left = 0
		if(record.weapon.ammo_equipped)
			ammo_left = record.weapon.ammo_equipped.ammo_count
		var/i
		if(!record.offsets)
			continue
		for(i=1,i<=length(record.offsets),i++)
			if(cd > 0)
				cd--
			if(record.offsets[i] == null || record.offsets[i] == "-")
				continue
			if(record.offsets[i]<min || record.offsets[i]>max)
				return FIRE_MISSION_BAD_OFFSET
			if(cd > 0)
				return FIRE_MISSION_BAD_COOLDOWN
			if(!record.weapon.ammo_equipped)
				return FIRE_MISSION_WEAPON_OUT_OF_AMMO
			if(!record.weapon.can_fire() || record.weapon.ammo_equipped.fire_mission_delay == 0)
				return FIRE_MISSION_WEAPON_UNUSABLE
			ammo_left -= record.weapon.ammo_equipped.ammo_used_per_firing
			if(ammo_left < 0)
				return FIRE_MISSION_WEAPON_OUT_OF_AMMO
			cd = record.weapon.ammo_equipped.fire_mission_delay
		error_weapon = null

	return FIRE_MISSION_ALL_GOOD//should be ok now

/datum/cas_fire_mission/proc/error_message(code_id)
	if(code_id == FIRE_MISSION_ALL_GOOD)
		return "All checks passed."
	if(code_id == FIRE_MISSION_CODE_ERROR)
		return "System error. Call Tech Support or create Fire Mission from scratch."
	if(!istype(error_weapon))
		return "Error or Fire Mission is outdated. Create Fire Mission from scratch if error persists."
	var/weapon_string = "[error_weapon.name]"
	if(error_weapon.ammo_equipped)
		weapon_string += " ([error_weapon.ammo_equipped.ammo_count]/[error_weapon.ammo_equipped.max_ammo_count])"
	if(error_weapon.ship_base)
		weapon_string += " mounted on [error_weapon.ship_base.name]"

	if(code_id == FIRE_MISSION_BAD_COOLDOWN)
		return "Weapon [weapon_string] requires interval of [error_weapon.ammo_equipped.fire_mission_delay] time units per shot."
	if(code_id == FIRE_MISSION_BAD_OFFSET)
		// Change this to using weapon's when it is implemented
		var/obj/effect/attach_point/weapon/AW = error_weapon.ship_base
		if(!istype(AW))
			. = "Internal error: [weapon_string] hardpoint invalid."
			CRASH("CASFM-CHECK-01: Weapon attached to invalid hardpoint")
		var/list/allowed_offsets = AW.get_offsets()
		if(!allowed_offsets)
			. = "Internal error: [weapon_string] offsets invalid."
			CRASH("CASFM-CHECK-02: Weapon reported offsets invalid")
		return "Weapon hardpoint of [weapon_string] only allows gimbal offset between [allowed_offsets["min"]] and [allowed_offsets["max"]]."
	if(code_id == FIRE_MISSION_WEAPON_REMOVED)
		return "Weapon [weapon_string] is no longer located on this dropship."
	if(code_id == FIRE_MISSION_WEAPON_UNUSABLE)
		if(!error_weapon.can_fire())
			return "Weapon [weapon_string] must be repaired before firing."
		return "Weapon [weapon_string] is loaded with ammunition too dangerous to be used in Fire Mission."
	if(code_id == FIRE_MISSION_WEAPON_OUT_OF_AMMO)
		return "Weapon [weapon_string] has not enough ammunition to complete this Fire Mission."
	return "Unknown Error"

/// rectangle minimap area for firemission
/datum/cas_fire_mission/proc/get_tacmap_rectangle(direction)
	if(mission_length < 1 || !(direction in GLOB.cardinals))
		return null
	var/min_gimbal
	var/max_gimbal
	for(var/datum/cas_fire_mission_record/record as anything in records)
		var/active = FALSE
		for(var/offset in record.offsets)
			if(isnum(offset))
				active = TRUE
				break
		if(!active)
			continue
		var/list/limits = record.get_offsets()
		if(!limits)
			continue
		min_gimbal = isnull(min_gimbal) ? limits["min"] : min(min_gimbal, limits["min"])
		max_gimbal = isnull(max_gimbal) ? limits["max"] : max(max_gimbal, limits["max"])
	if(isnull(min_gimbal))
		return null
	var/last_tile = mission_length - 1
	switch(direction)
		if(NORTH)
			return list("min_x" = min_gimbal, "max_x" = max_gimbal, "min_y" = 0, "max_y" = last_tile)
		if(SOUTH)
			return list("min_x" = -max_gimbal, "max_x" = -min_gimbal, "min_y" = -last_tile, "max_y" = 0)
		if(EAST)
			return list("min_x" = 0, "max_x" = last_tile, "min_y" = -max_gimbal, "max_y" = -min_gimbal)
		if(WEST)
			return list("min_x" = -last_tile, "max_x" = 0, "min_y" = min_gimbal, "max_y" = max_gimbal)

/// Returns a list of all turfs that will be targeted by this firemission, before any shots are fired
/datum/cas_fire_mission/proc/get_all_target_turfs(initial_turf, direction, steps)
	if(!initial_turf || !steps || !length(records))
		return list()

	var/list/turf/target_turfs = list()
	var/turf/current_turf = initial_turf
	var/tally_step = steps / mission_length
	var/next_step = tally_step
	var/sx = 0
	var/sy = 0

	switch(direction)
		if(NORTH)
			sx = 1
			sy = 0
		if(SOUTH)
			sx = -1
			sy = 0
		if(EAST)
			sx = 0
			sy = -1
		if(WEST)
			sx = 0
			sy = 1

	for(var/step = 1; step <= steps; step++)
		if(step > next_step)
			current_turf = get_step(current_turf, direction)
			next_step += tally_step
		for(var/datum/cas_fire_mission_record/record as anything in records)
			if(length(record.offsets) < step || record.offsets[step] == null || record.offsets[step] == "-")
				continue
			var/offset = record.offsets[step]
			var/turf/shootloc = locate(current_turf.x + sx*offset, current_turf.y + sy*offset, current_turf.z)
			if(shootloc && !(shootloc in target_turfs))
				target_turfs += shootloc
	return target_turfs

/// Ignore mounted weapons with no scheduled shots
/datum/cas_fire_mission/proc/can_fire_during_transport()
	for(var/datum/cas_fire_mission_record/record as anything in records)
		for(var/offset in record.offsets)
			if(isnull(offset) || offset == "-")
				continue
			if(!record.weapon?.transport_firemission_allowed)
				return FALSE
	return TRUE

/datum/cas_fire_mission/proc/execute_firemission(obj/structure/machinery/computer/dropship_weapons/linked_console, turf/initial_turf, direction = NORTH, steps = 12, step_delay = 3, datum/cas_fire_envelope/envelope = null, mob/user)
	if(initial_turf == null || check(linked_console) != FIRE_MISSION_ALL_GOOD)
		return FIRE_MISSION_NOT_EXECUTABLE

	var/antiair_hit = FALSE
	var/list/all_firemission_reticles = list()
	var/list/all_target_turfs = get_all_target_turfs(initial_turf, direction, steps)
	for(var/turf/impact_turf as anything in all_target_turfs)
		if(impact_turf)
			var/obj/effect/overlay/temp/dropship_reticle/firemission/firemission_reticle = new /obj/effect/overlay/temp/dropship_reticle/firemission(impact_turf)
			all_firemission_reticles += firemission_reticle
			if(GLOB.huds[MOB_HUD_DROPSHIP])
				for(var/mob/hud_user as anything in GLOB.huds[MOB_HUD_DROPSHIP].hudusers)
					if(hud_user)
						firemission_reticle.update_visibility_for_mob(hud_user)

	var/turf/current_turf = initial_turf
	var/tally_step = steps / mission_length //how much shots we need before moving to next turf
	var/next_step = tally_step //when we move to next turf
	var/sx = 0
	var/sy = 0 //perpendicular multiplication

	switch(direction)
		if(NORTH) //default direction
			sx = 1
			sy = 0
		if(SOUTH)
			sx = -1
			sy = 0
		if(EAST)
			sx = 0
			sy = -1
		if(WEST)
			sx = 0
			sy = 1
	var/step = 1
	for(step = 1; step<=steps; step++)
		if(envelope?.transport_deadline && !envelope.can_continue_transport_firemission(src))
			clear_firemission_reticles(all_firemission_reticles)
			return FIRE_MISSION_NOT_EXECUTABLE
		if(step > next_step)
			current_turf = get_step(current_turf, direction)
			next_step += tally_step
			if(envelope)
				envelope.change_current_loc(current_turf)
		var/datum/cas_fire_mission_record/item
		for(item in records)
			if(length(item.offsets) < step || item.offsets[step] == null || item.offsets[step]=="-")
				continue
			var/offset = item.offsets[step]
			if (current_turf == null)
				clear_firemission_reticles(all_firemission_reticles)
				return -1
			var/turf/shootloc = locate(current_turf.x + sx*offset, current_turf.y + sy*offset, current_turf.z)
			var/area/area = get_area(shootloc)
			if(!antiair_hit)
				var/datum/antiair_field/field = shootloc?.get_antiair_field(ANTIAIR_DAMAGE_WEAPONS)
				if(field && damage_weapons(field.damage_type))
					antiair_hit = TRUE
					field.announce_hit(shootloc, linked_console)
			if(item.weapon?.ammo_equipped && shootloc && !CEILING_IS_PROTECTED(area?.ceiling, CEILING_PROTECTION_TIER_3) && !protected_by_pylon(TURF_PROTECTION_CAS, shootloc))
				item.weapon.open_fire_firemission(shootloc, user)
		sleep(step_delay)
	clear_firemission_reticles(all_firemission_reticles)

	return FIRE_MISSION_ALL_GOOD


/**
 * Used only in the simulation room, proper tracking is done in the add_user_to_tracking envelop.
 * This shouldn't be used in any other procs.
 */
/datum/cas_fire_mission/proc/add_user_to_sim_tracking(mob/living/user, obj/effect/firemission_guidance/guidance)

	var/mob/tracked_user = user
	if(!tracked_user.client || !guidance)
		return

	tracked_user.reset_view(guidance)
	if(!(user in guidance.users))
		guidance.users += tracked_user

// Used only in the simulator room for testing firemissions. Seemed better to just to copy here.
/datum/cas_fire_mission/proc/simulate_execute_firemission(obj/structure/machinery/computer/dropship_weapons/linked_console, turf/initial_turf, mob/living/user, direction = NORTH, steps = 12, step_delay = 3)
	if(!initial_turf)
		return FIRE_MISSION_NOT_EXECUTABLE

	var/obj/effect/firemission_guidance/guidance = new()

	guidance.forceMove(locate(initial_turf.x,initial_turf.y, initial_turf.z))

	add_user_to_sim_tracking(user, guidance)
	var/turf/current_turf = initial_turf
	var/tally_step = steps / mission_length //how much shots we need before moving to next turf
	var/next_step = tally_step //when we move to next turf
	var/sx = 0
	var/sy = 0 //perpendicular multiplication

	switch(direction)
		if(NORTH) //default direction
			sx = 1
			sy = 0
		if(SOUTH)
			sx = -1
			sy = 0
		if(EAST)
			sx = 0
			sy = -1
		if(WEST)
			sx = 0
			sy = 1
	for(var/step in 1 to steps)
		if(step > next_step)
			current_turf = get_step(current_turf,direction)
			next_step += tally_step
		var/datum/cas_fire_mission_record/item
		for(item in records)
			if(length(item.offsets) < step || item.offsets[step] == null || item.offsets[step] == "-")
				continue
			var/offset = item.offsets[step]
			var/turf/shootloc = locate(current_turf.x + sx*offset, current_turf.y + sy*offset, current_turf.z)
			item.weapon.open_simulated_fire_firemission(shootloc)
			guidance.forceMove(locate(initial_turf.x,initial_turf.y + step, initial_turf.z))
		sleep(step_delay)

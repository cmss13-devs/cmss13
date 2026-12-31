


//FLAMETHROWER

/obj/item/weapon/gun/flamer
	name = "\improper core flamer item"
	desc = "You shouldn't have this, report how you got this item on GitHub."
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/USCM/flamers.dmi'
	icon_state = "m240"
	item_state = "m240"
	item_icons = list(
		WEAR_BACK = 'icons/mob/humans/onmob/clothing/back/guns_by_type/flamers.dmi',
		WEAR_WAIST = 'icons/mob/humans/onmob/clothing/belts/guns.dmi',
		WEAR_J_STORE = 'icons/mob/humans/onmob/clothing/suit_storage/guns_by_type/flamers.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/flamers_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/flamers_righthand.dmi',
	)
	mouse_pointer = 'icons/effects/mouse_pointer/flamer_mouse.dmi'

	unload_sound = 'sound/weapons/handling/flamer_unload.ogg'
	reload_sound = 'sound/weapons/handling/flamer_reload.ogg'
	dry_fire_sound = list('sound/weapons/flamer_dryfire1.ogg', 'sound/weapons/flamer_dryfire2.ogg')
	fire_sound = ""

	var/ignite_sound = 'sound/weapons/handling/flamer_ignition.ogg'
	var/extinguish_sound = 'sound/weapons/handling/flamer_ignition.ogg'

	flags_equip_slot = SLOT_BACK
	w_class = SIZE_LARGE
	force = 15
	aim_slowdown = SLOWDOWN_ADS_INCINERATOR
	current_mag = /obj/item/ammo_magazine/flamer_tank
	var/fuel_pressure = 1 //Pressure setting of the attached fueltank, controls how much fuel is used per tile
	var/max_range = 9 //9 tiles, 7 is screen range, controlled by the type of napalm in the canister. We max at 9 since diagonal bullshit.

	attachable_allowed = list( //give it some flexibility.
		/obj/item/attachable/flashlight,
		/obj/item/attachable/flashlight/under_barrel,
		/obj/item/attachable/magnetic_harness,
		/obj/item/attachable/attached_gun/extinguisher,
		/obj/item/attachable/attached_gun/flamer_nozzle,
	)
	flags_gun_features = GUN_UNUSUAL_DESIGN|GUN_WIELDED_FIRING_ONLY|GUN_TRIGGER_SAFETY|GUN_AMMO_COUNTER
	gun_category = GUN_CATEGORY_HEAVY


/obj/item/weapon/gun/flamer/Initialize(mapload, spawn_empty)
	. = ..()
	update_icon()
	ADD_TRAIT(src, TRAIT_IGNITER, TRAIT_SOURCE_INHERENT)

/obj/item/weapon/gun/flamer/check_can_ignite()
	if(!(flags_gun_features & GUN_TRIGGER_SAFETY))
		return TRUE
	return ..()

/obj/item/weapon/gun/flamer/set_gun_attachment_offsets()
	attachable_offset = list("muzzle_x" = 0, "muzzle_y" = 0, "rail_x" = 11, "rail_y" = 20, "under_x" = 21, "under_y" = 14, "stock_x" = 0, "stock_y" = 0)

/obj/item/weapon/gun/flamer/x_offset_by_attachment_type(attachment_type)
	switch(attachment_type)
		if(/obj/item/attachable/flashlight)
			return 8
	return 0

/obj/item/weapon/gun/flamer/y_offset_by_attachment_type(attachment_type)
	switch(attachment_type)
		if(/obj/item/attachable/flashlight)
			return -1
	return 0

/obj/item/weapon/gun/flamer/set_gun_config_values()
	..()
	set_fire_delay(FIRE_DELAY_TIER_5 * 5)

/obj/item/weapon/gun/flamer/unique_action(mob/user)
	toggle_gun_safety()

/obj/item/weapon/gun/flamer/gun_safety_handle(mob/user)
	to_chat(user, SPAN_NOTICE("You [SPAN_BOLD(flags_gun_features & GUN_TRIGGER_SAFETY ? "extinguish" : "ignite")] the pilot light."))
	playsound(user, flags_gun_features & GUN_TRIGGER_SAFETY ? extinguish_sound : ignite_sound, 25, 1)
	update_icon()

/obj/item/weapon/gun/flamer/get_examine_text(mob/user)
	. = ..()
	if(current_mag)
		. += "The fuel gauge shows the current tank is [floor(current_mag.get_ammo_percent())]% full!"
	else
		. += "There's no tank in [src]!"

/obj/item/weapon/gun/flamer/update_icon(mob/user)
	..()

	// Have to redo this here because we don't want the empty sprite when the tank is empty (just when it's not in the gun)
	var/new_icon_state = base_gun_icon

	if(has_empty_icon && !current_mag)
		new_icon_state += "_e"
	icon_state = new_icon_state

	if(current_mag && current_mag.reagents)
		var/obj/item/ammo_magazine/flamer_tank/flamtank = current_mag
		if(flamtank.stripe_icon)
			var/image/I = image(icon, icon_state="[base_gun_icon]_strip")
			I.color = mix_color_from_reagents(current_mag.reagents.reagent_list)
			overlays += I

	if(!(flags_gun_features & GUN_TRIGGER_SAFETY))
		var/obj/item/attachable/attached_gun/flamer_nozzle/nozzle = locate() in contents
		var/image/I = image(icon, src, "+lit")
		I.pixel_x += nozzle && nozzle == active_attachable ? 6 : 1
		overlays += I

/obj/item/weapon/gun/flamer/proc/get_fire_sound()
	var/list/fire_sounds = list(
		'sound/weapons/gun_flamethrower1.ogg',
		'sound/weapons/gun_flamethrower2.ogg',
		'sound/weapons/gun_flamethrower3.ogg',
	)
	return pick(fire_sounds)

/obj/item/weapon/gun/flamer/Fire(atom/target, mob/living/user, params, reflex)
	set waitfor = FALSE

	if(!able_to_fire(user))
		return NONE

	var/turf/curloc = get_turf(user) //In case the target or we are expired.
	var/turf/targloc = get_turf(target)
	if (!targloc || !curloc)
		return NONE //Something has gone wrong...

	if(active_attachable && active_attachable.flags_attach_features & ATTACH_WEAPON) //Attachment activated and is a weapon.
		if(active_attachable.flags_attach_features & ATTACH_PROJECTILE)
			return
		if((active_attachable.current_rounds <= 0) && !(active_attachable.flags_attach_features & ATTACH_IGNORE_EMPTY))
			click_empty(user) //If it's empty, let them know.
			to_chat(user, SPAN_WARNING("[active_attachable] is empty!"))
			to_chat(user, SPAN_NOTICE("You disable [active_attachable]."))
			active_attachable.activate_attachment(src, null, TRUE)
		else
			if(active_attachable.fire_attachment(target, src, user)) //Fire it.
				active_attachable.last_fired = world.time
		return NONE

	if(flags_gun_features & GUN_TRIGGER_SAFETY)
		to_chat(user, SPAN_WARNING("\The [src] isn't lit!"))
		return NONE

	if(!current_mag)
		click_empty(user)
		return NONE

	if(current_mag.current_rounds <= 0)
		click_empty(user)
	else
		user.track_shot(initial(name))
		if(istype(current_mag, /obj/item/ammo_magazine/flamer_tank/smoke))
			unleash_smoke(target, user)
		else
			if(current_mag.reagents.has_reagent("stablefoam"))
				unleash_foam(target, user)
			else
				unleash_flame(target, user)
		return AUTOFIRE_CONTINUE
	return NONE

/obj/item/weapon/gun/flamer/reload(mob/user, obj/item/ammo_magazine/magazine)
	if(!magazine || !istype(magazine))
		to_chat(user, SPAN_WARNING("That's not a magazine!"))
		return

	if(magazine.current_rounds <= 0)
		to_chat(user, SPAN_WARNING("That [magazine.name] is empty!"))
		return

	if(!istype(src, magazine.gun_type))
		to_chat(user, SPAN_WARNING("That magazine doesn't fit in there!"))
		return

	if(!QDELETED(current_mag) && current_mag.loc == src)
		to_chat(user, SPAN_WARNING("It's still got something loaded!"))
		return

	else
		if(user)
			if(magazine.reload_delay > 1)
				to_chat(user, SPAN_NOTICE("You begin reloading [src]. Hold still..."))
				if(do_after(user,magazine.reload_delay, INTERRUPT_ALL, BUSY_ICON_FRIENDLY))
					replace_magazine(user)
				else
					to_chat(user, SPAN_WARNING("Your reload was interrupted!"))
					return
			else
				replace_magazine(user, magazine)
		else
			current_mag = magazine
			magazine.forceMove(src)
			replace_ammo(,magazine)
	var/obj/item/ammo_magazine/flamer_tank/tank = magazine
	fuel_pressure = tank.fuel_pressure
	update_icon()
	return 1

/obj/item/weapon/gun/flamer/unload(mob/user, reload_override = 0, drop_override = 0)
	if(!current_mag)
		return //no magazine to unload
	if(drop_override || !user) //If we want to drop it on the ground or there's no user.
		current_mag.forceMove(get_turf(src)) //Drop it on the ground.
	else if (user)
		user.put_in_hands(current_mag)

	if (user)
		playsound(user, unload_sound, 25, 1)
		user.visible_message(SPAN_NOTICE("[user] unloads [current_mag] from [src]."),
		SPAN_NOTICE("You unload [current_mag] from [src]."))

	current_mag.update_icon()
	current_mag = null
	fuel_pressure = 1

	update_icon()

/obj/item/weapon/gun/flamer/proc/unleash_flame(atom/target, mob/living/user)
	set waitfor = 0
	last_fired = world.time
	if(!current_mag || !current_mag.reagents || !length(current_mag.reagents.reagent_list))
		click_empty(user)
		return

	var/datum/reagent/chem = current_mag.reagents.reagent_list[1]

	var/flameshape = chem.flameshape
	var/fire_type = chem.fire_type

	chem.intensityfire = clamp(chem.intensityfire, current_mag.reagents.min_fire_int, current_mag.reagents.max_fire_int)
	chem.durationfire = clamp(chem.durationfire, current_mag.reagents.min_fire_dur, current_mag.reagents.max_fire_dur)

	// COMMENTING THESE OUT BUT NOT DELETING, THERE IS CURRENTLY NO ITERATION OF FLAMERS THAT NECESSITATES THE CODE BELOW
		//atleast until circa 2030 CM with scoped flamers
	//if (max_range < fuel_pressure) //Used for custom tanks, allows for higher ranges
	//	max_range = clamp(fuel_pressure, 0, current_mag.reagents.max_fire_rad)

	var/max_range = chem.rangefire
	if(chem.rangefire == -1)
		max_range = current_mag.reagents.max_fire_rad
	var/distance = 0

	var/turf/temp[] = get_line(get_turf(user), get_turf(target))
	process_flame_tiles(temp, target, user, chem, max_range, flameshape, fire_type, distance, null, FALSE)

/obj/item/weapon/gun/flamer/proc/process_flame_tiles(list/turfs, atom/target, mob/living/user, datum/reagent/chem, max_range, flameshape, fire_type, distance, turf/prev_turf, stop_at_turf)
	if(!length(turfs))
		return

	var/turf/current_turf = turfs[1]
	turfs.Cut(1, 2)

	if(current_turf == user.loc)
		prev_turf = current_turf
		addtimer(CALLBACK(src, PROC_REF(process_flame_tiles), turfs, target, user, chem, max_range, flameshape, fire_type, distance, prev_turf, stop_at_turf), 1, TIMER_UNIQUE)
		return

	if(distance >= max_range)
		return

	if(current_turf.density)
		stop_at_turf = TRUE
	else if(prev_turf)
		var/atom/movable/temp = new /obj/flamer_fire()
		var/atom/movable/blocked = LinkBlocked(temp, prev_turf, current_turf)
		qdel(temp)

		if(blocked)
			if(blocked.flags_atom & ON_BORDER)
				return
			stop_at_turf = TRUE

	if(stop_at_turf)
		flame_adjacent(current_turf, user, chem)
		playsound(current_turf, src.get_fire_sound(), 50, TRUE)
		show_percentage(user)
		return

	distance++
	prev_turf = current_turf

	playsound(current_turf, src.get_fire_sound(), 50, TRUE)

	new /obj/flamer_fire(current_turf, create_cause_data(initial(name), user), chem, max_range, current_mag.reagents, flameshape, target, CALLBACK(src, PROC_REF(show_percentage), user), fuel_pressure, fire_type)

/obj/item/weapon/gun/flamer/proc/flame_adjacent(turf/turfed, mob/living/user, datum/reagent/chem)
	if(!istype(turfed))
		return

	if(!locate(/obj/flamer_fire) in turfed) // Prevent stacking flames
		if(current_mag && current_mag.reagents && length(current_mag.reagents.reagent_list)) // Ensure reagents exist

			chem.intensityfire = clamp(chem.intensityfire, current_mag.reagents.min_fire_int, current_mag.reagents.max_fire_int)
			chem.durationfire = clamp(chem.durationfire, current_mag.reagents.min_fire_dur, current_mag.reagents.max_fire_dur)

			new /obj/flamer_fire(turfed, create_cause_data(initial(name), user), chem, 0, current_mag.reagents, chem.flameshape, turfed, null, fuel_pressure)

/obj/item/weapon/gun/flamer/proc/unleash_smoke(atom/target, mob/living/user)
	last_fired = world.time
	if(!current_mag || !current_mag.reagents || !length(current_mag.reagents.reagent_list))
		return

	var/source_turf = get_turf(user)
	var/smoke_range = 4 // the max range the smoke will travel
	var/distance = 0 // the distance traveled
	var/use_multiplier = 3 // if you want to increase the ammount of units drained from the tank
	var/units_in_smoke = 35 // the smoke overlaps a little so this much is probably already good

	var/datum/reagent/chemical = current_mag.reagents.reagent_list[1]
	var/datum/reagents/to_disperse = new() // this is the chemholder that will be used by the chemsmoke
	to_disperse.add_reagent(chemical.id, units_in_smoke)
	to_disperse.my_atom = src

	var/turf/turfs[] = get_line(user, target, FALSE)
	var/turf/first_turf = turfs[1]
	var/turf/second_turf = turfs[2]
	var/ammount_required = (min(length(turfs), smoke_range) * use_multiplier) // the ammount of units that this click requires
	for(var/turf/turf in turfs)

		if(chemical.volume < ammount_required)
			smoke_range = floor(chemical.volume / use_multiplier)

		if(distance >= smoke_range)
			break

		if(turf.density)
			break
		else
			var/obj/effect/particle_effect/smoke/chem/checker = new()
			var/atom/blocked = LinkBlocked(checker, source_turf, turf)
			qdel(checker)
			if(blocked)
				break

		playsound(turf, 'sound/effects/smoke.ogg', 25, 1)
		if(turf != first_turf && turf != second_turf) // we skip the first tile and make it small on the second so the smoke doesn't touch the user
			var/datum/effect_system/smoke_spread/chem/smoke = new()
			smoke.set_up(to_disperse, 5, loca = turf)
			smoke.start()
		if(turf == second_turf)
			var/datum/effect_system/smoke_spread/chem/smoke = new()
			smoke.set_up(to_disperse, 1, loca = turf)
			smoke.start()
		sleep(4)

		distance++

	var/ammount_used = distance * use_multiplier // the actual ammount of units that we used

	chemical.volume = max(chemical.volume - ammount_used, 0)

	current_mag.reagents.total_volume = chemical.volume // this is needed for show_percentage to work

	if(chemical.volume < use_multiplier) // there aren't enough units left for a single tile of smoke, empty the tank
		current_mag.reagents.clear_reagents()

	show_percentage(user)

/obj/item/weapon/gun/flamer/proc/unleash_foam(atom/target, mob/living/user)
	last_fired = world.time
	if(!current_mag || !current_mag.reagents || !length(current_mag.reagents.reagent_list))
		return

	var/source_turf = get_turf(user)
	var/foam_range = 6 // the max range the foam will travel
	var/distance = 0 // the distance traveled
	var/use_multiplier = 3 // if you want to increase the ammount of foam drained from the tank
	var/datum/reagent/chemical = current_mag.reagents.reagent_list[1]

	var/turf/turfs[] = get_line(user, target, FALSE)
	var/turf/first_turf = turfs[1]
	var/ammount_required = (min(length(turfs), foam_range) * use_multiplier) // the ammount of units that this click requires
	for(var/turf/turf in turfs)

		if(chemical.volume < ammount_required)
			foam_range = floor(chemical.volume / use_multiplier)

		if(distance >= foam_range)
			break

		if(turf.density)
			break
		else
			var/obj/effect/particle_effect/foam/checker = new()
			var/atom/blocked = LinkBlocked(checker, source_turf, turf)
			if(blocked)
				break

		if(turf == first_turf) // this is so the first foam tile doesn't expand and touch the user
			var/datum/effect_system/foam_spread/foam = new()
			foam.set_up(0.5, turf, metal_foam = FOAM_METAL_TYPE_IRON)
			foam.start()
		else
			var/datum/effect_system/foam_spread/foam = new()
			foam.set_up(1, turf, metal_foam = FOAM_METAL_TYPE_IRON)
			foam.start()
		sleep(2)

		distance++

	var/ammount_used = distance * use_multiplier // the actual ammount of units that we used

	chemical.volume = max(chemical.volume - ammount_used, 0)

	current_mag.reagents.total_volume = chemical.volume // this is needed for show_percentage to work

	if(chemical.volume < use_multiplier) // there aren't enough units left for a single tile of foam, empty the tank
		current_mag.reagents.clear_reagents()

	show_percentage(user)

/obj/item/weapon/gun/flamer/proc/show_percentage(mob/living/user)
	if(current_mag)
		to_chat(user, SPAN_WARNING("The gauge reads: <b>[floor(current_mag.get_ammo_percent())]</b>% fuel remains!"))

	var/atom/movable/screen/gun_ammo_counter/counter = user?.hud_used.gun_ammo_counter
	counter.update_hud(user)

/obj/item/weapon/gun/flamer/get_ammo_type()
	if(!current_mag)
		return list("empty", "empty")
	else
		var/obj/item/ammo_magazine/flamer_tank/flame_tank = current_mag
		return list(flame_tank.hud_state, flame_tank.hud_state_empty)

/obj/item/weapon/gun/flamer/get_ammo_count()
	if(!current_mag)
		return FALSE
	else
		return round(current_mag.get_ammo_percent())


/obj/item/weapon/gun/flamer/m240
	name = "\improper M240A1 incinerator unit"
	desc = "M240A1 incinerator unit has proven to be one of the most effective weapons at clearing out soft-targets. This is a weapon to be feared and respected as it is quite deadly."

/obj/item/weapon/gun/flamer/m240/Initialize()
	. = ..()
	AddElement(/datum/element/corp_label/wy)

/obj/item/weapon/gun/flamer/m240/underextinguisher
	starting_attachment_types = list(/obj/item/attachable/attached_gun/extinguisher)

/obj/item/weapon/gun/flamer/m240/spec
	name = "\improper M240-T incinerator unit"
	desc = "An improved version of the M240A1 incinerator unit, the M240-T model is capable of dispersing a larger variety of fuel types."
	icon_state = "m240t"
	item_state = "m240t"
	unacidable = TRUE
	explo_proof = TRUE
	current_mag = null
	var/obj/item/storage/large_holster/fuelpack/fuelpack

	attachable_allowed = list(
		/obj/item/attachable/flashlight,
		/obj/item/attachable/magnetic_harness,
		/obj/item/attachable/attached_gun/extinguisher,
	)
	starting_attachment_types = list(/obj/item/attachable/attached_gun/extinguisher/pyro)
	flags_gun_features = GUN_UNUSUAL_DESIGN|GUN_WIELDED_FIRING_ONLY|GUN_AMMO_COUNTER
	flags_item = TWOHANDED|NO_CRYO_STORE

/obj/item/weapon/gun/flamer/m240/spec/unique_action(mob/user)
	if(fuelpack)
		fuelpack.do_toggle_fuel(user)

/obj/item/weapon/gun/flamer/m240/spec/Destroy()
	if(fuelpack)
		if(fuelpack.linked_flamer == src)
			fuelpack.linked_flamer = null
		fuelpack = null
	. = ..()

/obj/item/weapon/gun/flamer/m240/spec/retrieval_check(mob/living/carbon/human/user, retrieval_slot)
	if(retrieval_slot == WEAR_IN_SCABBARD)
		var/obj/item/storage/large_holster/fuelpack/FP = user.back
		if(istype(FP) && !length(FP.contents))
			return TRUE
		return FALSE
	return ..()

/obj/item/weapon/gun/flamer/m240/spec/retrieve_to_slot(mob/living/carbon/human/user, retrieval_slot, check_loc, silent)
	if(retrieval_slot == WEAR_J_STORE) //If we are using a magharness...
		if(..(user, WEAR_IN_SCABBARD, check_loc, silent)) //...first try to put it onto the Broiler.
			return TRUE
	return ..()

/obj/item/weapon/gun/flamer/m240/spec/x_offset_by_attachment_type(attachment_type)
	switch(attachment_type)
		if(/obj/item/attachable/flashlight)
			return 7
	return 0

/obj/item/weapon/gun/flamer/m240/spec/y_offset_by_attachment_type(attachment_type)
	switch(attachment_type)
		if(/obj/item/attachable/flashlight)
			return -1
	return 0

/obj/item/weapon/gun/flamer/m240/spec/set_gun_attachment_offsets()
	attachable_offset = list("muzzle_x" = 0, "muzzle_y" = 0, "rail_x" = 13, "rail_y" = 20, "under_x" = 21, "under_y" = 14, "stock_x" = 0, "stock_y" = 0)

/obj/item/weapon/gun/flamer/m240/spec/Fire(atom/target, mob/living/user, params, reflex = 0, dual_wield)
	if (!link_fuelpack(user) && !current_mag)
		to_chat(user, SPAN_WARNING("You must equip the specialized Broiler-T back harness or load in a fuel tank to use this incinerator unit!"))
		click_empty(user)
		return
	if (fuelpack)
		// Check we're actually firing the right fuel tank
		if (current_mag != fuelpack.active_fuel)
			// This was a manually loaded fuel tank
			if (current_mag && !(current_mag in list(fuelpack.fuel, fuelpack.fuelB, fuelpack.fuelX)))
				to_chat(user, SPAN_WARNING("\The [current_mag] is ejected by the Broiler-T back harness and replaced with \the [fuelpack.active_fuel]!"))
				unload(user, drop_override = TRUE)
			current_mag = fuelpack.active_fuel
			update_icon()
	return ..()


/obj/item/weapon/gun/flamer/m240/spec/reload(mob/user, obj/item/ammo_magazine/magazine)
	if (fuelpack)
		to_chat(user, SPAN_WARNING("The Broiler-T feed system cannot be reloaded manually."))
		return
	..()

/obj/item/weapon/gun/flamer/m240/spec/unload(mob/user, reload_override = 0, drop_override = 0, loc_override = 0)
	if (fuelpack && (current_mag in list(fuelpack.fuel, fuelpack.fuelB, fuelpack.fuelX)))
		to_chat(user, SPAN_WARNING("The incinerator tank is locked in place. It cannot be removed."))
		return
	..()

/obj/item/weapon/gun/flamer/m240/spec/able_to_fire(mob/user)
	. = ..()
	if(.)
		if(!current_mag || !current_mag.current_rounds)
			return FALSE

		if(!skillcheck(user, SKILL_SPEC_WEAPONS,  SKILL_SPEC_ALL) && user.skills.get_skill_level(SKILL_SPEC_WEAPONS) != SKILL_SPEC_PYRO)
			to_chat(user, SPAN_WARNING("You don't seem to know how to use [src]..."))
			return FALSE

/obj/item/weapon/gun/flamer/m240/spec/proc/link_fuelpack(mob/user)
	if (fuelpack)
		fuelpack.linked_flamer = null
		fuelpack = null

	if(istype(user.back, /obj/item/storage/large_holster/fuelpack))
		var/obj/item/storage/large_holster/fuelpack/FP = user.back
		if(FP.linked_flamer)
			FP.linked_flamer.fuelpack = null
		FP.linked_flamer = src
		fuelpack = FP
		return TRUE
	return FALSE

/obj/item/weapon/gun/flamer/m240/spec/auto // With NEW advances in science, we've learned how to drain a pyro's tank in 6 seconds, or your money back!
	name = "\improper M240-T2 incinerator unit"
	desc = "A prototyped model of the M240-T incinerator unit, it was discontinued after its automatic mode was deemed too expensive to deploy in the field."
	start_semiauto = FALSE
	start_automatic = TRUE

/obj/item/weapon/gun/flamer/m240/spec/auto/set_gun_config_values()
	. = ..()
	set_fire_delay(FIRE_DELAY_TIER_7)

GLOBAL_LIST_EMPTY(flamer_particles)
/particles/flamer_fire
	icon = 'icons/effects/particles/fire.dmi'
	icon_state = "bonfire"
	width = 100
	height = 100
	count = 200
	spawning = 5
	lifespan = 0.6 SECONDS
	fade = 0.8 SECONDS
	grow = -0.01
	velocity = list(0, 0)
	position = generator("box", list(-16, -16), list(16, 16), NORMAL_RAND)
	drift = generator("vector", list(0, -0.2), list(0, 0.2))
	gravity = list(0, 0.95)
	scale = generator("vector", list(0.3, 0.3), list(1,1), NORMAL_RAND)
	rotation = 30
	spin = generator("num", -20, 20)

/particles/flamer_fire/New(set_color)
	..()
	color = set_color

/obj/flamer_fire
	name = "fire"
	desc = "Ouch!"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	icon = 'icons/effects/fire.dmi'
	icon_state = "dynamic_2"
	layer = BELOW_OBJ_LAYER

	light_system = STATIC_LIGHT
	light_on = TRUE
	light_range = 3
	light_power = 3
	light_color = "#f88818"

	var/firelevel = 12 //Tracks how much "fire" there is. Basically the timer of how long the fire burns
	/// Fire level removed by each xeno pat
	var/firelevel_per_pat = 5
	var/burnlevel = 10 //Tracks how HOT the fire is. This is basically the heat level of the fire and determines the temperature.

	/// After the fire is created, for 0.5 seconds this variable will be TRUE.
	var/initial_burst = TRUE

	var/flame_icon = "dynamic"
	var/flameshape = FLAMESHAPE_DEFAULT // diagonal square shape
	var/datum/cause_data/weapon_cause_data
	var/turf/target_clicked

	var/datum/reagent/tied_reagent
	var/datum/reagents/tied_reagents
	var/datum/callback/to_call

	var/fire_variant = FIRE_VARIANT_DEFAULT

	var/weather_smothering_strength = 0

/// A burning structure collapsed. Keep its remaining fuel without another direct hit.
/obj/flamer_fire/residual
	initial_burst = FALSE

	/// Gel burns first.
	var/datum/resin_fire_fuel/underlying_fuel

/obj/flamer_fire/residual/Initialize(mapload, datum/resin_fire_fuel/active, datum/resin_fire_fuel/underlying)
	if(!active?.fuel)
		return ..(mapload)

	firelevel = active.level
	firelevel_per_pat = active.per_pat
	underlying_fuel = underlying
	. = ..(mapload, active.cause, active.fuel)
	fire_variant = active.variant

/obj/flamer_fire/proc/transfer_fuel_to_resin(datum/component/resin_fire/burning)
	burning.absorb_floor_fuel(new /datum/resin_fire_fuel(src, 1))

/obj/flamer_fire/residual/transfer_fuel_to_resin(datum/component/resin_fire/burning)
	..()
	if(underlying_fuel?.level > 0)
		burning.absorb_floor_fuel(underlying_fuel)

/obj/flamer_fire/residual/process(delta_time)
	if(underlying_fuel)
		underlying_fuel.level -= FIRE_LEVEL_DECAY(delta_time, weather_smothering_strength)
		if(underlying_fuel.level <= 0)
			underlying_fuel = null
	. = ..()
	if(!QDELETED(src) && firelevel <= 0)
		extinguish_active_fuel()

/obj/flamer_fire/proc/pat()
	firelevel -= firelevel_per_pat
	if(firelevel <= 0)
		extinguish_active_fuel()
	else
		update_flame()

/obj/flamer_fire/residual/pat()
	if(underlying_fuel)
		underlying_fuel.level -= underlying_fuel.per_pat
	return ..()

/obj/flamer_fire/proc/extinguish_active_fuel()
	qdel(src)

/obj/flamer_fire/residual/extinguish_active_fuel()
	if(!underlying_fuel || underlying_fuel.level <= 0)
		return ..()
	firelevel = underlying_fuel.level
	firelevel_per_pat = underlying_fuel.per_pat
	fire_variant = underlying_fuel.variant
	weapon_cause_data = underlying_fuel.cause
	color = null
	particles = null
	flame_icon = initial(flame_icon)
	set_flame_fuel(underlying_fuel.fuel)
	underlying_fuel = null
	update_flame()

/obj/flamer_fire/proc/set_flame_fuel(datum/reagent/R)
	burnlevel = R.intensityfire
	//non-dynamic flame is already colored
	if(R.burn_sprite == "dynamic")
		color = R.burncolor
	else
		flame_icon = R.burn_sprite

	set_light(l_color = R.burncolor)
	if(R.fire_penetrating)
		var/new_burncolor = color_matrix_multiply(color_matrix_rotate_x(5), color_hex2color_matrix(R.burncolor))
		if(!GLOB.flamer_particles[new_burncolor])
			GLOB.flamer_particles[new_burncolor] = new /particles/flamer_fire(new_burncolor)
		particles = GLOB.flamer_particles[new_burncolor]
	tied_reagent = new R.type() // Can't get deleted this way
	tied_reagent.make_alike(R)

/obj/flamer_fire/Initialize(mapload, datum/cause_data/cause_data, datum/reagent/R, fire_spread_amount = 0, datum/reagents/obj_reagents = null, new_flameshape = FLAMESHAPE_DEFAULT, atom/target = null, datum/callback/C, fuel_pressure = 1, fire_type = null)
	. = ..()
	if(!R)
		// Residual flames can only burn fuel left by a destroyed structure.
		if(!initial_burst)
			return INITIALIZE_HINT_QDEL
		R = new /datum/reagent/napalm/ut()

	if(!tied_reagents)
		create_reagents(100) // So that the expanding flames are all linked together by 1 tied_reagents object
		tied_reagents = reagents
		tied_reagents.locked = TRUE

	flameshape = new_flameshape

	fire_variant = isnull(fire_type) ? R.fire_type : fire_type

	set_flame_fuel(R)

	if(obj_reagents)
		tied_reagents = obj_reagents

	target_clicked = target

	if(istype(cause_data))
		weapon_cause_data = cause_data
	else if(cause_data)
		weapon_cause_data = create_cause_data(cause_data)
	else
		weapon_cause_data = create_cause_data(initial(name), null)

	icon_state = "[flame_icon]_2"

	if(initial_burst)
		firelevel = R.durationfire + fuel_pressure*R.durationmod
		if(R.fire_type == FIRE_VARIANT_TYPE_B)
			firelevel_per_pat = firelevel * 0.5
		else if(fire_variant == FIRE_VARIANT_TYPE_B)
			firelevel_per_pat = 10

	if(tied_reagents && !tied_reagents.locked)
		if(tied_reagents.remove_reagent(tied_reagent.id, tied_reagent.fuel_per_flame * fuel_pressure))
			return INITIALIZE_HINT_QDEL

	if(isturf(loc) && ignite_blocking_resin(loc))
		return INITIALIZE_HINT_QDEL

	//are we in weather??
	update_in_weather_status()

	update_flame()

	START_PROCESSING(SSobj, src)
	RegisterSignal(SSdcs, COMSIG_GLOB_WEATHER_CHANGE, PROC_REF(update_in_weather_status))
	if(!initial_burst)
		return

	addtimer(CALLBACK(src, PROC_REF(un_burst_flame)), 0.5 SECONDS)

	to_call = C

	var/burn_dam = burnlevel*FIRE_DAMAGE_PER_LEVEL

	if(fire_spread_amount > 0)
		var/datum/flameshape/FS = GLOB.flameshapes[flameshape]
		if(!FS)
			CRASH("Invalid flameshape passed to /obj/flamer_fire. (Expected /datum/flameshape, got [FS] (id: [flameshape]))")

		INVOKE_ASYNC(FS, TYPE_PROC_REF(/datum/flameshape, handle_fire_spread), src, fire_spread_amount, burn_dam, fuel_pressure)
	//Apply fire effects onto everyone in the fire

	//scorch mah grass HNNGGG and muh SNOW hhhhGGG
	if (istype(loc, /turf/open))
		var/turf/open/scorch_turf_target = loc
		if(scorch_turf_target.scorchable)
			scorch_turf_target.scorch(burnlevel)
		var/obj/effect/decal/cleanable/liquid_fuel/liquid = LAZYACCESS(scorch_turf_target.cleanables, CLEANABLE_IGNITABLE)
		if(liquid && istype(liquid))
			INVOKE_NEXT_TICK(liquid, TYPE_PROC_REF(/obj/effect/decal/cleanable/liquid_fuel, ignite_fuel))

	if (istype(loc, /turf/open/auto_turf/snow))
		var/turf/open/auto_turf/snow/S = loc
		if(S.bleed_layer > 0)
			var/new_layer = S.bleed_layer - 1
			S.changing_layer(new_layer)

	for(var/mob/living/ignited_morb in loc) //Deal bonus damage if someone's caught directly in initial stream
		if(ignited_morb.stat == DEAD)
			continue

		if(ishuman(ignited_morb))
			var/mob/living/carbon/human/target_human = ignited_morb //fixed :s

			if(weapon_cause_data)
				var/mob/user = weapon_cause_data.resolve_mob()
				if(user)
					var/area/thearea = get_area(user)
					if(user.faction == target_human.faction && !thearea?.statistic_exempt)
						target_human.attack_log += "\[[time_stamp()]\] <b>[key_name(user)]</b> shot <b>[key_name(target_human)]</b> with \a <b>[name]</b> in [get_area(user)]. <b>Shooter:</b> [ADMIN_VERBOSEJMP(user)], <b>Victim:</b> [ADMIN_VERBOSEJMP(target_human)]"
						user.attack_log += "\[[time_stamp()]\] <b>[key_name(user)]</b> shot <b>[key_name(target_human)]</b> with \a <b>[name]</b> in [get_area(user)]. <b>Shooter:</b> [ADMIN_VERBOSEJMP(user)], <b>Victim:</b> [ADMIN_VERBOSEJMP(target_human)]"
						if(weapon_cause_data.cause_name)
							target_human.track_friendly_fire(weapon_cause_data.cause_name)
						var/ff_msg = "[key_name(user)] shot [key_name(target_human)] with \a [name]. [SPAN_BOLD("Shooter:")] [ADMIN_VERBOSEJMP(user)] [ADMIN_PM(user)], [SPAN_BOLD("Victim:")] [ADMIN_VERBOSEJMP(target_human)]."
						var/ff_living = TRUE
						if(target_human.stat == DEAD)
							ff_living = FALSE
						if(!(((user.mob_flags & MUTINY_MUTINEER) && (target_human.mob_flags & MUTINY_LOYALIST)) || ((user.mob_flags & MUTINY_LOYALIST) && (target_human.mob_flags & MUTINY_MUTINEER))))
							msg_admin_ff(ff_msg, ff_living, user.loc.z)
					else
						target_human.attack_log += "\[[time_stamp()]\] <b>[key_name(user)]</b> shot <b>[key_name(target_human)]</b> with \a <b>[name]</b> in [get_area(user)]. <b>Shooter:</b> [ADMIN_VERBOSEJMP(user)], <b>Victim:</b> [ADMIN_VERBOSEJMP(target_human)]"
						user.attack_log += "\[[time_stamp()]\] <b>[key_name(user)]</b> shot <b>[key_name(target_human)]</b> with \a <b>[name]</b> in [get_area(user)]. <b>Shooter:</b> [ADMIN_VERBOSEJMP(user)], <b>Victim:</b> [ADMIN_VERBOSEJMP(target_human)]"
						msg_admin_attack("[key_name(user)] shot [key_name(target_human)] with \a [name]. Shooter: [AREACOORD(user)] Victim: [AREACOORD(target_human)]", user.loc.x, user.loc.y, user.loc.z)
				if(weapon_cause_data.cause_name)
					target_human.track_shot_hit(weapon_cause_data.cause_name, target_human)

		var/fire_intensity_resistance = ignited_morb.check_fire_intensity_resistance()
		var/firedamage = max(burn_dam - fire_intensity_resistance, 0)
		if(!firedamage)
			continue

		var/sig_result = SEND_SIGNAL(ignited_morb, COMSIG_LIVING_FLAMER_FLAMED, tied_reagent)

		if(!(sig_result & COMPONENT_NO_IGNITE))
			switch(fire_variant)
				if(FIRE_VARIANT_TYPE_B) //Armor Shredding Greenfire, super easy to pat out. 50 duration -> 10 stacks (1 pat/resist)
					ignited_morb.TryIgniteMob(floor(tied_reagent.durationfire / 5), tied_reagent)
				else
					ignited_morb.TryIgniteMob(tied_reagent.durationfire, tied_reagent)

		if(sig_result & COMPONENT_NO_BURN)
			continue

		ignited_morb.last_damage_data = weapon_cause_data
		ignited_morb.apply_damage(firedamage, BURN)
		animation_flash_color(ignited_morb, tied_reagent.burncolor) //pain hit flicker

		var/msg = "Augh! You are roasted by the flames!"
		if (isxeno(ignited_morb))
			to_chat(ignited_morb, SPAN_XENODANGER(msg))
		else
			to_chat(ignited_morb, SPAN_HIGHDANGER(msg))

		if(weapon_cause_data)
			var/mob/SM = weapon_cause_data.resolve_mob()
			if(istype(SM))
				SM.track_shot_hit(weapon_cause_data.cause_name)

	var/turf/current_turf = get_turf(src)
	if(istype(current_turf, /turf/open_space))
		var/turf/open_space/current_open_turf = current_turf
		current_open_turf.check_fall(src)

/// Stops fire from spawning underneath flamed resin walls and doors
/obj/flamer_fire/proc/ignite_blocking_resin(turf/tile, ignition_source = RESIN_FIRE_DIRECT)
	if(istype(tile, /turf/closed/wall/resin))
		if(!(tile.turf_flags & TURF_HULL))
			tile.AddComponent(/datum/component/resin_fire, src, ignition_source)
		return TRUE

	for(var/obj/structure/mineral_door/resin/door in tile)
		if(QDELETED(door) || !door.density)
			continue
		if(door.health < INFINITY)
			door.AddComponent(/datum/component/resin_fire, src, ignition_source)
		return TRUE
	return FALSE

/obj/flamer_fire/Destroy()
	STOP_PROCESSING(SSobj, src)
	to_call = null
	tied_reagent = null
	tied_reagents = null
	. = ..()

/obj/flamer_fire/initialize_pass_flags(datum/pass_flags_container/PF)
	..()
	if (PF)
		PF.flags_pass = PASS_FLAGS_FLAME

/obj/flamer_fire/Crossed(atom/movable/atom_movable)
	..()
	atom_movable.handle_flamer_fire_crossed(src)

/obj/flamer_fire/proc/type_b_debuff_xeno_armor(mob/living/carbon/xenomorph/X)
	var/sig_result = SEND_SIGNAL(X, COMSIG_LIVING_FLAMER_CROSSED, tied_reagent)
	. = 1
	if(sig_result & COMPONENT_XENO_FRENZY)
		. = 0.8
	if(sig_result & COMPONENT_NO_IGNITE)
		. = 0.6
	X.armor_deflection_debuff = (X.armor_deflection + X.armor_deflection_buff) * 0.5 * . //At the moment this just directly sets the debuff var since it's the only interaction with it. In the future if the var is used more, usages of type_b_debuff_armor may need to be refactored (or just make them mutually exclusive and have the highest overwrite).

/mob/living/carbon/xenomorph/proc/reset_xeno_armor_debuff_after_time(mob/living/carbon/xenomorph/X, wait_ticks) //Linked onto Xenos instead of the fire so it doesn't cancel on fire deletion.
	spawn(wait_ticks)
	if(X.armor_deflection_debuff)
		X.armor_deflection_debuff = 0

/obj/flamer_fire/proc/set_on_fire(mob/living/target)
	if(!istype(target))
		return

	var/sig_result = SEND_SIGNAL(target, COMSIG_LIVING_FLAMER_CROSSED, tied_reagent)
	var/burn_damage = floor(burnlevel * 0.5)
	switch(fire_variant)
		if(FIRE_VARIANT_TYPE_B) //Armor Shredding Greenfire, 2x tile damage (Equiavlent to UT)
			burn_damage = burnlevel
	var/fire_intensity_resistance = target.check_fire_intensity_resistance()
	var/penetrating = tied_reagent.fire_penetrating
	if(penetrating && isxeno(target))
		var/mob/living/carbon/xenomorph/xeno_target = target
		if(xeno_target.fire_immunity & FIRE_IMMUNITY_IGNORE_PEN)
			penetrating = FALSE

	if(!penetrating)
		burn_damage = max(burn_damage - fire_intensity_resistance * 0.5, 0)

	if(sig_result & COMPONENT_XENO_FRENZY)
		var/mob/living/carbon/xenomorph/xeno_target = target
		if(xeno_target.plasma_stored != xeno_target.plasma_max) //limit num of noise
			to_chat(xeno_target, SPAN_DANGER("The heat of the fire roars in your veins! KILL! CHARGE! DESTROY!"))
			xeno_target.emote("roar")
		xeno_target.plasma_stored = xeno_target.plasma_max

	if(!(sig_result & COMPONENT_NO_IGNITE) && burn_damage)
		switch(fire_variant)
			if(FIRE_VARIANT_TYPE_B) //Armor Shredding Greenfire, super easy to pat out. 50 duration -> 10 stacks (1 pat/resist)
				target.TryIgniteMob(floor(tied_reagent.durationfire / 5), tied_reagent)
			else
				target.TryIgniteMob(tied_reagent.durationfire, tied_reagent)

	if(sig_result & COMPONENT_NO_BURN && !penetrating)
		burn_damage = 0

	if(!burn_damage)
		if(!HAS_TRAIT(target, TRAIT_ABILITY_BURROWED))
			if(HAS_TRAIT(target, TRAIT_HAULED))
				target.visible_message(SPAN_WARNING("[target] is shielded from the flames!"), SPAN_WARNING("You are shielded from the flames!"))
			else
				to_chat(target, SPAN_DANGER("[isxeno(target) ? "We" : "You"] step over the flames."))
		return

	target.last_damage_data = weapon_cause_data
	target.apply_damage(burn_damage, BURN) //This makes fire stronk.

	var/variant_burn_msg = null
	switch(fire_variant) //Fire variant special message appends.
		if(FIRE_VARIANT_TYPE_B)
			if(isxeno(target))
				var/mob/living/carbon/xenomorph/xeno_target = target
				if(!xeno_target.ignores_gel_debuffs(src))
					variant_burn_msg = xeno_target.armor_deflection ? " We feel the flames weakening our exoskeleton!" : " You feel the flaming chemicals eating into your body!"
	to_chat(target, SPAN_DANGER("You are burned![variant_burn_msg?"[variant_burn_msg]":""]"))
	target.updatehealth()

/obj/flamer_fire/proc/update_flame()
	if(burnlevel < 15 && flame_icon != "dynamic")
		color = "#c1c1c1" //make it darker to make show its weaker.
	var/flame_level = 1
	switch(firelevel)
		if(1 to 9)
			flame_level = 1
		if(10 to 25)
			flame_level = 2
		if(25 to INFINITY) //Change the icons and luminosity based on the fire's intensity
			flame_level = 3

	if(initial_burst)
		flame_level++ //the initial flame burst is 1 level higher for a small time

	icon_state = "[flame_icon]_[flame_level]"
	set_light(flame_level * 2)

/obj/flamer_fire/proc/un_burst_flame()
	initial_burst = FALSE
	update_flame()

/obj/flamer_fire/process(delta_time)
	var/turf/T = loc
	firelevel = max(0, firelevel)
	if(!istype(T)) //Is it a valid turf? Has to be on a floor
		qdel(src)
		return PROCESS_KILL
	var/damage = burnlevel*delta_time
	T.flamer_fire_act(damage)

	if(!firelevel)
		qdel(src)
		return

	update_flame()

	for(var/atom/thing in loc)
		thing.handle_flamer_fire(src, damage, delta_time)

	firelevel -= FIRE_LEVEL_DECAY(delta_time, weather_smothering_strength)

/obj/flamer_fire/proc/update_in_weather_status()
	SIGNAL_HANDLER
	weather_smothering_strength = get_fire_smothering_strength(src)

/proc/get_fire_smothering_strength(atom/source)
	var/area/location = get_area(source)
	if(location && SSweather.is_weather_event && (location in SSweather.weather_areas))
		return SSweather.weather_event_instance.fire_smothering_strength
	return 0

/proc/fire_spread_recur(turf/target, datum/cause_data/cause_data, remaining_distance, direction, fire_lvl, burn_lvl, f_color, burn_sprite = "dynamic", aerial_flame_level)
	var/direction_angle = dir2angle(direction)
	var/obj/flamer_fire/foundflame = locate() in target
	if(!foundflame)
		var/datum/reagent/fire_reag = new()
		fire_reag.intensityfire = burn_lvl
		fire_reag.durationfire = fire_lvl
		fire_reag.burn_sprite = burn_sprite
		fire_reag.burncolor = f_color
		new/obj/flamer_fire(target, cause_data, fire_reag)
	if(target.density)
		return

	for(var/spread_direction in GLOB.alldirs)

		var/spread_power = remaining_distance

		var/spread_direction_angle = dir2angle(spread_direction)

		var/angle = 180 - abs( abs( direction_angle - spread_direction_angle ) - 180 ) // the angle difference between the spread direction and initial direction

		switch(angle) //this reduces power when the explosion is going around corners
			if (45)
				spread_power *= 0.75
			if (90 to 180) //turns out angles greater than 90 degrees almost never happen. This bit also prevents trying to spread backwards
				continue

		switch(spread_direction)
			if(NORTH,SOUTH,EAST,WEST)
				spread_power--
			else
				spread_power -= 1.414 //diagonal spreading

		if (spread_power < 1)
			continue

		var/turf/picked_turf = get_step(target, spread_direction)

		if(!picked_turf) //prevents trying to spread into "null" (edge of the map?)
			continue

		if(aerial_flame_level)
			if(picked_turf.get_pylon_protection_level() >= aerial_flame_level)
				break
			var/area/picked_area = get_area(picked_turf)
			if(CEILING_IS_PROTECTED(picked_area?.ceiling, get_ceiling_protection_level(aerial_flame_level)))
				break

		spawn(0)
			fire_spread_recur(picked_turf, cause_data, spread_power, spread_direction, fire_lvl, burn_lvl, f_color, burn_sprite, aerial_flame_level)

/proc/fire_spread(turf/target, datum/cause_data/cause_data, range, fire_lvl, burn_lvl, f_color, burn_sprite = "dynamic", aerial_flame_level = TURF_PROTECTION_NONE)
	var/datum/reagent/fire_reag = new()
	fire_reag.intensityfire = burn_lvl
	fire_reag.durationfire = fire_lvl
	fire_reag.burn_sprite = burn_sprite
	fire_reag.burncolor = f_color

	new/obj/flamer_fire(target, cause_data, fire_reag)
	for(var/direction in GLOB.alldirs)
		var/spread_power = range
		switch(direction)
			if(NORTH,SOUTH,EAST,WEST)
				spread_power--
			else
				spread_power -= 1.414 //diagonal spreading
		var/turf/picked_turf = get_step(target, direction)
		if(aerial_flame_level)
			if(picked_turf.get_pylon_protection_level() >= aerial_flame_level)
				continue
			var/area/picked_area = get_area(picked_turf)
			if(CEILING_IS_PROTECTED(picked_area?.ceiling, get_ceiling_protection_level(aerial_flame_level)))
				continue
		fire_spread_recur(picked_turf, cause_data, spread_power, direction, fire_lvl, burn_lvl, f_color, burn_sprite, aerial_flame_level)

// So it doens't do the spinny animation
/obj/flamer_fire/onZImpact(turf/impact_turf, height)
	return

/obj/item/weapon/gun/flamer/survivor
	name = "\improper improvised flamethrower"
	desc = "A custom made incinerator, made from repurposed welding and piping equipment."
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/colony/flamers.dmi'
	icon_state = "flamer"
	item_state = "flamer"
	ignite_sound = 'sound/weapons/surv_flamer_ignite.ogg'
	extinguish_sound = 'sound/weapons/surv_flamer_extinguish.ogg'
	accepted_ammo = list(/obj/item/ammo_magazine/flamer_tank/survivor)
	current_mag = /obj/item/ammo_magazine/flamer_tank/survivor

	attachable_allowed = list(
		/obj/item/attachable/flashlight,
		/obj/item/attachable/attached_gun/flamer_nozzle,
	)

/obj/item/weapon/gun/flamer/survivor/get_fire_sound()
	var/list/fire_sounds = list(
		'sound/weapons/surv_flamer_fire1.ogg',
		'sound/weapons/surv_flamer_fire2.ogg',
		'sound/weapons/surv_flamer_fire3.ogg',
		'sound/weapons/surv_flamer_fire4.ogg',
		)
	return pick(fire_sounds)

/obj/item/weapon/gun/flamer/flammenwerfer3
	name = "\improper Flammenwerfer 3 Heavy Incineration Unit"
	desc = "A heavy industrial incineration unit produced by Weyland Corporation and later by Weyland-Yutani Corporation. Often found among foliage cleaning missions on frontier colonies, usually aren't seen in combat, but devastating when actually used."
	desc_lore = "This century-old flamethrower is seeing a comeback on Frontier colonies. Heavy Incinerator Units are often used for clearing out dead foliage, demolishing buildings, and removing evidence of colonial disease. After a century, it remains available to the public sector, at a market price of 2000$."
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/WY/flamers.dmi'
	icon_state = "fl3"
	item_state = "fl3"
	hud_offset = -6
	pixel_x = -6
	ignite_sound = 'sound/weapons/wy_flamer_ignite.ogg'
	extinguish_sound = 'sound/weapons/wy_flamer_extinguish.ogg'
	unload_sound = 'sound/weapons/handling/wy_flamer_unload.ogg'
	reload_sound = 'sound/weapons/handling/wy_flamer_reload.ogg'
	dry_fire_sound = list('sound/weapons/wy_flamer_dryfire.ogg')
	accepted_ammo = list(
		/obj/item/ammo_magazine/flamer_tank/flammenwerfer,
		/obj/item/ammo_magazine/flamer_tank/flammenwerfer/whiteout,
		/obj/item/ammo_magazine/flamer_tank/flammenwerfer/survivor,
	)
	current_mag = /obj/item/ammo_magazine/flamer_tank/flammenwerfer

	attachable_allowed = null

/obj/item/weapon/gun/flamer/flammenwerfer3/Initialize()
	. = ..()
	AddElement(/datum/element/corp_label/wy)

/obj/item/weapon/gun/flamer/flammenwerfer3/get_fire_sound()
	var/list/fire_sounds = list(
		'sound/weapons/wy_flamethrower1.ogg',
		'sound/weapons/wy_flamethrower2.ogg',
		'sound/weapons/wy_flamethrower3.ogg',
		)
	return pick(fire_sounds)

/obj/item/weapon/gun/flamer/flammenwerfer3/deathsquad
	flags_equip_slot = SLOT_BACK | SLOT_WAIST
	auto_retrieval_slot = WEAR_WAIST
	current_mag = /obj/item/ammo_magazine/flamer_tank/flammenwerfer/whiteout
	flags_gun_features = GUN_WY_RESTRICTED|GUN_WIELDED_FIRING_ONLY|GUN_AMMO_COUNTER

/obj/item/weapon/gun/flamer/flammenwerfer3/deathsquad/handle_starting_attachment()
	..()
	var/obj/item/attachable/magnetic_harness/Integrated = new(src)
	Integrated.hidden = TRUE
	Integrated.flags_attach_features &= ~ATTACH_REMOVABLE
	Integrated.Attach(src)
	update_attachable(Integrated.slot)

/obj/item/weapon/gun/flamer/flammenwerfer3/deathsquad/nolock
	flags_gun_features = GUN_WIELDED_FIRING_ONLY|GUN_AMMO_COUNTER

/obj/item/weapon/gun/flamer/flammenwerfer3/deathsquad/standard
	current_mag = /obj/item/ammo_magazine/flamer_tank/flammenwerfer

/obj/item/weapon/gun/flamer/flammenwerfer3/survivor
	name = "\improper Flammenwerfer 3 Heavy DE-cineration Unit"
	desc = "A civilian modification of the heavy incineration unit produced by Weyland Corporation and later by Weyland-Yutani Corporation. Normally, these would be found on frontier colonies, for burning down forests and foliage. In this case, this seems to be a reclaimed model used by the local firefighters. \nIt even has a note attached, which hopefully explains *why* anyone would use an incinerator to fight fire...\n"
	desc_lore = "This century-old flamethrower is seeing a comeback on Frontier colonies. Heavy Incinerator Units are often used for clearing out dead foliage, demolishing buildings, and removing evidence of colonial disease. Current market price of this device is 2000$- or, it would be, if this particular one hasn't had its warranty voided. Apparently a diligent professional has swapped out the propellant gas for... stabilized metallic foam."
	icon_state = "fl3_survivor"
	item_state = "fl3"
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/WY/flamers.dmi'

	current_mag = /obj/item/ammo_magazine/flamer_tank/flammenwerfer/survivor

/obj/item/weapon/gun/flamer/flammenwerfer3/survivor/Initialize()
	. = ..()
	RemoveElement(/datum/element/corp_label/wy)

// Impenetrable and invincible barriers
/obj/structure/blocker
	name = "blocker"
	density = TRUE
	anchored = TRUE
	unacidable = TRUE
	unslashable = TRUE
	explo_proof = TRUE
	icon = 'icons/landmarks.dmi'
	icon_state = "map_blocker"
	flags_atom = NO_ZFALL

/obj/structure/blocker/initialize_pass_flags(datum/pass_flags_container/PF)
	..()
	if (PF)
		PF.flags_can_pass_all = NONE

/obj/structure/blocker/ex_act(severity)
	return

/obj/structure/blocker/invisible_wall
	name = "invisible wall"
	desc = "You cannot go this way."
	icon_state = "invisible_wall"
	opacity = FALSE
	layer = ABOVE_FLY_LAYER + 0.1 //to make it visible in the map editor
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/structure/blocker/invisible_wall/Collided(atom/movable/AM)
	var/msg = desc
	if(!msg)
		msg = "You cannot go this way."
	to_chat(AM, SPAN_WARNING(msg))

/obj/structure/blocker/invisible_wall/New()
	..()
	icon_state = null

/obj/structure/blocker/invisible_wall/water
	desc = "You cannot wade out any further."
	icon_state = "map_blocker"

/obj/structure/blocker/fog
	name = "dense fog"
	desc = "It looks way too dangerous to traverse. Best wait until it has cleared up."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	opacity = TRUE
	/// Each segment owns the one above it so the whole column clears together.
	var/obj/structure/blocker/fog/upper_fog

/obj/structure/blocker/fog/Initialize(mapload, time_to_dispel)
	. = ..()

	if(!time_to_dispel)
		return INITIALIZE_HINT_QDEL

	dir = pick(CARDINAL_DIRS)

	if(time_to_dispel < INFINITY)
		QDEL_IN(src, time_to_dispel + rand(-5 SECONDS, 5 SECONDS))

/obj/structure/blocker/fog/Destroy()
	QDEL_NULL(upper_fog)
	return ..()

/// Only the base segment schedules dispersal.
/obj/structure/blocker/fog/upper/Initialize(mapload, time_to_dispel)
	return ..(mapload, time_to_dispel = INFINITY)

/obj/structure/blocker/fog/proc/extend_upwards()
	var/obj/structure/blocker/fog/current = src
	var/turf/above = SSmapping.get_turf_above(get_turf(src))
	while(above)
		if((locate(/obj/structure/blocker/fog) in above) || (locate(/obj/effect/landmark/lv624/fog_blocker) in above))
			break
		// Keep the barrier in place if the wall on this tile is dismantled.
		current.upper_fog = new /obj/structure/blocker/fog/upper(above)
		current = current.upper_fog
		above = SSmapping.get_turf_above(above)

/obj/structure/blocker/fog/attack_hand(mob/M)
	to_chat(M, SPAN_NOTICE("You peer through the fog, but it's impossible to tell what's on the other side..."))

/obj/structure/blocker/fog/attack_alien(M)
	attack_hand(M)
	return XENO_NONCOMBAT_ACTION

/obj/structure/blocker/fog/survivor_evac/Initialize(mapload, time_to_dispel)
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_SURVIVOR_EVAC, PROC_REF(cleanup))

/obj/structure/blocker/fog/survivor_evac/proc/cleanup()
	QDEL_IN(src, rand(5 SECONDS))

/obj/structure/blocker/door
	name = "shutter"
	desc = "Containment shutter. Used during routine testing to reduce the risk of a containment breach."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shutter"
	opacity = TRUE

/obj/structure/blocker/door/Initialize(mapload, time_to_dispel)
	. = ..()

	if(!time_to_dispel)
		return INITIALIZE_HINT_QDEL

	dir = pick(CARDINAL_DIRS)

	if(time_to_dispel < INFINITY)
		QDEL_IN(src, time_to_dispel)

/obj/structure/blocker/door/attack_hand(mob/M)
	to_chat(M, SPAN_NOTICE("Won't budge, you'll have to wait until the all-clear is sent."))

/obj/structure/blocker/door/attack_alien(M)
	attack_hand(M)
	return XENO_NONCOMBAT_ACTION

/obj/structure/blocker/door/survivor_evac/Initialize(mapload, time_to_dispel)
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_SURVIVOR_EVAC, PROC_REF(cleanup))

/obj/structure/blocker/door/survivor_evac/proc/cleanup()
	QDEL_IN(src, rand(5 SECONDS))

/obj/structure/blocker/preserve_edge
	name = "dense fog"
	desc = "You think you can see a way through."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	opacity = TRUE

/obj/structure/blocker/preserve_edge/attack_hand(mob/user)
	if(isyautja(user))
		to_chat(user, SPAN_WARNING("Why would you do this?"))///no leaving for preds
		return

	if(user.action_busy)
		return

	var/choice = tgui_alert(user, "Are you sure you want to traverse the fog and escape the preserve?", "[src]", list("Yes", "No"), 15 SECONDS)
	if(!choice)
		return

	if(choice == "No")
		return

	if(choice == "Yes")
		to_chat(user, SPAN_DANGER("You begin to make your escape!"))

	if(!do_after(user, 5 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC))
		to_chat(user, SPAN_NOTICE("You lose your way and come back."))
		return

	announce_dchat("[user.real_name] has escaped from the hunting grounds!")
	playsound(user, 'sound/misc/fog_escape.ogg')
	qdel(user)

/obj/structure/blocker/preserve_edge/attack_alien(user)
	attack_hand(user)
	return XENO_NONCOMBAT_ACTION

/obj/structure/blocker/forcefield
	name = "forcefield"

	icon = 'icons/landmarks.dmi'
	icon_state = "map_blocker"
	anchored = TRUE
	unacidable = TRUE
	density = FALSE

	var/is_whitelist = FALSE
	var/strict_types = FALSE

	var/list/types = list()
	var/visible = FALSE

/obj/structure/blocker/forcefield/get_projectile_hit_boolean(obj/projectile/P)
	if(!is_whitelist)
		return FALSE
	. = ..()

/obj/structure/blocker/forcefield/BlockedPassDirs(atom/movable/AM, target_dir)
	var/whitelist_no_block = is_whitelist? NO_BLOCKED_MOVEMENT : BLOCKED_MOVEMENT

	if(strict_types)
		if(AM.type in types)
			return whitelist_no_block
	else
		for(var/type in types)
			if(istype(AM, type))
				return whitelist_no_block

	return !whitelist_no_block

/obj/structure/blocker/forcefield/Initialize(mapload, ...)
	. = ..()

	if(!visible)
		invisibility = 101


/obj/structure/blocker/forcefield/vehicles
	types = list(/obj/vehicle/)


/obj/structure/blocker/forcefield/vehicles/handle_vehicle_bump(obj/vehicle/multitile/multitile_vehicle)
	if(multitile_vehicle.vehicle_flags & VEHICLE_BYPASS_BLOCKERS)
		return TRUE
	return FALSE

/obj/structure/blocker/forcefield/multitile_vehicles
	types = list(/obj/vehicle/multitile/)


/obj/structure/blocker/forcefield/multitile_vehicles/handle_vehicle_bump(obj/vehicle/multitile/multitile_vehicle)
	if(multitile_vehicle.vehicle_flags & VEHICLE_BYPASS_BLOCKERS)
		return TRUE
	return FALSE

/obj/structure/blocker/forcefield/human
	types = list(/mob/living/carbon/human)
	icon_state = "purple_line"

	visible = TRUE

/obj/structure/blocker/forcefield/human/bulletproof/get_projectile_hit_boolean()
	return TRUE

/obj/structure/blocker/forcefield/all
	types = list(/mob/living/carbon/human, /mob/living/carbon/xenomorph, /obj/item/weapon, /mob/living/simple_animal/hostile/retaliate/giant_lizard)
	icon_state = "purple_line"

	visible = TRUE

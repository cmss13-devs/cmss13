#define CLIMB_DELAY_SHORT 0.2 SECONDS
#define CLIMB_DELAY_MEDIUM 1 SECONDS
#define CLIMB_DELAY_LONG 2 SECONDS

/obj/structure
	icon = 'icons/obj/structures/structures.dmi'
	var/climbable
	var/climb_delay = CLIMB_DELAY_LONG
	var/breakable
	var/list/debris
	var/unslashable = FALSE
	var/wrenchable = FALSE
	blocks_emissive = EMISSIVE_BLOCK_GENERIC
	health = STRUCTURE_HEALTH_BASE
	anchored = TRUE
	projectile_coverage = PROJECTILE_COVERAGE_MEDIUM
	can_block_movement = TRUE

/obj/structure/Initialize(mapload, ...)
	. = ..()
	if(climbable)
		verbs += /obj/structure/proc/climb_on

/obj/structure/Destroy()
	//before ..() because the parent does loc = null
	for(var/atom/movable/A in contents_recursive())
		var/obj/O = A
		if(!istype(O))
			continue
		if(O.unacidable)
			O.forceMove(get_turf(loc))
	debris = null
	. = ..()

/obj/structure/BlockedPassDirs(atom/movable/mover, target_dir)
	return apply_wall_cling_passage(mover, ..())

/obj/structure/BlockedExitDirs(atom/movable/mover, target_dir)
	return apply_wall_cling_passage(mover, ..())

/obj/structure/proc/apply_wall_cling_passage(atom/movable/mover, blocked_dirs)
	if(!blocked_dirs || !(flags_atom & ON_BORDER) || !is_wall_cling_ledge())
		return blocked_dirs
	var/mob/living/climber = mover
	if(istype(climber) && climber.is_wall_clinging_here())
		return NO_BLOCKED_MOVEMENT
	return blocked_dirs

/// Whether a wall clinger can cross this edge in either direction.
/obj/structure/proc/is_wall_cling_ledge()
	return FALSE

/obj/structure/attack_animal(mob/living/user)
	if(breakable)
		if(user.wall_smash)
			visible_message(SPAN_DANGER("[user] smashes [src] apart!"))
			deconstruct(FALSE)

/obj/structure/attackby(obj/item/W, mob/user)
	if(HAS_TRAIT(W, TRAIT_TOOL_WRENCH))
		if(user.action_busy)
			return TRUE
		toggle_anchored(W, user)
		return TRUE
	. = ..()

/obj/structure/ex_act(severity, direction)
	if(explo_proof)
		return

	if(src.health) //Prevents unbreakable objects from being destroyed
		src.health -= severity
		if(src.health <= 0)
			handle_debris(severity, direction)
			deconstruct(FALSE)

/obj/structure/proc/handle_debris(severity = 0, direction = 0)
	if(!LAZYLEN(debris))
		return
	switch(severity)
		if(0)
			for(var/thing in debris)
				new thing(loc)
		if(0 to EXPLOSION_THRESHOLD_HIGH) //beyond EXPLOSION_THRESHOLD_HIGH, the explosion is too powerful to create debris. It's all atomized.
			for(var/thing in debris)
				var/obj/item/I = new thing(loc)
				I.explosion_throw(severity, direction)

/obj/structure/proc/climb_on()

	set name = "Climb structure"
	set desc = "Climbs onto a structure."
	set category = "Object"
	set src in oview(1)

	do_climb(usr)

/obj/structure/MouseDrop_T(mob/target, mob/user)
	if(try_wall_cling_drop(target, user))
		return
	. = ..()
	var/mob/living/H = user
	if(!istype(H) || target != user) //No making other people climb onto tables.
		return

	do_climb(target)

/obj/structure/proc/can_climb(mob/living/user)
	if(!climbable || !can_touch(user) || !(user.mobility_flags & MOBILITY_MOVE))
		return FALSE

	var/turf/T = get_turf(src)
	if(flags_atom & ON_BORDER)
		T = get_step(get_turf(src), dir)
		if(user.loc == T)
			T = get_turf(src)

	var/turf/U = get_turf(user)
	if(!istype(T) || !istype(U))
		return FALSE

	user.add_temp_pass_flags(PASS_MOB_THRU|PASS_OVER_THROW_MOB)
	var/atom/blocker = LinkBlocked(user, U, T, list(src))
	user.remove_temp_pass_flags(PASS_MOB_THRU|PASS_OVER_THROW_MOB)

	if(blocker)
		to_chat(user, SPAN_WARNING("\The [blocker] prevents you from climbing [src]."))
		return FALSE

	return TRUE

/obj/structure/proc/do_climb(mob/living/user, mods)
	if(!can_climb(user))
		return FALSE

	if(istype(loc, /turf/open_space) && user.a_intent != INTENT_HARM)
		var/turf/open_space/open = loc
		open.climb_down(user)
		return FALSE


	var/list/climbdata = list("climb_delay" = climb_delay)
	SEND_SIGNAL(user, COMSIG_LIVING_CLIMB_STRUCTURE, climbdata)
	var/final_climb_delay = climbdata["climb_delay"] //so it doesn't set structure's climb_delay to permanently be modified

	var/climb_over_string = final_climb_delay < 1 SECONDS ? "vaulting over" : "climbing onto"
	user.visible_message(SPAN_WARNING("[user] starts [flags_atom & ON_BORDER ? "leaping over" : climb_over_string] \the [src]!"))

	if(!do_after(user, final_climb_delay, INTERRUPT_NO_NEEDHAND, BUSY_ICON_GENERIC, numticks = 2))
		return FALSE

	if(!can_climb(user))
		return FALSE

	var/turf/TT = get_turf(src)
	if(flags_atom & ON_BORDER)
		TT = get_step(get_turf(src), dir)
		if(user.loc == TT)
			TT = get_turf(src)

	var/climb_string = final_climb_delay < 1 SECONDS ? "[user] vaults over \the [src]!" : "[user] climbs onto \the [src]!"
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(skillcheck(H, SKILL_ENDURANCE, SKILL_ENDURANCE_MASTER))
			climb_string = "[user] tactically vaults over \the [src]!"
	user.visible_message(SPAN_WARNING(climb_string))

	var/list/grabbed_things = list()
	for(var/obj/item/grab/grabbing in list(user.l_hand, user.r_hand))
		grabbed_things += grabbing.grabbed_thing
		grabbing.grabbed_thing.forceMove(user.loc)
	user.forceMove(TT)
	for(var/atom/movable/thing as anything in grabbed_things) // grabbed things aren't moved to the tile immediately to: make the animation better, preserve the grab
		thing.forceMove(TT)
	return TRUE

/obj/structure/proc/structure_shaken()

	for(var/mob/living/M in get_turf(src))

		if(HAS_TRAIT(M, TRAIT_FLOORED))
			return //No spamming this on people.

		M.apply_effect(5, WEAKEN)
		to_chat(M, SPAN_WARNING("You topple as \the [src] moves under you!"))

		if(prob(25))

			var/damage = rand(15,30)
			var/mob/living/carbon/human/H = M
			if(!istype(H))
				to_chat(H, SPAN_DANGER("You land heavily!"))
				M.apply_damage(damage, BRUTE)
				return

			var/obj/limb/affecting

			switch(pick(list("ankle","wrist","head","knee","elbow")))
				if("ankle")
					affecting = H.get_limb(pick("l_foot", "r_foot"))
				if("knee")
					affecting = H.get_limb(pick("l_leg", "r_leg"))
				if("wrist")
					affecting = H.get_limb(pick("l_hand", "r_hand"))
				if("elbow")
					affecting = H.get_limb(pick("l_arm", "r_arm"))
				if("head")
					affecting = H.get_limb("head")

			if(affecting)
				to_chat(M, SPAN_DANGER("You land heavily on your [affecting.display_name]!"))
				affecting.take_damage(damage, 0)
				if(affecting.parent)
					affecting.parent.add_autopsy_data("Misadventure", damage)
			else
				to_chat(H, SPAN_DANGER("You land heavily!"))
				H.apply_damage(damage, BRUTE)
	return

/obj/structure/proc/can_touch(mob/living/user)
	if(!user)
		return 0
	if(!Adjacent(user) || !isturf(user.loc))
		return 0
	if(user.is_mob_restrained() || user.buckled)
		to_chat(user, SPAN_NOTICE("You need your hands and legs free for this."))
		return 0
	if(user.is_mob_incapacitated(TRUE) || user.body_position == LYING_DOWN)
		return 0
	if(isRemoteControlling(user))
		to_chat(user, SPAN_NOTICE("You need hands for this."))
		return 0
	return 1

/obj/structure/proc/toggle_anchored(obj/item/W, mob/user)
	if(!wrenchable)
		to_chat(user, SPAN_WARNING("[src] cannot be [anchored ? "un" : ""]anchored."))
		return FALSE
	else
		// Wrenching is faster if we are better at engineering
		var/timer = max(10, 40 - user.skills.get_skill_level(SKILL_ENGINEER) * 10)
		if(do_after(usr, timer, INTERRUPT_ALL, BUSY_ICON_BUILD))
			anchored = !anchored
			playsound(loc, 'sound/items/Ratchet.ogg', 25, 1)
			if(anchored)
				user.visible_message(SPAN_NOTICE("[user] anchors [src] into place."),SPAN_NOTICE("You anchor [src] into place."))
				for(var/obj/medlink in loc)
					SEND_SIGNAL(medlink, COMSIG_STRUCTURE_WRENCHED, src)
			else
				user.visible_message(SPAN_NOTICE("[user] unanchors [src]."),SPAN_NOTICE("You unanchor [src]."))
				for(var/obj/medlink in loc)
					SEND_SIGNAL(medlink, COMSIG_STRUCTURE_UNWRENCHED, src)
			return TRUE

/obj/structure/get_applying_acid_time()
	if(unacidable)
		return -1

	return 4 SECONDS

/obj/structure/Collided(atom/movable/AM)
	..()
	// NOTE: We aren't requiring a parent call to ensure this signal is sent
	SEND_SIGNAL(src, COMSIG_STRUCTURE_COLLIDED, AM)

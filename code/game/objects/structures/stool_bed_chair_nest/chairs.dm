#define DROPSHIP_CHAIR_UNFOLDED 1
#define DROPSHIP_CHAIR_FOLDED 2
#define DROPSHIP_CHAIR_BROKEN 3

/obj/structure/bed/chair //YES, chairs are a type of bed, which are a type of stool. This works, believe me. -Pete
	name = "chair"
	desc = "A rectangular metallic frame sitting on four legs with a back panel. Designed to fit the sitting position, more or less comfortably."
	icon_state = "chair"
	buckle_lying = 0
	foldabletype = /obj/item/weapon/twohanded/folded_metal_chair
	var/north_layer = FLY_LAYER
	var/non_north_layer = OBJ_LAYER
	var/propelled = FALSE //Check for fire-extinguisher-driven chairs
	var/can_rotate = TRUE
	var/stacked_size = 0
	var/list/shimmy_data = list()
	/// Earliest time another movement input from a pilot seat may offset the CAS camera.
	var/next_camera_offset_time = 0

/obj/structure/bed/chair/Initialize()
	. = ..()
	handle_rotation()

	if(!can_rotate)
		verbs.Remove(/obj/structure/bed/chair/verb/rotate)
	RegisterSignal(src, COMSIG_ATOM_DIR_CHANGE, PROC_REF(handle_rotation_on_dir_change))

/obj/structure/bed/chair/LateInitialize()
	. = ..()

	var/turf/found_turf = get_turf(src)
	if(!found_turf || isnull(foldabletype))
		return

	var/list/found_chairs = list()
	for(var/obj/structure/bed/chair/found_chair in found_turf)
		if(!found_chair.foldabletype)
			continue
		found_chairs += found_chair

	if(length(found_chairs) <= 1)
		return

	var/obj/structure/bed/chair/root = src
	for(var/obj/structure/bed/chair/candidate as anything in found_chairs)
		if(candidate.pixel_y < root.pixel_y)
			root = candidate
		else if(candidate.pixel_y == root.pixel_y && candidate.pixel_x < root.pixel_x)
			root = candidate

	if(root != src)
		return

	stacked_size = stacked_size ? stacked_size : 1

	for(var/obj/structure/bed/chair/found_chair as anything in found_chairs)
		if(found_chair == src)
			continue
		if(found_chair.stacked_size)
			for(var/i in 1 to found_chair.stacked_size)
				new /obj/item/weapon/twohanded/folded_metal_chair(src)
				stacked_size++
		else
			new /obj/item/weapon/twohanded/folded_metal_chair(src)
			stacked_size++
		qdel(found_chair)

	update_overlays()
	layer = ABOVE_MOB_LAYER
	unslashable = TRUE
	can_buckle = FALSE
	density = TRUE
	flags_can_pass_all_temp -= PASS_OVER
	projectile_coverage = PROJECTILE_COVERAGE_HIGH


/obj/structure/bed/chair/proc/handle_rotation_on_dir_change(atom/self, dir, newdir)
	SIGNAL_HANDLER
	handle_rotation()


/obj/structure/bed/chair/initialize_pass_flags(datum/pass_flags_container/PF)
	if(PF)
		PF.flags_can_pass_all = PASS_AROUND|PASS_UNDER
	flags_can_pass_all_temp = PASS_OVER

/obj/structure/bed/chair/handle_rotation() //Making this into a separate proc so office chairs can call it on Move()
	if(dir == NORTH)
		layer = north_layer
	else
		layer = non_north_layer
	if(buckled_mob)
		buckled_mob.setDir(dir)
		update_shimmy_data(null, TRUE)
	else
		update_shimmy_data()

/obj/structure/bed/chair/MouseDrop(atom/over)
	if(!foldabletype)
		return
	var/mob/living/carbon/human/H = over
	if(usr != H)
		return
	if(!CAN_PICKUP(H, src))
		return
	if(buckled_mob)
		to_chat(H, SPAN_NOTICE("You cannot fold the chair while [buckled_mob.name] is buckled to it!"))
		return
	if(stacked_size)
		to_chat(H, SPAN_NOTICE("You cannot fold a chair while its stacked!"))
		return
	var/obj/item/weapon/twohanded/folded_metal_chair/folded_chair = new foldabletype(loc)
	if(H.put_in_hands(folded_chair))
		qdel(src)
	else
		to_chat(H, SPAN_NOTICE("You need a free hand to fold up the chair."))
		qdel(folded_chair)

/obj/structure/bed/chair/attack_hand(mob/user)
	. = ..()
	if(stacked_size)
		if(!CAN_PICKUP(user, src))
			return
		var/obj/item/weapon/twohanded/folded_metal_chair/F = locate() in contents
		user.put_in_active_hand(F)
		stacked_size--
		update_overlays()
		if(!stacked_size)
			layer = OBJ_LAYER
			unslashable = FALSE
			can_buckle = TRUE
			density = FALSE
			flags_can_pass_all_temp |= PASS_OVER
			projectile_coverage = PROJECTILE_COVERAGE_MEDIUM

/obj/structure/bed/chair/attack_alien(mob/living/carbon/xenomorph/found_living)
	. = ..()
	if(stacked_size)
		stack_collapse()

/obj/structure/bed/chair/handle_tail_stab(mob/living/carbon/xenomorph/xeno, blunt_stab)
	. = ..()
	if(stacked_size)
		stack_collapse()

/obj/structure/bed/chair/attackby(obj/item/I, mob/user)
	if(HAS_TRAIT(I, TRAIT_TOOL_WRENCH) && stacked_size)
		to_chat(user, SPAN_NOTICE("You'll need to unstack the chairs before you can take one apart."))
		return FALSE
	if(istype(I, /obj/item/weapon/twohanded/folded_metal_chair) && foldabletype)
		if(I.flags_item & WIELDED)
			return ..()
		if(locate(/mob/living) in loc)
			to_chat(user, SPAN_NOTICE("There's someone in the way!"))
			return FALSE
		user.drop_inv_item_to_loc(I, src)
		stacked_size++
		update_overlays()

		if(stacked_size == 1)
			layer = ABOVE_MOB_LAYER
			unslashable = TRUE
			can_buckle = FALSE
			density = TRUE
			flags_can_pass_all_temp -= PASS_OVER
			projectile_coverage = PROJECTILE_COVERAGE_HIGH
			return FALSE

		if(stacked_size > 8)
			to_chat(user, SPAN_WARNING("The stack of chairs looks unstable!"))
			if(prob(sqrt(50 * stacked_size)))
				stack_collapse()
				return FALSE
		return FALSE

	if(istype(I, /obj/item/powerloader_clamp))
		var/obj/item/powerloader_clamp/PC = I
		if(!PC.linked_powerloader)
			qdel(PC)
			return TRUE
		if(!stacked_size)
			to_chat(user, SPAN_WARNING("\The [PC] can only grab stacks of chairs."))
			return TRUE
		//skill reduces the chance of collapse
		if(stacked_size > 8 && prob(50 / user.skills.get_skill_level(SKILL_POWERLOADER)))
			stack_collapse()
			return TRUE

		PC.grab_object(user, src, "chairs", 'sound/machines/hydraulics_2.ogg')
		update_icon()
		return TRUE

	return ..()

/obj/structure/bed/chair/hitby(atom/movable/AM)
	. = ..()
	if(istype(AM, /mob/living) && stacked_size)
		var/mob/living/found_living = AM
		stack_collapse()
		if(ishumansynth_strict(found_living))
			found_living.apply_effect(2, STUN)
			found_living.apply_effect(2, WEAKEN)
	else if(stacked_size > 8 && prob(50))
		stack_collapse()

/obj/structure/bed/chair/ex_act(power)
	. = ..()
	if(stacked_size)
		stack_collapse()

/obj/structure/bed/chair/proc/stack_collapse()
	visible_message(SPAN_HIGHDANGER("The stack of chairs collapses!!!"))
	var/turf/starting_turf = get_turf(src)
	playsound(starting_turf, 'sound/weapons/metal_chair_crash.ogg', 30, 1, 30)
	for(var/obj/item/weapon/twohanded/folded_metal_chair/falling_chair in src.contents)
		stacked_size--
		update_overlays()

		var/list/candidate_target_turfs = range(floor(stacked_size/2), starting_turf)
		candidate_target_turfs -= starting_turf
		var/turf/target_turf = candidate_target_turfs[rand(1, length(candidate_target_turfs))]

		falling_chair.forceMove(starting_turf)
		falling_chair.pixel_x = rand(-8, 8)
		falling_chair.pixel_y = rand(-8, 8)
		falling_chair.throw_atom(target_turf, rand(2, 5), SPEED_FAST, null, TRUE)
	var/obj/item/weapon/twohanded/folded_metal_chair/I = new foldabletype(starting_turf)
	I.throw_atom(starting_turf, rand(2, 5), SPEED_FAST, null, TRUE)
	qdel(src)

/obj/structure/bed/chair/proc/update_overlays()
	overlays.Cut()
	if(!stacked_size)
		name = initial(name)
		desc = initial(desc)
		return
	name = "stack of folding chairs"
	desc = "There seems to be [stacked_size + 1] in the stack, wow!"
	for(var/i in 1 to stacked_size)
		var/image/I = new(src.icon)
		I.dir = src.dir
		var/image/previous_chair_overlay
		if(i == 1)
			switch(src.dir)
				if(NORTH)
					I.pixel_y = pixel_y + 2
				if(SOUTH)
					I.pixel_y = pixel_y + 2
				if(EAST)
					I.pixel_x = pixel_x + 1
					I.pixel_y = pixel_y + 3
				if(WEST)
					I.pixel_x = pixel_x - 1
					I.pixel_y = pixel_y + 3
		else
			previous_chair_overlay = overlays[i - 1]
			switch(src.dir)
				if(NORTH)
					I.pixel_y = previous_chair_overlay.pixel_y + 2
				if(SOUTH)
					I.pixel_y = previous_chair_overlay.pixel_y + 2
				if(EAST)
					I.pixel_x = previous_chair_overlay.pixel_x + 1
					I.pixel_y = previous_chair_overlay.pixel_y + 3
				if(WEST)
					I.pixel_x = previous_chair_overlay.pixel_x - 1
					I.pixel_y = previous_chair_overlay.pixel_y + 3
		if(stacked_size > 8)
			I.pixel_x = I.pixel_x + pick(list(-1, 1))
		overlays += I

/obj/structure/bed/chair/verb/rotate()
	set name = "Rotate Chair"
	set category = "Object"
	set src in oview(1)
	if(CONFIG_GET(flag/ghost_interaction))
		src.setDir(turn(src.dir, 90))
		return
	else
		if(!ishuman(usr))
			return
		human_rotate()
		return

/obj/structure/bed/chair/proc/human_rotate()
	if(!usr || !isturf(usr.loc))
		return
	if(usr.is_mob_incapacitated())
		return
	setDir(turn(src.dir, 90))
	return

#define INDEX_NORTH_OFFSET 1
#define INDEX_SOUTH_OFFSET 2
#define INDEX_EAST_OFFSET 3
#define INDEX_WEST_OFFSET 4
#define INDEX_APPROACH_DIRS 5
#define INDEX_INTERNAL_DIRS 6
#define INDEX_PASS_FLAGS 7

/obj/structure/bed/chair/do_buckle(mob/living/target, mob/user)
	. = ..()
	if(shimmy_data == null)
		return
	for(var/obj/found_obj in get_turf(src))
		if(found_obj == src)
			continue
		if(found_obj.buckled_mob && ispath(found_obj.type, /obj/structure/bed/chair))
			var/obj/structure/bed/chair/found_chair = found_obj
			found_chair.update_shimmy_data(src)	//we need to update the shimmy other_buckled_chair chair to block walking into this buckled chair
			found_chair.AddComponent(/datum/component/shimmy_around, approach_dirs = found_chair.shimmy_data[INDEX_APPROACH_DIRS], internal_dirs = found_chair.shimmy_data[INDEX_INTERNAL_DIRS])
			ADD_TRAIT(target, TRAIT_UNDENSE, TRAIT_SOURCE_BUCKLE)
			target.update_density()	//theres already another buckled chair handling shimmies, but we still dont want our buckled mob to interfere
			return	//shimmying is already handled
	set_density(TRUE)
	add_temp_pass_flags() //you shall not pass
	ADD_TRAIT(target, TRAIT_UNDENSE, TRAIT_SOURCE_BUCKLE)
	target.update_density()
	update_shimmy_data()
	AddComponent(/datum/component/shimmy_around, \
		north_offset = shimmy_data[INDEX_NORTH_OFFSET], \
		south_offset = shimmy_data[INDEX_SOUTH_OFFSET], \
		east_offset = shimmy_data[INDEX_EAST_OFFSET], \
		west_offset = shimmy_data[INDEX_WEST_OFFSET],\
		extra_delay = 0.5 SECONDS, \
		approach_dirs = shimmy_data[INDEX_APPROACH_DIRS],\
		internal_dirs = shimmy_data[INDEX_INTERNAL_DIRS], \
		allowed_pass_flag = shimmy_data[INDEX_PASS_FLAGS])


/obj/structure/bed/chair/proc/update_shimmy_data(obj/structure/bed/chair/neighbor = null, force_update = FALSE)
	if(shimmy_data == null)
		return	//this chair doesnt shimmy
	var/approachness
	switch(dir)
		if(NORTH, SOUTH)
			approachness = EAST | WEST
		if(EAST, WEST)
			approachness = NORTH | SOUTH
	var/internalness = NORTH | SOUTH | EAST | WEST
	if(neighbor && neighbor.buckled_mob || buckled_mob)
		internalness &= ~dir	//cant walk into filled seats
		internalness &= ~turn(dir, 180)
		approachness &= ~turn(dir, 180)	//cant walk from behind into filled seats
		approachness &= ~dir
	var/offset = 14
	shimmy_data = list(-offset, -offset, -offset, -offset, approachness, internalness, PASS_MOB_IS_HUMAN)

	switch(dir)
		if(NORTH)
			shimmy_data[INDEX_EAST_OFFSET] = offset
			shimmy_data[INDEX_WEST_OFFSET] = offset
		if(EAST)
			shimmy_data[INDEX_NORTH_OFFSET]= offset
			shimmy_data[INDEX_SOUTH_OFFSET]= offset
			shimmy_data[INDEX_EAST_OFFSET] = offset
			shimmy_data[INDEX_WEST_OFFSET] = offset
		if(WEST)
			shimmy_data[INDEX_EAST_OFFSET] = offset
			shimmy_data[INDEX_WEST_OFFSET] = offset

	if(dir == NORTH || dir == SOUTH)
		if(pixel_x < 0)
			shimmy_data[INDEX_NORTH_OFFSET]= offset
			shimmy_data[INDEX_SOUTH_OFFSET]= offset
		else
			shimmy_data[INDEX_NORTH_OFFSET]= -offset
			shimmy_data[INDEX_SOUTH_OFFSET]= -offset
	else // EAST || WEST
		if(pixel_y >= 16)
			shimmy_data[INDEX_EAST_OFFSET] = -offset
			shimmy_data[INDEX_WEST_OFFSET] = -offset
		else
			shimmy_data[INDEX_EAST_OFFSET] = offset
			shimmy_data[INDEX_WEST_OFFSET] = offset

	if(force_update && buckled_mob)
		ADD_TRAIT(buckled_mob, TRAIT_UNDENSE, TRAIT_SOURCE_BUCKLE)
		buckled_mob.update_density()
		set_density(TRUE)
		AddComponent(/datum/component/shimmy_around, \
			north_offset = shimmy_data[INDEX_NORTH_OFFSET], \
			south_offset = shimmy_data[INDEX_SOUTH_OFFSET], \
			east_offset  = shimmy_data[INDEX_EAST_OFFSET], \
			west_offset  = shimmy_data[INDEX_WEST_OFFSET], \
			extra_delay  = 0.5 SECONDS, \
			approach_dirs = shimmy_data[INDEX_APPROACH_DIRS], \
			internal_dirs = shimmy_data[INDEX_INTERNAL_DIRS], \
			allowed_pass_flag = shimmy_data[INDEX_PASS_FLAGS] \
		)


/obj/structure/bed/chair/BlockedPassDirs(atom/movable/mover, target_dir)
	if(buckled_mob && isliving(mover) && shimmy_data)
		var/mob/living/creature = mover

		if(!creature.pass_flags)
			return BLOCKED_MOVEMENT

		// small crawlers that can pass should pass anyway
		if(creature.pass_flags.flags_can_pass_all & PASS_TYPE_CRAWLER)
			return ..()

		if(!(creature.pass_flags.flags_pass & shimmy_data[INDEX_PASS_FLAGS]))
			return BLOCKED_MOVEMENT

	return ..()


/obj/structure/bed/chair/unbuckle()
	if(buckled_mob)
		REMOVE_TRAIT(buckled_mob, TRAIT_UNDENSE, TRAIT_SOURCE_BUCKLE)
		buckled_mob.update_density()
	. = ..()
	set_density(FALSE)
	remove_temp_pass_flags()

	var/obj/structure/bed/chair/other_buckled_chair
	var/list/mob/living/shimmied_mobs = list()

	for(var/obj/structure/bed/chair/found_chair in get_turf(src))
		if(found_chair == src)
			continue
		if(found_chair.buckled_mob)
			other_buckled_chair = found_chair
			break

	for(var/mob/living/found_living in get_turf(src))	//any living mobs currently shimmied ??? (have the pixel offsets)
		if(!found_living.buckled && (found_living.pixel_x != initial(found_living.pixel_x) || found_living.pixel_y != initial(found_living.pixel_y)))
			shimmied_mobs += found_living

	if(!other_buckled_chair)	// No other chair is holding anyone → remove all the shimmy offsets from every shimmied mob
		for(var/mob/living/shimmied_living in shimmied_mobs)
			animate(shimmied_living, pixel_x = initial(shimmied_living.pixel_x), pixel_y = initial(shimmied_living.pixel_y), time = 0)
			if(shimmied_living.layer != initial(shimmied_living.layer) && shimmied_living.layer != XENO_HIDING_LAYER)	//shimmy component also alters layering
				shimmied_living.layer = initial(shimmied_living.layer)
		return
	else	// At least one other chair is still occupied –> add a component, if one exists its inheritence will handle everything
		ADD_TRAIT(other_buckled_chair.buckled_mob, TRAIT_UNDENSE, TRAIT_SOURCE_BUCKLE)
		other_buckled_chair.buckled_mob.update_density()
		other_buckled_chair.set_density(TRUE)
		other_buckled_chair.update_shimmy_data(src)
		other_buckled_chair.AddComponent(/datum/component/shimmy_around, \
			north_offset = other_buckled_chair.shimmy_data[INDEX_NORTH_OFFSET], \
			south_offset = other_buckled_chair.shimmy_data[INDEX_SOUTH_OFFSET], \
			east_offset  = other_buckled_chair.shimmy_data[INDEX_EAST_OFFSET], \
			west_offset  = other_buckled_chair.shimmy_data[INDEX_WEST_OFFSET], \
			extra_delay  = 0.5 SECONDS, \
			approach_dirs = other_buckled_chair.shimmy_data[INDEX_APPROACH_DIRS], \
			internal_dirs = other_buckled_chair.shimmy_data[INDEX_INTERNAL_DIRS], \
			allowed_pass_flag = PASS_MOB_IS_HUMAN, \
			existing_shimmiers = shimmied_mobs)

#undef INDEX_NORTH_OFFSET
#undef INDEX_SOUTH_OFFSET
#undef INDEX_EAST_OFFSET
#undef INDEX_WEST_OFFSET
#undef INDEX_APPROACH_DIRS
#undef INDEX_INTERNAL_DIRS

//stacks of chairs (for mapping)
/obj/structure/bed/chair/stack
	name = "Stack of Chairs Spawner; this one has 2 chairs. just use /obj/structure/bed/chair for 1"
	desc = "this gets turned into a stack of chairs on game start (LateInit), this exists soley for mappers to make chair stacks. :o)"
	icon = 'icons/landmarks.dmi'
	icon_state = "chairs_stack"
	stacked_size = 2

/obj/structure/bed/chair/stack/Initialize()
	. = ..()
	var/obj/structure/bed/chair/the_stack = new(get_turf(src))
	the_stack.dir = dir
	for(var/i=1;i<stacked_size;i++)
		the_stack.contents += new/obj/item/weapon/twohanded/folded_metal_chair()
		the_stack.stacked_size++
	the_stack.update_overlays()
	the_stack.layer = ABOVE_MOB_LAYER
	the_stack.unslashable = TRUE
	the_stack.can_buckle = FALSE
	the_stack.density = TRUE
	the_stack.flags_can_pass_all_temp -= PASS_OVER
	the_stack.projectile_coverage = PROJECTILE_COVERAGE_HIGH
	qdel(src)

/obj/structure/bed/chair/stack/three
	name = "Stack of Chairs Spawner; this one has 3 chairs."
	stacked_size = 3

/obj/structure/bed/chair/stack/four
	name = "Stack of Chairs Spawner; this one has 4 chairs."
	stacked_size = 4

/obj/structure/bed/chair/stack/five
	name = "Stack of Chairs Spawner; this one has 5 chairs. override stacked_size for more"
	stacked_size = 5

//Chair types
/obj/structure/bed/chair/bolted
	desc = "A rectangular metallic frame sitting on four legs with a back panel. Designed to fit the sitting position, more or less comfortably. It appears to be bolted to the ground."
	foldabletype = null

/obj/structure/bed/chair/wood
	buildstacktype = /obj/item/stack/sheet/wood
	debris = list(/obj/item/stack/sheet/wood)
	hit_bed_sound = 'sound/effects/woodhit.ogg'
	foldabletype = null

/obj/structure/bed/chair/wood/normal
	icon_state = "wooden_chair"
	name = "wooden chair"
	desc = "Old is never too old to not be in fashion."

/obj/structure/bed/chair/wood/wings
	icon_state = "wooden_chair_wings"
	name = "wooden chair"
	desc = "Old is never too old to not be in fashion."

/obj/structure/bed/chair/comfy
	name = "comfy chair"
	desc = "A chair with leather padding and adjustable headrest. You could probably sit in one of these for ages."
	icon_state = "comfychair"
	color = rgb(255,255,255)
	hit_bed_sound = 'sound/weapons/bladeslice.ogg'
	debris = list()
	foldabletype = null

/obj/structure/bed/chair/comfy/arc
	non_north_layer = BELOW_OBJ_LAYER
	layer = BELOW_OBJ_LAYER

/obj/structure/bed/chair/comfy/orange
	icon_state = "comfychair_orange"

/obj/structure/bed/chair/comfy/beige
	icon_state = "comfychair_beige"

/obj/structure/bed/chair/comfy/teal
	icon_state = "comfychair_teal"

/obj/structure/bed/chair/comfy/black
	icon_state = "comfychair_black"

/obj/structure/bed/chair/comfy/lime
	icon_state = "comfychair_lime"

/obj/structure/bed/chair/comfy/blue
	icon_state = "comfychair_blue"

/obj/structure/bed/chair/comfy/yautja
	name = "alien chair"
	icon = 'icons/obj/structures/machinery/yautja_machines.dmi'
	debris = list(/obj/item/stack/sheet/mineral/sandstone/runed)

/obj/structure/bed/chair/comfy/alpha
	icon_state = "comfychair_alpha"
	name = "Alpha squad chair"
	desc = "A simple chair permanently attached to the floor. Covered with a squeaky and way too hard faux-leather, unevenly painted in Alpha squad red. Only for the bravest and freshest USCM recruits."

/obj/structure/bed/chair/comfy/bravo
	icon_state = "comfychair_bravo"
	name = "Bravo squad chair"
	desc = "A simple chair permanently attached to the floor. Covered with a squeaky and way too hard faux-leather, unevenly painted in Bravo squad brown. Certified fortified on all sides from enemy incursion."

/obj/structure/bed/chair/comfy/charlie
	icon_state = "comfychair_charlie"
	name = "Charlie squad chair"
	desc = "A simple chair permanently attached to the floor. Covered with a squeaky and way too hard faux-leather, unevenly painted in Charlie squad purple. Feels out of place without a full breakfast to accompany it."

/obj/structure/bed/chair/comfy/delta
	icon_state = "comfychair_delta"
	name = "Delta squad chair"
	desc = "A simple chair permanently attached to the floor. Covered with a squeaky and way too hard faux-leather, unevenly painted in Delta squad blue. This chair is most likely to be the first to fight and first to die."

/obj/structure/bed/chair/comfy/ares
	icon_state = "comfychair_ares"
	name = "AI core chair"
	desc = "A functional chair designed for comfortably sitting a single person with intent to facilitate interactions with the ship AI."

/obj/structure/bed/chair/office
	anchored = FALSE
	drag_delay = 1 //Pulling something on wheels is easy
	foldabletype = null
	shimmy_data = null

/obj/structure/bed/chair/office/Initialize(mapload, ...)
	. = ..()
	RegisterSignal(src, COMSIG_MOVABLE_PREBUCKLE, PROC_REF(check_buckle))

/obj/structure/bed/chair/office/Collide(atom/A)
	..()
	if(!buckled_mob)
		return

	if(propelled)
		var/mob/living/occupant = buckled_mob
		unbuckle()

		var/def_zone = rand_zone()
		occupant.throw_atom(A, 3, propelled)
		occupant.apply_effect(6, STUN)
		occupant.apply_effect(6, WEAKEN)
		occupant.apply_effect(6, STUTTER)
		occupant.apply_damage(10, BRUTE, def_zone)
		playsound(src.loc, 'sound/weapons/punch1.ogg', 25, 1)
		if(ishuman(A) && !isyautja(A))
			var/mob/living/victim = A
			def_zone = rand_zone()
			victim.apply_effect(6, STUN)
			victim.apply_effect(6, WEAKEN)
			victim.apply_effect(6, STUTTER)
			victim.apply_damage(10, BRUTE, def_zone)
		occupant.visible_message(SPAN_DANGER("[occupant] crashed into \the [A]!"))

/// Signal other_buckled_chair for COMSIG_MOVABLE_PREBUCKLE to potentially block buckling.
/obj/structure/bed/chair/office/proc/check_buckle(obj/bed, mob/buckle_target, mob/user)
	SIGNAL_HANDLER

	if(buckle_target.mob_size > MOB_SIZE_XENO)
		if(!can_carry_big)
			to_chat(user, SPAN_WARNING("[buckle_target] is too big to buckle in."))
			return COMPONENT_BLOCK_BUCKLE

/obj/structure/bed/chair/office/light
	icon_state = "officechair_white"
	anchored = FALSE

/obj/structure/bed/chair/office/dark
	icon_state = "officechair_dark"
	anchored = FALSE

/obj/structure/bed/chair/dropship
	can_rotate = FALSE
	foldabletype = null

/obj/structure/bed/chair/dropship/pilot
	icon_state = "pilot_chair"
	anchored = TRUE
	name = "pilot's chair"
	desc = "A specially designed chair for pilots to sit in."

/obj/structure/bed/chair/dropship/pilot/unbuckle()
	if(buckled_mob && buckled_mob.buckled == src)
		buckled_mob.reset_view()
	return ..()

/obj/structure/bed/chair/dropship/pilot/relaymove(mob/user, direction)
	return relay_dropship_camera_movement(user, direction)

/// Moves the active Weapon Console camera for the pilot buckled into this seat.
/obj/structure/bed/chair/proc/relay_dropship_camera_movement(mob/user, direction)
	if(user != buckled_mob)
		return
	if(world.time < next_camera_offset_time)
		return

	var/obj/structure/machinery/computer/dropship_weapons/weapon_console
	for(var/datum/tgui/ui as anything in user.tgui_open_uis)
		var/obj/structure/machinery/computer/dropship_weapons/open_console = ui.src_object
		if(ui.closing || !istype(open_console) || QDELETED(open_console))
			continue
		if(open_console.ui_status(user, ui.state) != UI_INTERACTIVE)
			continue
		if(open_console == user.interactee)
			weapon_console = open_console
			break
		if(!weapon_console)
			weapon_console = open_console

	if(!weapon_console)
		return

	if(!weapon_console.offset_firemission_camera(direction, user))
		return
	next_camera_offset_time = world.time + 0.1 SECONDS
	return TRUE

/obj/structure/bed/chair/dropship/passenger
	name = "passenger seat"
	desc = "A sturdy metal chair with a brace that lowers over your body. Holds you in place during high altitude drops."
	icon_state = "hotseat"
	var/image/chairbar = null
	var/chair_state = DROPSHIP_CHAIR_UNFOLDED
	buildstacktype = 0
	unslashable = TRUE
	unacidable = TRUE
	buckling_sound = 'sound/effects/metal_close.ogg'
	var/is_animating = 0

/obj/structure/bed/chair/dropship/passenger/shuttle_chair
	icon_state = "hotseat"

/obj/structure/bed/chair/dropship/passenger/BlockedPassDirs(atom/movable/mover, target_dir, height = 0, air_group = 0)
	if(chair_state == DROPSHIP_CHAIR_UNFOLDED && istype(mover, /obj/vehicle/multitile) && !is_animating)
		visible_message(SPAN_DANGER("[mover] slams into [src] and breaks it!"))
		spawn(0)
			fold_down(1)
		return BLOCKED_MOVEMENT
	return ..()

/obj/structure/bed/chair/dropship/passenger/ex_act(severity)
	return

/obj/structure/bed/chair/dropship/passenger/Initialize()
	. = ..()
	chairbar = image(icon, "hotseat_bars")
	chairbar.layer = ABOVE_MOB_LAYER

/obj/structure/bed/chair/dropship/passenger/shuttle_chair/Initialize()
	. = ..()
	chairbar = image(icon, "hotseat_bars")
	chairbar.layer = ABOVE_MOB_LAYER


/obj/structure/bed/chair/dropship/passenger/afterbuckle()
	if(buckled_mob)
		icon_state = initial(icon_state) + "_buckled"
		overlays += chairbar
	else
		icon_state = initial(icon_state)
		overlays -= chairbar


/obj/structure/bed/chair/dropship/passenger/buckle_mob(mob/found_living, mob/user)
	if(chair_state != DROPSHIP_CHAIR_UNFOLDED)
		return
	..()

/obj/structure/bed/chair/dropship/passenger/proc/fold_down(break_it = 0)
	if(chair_state == DROPSHIP_CHAIR_UNFOLDED)
		is_animating = 1
		flick("hotseat_new_folding", src)
		is_animating = 0
		unbuckle()
		if(break_it)
			chair_state = DROPSHIP_CHAIR_BROKEN
		else
			chair_state = DROPSHIP_CHAIR_FOLDED
		addtimer(VARSET_CALLBACK(src, icon_state, "hotseat_new_folded"), 5) // animation length

/obj/structure/bed/chair/dropship/passenger/shuttle_chair/fold_down(break_it = 1)
	if(chair_state == DROPSHIP_CHAIR_UNFOLDED)
		unbuckle()
		chair_state = DROPSHIP_CHAIR_BROKEN
		icon_state = "hotseat_destroyed"

/obj/structure/bed/chair/dropship/passenger/proc/unfold_up()
	if(chair_state == DROPSHIP_CHAIR_BROKEN)
		return
	is_animating = 1
	flick("hotseat_new_unfolding", src)
	is_animating = 0
	chair_state = DROPSHIP_CHAIR_UNFOLDED
	addtimer(VARSET_CALLBACK(src, icon_state, "hotseat"), 5) // animation length

/obj/structure/bed/chair/dropship/passenger/shuttle_chair/unfold_up()
	if(chair_state == DROPSHIP_CHAIR_BROKEN)
		chair_state = DROPSHIP_CHAIR_UNFOLDED
		icon_state = "hotseat"

/obj/structure/bed/chair/dropship/passenger/shuttle_chair/buckle_mob(mob/living/found_living, mob/living/user)
	if(chair_state != DROPSHIP_CHAIR_UNFOLDED)
		return
	..()

/obj/structure/bed/chair/dropship/passenger/attack_alien(mob/living/user)
	if(chair_state != DROPSHIP_CHAIR_BROKEN)
		playsound(loc, 'sound/effects/metalhit.ogg', 25, 1)
		user.animation_attack_on(src)
		user.visible_message(SPAN_WARNING("[user] smashes \the [src], shearing the bolts!"),
		SPAN_WARNING("You smash \the [src], shearing the bolts!"))
		fold_down(1)
		return XENO_ATTACK_ACTION

/obj/structure/bed/chair/dropship/passenger/shuttle_chair/attackby(obj/item/W, mob/living/user)
	if(HAS_TRAIT(W, TRAIT_TOOL_WRENCH) && chair_state == DROPSHIP_CHAIR_BROKEN)
		to_chat(user, SPAN_WARNING("\The [src] appears to be broken and needs welding."))
		return
	else if((iswelder(W) && chair_state == DROPSHIP_CHAIR_BROKEN))
		if(!HAS_TRAIT(W, TRAIT_TOOL_BLOWTORCH))
			to_chat(user, SPAN_WARNING("You need a stronger blowtorch!"))
			return
		var/obj/item/tool/weldingtool/C = W
		if(C.remove_fuel(0,user))
			playsound(src.loc, 'sound/items/weldingtool_weld.ogg', 25)
			user.visible_message(SPAN_WARNING("[user] begins repairing \the [src]."),
			SPAN_WARNING("You begin repairing \the [src]."))
			if(do_after(user, 20, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
				user.visible_message(SPAN_WARNING("[user] repairs \the [src]."),
				SPAN_WARNING("You repair \the [src]."))
				unfold_up()
				return
	else
		return

/obj/structure/bed/chair/dropship/passenger/attackby(obj/item/W, mob/living/user)
	if(HAS_TRAIT(W, TRAIT_TOOL_WRENCH))
		switch(chair_state)
			if(DROPSHIP_CHAIR_UNFOLDED)
				user.visible_message(SPAN_WARNING("[user] begins loosening the bolts on \the [src]."),
				SPAN_WARNING("You begin loosening the bolts on \the [src]."))
				playsound(loc, 'sound/items/Ratchet.ogg', 25, 1)
				if(do_after(user, 20, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
					user.visible_message(SPAN_WARNING("[user] loosens the bolts on \the [src], folding it into the decking."),
					SPAN_WARNING("You loosen the bolts on \the [src], folding it into the decking."))
					fold_down()
					return
			if(DROPSHIP_CHAIR_FOLDED)
				user.visible_message(SPAN_WARNING("[user] begins unfolding \the [src]."),
				SPAN_WARNING("You begin unfolding \the [src]."))
				playsound(loc, 'sound/items/Ratchet.ogg', 25, 1)
				if(do_after(user, 20, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
					user.visible_message(SPAN_WARNING("[user] unfolds \the [src] from the floor and tightens the bolts."),
					SPAN_WARNING("You unfold \the [src] from the floor and tighten the bolts."))
					unfold_up()
					return
			if(DROPSHIP_CHAIR_BROKEN)
				to_chat(user, SPAN_WARNING("\The [src] appears to be broken and needs welding."))
				return
	else if((iswelder(W) && chair_state == DROPSHIP_CHAIR_BROKEN))
		if(!HAS_TRAIT(W, TRAIT_TOOL_BLOWTORCH))
			to_chat(user, SPAN_WARNING("You need a stronger blowtorch!"))
			return
		var/obj/item/tool/weldingtool/C = W
		if(C.remove_fuel(0,user))
			playsound(src.loc, 'sound/items/weldingtool_weld.ogg', 25)
			user.visible_message(SPAN_WARNING("[user] begins repairing \the [src]."),
			SPAN_WARNING("You begin repairing \the [src]."))
			if(do_after(user, 20, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
				user.visible_message(SPAN_WARNING("[user] repairs \the [src]."),
				SPAN_WARNING("You repair \the [src]."))
				chair_state = DROPSHIP_CHAIR_FOLDED
				return
	else
		. = ..()



/obj/structure/bed/chair/ob_chair
	name = "seat"
	desc = "A comfortable seat."
	icon_state = "ob_chair"
	buildstacktype = null
	unslashable = TRUE
	unacidable = TRUE
	dir = WEST
	foldabletype = null

/obj/structure/bed/chair/hunter
	name = "hunter chair"
	desc = "An exquisitely crafted chair for a large humanoid hunter."
	icon = 'icons/obj/structures/machinery/yautja_machines.dmi'
	icon_state = "chair"
	color = rgb(255,255,255)
	hit_bed_sound = 'sound/weapons/bladeslice.ogg'
	debris = list()
	foldabletype = null

/obj/item/weapon/twohanded/folded_metal_chair //used for when someone picks up the chair
	name = "metal folding chair"
	desc = "A metal folding chair, probably could be turned into a seat by anyone with half a braincell working."
	icon = 'icons/obj/structures/props/furniture/chairs.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/items/furniture_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/items/furniture_righthand.dmi',
	)
	icon_state = "folding_chair"
	item_state = "folding_chair"
	attack_verb = list("bashed", "battered", "chaired")
	force = 1
	throwforce = 3
	sharp = null
	edge = 0
	w_class = SIZE_LARGE
	force_wielded = 10
	flags_item = TWOHANDED
	var/placed_object = /obj/structure/bed/chair

/obj/item/weapon/twohanded/folded_metal_chair/attack(mob/living/found_living as mob, mob/living/user as mob)
	. = ..()
	if(!.)
		return
	if(flags_item & WIELDED)
		found_living.apply_stamina_damage(17, check_zone(user.zone_selected))
	playsound(get_turf(user), 'sound/weapons/metal_chair_clang.ogg', 20, 1)
	return ATTACKBY_HINT_UPDATE_NEXT_MOVE

/obj/item/weapon/twohanded/folded_metal_chair/afterattack(atom/target, mob/user, proximity)
	if(flags_item & WIELDED)
		return
	if(isturf(target))
		var/turf/open/T = target
		if(!(istype(T)) || !proximity || T.density)
			return
		var/area/area = get_area(target)
		if(!area.allow_construction)
			to_chat(user, SPAN_WARNING("[src] must be assembled on a proper surface!"))
			return
		if(!T.allow_construction)
			to_chat(user, SPAN_WARNING("[src] must be assembled on a proper surface!"))
			return
		for(var/atom/movable/AM in T.contents)
			if(AM.density || istype(AM, /obj/structure/bed))
				to_chat(user, SPAN_WARNING("You can't unfold the chair here, [AM] blocks the way."))
				return
		var/obj/O = new placed_object(T)
		O.dir = user.dir
		qdel(src)

/obj/item/weapon/twohanded/folded_metal_chair/mob_launch_collision(mob/living/L)
	playsound(get_turf(src), 'sound/weapons/metal_chair_slam.ogg', 50, 1)
	..()

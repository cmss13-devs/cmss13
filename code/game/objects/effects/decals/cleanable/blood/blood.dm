/obj/effect/decal/cleanable/blood
	name = "blood"
	desc = "It's thick and gooey. This probably isn't a safe place to be."
	gender = PLURAL
	density = FALSE
	anchored = TRUE
	layer = ABOVE_WEED_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	icon = 'icons/effects/blood.dmi'
	icon_state = "mfloor1"
	random_icon_states = list("mfloor1", "mfloor2", "mfloor3", "mfloor4", "mfloor5", "mfloor6", "mfloor7")
	cleanable_type = CLEANABLE_BLOOD
	appearance_flags = PIXEL_SCALE
	overlay_on_initialize = FALSE
	color = BLOOD_COLOR_HUMAN // Color when wet.
	var/base_icon = 'icons/effects/blood.dmi'
	var/list/viruses
	/// the amount of blood that is created for footstep tracking, adds to the base amount of rand(1, 4) for footstep tracking, set to 0 to disable
	var/amount = 1
	var/drying_time = 30 SECONDS
	/// If this dries, track the dry start time for footstep drying
	var/dry_start_time
	/// if the trail can have random offsets to its sprites
	var/randomized = TRUE
	allow_this_to_overlap = TRUE
	var/apply_bloody_feet = TRUE
	garbage = FALSE // Keep for atmosphere

/obj/effect/decal/cleanable/blood/Destroy()
	for(var/datum/disease/D in viruses)
		D.cure(0)
	viruses = null
	return ..()

/obj/effect/decal/cleanable/blood/Initialize(mapload, b_color)
	. = ..()
	if(b_color)
		color = b_color
	update_icon()

	if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/blood_optimization))
		amount = 0
		return
	else if(amount != 0) // blood trails galore
		var/additive = amount
		amount = rand(1 + additive, 4 + additive)

	if(drying_time)
		if(mapload) // Don't use timer at all in mapload - as deleting long running timers during MC init causes issues (see /tg/ issue #56292)
			dry()
			return
		dry_start_time = world.time
		addtimer(CALLBACK(src, PROC_REF(dry)), drying_time * (amount+1))

	if(randomized)
		pixel_x = rand(-16, 16)
		pixel_y = rand(-16, 16)
		var/matrix/rotate = matrix()
		rotate.Turn(rand(0, 359))
		apply_transform(rotate)

/obj/effect/decal/cleanable/blood/cleanup_cleanable(cleaning_reagent, override)
	. = ..()
	if(!. && !QDELING(src))
		qdel(src)

/obj/effect/decal/cleanable/blood/Crossed(atom/movable/crossed_by)
	..()

	if(!apply_bloody_feet)
		return

	// check if the blood is dry and only for carbons
	if(!amount)
		return
	if(QDELETED(crossed_by))
		return
	if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/blood_optimization))
		return
	if(!iscarbon(crossed_by))
		return

	var/mob/living/carbon/crossing_carbon = crossed_by
	if(crossing_carbon.stat != CONSCIOUS)
		return

	crossing_carbon.add_blood(color, BLOOD_FEET)

	if(GLOB.perf_flags & PERF_TOGGLE_NOBLOODPRINTS)
		return

	var/dry_time_left = 0
	if(drying_time)
		dry_time_left = max(0, drying_time - (world.time - dry_start_time))

	if(!crossing_carbon.bloody_footsteps)
		crossing_carbon.AddElement(/datum/element/bloody_feet, dry_time_left, amount, color)
	else
		SEND_SIGNAL(crossing_carbon, COMSIG_HUMAN_BLOOD_CROSSED, amount, color, dry_time_left)

/obj/effect/decal/cleanable/blood/proc/dry()
	amount = 0
	if(cleanable_turf)
		create_overlay() // there might be some weird behaviour associated with blood drying and randomized blood, let me know if its actually the case - nihi
	else
		cleanup_cleanable(override=TRUE)

/obj/effect/decal/cleanable/blood/can_place_cleanable(obj/effect/decal/cleanable/old_cleanable)
	. = ..()

	var/obj/effect/decal/cleanable/blood/B = old_cleanable
	if(istype(B) && B.amount > amount)
		return FALSE

/obj/effect/decal/cleanable/blood/splatter
	random_icon_states = list("mgibbl1", "mgibbl2", "mgibbl3", "mgibbl4", "mgibbl5")
	cleanable_type = CLEANABLE_BLOOD_SPLATTER

/obj/effect/decal/cleanable/blood/drip
	name = "drips of blood"
	desc = "Some small drips of blood."
	gender = PLURAL
	icon = 'icons/effects/drip.dmi'
	icon_state = "1"
	amount = 0 //fuckass tiny drops of blood should not be enough to make footprints
	random_icon_states = list("1","2","3","4","5")
	cleanable_type = CLEANABLE_BLOOD_DRIP
	var/drips

/obj/effect/decal/cleanable/blood/writing
	icon_state = "tracks"
	desc = "It looks like a writing in blood."
	gender = NEUTER
	random_icon_states = list("writing1","writing2","writing3","writing4","writing5")
	amount = 0
	randomized = FALSE
	var/message

/obj/effect/decal/cleanable/blood/writing/New()
	..()
	if(length(random_icon_states))
		for(var/obj/effect/decal/cleanable/blood/writing/W in loc)
			random_icon_states.Remove(W.icon_state)
		icon_state = pick(random_icon_states)
	else
		icon_state = "writing1"

/obj/effect/decal/cleanable/blood/writing/get_examine_text(mob/user)
	. = ..()
	. += "It reads: <font color='[color]'>\"[message]\"<font>"

/obj/effect/decal/cleanable/blood/gibs
	name = "gibs"
	desc = "They look bloody and gruesome."
	gender = PLURAL
	density = FALSE
	anchored = TRUE
	layer = ABOVE_WEED_LAYER
	icon = 'icons/effects/blood.dmi'
	icon_state = "gib1"
	random_icon_states = list("gib1", "gib2", "gib3", "gib4", "gib5", "gib6")
	cleanable_type = CLEANABLE_BLOOD_GIBS
	color = "#830303"
	amount = 2

/obj/effect/decal/cleanable/blood/gibs/update_icon()
	overlays.Cut()

	var/image/giblets = new(base_icon, "[icon_state]_flesh", dir)
	giblets.color = color

	overlays += giblets

/obj/effect/decal/cleanable/blood/gibs/up
	icon_state = "gibup1"
	random_icon_states = list("gib1", "gib2", "gib3", "gib4", "gib5", "gib6", "gibup1", "gibup1", "gibup1")

/obj/effect/decal/cleanable/blood/gibs/down
	icon_state = "gibdown1"
	random_icon_states = list("gib1", "gib2", "gib3", "gib4", "gib5", "gib6", "gibdown1", "gibdown1", "gibdown1")

/obj/effect/decal/cleanable/blood/gibs/body
	icon_state = "gibhead"
	random_icon_states = list("gibhead", "gibtorso")

/obj/effect/decal/cleanable/blood/gibs/limb
	icon_state = "gibleg"
	random_icon_states = list("gibleg", "gibarm")

/obj/effect/decal/cleanable/blood/gibs/core
	icon_state = "gibmid1"
	random_icon_states = list("gibmid1", "gibmid2", "gibmid3")


/obj/effect/decal/cleanable/blood/gibs/proc/streak(list/directions)
	var/direction = pick(directions)
	for (var/i = 0, i < pick(1, 200; 2, 150; 3, 50; 4), i++)
		sleep(3)
		if (i > 0)
			var/obj/effect/decal/cleanable/blood/b = new /obj/effect/decal/cleanable/blood/splatter(src.loc)
			b.color = src.color
			b.update_icon()
			for(var/datum/disease/D in src.viruses)
				var/datum/disease/ND = D.Copy(1)
				LAZYADD(b.viruses, ND)
				ND.holder = b

		if (step_to(src, get_step(src, direction), 0))
			break

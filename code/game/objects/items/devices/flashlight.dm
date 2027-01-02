/obj/item/device/flashlight
	name = "flashlight"
	desc = "A hand-held emergency light."
	icon = 'icons/obj/items/lighting.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/items/lighting_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/items/lighting_righthand.dmi',
	)
	icon_state = "flashlight"
	item_state = ""
	w_class = SIZE_SMALL
	flags_atom = FPRINT|CONDUCT
	flags_equip_slot = SLOT_WAIST

	matter = list("metal" = 50,"glass" = 20)

	light_range = 5
	light_power = 1
	ground_offset_x = 2
	ground_offset_y = 6

	actions_types = list(/datum/action/item_action/toggle/flashlight)
	var/on = FALSE
	var/raillight_compatible = TRUE //Can this be turned into a rail light ?
	var/toggleable = TRUE
	/// Should the flashlight rotate when thrown?
	var/rotation_on_throw = FALSE

	var/can_be_broken = TRUE //can xenos swipe at this to break it/turn it off?
	var/breaking_sound = 'sound/handling/click_2.ogg' //sound used when this happens

/obj/item/device/flashlight/Initialize()
	. = ..()
	update_icon()
	set_light_on(on)

/obj/item/device/flashlight/update_icon()
	. = ..()
	if(on)
		icon_state = "[initial(icon_state)]-on"
	else
		icon_state = initial(icon_state)

/obj/item/device/flashlight/animation_spin(speed = 5, loop_amount = -1, clockwise = TRUE, sections = 3, angular_offset = 0, pixel_fuzz = 0)
	if(rotation_on_throw)
		clockwise = pick(TRUE, FALSE)
		angular_offset = rand(360)
	return ..()

/obj/item/device/flashlight/proc/update_brightness(mob/user = null)
	if(on)
		set_light_range(light_range)
		set_light_on(TRUE)
		update_icon()
	else
		set_light_on(FALSE)

/obj/item/device/flashlight/attack_self(mob/user)
	..()

	if(!toggleable)
		to_chat(user, SPAN_WARNING("You cannot toggle \the [src.name] on or off."))
		return FALSE

	if(!isturf(user.loc))
		to_chat(user, SPAN_WARNING("You cannot turn the light [on ? "off" : "on"] while in [user.loc].")) //To prevent some lighting anomalies.
		return FALSE

	on = !on
	set_light_on(on)
	update_icon()
	for(var/xman in actions)
		var/datum/action/active = xman
		active.update_button_icon()

	return TRUE

/obj/item/device/flashlight/proc/turn_off_light(mob/bearer)
	if(on)
		on = FALSE
		set_light_on(on)
		update_icon()
		for(var/xman in actions)
			var/datum/action/active = xman
			active.update_button_icon()
		return 1
	return 0

/obj/item/device/flashlight/attackby(obj/item/item, mob/user)
	if(HAS_TRAIT(item, TRAIT_TOOL_SCREWDRIVER))
		if(!raillight_compatible) //No fancy messages, just no
			return
		if(on)
			to_chat(user, SPAN_WARNING("Turn off [src] first."))
			return
		if(isstorage(loc))
			var/obj/item/storage/container = loc
			container.remove_from_storage(src)
		if(loc == user)
			user.drop_inv_item_on_ground(src) //This part is important to make sure our light sources update, as it calls dropped()
		var/obj/item/attachable/flashlight/flash = new(src.loc)
		user.put_in_hands(flash) //This proc tries right, left, then drops it all-in-one.
		to_chat(user, SPAN_NOTICE("You modify [src]. It can now be mounted on a weapon."))
		to_chat(user, SPAN_NOTICE("Use a screwdriver on [flash] to change it back."))
		qdel(src) //Delete da old flashlight
		return
	else
		..()

/obj/item/device/flashlight/attack(mob/living/carbon/human/assestment_target, mob/living/carbon/human/user)
	add_fingerprint(user)
	if(on && user.zone_selected == "eyes")

		if((user.getBrainLoss() >= 60) && prob(50)) //too dumb to use flashlight properly
			return ..() //just hit them in the head

		if (!(ishuman(user) || SSticker) && SSticker.mode.name != "monkey") //don't have dexterity
			to_chat(user, SPAN_NOTICE("You don't have the dexterity to do this!"))
			return

		if(ishuman(assestment_target) && ((assestment_target.head && assestment_target.head.flags_inventory & COVEREYES) || (assestment_target.wear_mask && assestment_target.wear_mask.flags_inventory & COVEREYES) || (assestment_target.glasses && assestment_target.glasses.flags_inventory & COVEREYES)))
			to_chat(user, SPAN_NOTICE("You're going to need to remove [(assestment_target.head && assestment_target.head.flags_inventory & COVEREYES) ? "that helmet" : (assestment_target.wear_mask && assestment_target.wear_mask.flags_inventory & COVEREYES) ? "that mask": "those glasses"] first."))
			return

		if(assestment_target == user) //they're using it on themselves
			assestment_target.flash_eyes()
			assestment_target.visible_message(SPAN_NOTICE("[assestment_target] directs [src] to [assestment_target.p_their()] eyes."),
							SPAN_NOTICE("You wave the light in front of your eyes! Wow, that's trippy!"))
			return

		user.visible_message(SPAN_NOTICE("[user] directs [src] to [assestment_target]'s eyes."),
							SPAN_NOTICE("You direct [src] to [assestment_target]'s eyes."))

		if(ishuman_strict(assestment_target)) //robots and aliens are unaffected
			assestment_target.move_eyelids(EYELID_OPEN)
			var/datum/internal_organ/eyes/eyes = assestment_target.internal_organs_by_name["eyes"]
			var/datum/internal_organ/brain/brain = assestment_target.internal_organs_by_name["brain"]
			if(assestment_target.stat == DEAD || assestment_target.sdisabilities & DISABILITY_BLIND || eyes.organ_status == ORGAN_BROKEN || brain.organ_status == ORGAN_BROKEN) //mob is dead, fully blind, or their eyes are
				to_chat(user, SPAN_NOTICE("[assestment_target]'s pupils do not react to the light!"))
			else //they're okay! Well, probably
				assestment_target.flash_eyes()
				assestment_target.emote("rapidblink", intentional = FALSE)
				to_chat(user, SPAN_NOTICE("[assestment_target]'s pupils narrow."))
				return
	else
		return ..()

/obj/item/device/flashlight/attack_alien(mob/living/carbon/xenomorph/assestment_target)
	. = ..()

	if(on && can_be_broken)
		if(breaking_sound)
			playsound(src.loc, breaking_sound, 25, 1)
		turn_off_light()

/obj/item/device/flashlight/on
	on = TRUE

/obj/item/device/flashlight/pen
	name = "penlight"
	desc = "A pen-sized light, used by medical staff to check the condition of eyes, brain, and the overall awareness of patients."
	icon_state = "penlight"
	item_state = ""
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/medical_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/medical_righthand.dmi',
	)
	flags_equip_slot = SLOT_WAIST|SLOT_EAR|SLOT_SUIT_STORE
	flags_atom = FPRINT|CONDUCT
	light_range = 2
	w_class = SIZE_TINY
	throw_speed = SPEED_VERY_FAST
	throw_range = 15
	matter = list("metal" = 10,"glass" = 5)
	raillight_compatible = 0


/obj/item/device/flashlight/pen/attack(mob/living/carbon/human/assestment_target, mob/living/carbon/human/user)
	add_fingerprint(user)
	if(user.a_intent == INTENT_HELP)
		if(on && user.zone_selected == "eyes")
			if(!COOLDOWN_FINISHED(user, penlight_assesment_cooldown))
				to_chat(user, SPAN_WARNING("You can not do that again for a while."))
				return
			if(!ishuman_strict(assestment_target)) //robots and aliens are unaffected
				return
			var/reaction = null
			if(isnull(assestment_target.internal_organs_by_name))
				reaction = "discover that indeed [assestment_target.p_they()] have nothing to be checked"
				return // they have no organs somehow
			if(assestment_target == user) //they're using it on themselves
				user.flash_eyes(flash_timer = 0.25 SECONDS)
				user.visible_message(SPAN_NOTICE("[assestment_target] directs [src] to [assestment_target.p_their()] eyes."),
							SPAN_NOTICE("You wave the light in front of your eyes! Wow, that's trippy!"))
				return
			if(assestment_target.stat == DEAD || (assestment_target.status_flags&FAKEDEATH))
				reaction = "conclude that [assestment_target.p_their()] eyes are completely lifeless, [assestment_target.p_they()] must have passed away"
			else
				var/datum/internal_organ/eyes/eyes = assestment_target.internal_organs_by_name["eyes"]
				var/datum/internal_organ/brain/brain = assestment_target.internal_organs_by_name["brain"]
				if(skillcheck(user, SKILL_MEDICAL, SKILL_MEDICAL_MEDIC))
					assestment_target.flash_eyes(flash_timer = 0.25 SECONDS)
					if(eyes)
						switch(eyes.organ_status)
							if(ORGAN_LITTLE_BRUISED)
								reaction = "notice that [assestment_target.p_their()] eyes are <font color='yellow'>reacting to the light</font>, but [assestment_target.p_their()] pupils seen to <font color='yellow'>react sluggishly and with small delays</font>, [assestment_target.p_their()] vision is probably <font color='yellow'>a little impaired</font>"
							if(ORGAN_BRUISED)
								reaction = "observe that [assestment_target.p_their()] eyes are <font color='orange'>unrealiably reacting to the light</font>, with [assestment_target.p_their()] pupils <font color='orange'>reacting very sluggishly and with noticeable delays</font>, it is probable that [assestment_target.p_their()] vision is <font color='orange'>remarkably impaired</font>"
							if(ORGAN_BROKEN)
								reaction = "notice that [assestment_target.p_their()] eyes are <font color='red'>not reacting to the light</font>, and the pupils of both eyes are <font color='red'>not constricting with the light</font> shine at all, [assestment_target.p_they()] is probably <font color='red'>blind</font>"
							else
								reaction = "perceive that [assestment_target.p_their()] eyes and pupils are <font color='green'>normally reacting to the light</font>, [assestment_target.p_they()] is probably<font color='green'> seeing without problems</font>"
					if(brain)
						if(reaction)
							reaction += ". You also "
						switch(brain.organ_status)
							if(ORGAN_LITTLE_BRUISED)
								reaction += "notice that the pupils are <font color='yellow'>consensually constricting with a significant delay</font> when light is separately applied to each eye, meaning that [assestment_target.p_they()] possibly have <font color='yellow'>subtle brain damage</font>"
							if(ORGAN_BRUISED)
								reaction += "notice that the pupils are <font color='orange'>not consensually constricting</font> when light is separately applied to each eye, meaning possible <font color='orange'>brain damage</font>"
							if(ORGAN_BROKEN)
								reaction += "notice that the pupils <font color='red'>have different sizes and are assymmetric</font>, [assestment_target.p_they()] possibly have <font color='red'>severe brain damage</font>"
							else
								reaction += "notice that the pupils are <font color='green'>consensually and normally constricting</font> when light is separately applied to each eye, [assestment_target.p_their()] brain is <font color='green'>probably fine</font>"
					else
						reaction = "can't see anything at all, weirdly enough"
				else

					reaction = "don't really know what you are looking for, you don't know anything about medicine"
			user.visible_message("[user] directs [src] to [assestment_target]'s eyes.", "You point [src] to [assestment_target.p_their()] eyes to begin analysing them further and... you [reaction].")
			COOLDOWN_START(user, penlight_assesment_cooldown, 10 SECONDS)
			log_interact(user, assestment_target, "[key_name(user)] eye assessed [key_name(assestment_target)] with a [name] at [get_area_name(user.loc)] ([user.loc.x], [user.loc.y], [user.loc.z])")
	return ..()

/obj/item/device/flashlight/drone
	name = "low-power flashlight"
	desc = "A miniature lamp, that might be used by small robots."
	icon_state = "penlight"
	item_state = ""
	light_range = 2
	w_class = SIZE_TINY
	raillight_compatible = 0

//The desk lamps are a bit special
/obj/item/device/flashlight/lamp
	name = "desk lamp"
	desc = "A desk lamp with an adjustable mount."
	icon_state = "lamp"
	item_state = "lamp"
	light_range = 5
	w_class = SIZE_LARGE
	on = 0
	raillight_compatible = 0

	breaking_sound = 'sound/effects/Glasshit.ogg'

/obj/item/device/flashlight/lamp/on
	on = TRUE

//Menorah!
/obj/item/device/flashlight/lamp/menorah
	name = "Menorah"
	desc = "For celebrating Chanukah."
	icon_state = "menorah"
	item_state = "menorah"
	light_range = 2
	light_color = LIGHT_COLOR_CANDLE
	w_class = SIZE_LARGE
	on = 1
	breaking_sound = null

//Generic Candelabra
/obj/item/device/flashlight/lamp/candelabra
	name = "candelabra"
	desc = "A fire hazard that can be used to thwack things with impunity."
	icon_state = "candelabra"
	force = 15
	on = TRUE
	light_color = LIGHT_COLOR_CANDLE

	breaking_sound = null

//Green-shaded desk lamp
/obj/item/device/flashlight/lamp/green
	desc = "A classic green-shaded desk lamp."
	icon_state = "lampgreen"
	item_state = "lampgreen"
	light_range = 5

/obj/item/device/flashlight/lamp/tripod
	name = "tripod lamp"
	desc = "An emergency light tube mounted onto a tripod. It seemingly lasts forever."
	icon_state = "tripod_lamp"
	light_range = 6//pretty good
	light_color = LIGHT_COLOR_XENON
	w_class = SIZE_LARGE
	on = 1

/obj/item/device/flashlight/lamp/tripod/grey
	icon_state = "tripod_lamp_grey"

/obj/item/device/flashlight/lamp/item_action_slot_check(mob/user, slot)
	return FALSE // Do not add our verbs to mobs

/obj/item/device/flashlight/lamp/verb/toggle_light()
	set name = "Toggle light"
	set category = "Object"
	set src in oview(1)

	if(istype(usr, /mob/living/carbon/xenomorph)) //Sneaky xenos turning off the lights
		attack_alien(usr)
		return

	if(!usr.stat)
		attack_self(usr)

// FLARES

/obj/item/device/flashlight/flare
	name = "flare"
	desc = "A red USCM issued flare. There are instructions on the side, it reads 'pull cord, make light'."
	w_class = SIZE_SMALL
	light_power = 2
	light_range = 7
	icon_state = "flare"
	item_state = "flare"
	item_icons = list(
		WEAR_AS_GARB = 'icons/mob/humans/onmob/clothing/helmet_garb/misc.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/items/lighting_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/items/lighting_righthand.dmi',
	)
	actions = list() //just pull it manually, neckbeard.
	raillight_compatible = 0
	can_be_broken = FALSE
	rotation_on_throw = TRUE
	var/burnt_out = FALSE
	var/fuel = 16 MINUTES
	var/fuel_rate = AMOUNT_PER_TIME(1 SECONDS, 1 SECONDS)
	var/on_damage = 7
	var/ammo_datum = /datum/ammo/flare
	/// Visible airborne light.
	var/obj/effect/flare_light/sky_light
	/// Airborne and chemical flares leave no spent casing.
	var/delete_on_extinguish = FALSE
	/// Description shown when examining the light overhead.
	var/sky_description = "A red flare hangs in the air, shedding sparks and lighting up the ground below."

	/// Whether to use flame overlays for this flare type
	var/show_flame = TRUE
	/// Tint for the greyscale flare flame
	var/flame_tint = "#ffcccc"
	/// Color correction, added to the whole flame overlay
	var/flame_base_tint = "#ff0000"
	// "But, why are there two colors?"
	// The flame_tint is applied multiplicatively to the greyscale animation
	// However it represents levels within the flame, not the color of the flame as a whole.
	// To get around this, we additively apply flame_base_tint for coloring.

/obj/item/device/flashlight/flare/Initialize()
	. = ..()
	set_light_color(flame_tint)
	ADD_TRAIT(src, TRAIT_IGNITER, TRAIT_SOURCE_INHERENT)

/obj/item/device/flashlight/flare/update_icon()
	overlays?.Cut()
	. = ..()
	if(on)
		icon_state = "[initial(icon_state)]-on"
		if(show_flame)
			var/image/flame = image('icons/obj/items/lighting.dmi', src, "flare_flame")
			flame.color = flame_tint
			flame.appearance_flags = KEEP_APART|RESET_COLOR|RESET_TRANSFORM
			var/image/flame_base = image('icons/obj/items/lighting.dmi', src, "flare_flame")
			flame_base.color = flame_base_tint
			flame_base.appearance_flags = KEEP_APART|RESET_COLOR
			flame_base.blend_mode = BLEND_ADD
			flame.overlays += flame_base
			overlays += flame
	else if(burnt_out)
		icon_state = "[initial(icon_state)]-empty"
	else
		icon_state = "[initial(icon_state)]"

/obj/item/device/flashlight/flare/dropped(mob/user)
	. = ..()
	if(iscarbon(user) && on)
		var/mob/living/carbon/flare_user = user
		flare_user.toggle_throw_mode(THROW_MODE_OFF)

/obj/item/device/flashlight/flare/Destroy()
	STOP_PROCESSING(SSobj, src)
	QDEL_NULL(sky_light)
	return ..()

/// Keep signal coordinates on the firing level. Return whether a CAS designation was created.
/obj/item/device/flashlight/flare/proc/launch_into_sky(mob/user)
	light_range = 6
	light_power = 3
	if(!deploy_sky_light())
		qdel(src)
		return FALSE

	visible_message(SPAN_WARNING("\A [src] bursts into brilliant light in the sky!"))
	invisibility = INVISIBILITY_MAXIMUM
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	explo_proof = TRUE
	anchored = TRUE
	fuel = 3 MINUTES
	return activate_signal(user)

/// Keep the light below the flare even when the visible effect is on a separate level.
/obj/item/device/flashlight/flare/proc/deploy_sky_light(core_tint = flame_tint, halo_tint = flame_base_tint)
	var/turf/origin = get_turf(src)
	if(!origin || sky_light)
		return FALSE
	var/turf/above = SSmapping.get_turf_above(origin)
	if((origin.get_antiair_effects() | above?.get_antiair_effects()) & ANTIAIR_EXTINGUISH_FLARES)
		visible_message(SPAN_WARNING("[src] fizzles out in the cloud overhead!"))
		return FALSE
	delete_on_extinguish = TRUE
	watch_sky_flare_turf(origin)
	if(above)
		watch_sky_flare_turf(above)
	set_light(light_range, light_power, core_tint)
	sky_light = new(above || origin, src, halo_tint)
	return TRUE

/obj/item/device/flashlight/flare/proc/watch_sky_flare_turf(turf/tile)
	RegisterSignal(tile, COMSIG_TURF_EXTINGUISH_SKY_FLARES, PROC_REF(extinguish_sky_flare))
	RegisterSignal(tile, COMSIG_PRE_TURF_CHANGE, PROC_REF(on_sky_flare_turf_change))

/// ChangeTurf clears subscriptions, then passes the replacement turf to these callbacks.
/obj/item/device/flashlight/flare/proc/on_sky_flare_turf_change(turf/source, path, list/new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	post_change_callbacks += CALLBACK(src, PROC_REF(watch_sky_flare_turf))

/obj/item/device/flashlight/flare/proc/extinguish_sky_flare(turf/source)
	SIGNAL_HANDLER
	visible_message(SPAN_WARNING("[src]'s light in the sky fizzles out!"))
	turn_off()

/obj/effect/flare_light
	name = "airborne flare"
	desc = "A brilliant ball of light trailing burning sparks."
	icon = 'icons/effects/particles/generic_particles.dmi'
	icon_state = "snow"
	anchored = TRUE
	flags_atom = NO_ZFALL
	explo_proof = TRUE
	layer = FLY_LAYER
	mouse_opacity = MOUSE_OPACITY_ICON
	blocks_emissive = EMISSIVE_BLOCK_NONE
	light_system = MOVABLE_LIGHT

/obj/effect/flare_light/Initialize(mapload, obj/item/device/flashlight/flare/source, halo_tint)
	. = ..()
	if(!source)
		return INITIALIZE_HINT_QDEL
	name = "airborne [source.name]"
	desc = source.sky_description
	if(z != source.z)
		set_light(source.light_range, source.light_power, source.light_color)
	else
		// On the highest level the source already lights this turf.
		pixel_y = 20

	add_filter("core", 1, outline_filter(2, COLOR_WHITE))
	add_filter("rim", 2, outline_filter(2, source.light_color))
	add_filter("halo", 3, drop_shadow_filter(x = 0, y = 0, size = 6, offset = 2, color = halo_tint))
	var/obj/effect/abstract/particle_holder/sparks = new(src, /particles/sky_flare)
	sparks.particles.color = generator(GEN_COLOR, source.light_color, halo_tint)
	var/rest_height = pixel_y
	animate(src, pixel_y = rest_height + 2, time = 1.2 SECONDS, easing = SINE_EASING, loop = -1)
	animate(pixel_y = rest_height, time = 1.2 SECONDS, easing = SINE_EASING)

/particles/sky_flare
	icon = 'icons/effects/particles/generic_particles.dmi'
	icon_state = list("pixel" = 5, "cross" = 1)
	width = 64
	height = 80
	count = 32
	spawning = 2
	lifespan = 1.2 SECONDS
	fade = 0.7 SECONDS
	position = generator(GEN_CIRCLE, 2, 5)
	velocity = generator(GEN_CIRCLE, 0.4, 1.6)
	gravity = list(0, -0.28)

/obj/item/device/flashlight/flare/process(delta_time)
	fuel -= fuel_rate * delta_time
	if(!sky_light)
		flare_burn_down()
	if(fuel <= 0 || !on)
		burn_out()

/obj/item/device/flashlight/flare/proc/flare_burn_down() //Controls the way in which flares slowly die out. Needs to be overriden by children, or they will be forced to use this light behavior.
	switch(fuel) //The code belows controls the timing on a flares burn out, and the corresponding reduction in effective range.
		if(15.25 MINUTES to 16 MINUTES)
			set_light_range(7)
		if(14.5 MINUTES to 15.24 MINUTES)
			set_light_range(6)
		if(6.5 MINUTES to 14.49 MINUTES)
			set_light_range(5)
		if(5.0 MINUTES to 6.49 MINUTES)
			set_light_range(4)
		if(3.5 MINUTES to 4.99 MINUTES)
			set_light_range(3)
		if(2.0 MINUTES to 3.49 MINUTES)
			set_light_range(2)
		if(0 MINUTES to 1.99 MINUTES)
			set_light_range(1)
			set_light_power(0.5) // A power of 2 results in no light at all, while .5 results in a small light.

// Causes flares to stop with a rotation offset for visual purposes
/obj/item/device/flashlight/flare/animation_spin(speed = 5, loop_amount = -1, clockwise = TRUE, sections = 3, angular_offset = 0, pixel_fuzz = 0)
	pixel_fuzz = 16
	return ..()

/obj/item/device/flashlight/flare/pickup()
	. = ..()
	if(transform)
		apply_transform(matrix()) // reset rotation
	pixel_x = 0
	pixel_y = 0

/obj/item/device/flashlight/flare/proc/burn_out()
	turn_off()
	if(QDELETED(src))
		return
	fuel = 0
	burnt_out = TRUE
	update_icon()
	add_to_garbage(src)
	STOP_PROCESSING(SSobj, src)

/obj/item/device/flashlight/flare/proc/turn_on()
	on = TRUE
	heat_source = 1500
	update_brightness()
	force = on_damage
	damtype = "fire"
	START_PROCESSING(SSobj, src)

/obj/item/device/flashlight/flare/proc/turn_off()
	if(delete_on_extinguish)
		qdel(src)
		return
	on = FALSE
	heat_source = 0
	force = initial(force)
	damtype = initial(damtype)
	if(ismob(loc))
		var/mob/U = loc
		update_brightness(U)
	else
		update_brightness(null)

/obj/item/device/flashlight/flare/attack_self(mob/living/user)

	// Usual checks
	if(!fuel)
		to_chat(user, SPAN_NOTICE("It's out of fuel."))
		return FALSE
	if(on)
		if(!do_after(user, 2.5 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE, src, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
			return
		if(!on)
			return
		var/hand = user.hand ? "l_hand" : "r_hand"
		user.visible_message(SPAN_WARNING("[user] snuffs out [src]."),
		SPAN_WARNING("You snuff out [src], singing your hand."))
		user.apply_damage(7, BURN, hand)
		burn_out()
		//TODO: add snuff out sound so guerilla CLF snuffing flares get noticed
		return

	. = ..()
	// All good, turn it on.
	if(.)
		user.visible_message(SPAN_NOTICE("[user] activates the flare."), SPAN_NOTICE("You pull the cord on the flare, activating it!"))
		playsound(src,'sound/handling/flare_activate_2.ogg', 50, 1) //cool guy sound
		turn_on()
		var/mob/living/carbon/enjoyer = user
		if(istype(enjoyer) && !enjoyer.throw_mode)
			enjoyer.toggle_throw_mode(THROW_MODE_NORMAL)

/obj/item/device/flashlight/flare/proc/activate_signal(mob/living/carbon/human/user)
	return

/obj/item/device/flashlight/flare/on/Initialize()
	. = ..()
	turn_on()

/// Flares deployed by a flare gun
/obj/item/device/flashlight/flare/on/gun

//Special flare subtype for the illumination flare shell
//Acts like a flare, just even stronger, and set length
/obj/item/device/flashlight/flare/on/illumination
	name = "illumination flare"
	desc = "It's really bright, and unreachable."
	sky_description = "A yellow flare burns beneath a small parachute, lighting up the ground below. A small camera can be seen attached to it."
	icon_state = "" //No sprite
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	show_flame = FALSE
	light_range = 7
	var/overhead = TRUE
	delete_on_extinguish = TRUE

/obj/item/device/flashlight/flare/on/illumination/Initialize()
	. = ..()
	if(overhead && isturf(loc) && !deploy_sky_light("#fff6d9", "#ffb443"))
		return INITIALIZE_HINT_QDEL
	fuel = rand(5.0 MINUTES, 6.0 MINUTES) // Approximately half the effective duration of a flare, but justified since it's invincible

/obj/item/device/flashlight/flare/on/illumination/flare_burn_down() // Empty proc to override parent.
	return

/obj/item/device/flashlight/flare/on/illumination/update_icon()
	return

/obj/item/device/flashlight/flare/on/illumination/ex_act(severity)
	return //Nope

/obj/item/device/flashlight/flare/on/starshell_ash
	name = "burning star shell ash"
	desc = "Bright burning ash from a Star Shell 40mm. Don't touch, or it'll burn ya'."
	icon_state = "starshell_ash"
	anchored = TRUE//can't be picked up
	ammo_datum = /datum/ammo/flare/starshell
	show_flame = FALSE
	light_range = 6

/obj/item/device/flashlight/flare/on/starshell_ash/Initialize(mapload, ...)
	if(mapload)
		return INITIALIZE_HINT_QDEL
	. = ..()
	fuel = rand(6.0 MINUTES, 6.5 MINUTES)

/obj/item/device/flashlight/flare/on/starshell_ash/flare_burn_down() // Starshell's own burn_down curve, overrides parent flare.
	switch(fuel)
		if(6.0 MINUTES to 6.5 MINUTES)
			set_light_range(6)
		if(2.5 MINUTES to 5.99 MINUTES)
			set_light_range(5)
		if(2.0 MINUTES to 2.49 MINUTES)
			set_light_range(4)
		if(1.5 MINUTES to 1.99 MINUTES)
			set_light_range(3)
		if(1.0 MINUTES to 1.49 MINUTES)
			set_light_range(2)
		if(0 MINUTES to 0.99 MINUTES)
			set_light_range(1)
			set_light_power(0.5)

/obj/item/device/flashlight/flare/on/illumination/chemical
	name = "chemical light"
	light_range = 0
	overhead = FALSE

/obj/item/device/flashlight/flare/on/illumination/chemical/Initialize(mapload, amount)
	. = ..()
	if(amount < 1)
		return INITIALIZE_HINT_QDEL
	var/square_amount = sqrt(amount)
	// Fuel quickly ramps up to about 15.5 mins then tapers off the more volume there is (6s min)
	fuel = max(((-150 / square_amount) - 2 * sqrt(amount + 2000) + 120), 0.1) MINUTES
	// Range gradually ramps up from 1 to 15
	light_range = max(min(square_amount - 3, 15), MINIMUM_USEFUL_LIGHT_RANGE)
	// Power slowly ramps up from 1 to 5
	light_power = min(0.1 * square_amount + 1, 5)
	set_light(light_range, light_power)


/obj/item/device/flashlight/slime
	gender = PLURAL
	name = "glowing slime"
	desc = "A glowing ball of what appears to be amber."
	icon = 'icons/obj/items/lighting.dmi'
	// not a slime extract sprite but... something close enough!
	icon_state = "floor1"
	item_state = "slime"
	w_class = SIZE_TINY
	light_range = 6
	// Bio-luminesence has one setting, on.
	on = TRUE
	raillight_compatible = FALSE
	// Bio-luminescence does not toggle.
	toggleable = FALSE

/obj/item/device/flashlight/slime/Initialize()
	. = ..()
	set_light(light_range)
	update_brightness()
	icon_state = initial(icon_state)

//******************************Lantern*******************************/

/obj/item/device/flashlight/lantern
	name = "lantern"
	icon_state = "lantern"
	item_state = ""
	desc = "A mining lantern."
	light_range = 6 // luminosity when on
	light_color = "#d69c46"

/obj/item/device/flashlight/lantern/on
	on = TRUE

/obj/item/device/flashlight/lantern/yautja
	name = "lantern"
	icon_state = "yautja"
	item_state = ""
	light_range = 6 // luminosity when on
	desc = "A rugged alien lantern with a metallic frame, emitting a steady red glow. Its light has an unsettling, otherworldly aura."
	light_color = "#f03939"

/obj/item/device/flashlight/lantern/yautja/on
	name = "lantern"
	desc = "A rugged alien lantern with a metallic frame, emitting a steady red glow. Its light has an unsettling, otherworldly aura."
	on = TRUE

//Signal Flare
/obj/item/device/flashlight/flare/signal
	name = "signal flare"
	desc = "A green USCM issued signal flare. The telemetry computer works on chemical reaction that releases smoke and light and thus works only while the flare is burning."
	icon_state = "cas_flare"
	item_state = "cas_flare"
	layer = ABOVE_FLY_LAYER
	ammo_datum = /datum/ammo/flare/signal
	light_range = 5
	var/faction = ""
	var/datum/cas_signal/signal
	var/activate_message = TRUE
	flame_base_tint = "#00aa00"
	flame_tint = "#aaccaa"

/obj/item/device/flashlight/flare/signal/Initialize()
	. = ..()
	fuel = rand(160 SECONDS, 200 SECONDS)
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(roof_indicator))

/obj/item/device/flashlight/flare/signal/proc/get_roof_icon_state()
	var/area/flare_area = get_area(src)
	if(flare_area?.ceiling > CEILING_METAL)
		return "cas_flare-red"
	if(flare_area?.ceiling == CEILING_METAL)
		return "cas_flare-yellow"
	return "cas_flare-on"

/obj/item/device/flashlight/flare/signal/update_icon()
	. = ..()
	if(on)
		icon_state = get_roof_icon_state()

/obj/item/device/flashlight/flare/signal/proc/roof_indicator()
	SIGNAL_HANDLER
	if(on && icon_state != get_roof_icon_state())
		update_icon()

/obj/item/device/flashlight/flare/signal/flare_burn_down()
	return

/obj/item/device/flashlight/flare/signal/attack_self(mob/living/carbon/human/user)
	if(!istype(user))
		return

	. = ..()

	if(.)
		faction = user.faction
		addtimer(CALLBACK(src, PROC_REF(activate_signal), user), 5 SECONDS)

/obj/item/device/flashlight/flare/signal/activate_signal(mob/living/carbon/human/user)
	..()
	if(faction && GLOB.cas_groups[faction])
		signal = new(src)
		signal.target_id = ++GLOB.cas_tracking_id_increment
		name = "[user.assigned_squad ? user.assigned_squad.name : "X"]-[signal.target_id] flare"
		signal.name = name
		signal.linked_cam = new(loc, name)
		GLOB.cas_groups[user.faction].add_signal(signal)
		anchored = TRUE
		if(activate_message)
			visible_message(SPAN_DANGER("[src]'s flame reaches full strength. It's fully active now."), null, 5)
		var/turf/target_turf = get_turf(src)
		msg_admin_niche("Flare target [src] has been activated by [key_name(user, 1)] at ([target_turf.x], [target_turf.y], [target_turf.z]). [ADMIN_JUMP_COORDS(target_turf.x, target_turf.y, target_turf.z)]")
		log_game("Flare target [src] has been activated by [key_name(user, 1)] at ([target_turf.x], [target_turf.y], [target_turf.z]).")
		return TRUE

/obj/item/device/flashlight/flare/signal/attack_hand(mob/user)
	if (!user) return

	if(anchored)
		to_chat(user, "[src] is too hot. You will burn your hand if you pick it up.")
		return
	..()

/obj/item/device/flashlight/flare/signal/Destroy()
	clear_signal()
	return ..()

/obj/item/device/flashlight/flare/signal/turn_off()
	anchored = FALSE
	clear_signal()
	return ..()

/obj/item/device/flashlight/flare/signal/proc/clear_signal()
	if(signal)
		GLOB.cas_groups[faction].remove_signal(signal)
		QDEL_NULL(signal)

/// Signal flares deployed by a flare gun
/obj/item/device/flashlight/flare/signal/gun
	activate_message = FALSE
	sky_description = "A green signal flare showers the ground with sparks."

/obj/item/device/flashlight/flare/signal/gun/activate_signal(mob/living/carbon/human/user)
	turn_on()
	faction = user.faction
	return ..()

/obj/item/device/flashlight/flare/signal/debug
	name = "debug signal flare"
	desc = "A signal flare used to test CAS runs. If you're seeing this, someone messed up."

/obj/item/device/flashlight/flare/signal/debug/Initialize()
	. = ..()
	fuel = INFINITY
	return INITIALIZE_HINT_ROUNDSTART

/obj/item/device/flashlight/flare/signal/debug/LateInitialize()
	activate_signal()

/obj/item/device/flashlight/flare/signal/debug/activate_signal()
	turn_on()
	faction = FACTION_MARINE
	signal = new(src)
	signal.target_id = ++GLOB.cas_tracking_id_increment
	name += " [rand(100, 999)]"
	signal.name = name
	signal.linked_cam = new(loc, name)
	GLOB.cas_groups[FACTION_MARINE].add_signal(signal)
	anchored = TRUE

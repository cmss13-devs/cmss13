

//Xeno-style acids
//Ideally we'll consolidate all the "effect" objects here
//Also need to change the icons
/obj/effect/xenomorph
	name = "alien thing"
	desc = "You shouldn't be seeing this."
	unacidable = TRUE
	icon = 'icons/mob/xenos/effects.dmi'
	layer = FLY_LAYER

/obj/effect/xenomorph/splatter
	name = "splatter"
	desc = "It burns! It burns like hygiene!"
	icon_state = "splatter"
	density = FALSE
	opacity = FALSE
	anchored = TRUE

/obj/effect/xenomorph/splatter/New() //Self-deletes after creation & animation
	..()
	QDEL_IN(src, 8)


/obj/effect/xenomorph/splatterblob
	name = "splatter"
	desc = "It burns! It burns like hygiene!"
	icon_state = "acidblob"
	density = FALSE
	opacity = FALSE
	anchored = TRUE

/obj/effect/xenomorph/splatterblob/New() //Self-deletes after creation & animation
	..()
	QDEL_IN(src, 40)


/obj/effect/xenomorph/spray
	name = "splatter"
	desc = "It burns! It burns like hygiene!"
	icon_state = "acid2"
	density = FALSE
	opacity = FALSE
	anchored = TRUE
	layer = ABOVE_OBJ_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/datum/cause_data/cause_data

	var/hivenumber = XENO_HIVE_NORMAL

	var/stun_duration = 1
	var/initial_hit_damage = 20
	var/damage_amount = 20
	/// Damage while standing
	var/standing_damage_multiplier = 0.4
	/// Damage while prone
	var/prone_damage_multiplier = 0.33
	var/fire_level_to_extinguish = 13

	var/time_to_live = 10

	/// Reduce fire on mobs by 10 stacks
	var/weak_extinguish = FALSE

/obj/effect/xenomorph/spray/no_stun
	stun_duration = 0

/obj/effect/xenomorph/spray/Initialize(mapload, new_cause_data, hive) //Self-deletes
	. = ..()

	// Stats tracking
	cause_data = new_cause_data

	if(hive)
		hivenumber = hive

	if(istype(loc, /turf/closed/wall/resin))
		loc.acid_spray_act()

	var/duplicate_spray = FALSE
	for(var/atom/atm in loc)
		if(atm != src && istype(atm, /obj/effect/xenomorph/spray))
			duplicate_spray = TRUE
			continue
		if(istype(atm, /obj/structure/mineral_door/resin))
			atm.acid_spray_act()
			continue
		if(istype(atm, /obj/flamer_fire))
			var/obj/flamer_fire/flame = atm
			if(flame.fire_variant == FIRE_VARIANT_TYPE_B || flame.tied_reagent?.fire_type == FIRE_VARIANT_TYPE_B)
				flame.extinguish_active_fuel()
			else if(duplicate_spray)
				continue
			else if(flame.firelevel > fire_level_to_extinguish)
				flame.firelevel -= fire_level_to_extinguish
				flame.update_flame()
			else
				qdel(flame)
			continue

		if(duplicate_spray)
			continue

		if (istype(atm, /obj/structure/barricade))
			var/obj/structure/barricade/B = atm
			B.acid_spray_act()
			continue

		if(istype(atm, /obj/effect/alien/weeds/))
			var/obj/effect/alien/weeds/W = atm

			if( !W.linked_hive || W.linked_hive.hivenumber != hivenumber )
				W.acid_spray_act()
				continue

		if(istype(atm, /obj/item/explosive/mine/sharp))
			var/obj/item/explosive/mine/sharp/sharp_mine = atm
			sharp_mine.prime()

		// Humans?
		if(isliving(atm)) //For extinguishing mobs on fire
			var/mob/living/mob = atm

			if(mob != cause_data?.resolve_mob())
				if(!weak_extinguish)
					mob.ExtinguishMob()
				else
					mob.adjust_fire_stacks(-10, min_stacks = 0)

			if(mob.stat == DEAD) // NO. DAMAGING. DEAD. MOBS.
				continue
			if (iscarbon(mob))
				var/mob/living/carbon/carbon = mob
				if (carbon.ally_of_hivenumber(hivenumber))
					continue
				apply_spray(mob)
				mob.apply_armoured_damage(get_xeno_damage_acid(mob, initial_hit_damage), ARMOR_BIO, BURN) // Deal extra damage when first placing ourselves down.

			continue

		if(isVehicleMultitile(atm))
			var/obj/vehicle/multitile/V = atm
			V.handle_acidic_environment(src)
			continue
		if (istype(loc, /turf/open))
			var/turf/open/scorch_turf_target = loc
			if(scorch_turf_target.scorchable)
				scorch_turf_target.scorch(initial_hit_damage)

	if(duplicate_spray)
		return INITIALIZE_HINT_QDEL

	START_PROCESSING(SSobj, src)
	addtimer(CALLBACK(src, PROC_REF(die)), time_to_live)
	animate(src, time_to_live, alpha = 128)

/obj/effect/xenomorph/spray/Destroy()
	STOP_PROCESSING(SSobj, src)
	cause_data = null
	return ..()

/obj/effect/xenomorph/spray/initialize_pass_flags(datum/pass_flags_container/PF)
	..()
	if (PF)
		PF.flags_pass = PASS_FLAGS_ACID_SPRAY

/obj/effect/xenomorph/spray/proc/die()
	STOP_PROCESSING(SSobj, src)
	qdel(src)

/obj/effect/xenomorph/spray/Crossed(AM as mob|obj)
	..()
	if(AM == cause_data?.resolve_mob())
		return

	if(isliving(AM))
		var/mob/living/living_mob = AM
		if(living_mob.ally_of_hivenumber(hivenumber))
			if(!weak_extinguish)
				living_mob.ExtinguishMob()
			else
				living_mob.adjust_fire_stacks(-10, min_stacks = 0)
		else
			apply_spray(living_mob)
	else if(isVehicleMultitile(AM))
		var/obj/vehicle/multitile/V = AM
		V.handle_acidic_environment(src)

//damages human that comes in contact
/obj/effect/xenomorph/spray/proc/apply_spray(mob/living/carbon/human, should_stun = TRUE)

	if(human.body_position == STANDING_UP)
		to_chat(human, SPAN_DANGER("Your feet scald and burn! Argh!"))
		if(ishuman(human))
			human.emote("pain")
			if(should_stun)
				human.KnockDown(stun_duration)
			human.apply_armoured_damage(damage_amount * standing_damage_multiplier, ARMOR_BIO, BURN, "l_foot")
			human.apply_armoured_damage(damage_amount * standing_damage_multiplier, ARMOR_BIO, BURN, "r_foot")

		else if (isxeno(human))
			var/mob/living/carbon/xenomorph/X = human
			if (X.mob_size < MOB_SIZE_BIG && should_stun)
				X.KnockDown(stun_duration)
			X.emote("hiss")
			human.apply_armoured_damage(damage_amount * 0.4 * XVX_ACID_DAMAGEMULT, ARMOR_BIO, BURN)

		human.last_damage_data = cause_data
	else
		human.apply_armoured_damage(damage_amount * prone_damage_multiplier, ARMOR_BIO, BURN) //This is ticking damage!
		to_chat(human, SPAN_DANGER("You are scalded by the burning acid!"))

/obj/effect/xenomorph/spray/weak
	name = "weak splatter"
	desc = "It burns! It burns, but not as much!"
	icon_state = "acid2-weak"

	stun_duration = 1
	damage_amount = 20
	fire_level_to_extinguish = 6
	time_to_live = 6

	var/bonus_damage = 25

/obj/effect/xenomorph/spray/weak/apply_spray(mob/living/carbon/carbone)
	if(ishuman(carbone))
		var/mob/living/carbon/human/hooman = carbone

		var/damage = damage_amount
		var/sizzle_sound = pick('sound/effects/sizzle1.ogg', 'sound/effects/sizzle2.ogg')

		var/buffed_splash = FALSE
		var/datum/effects/acid/acid_effect = locate() in hooman.effects_list
		if(acid_effect)
			buffed_splash = TRUE
			damage += bonus_damage

			acid_effect.enhance_acid()

		var/datum/effects/weak_spray_stack/spray_stack = locate() in hooman.effects_list
		if(!spray_stack)
			spray_stack = new /datum/effects/weak_spray_stack(hooman)
		spray_stack.hit_count++
		damage /= spray_stack.hit_count //less damage every hit

		to_chat(hooman, SPAN_DANGER("Your legs scald and burn! Argh!"))
		hooman.emote(pick("scream", "pain"))
		if (buffed_splash)
			hooman.KnockDown(stun_duration)
			to_chat(hooman, SPAN_HIGHDANGER("The acid coating on you starts bubbling and sizzling wildly!"))
			playsound(hooman, sizzle_sound, 75, 1)
		hooman.last_damage_data = cause_data
		hooman.apply_armoured_damage(damage * 0.25, ARMOR_BIO, BURN, "l_foot", 20)
		hooman.apply_armoured_damage(damage * 0.25, ARMOR_BIO, BURN, "r_foot", 20)
		hooman.apply_armoured_damage(damage * 0.25, ARMOR_BIO, BURN, "l_leg", 20)
		hooman.apply_armoured_damage(damage * 0.25, ARMOR_BIO, BURN, "r_leg", 20)
	else if (isxeno(carbone))
		..(carbone, FALSE)

/obj/effect/xenomorph/spray/strong
	name = "strong splatter"
	desc = "It burns a lot!"
	icon_state = "acid2-strong"

	stun_duration = 2
	damage_amount = 30
	fire_level_to_extinguish = 18
	time_to_live = 3 SECONDS
	// Stuns for 2 seconds, lives for 3 seconds. Seems to stun longer than it lives for at 2 seconds

/obj/effect/xenomorph/spray/strong/no_stun
	stun_duration = 0

/obj/effect/xenomorph/spray/despoiler
	icon_state = "acid2-strong"
	damage_amount = 30
	time_to_live = 2 SECONDS
	stun_duration = 0
	weak_extinguish = TRUE

/obj/effect/xenomorph/spray/despoiler/apply_spray(mob/living/carbon/carbon)
	. = ..()
	var/datum/effects/acid/acid_effect = locate() in carbon.effects_list

	if(!acid_effect)
		acid_effect = new /datum/effects/acid(carbon)

/obj/effect/xenomorph/spray/praetorian
	name = "splatter"
	desc = "It burns! It burns like hygiene!"
	icon_state = "acid2"
	damage_amount = 12
	standing_damage_multiplier = 0.5
	stun_duration = 0

/obj/effect/xenomorph/spray/praetorian/apply_spray(mob/living/carbon/M)
	if(ishuman(M))
		var/mob/living/carbon/human/human = M

		var/datum/effects/prae_acid_stacks/PAS = locate() in human.effects_list

		if(!PAS)
			PAS = new /datum/effects/prae_acid_stacks(human)
			PAS.increment_stack_count()
		else
			PAS.increment_stack_count(2)

		if(human.body_position == STANDING_UP)
			to_chat(human, SPAN_DANGER("Your feet scald and burn! Argh!"))
			human.emote("pain")
			human.last_damage_data = cause_data
			human.apply_armoured_damage(damage_amount * standing_damage_multiplier, ARMOR_BIO, BURN, "l_foot", 50)
			human.apply_armoured_damage(damage_amount * standing_damage_multiplier, ARMOR_BIO, BURN, "r_foot", 50)
		else
			human.apply_armoured_damage(damage_amount * prone_damage_multiplier, ARMOR_BIO, BURN) //This is ticking damage!
			to_chat(human, SPAN_DANGER("You are scalded by the burning acid!"))
	else if (isxeno(M))
		..(M)

//Medium-strength acid
/obj/effect/xenomorph/acid
	name = "acid"
	desc = "Burbling corrosive stuff. I wouldn't want to touch it."
	icon_state = "acid_normal"
	density = FALSE
	opacity = FALSE
	anchored = TRUE
	unacidable = TRUE
	/// Target the acid is melting
	var/atom/acid_t
	/// Duration left to next acid stage
	var/remaining = 0
	/// Acid stages left to complete melting
	var/ticks_left = 3
	/// Factor of duration between acid progression
	var/acid_delay = 1
	/// How much fuel the acid drains from the flare every acid tick
	var/flare_damage = 600
	var/barricade_damage = 40
	var/module_damage = 20
	var/in_weather = FALSE

	/// Set when attempting to clear acid off of an item with extinguish_acid() to prevent an item being extinguished multiple times in a tick.
	COOLDOWN_DECLARE(clear_acid)

//Sentinel weakest acid
/obj/effect/xenomorph/acid/weak
	name = "weak acid"
	acid_delay = 2.5 //250% delay (40% speed)
	barricade_damage = 20
	flare_damage = 180
	module_damage = 10
	icon_state = "acid_weak"

//Superacid
/obj/effect/xenomorph/acid/strong
	name = "strong acid"
	acid_delay = 0.4 //40% delay (250% speed)
	barricade_damage = 100
	flare_damage = 2250
	module_damage = 40
	icon_state = "acid_strong"

/obj/effect/xenomorph/acid/Initialize(mapload, atom/target)
	. = ..()
	acid_t = target
	if(isturf(acid_t))
		ticks_left = 7 // Turf take twice as long to take down.
	else if(istype(acid_t, /obj/structure/barricade))
		ticks_left = 9
	else if(istype(acid_t, /obj/structure/dropship_equipment))
		var/obj/structure/dropship_equipment/module = acid_t
		if(module.ship_base)
			ticks_left = 10
	handle_weather()
	RegisterSignal(SSdcs, COMSIG_GLOB_WEATHER_CHANGE, PROC_REF(handle_weather))
	RegisterSignal(acid_t, COMSIG_MOVABLE_PRE_PICKUP, PROC_REF(attempt_pickup))
	RegisterSignal(acid_t, COMSIG_MOVABLE_MOVED, PROC_REF(move_acid))
	RegisterSignal(acid_t, COMSIG_PARENT_QDELETING, PROC_REF(cleanup))
	START_PROCESSING(SSoldeffects, src)

/obj/effect/xenomorph/acid/Destroy()
	acid_t = null
	STOP_PROCESSING(SSoldeffects, src)
	. = ..()

/obj/effect/xenomorph/acid/proc/cleanup()
	SIGNAL_HANDLER
	qdel(src)

/// Called by COMSIG_MOVABLE_MOVED when an item with acid is moved
/obj/effect/xenomorph/acid/proc/move_acid()
	SIGNAL_HANDLER
	var/turf/new_loc = get_turf(acid_t)
	if(!new_loc)
		qdel(src)
		return
	forceMove(new_loc)

/// Called by COMSIG_MOVABLE_PRE_PICKUP to signal that acid_t can't be picked up because of acid
/obj/effect/xenomorph/acid/proc/attempt_pickup()
	SIGNAL_HANDLER
	return COMPONENT_PICKUP_CANCELED_ACID

/obj/effect/xenomorph/acid/proc/handle_weather()
	SIGNAL_HANDLER

	var/area/acids_area = get_area(src)
	if(!acids_area)
		return

	if(SSweather.is_weather_event && locate(acids_area) in SSweather.weather_areas)
		acid_delay = acid_delay + (SSweather.weather_event_instance.fire_smothering_strength * 0.33) //smothering_strength is 1-10, acid strength is a multiplier
		in_weather = SSweather.weather_event_instance.fire_smothering_strength
	else
		acid_delay = initial(acid_delay)
		in_weather = FALSE

/obj/effect/xenomorph/acid/proc/handle_barricade()
	if(prob(in_weather))
		visible_message(SPAN_XENOWARNING("Acid on \The [acid_t] subsides!"))
		return NONE
	var/obj/structure/barricade/cade = acid_t
	cade.corrosive_acid_act(barricade_damage)
	return (5 SECONDS)

/obj/effect/xenomorph/acid/proc/handle_flashlight()
	var/obj/item/device/flashlight/flare/flare = acid_t
	if(flare.fuel <= 0)
		return NONE
	flare.fuel -= flare_damage
	return (rand(15, 25) SECONDS) * acid_delay

/obj/effect/xenomorph/acid/proc/handle_dropship_module()
	var/obj/structure/dropship_equipment/module = acid_t
	module.update_health(module_damage)
	return (5 SECONDS) * acid_delay

/obj/effect/xenomorph/acid/proc/handle_fuelpump()
	var/obj/structure/machinery/fuelpump/pump = acid_t
	pump.update_health(barricade_damage)
	return (5 SECONDS)

/obj/effect/xenomorph/acid/process(delta_time)
	remaining -= delta_time * (1 SECONDS)
	if(remaining > 0)
		return
	ticks_left -= 1

	var/return_delay = (rand(20, 30) SECONDS) * acid_delay
	if(istype(acid_t, /obj/structure/barricade))
		return_delay = handle_barricade()
	else if(istype(acid_t, /obj/item/device/flashlight/flare))
		return_delay = handle_flashlight()
	else if(istype(acid_t, /obj/structure/dropship_equipment))
		var/obj/structure/dropship_equipment/module = acid_t
		if(module.ship_base) //If its not installed then we dont give it any special handling
			return_delay = handle_dropship_module()
	else if(istype(acid_t, /obj/structure/machinery/fuelpump))
		return_delay = handle_fuelpump()

	if(!ticks_left)
		finish_melting()
		return PROCESS_KILL

	if(!return_delay)
		qdel(src)
		return PROCESS_KILL

	remaining = return_delay

	switch(ticks_left)
		if(6)
			visible_message(SPAN_XENOWARNING("\The [acid_t] is barely holding up against the acid!"))
		if(4)
			visible_message(SPAN_XENOWARNING("\The [acid_t]\s structure is being melted by the acid!"))
		if(2)
			visible_message(SPAN_XENOWARNING("\The [acid_t] is struggling to withstand the acid!"))
		if(0 to 1)
			visible_message(SPAN_XENOWARNING("\The [acid_t] begins to crumble under the acid!"))

/obj/effect/xenomorph/acid/proc/finish_melting()
	playsound(src, "acid_hit", 25, TRUE)

	if(istype(acid_t, /obj/item/weapon/gun))
		var/obj/item/weapon/gun/acid_gun = acid_t
		if(acid_gun.has_second_wind)
			visible_message(SPAN_XENODANGER("[acid_t] loses its shine as the acid bubbles against it."))
			acid_gun.has_second_wind = FALSE
			playsound(src, 'sound/weapons/handling/gun_jam_click.ogg', 25, TRUE)
		else
			visible_message(SPAN_XENODANGER("[acid_t] collapses under its own weight into a puddle of goop and undigested debris!"))
			qdel(acid_t)

	else if(istype(acid_t, /turf))
		visible_message(SPAN_XENODANGER("[acid_t] is terribly damaged by the acid covering it!"))
		if(istype(acid_t, /turf/closed/wall))
			var/turf/closed/wall/wall = acid_t
			new /obj/effect/acid_hole(wall)
		else
			var/turf/turf = acid_t
			turf.ScrapeAway()

	else if(istype(acid_t, /obj/structure/girder))
		var/obj/structure/girder/girder = acid_t
		visible_message(SPAN_XENODANGER("[acid_t] collapses and falls in on itself as the acid melts its frame!"))
		girder.dismantle()

	else if(istype(acid_t, /obj/structure/window/framed))
		var/obj/structure/window/framed/window = acid_t
		visible_message(SPAN_XENODANGER("[acid_t] audibly cracks and fails as the acid bubbles against it!"))
		window.deconstruct(disassembled = FALSE)

	else if(istype(acid_t, /obj/structure/barricade))
		visible_message(SPAN_XENODANGER("[acid_t] cracks and fragments as the acid sizzles against it!"))
		// Don't delete it, just damaj

	else if(istype(acid_t, /obj/structure/machinery/fuelpump))
		visible_message(SPAN_XENODANGER("[acid_t] cracks and fragments as the acid sizzles against it!"))

	else if(istype(acid_t, /obj/structure/dropship_equipment))
		var/obj/structure/dropship_equipment/module = acid_t
		visible_message(SPAN_XENODANGER("[acid_t] is ravaged by the acid that covered it!"))
		if(!module.ship_base)
			qdel(acid_t)

	else if(istype(acid_t, /obj/structure/platform))
		var/obj/structure/platform/P = acid_t
		if(P.explo_proof)
			visible_message(SPAN_XENODANGER("[P] sizzles but remains intact against the acid!"))
			qdel(src)
			return
		visible_message(SPAN_XENODANGER("[P] cracks and fragments as the acid sizzles against it!"))
		P.broken()

	else
		for(var/mob/mob in acid_t)
			mob.forceMove(loc)
		visible_message(SPAN_XENODANGER("[acid_t] collapses under its own weight into a puddle of goop and undigested debris!"))
		qdel(acid_t)

	qdel(src)

/obj/effect/xenomorph/acid/extinguish_acid()
	if(!COOLDOWN_FINISHED(src, clear_acid))
		return
	COOLDOWN_START(src, clear_acid, 1 SECONDS)

	if(istype(acid_t, /obj/item/weapon/gun))
		var/obj/item/weapon/gun/acid_gun = acid_t
		if(!acid_gun.has_second_wind)
			visible_message(SPAN_XENODANGER("[acid_t] seems unaffected and continues to deform!"))
			return FALSE
		else
			visible_message(SPAN_XENODANGER("The sizzling on [acid_t] quiets as the acid is sprayed off of it!"))
			qdel(src)
			return TRUE

/obj/effect/xenomorph/boiler_bombard
	name = "???"
	desc = ""
	icon_state = "boiler_bombard"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	// Config-ish values
	var/damage = 20
	var/time_before_smoke = 35
	var/time_before_damage = 25
	var/smoke_duration = 9
	var/smoke_type = /obj/effect/particle_effect/smoke/xeno_burn

	var/mob/living/carbon/xenomorph/source_xeno = null

/obj/effect/xenomorph/boiler_bombard/New(loc, source_xeno = null)
	// Hopefully we don't get insantiated in these places anyway..
	if (isxeno(source_xeno))
		src.source_xeno = source_xeno

	if (isturf(loc))
		var/turf/T = loc
		if (!T.density)
			..(loc)
		else
			qdel(src)
			return
	else
		qdel(src)
		return

	addtimer(CALLBACK(src, PROC_REF(damage_mobs)), time_before_damage)
	addtimer(CALLBACK(src, PROC_REF(make_smoke)), time_before_smoke)

/obj/effect/xenomorph/boiler_bombard/proc/damage_mobs()
	if (!istype(src) || !isturf(loc))
		qdel(src)
		return
	for (var/mob/living/carbon/human in loc)
		if (isxeno(human))
			if(!source_xeno)
				continue

			var/mob/living/carbon/xenomorph/X = human
			if (source_xeno.can_not_harm(X))
				continue

		if (!human.stat)
			if(source_xeno.can_not_harm(human))
				continue
			human.apply_armoured_damage(damage, ARMOR_BIO, BURN)
			animation_flash_color(human)
			to_chat(human, SPAN_XENODANGER("You are scalded by acid as a massive glob explodes nearby!"))

	icon_state = "boiler_bombard_heavy"

/obj/effect/xenomorph/boiler_bombard/proc/make_smoke()
	var/obj/effect/particle_effect/smoke/S = new smoke_type(loc, 1, create_cause_data(initial(source_xeno?.caste_type), source_xeno), smoke_duration)
	S.spread_speed = smoke_duration + 5 // No spreading

	qdel(src)

/obj/effect/xenomorph/xeno_telegraph
	name = "???"
	desc = ""
	icon_state = "xeno_telegraph_base"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/image/private_visual
	var/list/viewer_images

/obj/effect/xenomorph/xeno_telegraph/proc/show_only_to_xenos()
	private_visual = image(loc = loc)
	private_visual.appearance = appearance
	show_to_xenos()
	invisibility = INVISIBILITY_MAXIMUM

/obj/effect/xenomorph/xeno_telegraph/proc/show_to_xenos()
	viewer_images = list()
	for(var/mob/living/carbon/xenomorph/viewer as anything in GLOB.living_xeno_list)
		var/client/recipient = viewer.client
		if(!recipient)
			continue
		var/image/visual = get_viewer_image(recipient)
		viewer_images[recipient] = visual
		recipient.images += visual

/obj/effect/xenomorph/xeno_telegraph/proc/get_viewer_image(client/recipient)
	return private_visual

/obj/effect/xenomorph/xeno_telegraph/Destroy()
	for(var/client/viewer as anything in viewer_images)
		var/image/visual = viewer_images[viewer]
		viewer.images -= visual
		if(visual != private_visual)
			qdel(visual)
	viewer_images = null
	QDEL_NULL(private_visual)
	return ..()

/// Icon is by default a white sprite, provide an rgb hex code #RRGGBB argument to change.
/obj/effect/xenomorph/xeno_telegraph/New(loc, ttl = 10, color = null)
	..(loc)
	if(color)
		src.color = color
	QDEL_IN(src, ttl)

/obj/effect/xenomorph/xeno_telegraph/red
	color = COLOR_DARK_RED

/obj/effect/xenomorph/xeno_telegraph/yellow
	color = "#799657"

/obj/effect/xenomorph/xeno_telegraph/brown
	color = COLOR_BROWN

/obj/effect/xenomorph/xeno_telegraph/green
	color = COLOR_LIGHT_GREEN

/obj/effect/xenomorph/xeno_telegraph/retrieve_hook
	icon_state = "xeno_telegraph_retrieve_hook_anim"

/obj/effect/xenomorph/xeno_telegraph/perimeter
	icon = 'icons/mob/xenos/telegraph_perimeter.dmi'
	icon_state = "0"

/// AoE telegraph for moves bigger than 3x3
/proc/show_radial_telegraph(turf/center, list/affected_tiles, radius, telegraph_type, duration, outline_color)
	var/list/telegraphs = list()
	if(!center)
		return telegraphs
	if(radius <= 1)
		for(var/turf/tile in affected_tiles)
			telegraphs += new telegraph_type(tile, duration)
		return telegraphs

	var/obj/effect/xenomorph/xeno_telegraph/attack/emblem = new telegraph_type(center, duration)
	telegraphs += emblem
	emblem.underlays.Cut()
	emblem.transform = matrix().Scale(2)
	emblem.appearance_flags |= PIXEL_SCALE

	var/list/footprint = list(center)
	for(var/turf/tile in affected_tiles)
		footprint |= tile
	for(var/turf/tile as anything in footprint)
		var/exposed_edges = NONE
		for(var/direction in GLOB.cardinals)
			if(!(get_step(tile, direction) in footprint))
				exposed_edges |= direction
		if(exposed_edges)
			var/obj/effect/xenomorph/xeno_telegraph/perimeter/edge = new(tile, duration, outline_color)
			edge.icon_state = "[exposed_edges]"
			telegraphs += edge
	return telegraphs

/obj/effect/xenomorph/xeno_telegraph/attack/Initialize()
	. = ..()
	underlays += get_border()

/obj/effect/xenomorph/xeno_telegraph/attack/proc/show_on_target(mob/living/target)
	pixel_x = -target.pixel_x
	pixel_y = -target.pixel_y
	appearance_flags |= RESET_COLOR
	target.vis_contents += src

/obj/effect/xenomorph/xeno_telegraph/attack/proc/get_border()
	var/static/mutable_appearance/red_border
	if(isnull(red_border))
		red_border = create_border(list("#373737" = "#6D0002", "#434343" = "#850001", "#565656" = "#AC0000", "#7E7E7E" = "#EB4210"))
	return red_border

/obj/effect/xenomorph/xeno_telegraph/attack/proc/create_border(list/palette)
	var/icon/border = icon(icon, "xeno_telegraph_attack_base")
	for(var/shade in palette)
		border.SwapColor(shade, palette[shade])
	return mutable_appearance(border)

/obj/effect/xenomorph/xeno_telegraph/attack/brown/get_border()
	var/static/mutable_appearance/brown_border
	if(isnull(brown_border))
		brown_border = create_border(list("#373737" = "#6D3300", "#434343" = "#853E00", "#565656" = "#AC4F00", "#7E7E7E" = "#D79600"))
	return brown_border

/obj/effect/xenomorph/xeno_telegraph/attack/brown/abduct_hook
	icon_state = "xeno_telegraph_abduct_hook_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/brown/high_gallop
	icon_state = "xeno_telegraph_high_gallop_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/brown/stomp
	icon_state = "xeno_telegraph_stomp_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/brown/lash
	icon_state = "xeno_telegraph_lash"

/obj/effect/xenomorph/xeno_telegraph/attack/caustic_embrace
	icon_state = "xeno_telegraph_caustic_embrace_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/caustic_embrace/get_border()
	var/static/mutable_appearance/olive_border
	if(isnull(olive_border))
		olive_border = create_border(list("#373737" = "#334025", "#434343" = "#5A6F40", "#565656" = "#68814B", "#7E7E7E" = "#769255"))
	return olive_border

/obj/effect/xenomorph/xeno_telegraph/attack/empower
	icon_state = "xeno_telegraph_empower_anim"

/// Queen support warnings
/obj/effect/xenomorph/xeno_telegraph/attack/queen
	icon_state = ""

/obj/effect/xenomorph/xeno_telegraph/attack/queen/Initialize()
	. = ..()
	icon = null

/obj/effect/xenomorph/xeno_telegraph/attack/queen/get_border()
	var/static/mutable_appearance/purple_border
	if(isnull(purple_border))
		purple_border = create_border(list("#373737" = "#4C266D", "#434343" = "#623585", "#565656" = "#8651AC", "#7E7E7E" = "#B176FF"))
	return purple_border

/obj/effect/xenomorph/xeno_telegraph/queen_weed_outline
	icon = null
	blocks_emissive = EMISSIVE_BLOCK_NONE
	plane = ABOVE_LIGHTING_PLANE
	layer = ABOVE_LIGHTING_LAYER
	var/turf/center
	/// Each tile can lose its weeds independently.
	var/list/segments

/obj/effect/xenomorph/xeno_telegraph/queen_weed_outline/proc/show_outline(turf/origin, list/visuals)
	center = origin
	segments = list()
	for(var/obj/effect/xenomorph/xeno_telegraph/visual as anything in visuals)
		var/mutable_appearance/segment = new(visual.appearance)
		segment.plane = FLOAT_PLANE
		segment.layer = FLOAT_LAYER
		segment.pixel_x += (visual.x - center.x) * world.icon_size
		segment.pixel_y += (visual.y - center.y) * world.icon_size
		segments[visual] = segment
		overlays += segment
		RegisterSignal(visual, COMSIG_PARENT_QDELETING, PROC_REF(remove_segment))
	show_to_xenos()

/obj/effect/xenomorph/xeno_telegraph/queen_weed_outline/get_viewer_image(client/recipient)
	var/image/queen_weed_outline/visual = new
	visual.center = center
	visual.vis_contents += src
	visual.RegisterSignal(recipient, COMSIG_CLIENT_EYE_CHANGED, TYPE_PROC_REF(/image/queen_weed_outline, follow_eye))
	visual.RegisterSignal(recipient, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/image/queen_weed_outline, on_disconnect))
	visual.follow_eye(recipient, recipient.get_eye())
	return visual

/obj/effect/xenomorph/xeno_telegraph/queen_weed_outline/proc/remove_segment(obj/effect/xenomorph/xeno_telegraph/visual)
	SIGNAL_HANDLER
	overlays -= segments[visual]
	segments -= visual
	if(!length(segments))
		qdel(src)

/obj/effect/xenomorph/xeno_telegraph/queen_weed_outline/Destroy()
	center = null
	segments = null
	return ..()

/// Anchor to the visible eye turf so walls between the viewer and the ripple cannot hide it.
/image/queen_weed_outline
	plane = ABOVE_LIGHTING_PLANE
	layer = ABOVE_LIGHTING_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/turf/center
	var/atom/eye

/image/queen_weed_outline/proc/follow_eye(client/viewer, atom/new_eye)
	SIGNAL_HANDLER
	if(ismovable(eye))
		UnregisterSignal(eye, COMSIG_MOVABLE_MOVED)
	eye = new_eye || viewer.mob
	if(ismovable(eye))
		RegisterSignal(eye, COMSIG_MOVABLE_MOVED, PROC_REF(update_position))
	update_position()

/image/queen_weed_outline/proc/update_position()
	SIGNAL_HANDLER
	var/turf/anchor = get_turf(eye)
	if(!anchor || anchor.z != center.z)
		loc = null
		return
	loc = anchor
	pixel_x = (center.x - anchor.x) * world.icon_size
	pixel_y = (center.y - anchor.y) * world.icon_size

/image/queen_weed_outline/proc/on_disconnect()
	SIGNAL_HANDLER
	qdel(src)

/image/queen_weed_outline/Destroy()
	vis_contents.Cut()
	loc = null
	eye = null
	center = null
	return ..()

/obj/effect/xenomorph/xeno_telegraph/attack/queen/reclamation/get_border()
	var/static/mutable_appearance/green_border
	if(isnull(green_border))
		green_border = create_border(list("#373737" = "#266D26", "#434343" = "#358535", "#565656" = "#51AC51", "#7E7E7E" = "#76FF76"))
	return green_border

/obj/effect/xenomorph/xeno_telegraph/reclamation_outline
	icon = null
	appearance_flags = RESET_COLOR | RESET_TRANSFORM | KEEP_APART
	var/mob/living/carbon/xenomorph/outlined_xeno
	var/assigned_render_target

/obj/effect/xenomorph/xeno_telegraph/reclamation_outline/Initialize(mapload)
	. = ..()
	if(!isxeno(loc))
		return INITIALIZE_HINT_QDEL
	outlined_xeno = loc
	if(!outlined_xeno.render_target)
		assigned_render_target = "reclamation_outline_\ref[src]"
		outlined_xeno.render_target = assigned_render_target
	render_source = outlined_xeno.render_target
	plane = outlined_xeno.plane
	layer = outlined_xeno.layer
	filters += filter(type = "outline", size = 1, color = "#76FF76")
	show_only_to_xenos()
	animate(private_visual, alpha = 0, time = 1 SECONDS)

/obj/effect/xenomorph/xeno_telegraph/reclamation_outline/Destroy()
	if(assigned_render_target && outlined_xeno?.render_target == assigned_render_target)
		outlined_xeno.render_target = null
	outlined_xeno = null
	return ..()

/obj/effect/xenomorph/xeno_telegraph/attack/eviscerate
	icon_state = "xeno_telegraph_eviscerate_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/pierce
	icon_state = "xeno_telegraph_pierce_tail"

/obj/effect/xenomorph/xeno_telegraph/attack/pierce/tip
	icon_state = "xeno_telegraph_pierce_anim"

/proc/show_pierce_telegraph(turf/previous_turf, list/turf/path, reached_tiles)
	for(var/index in 1 to reached_tiles)
		var/turf/path_turf = path[index]
		var/telegraph_type = index == reached_tiles ? /obj/effect/xenomorph/xeno_telegraph/attack/pierce/tip : /obj/effect/xenomorph/xeno_telegraph/attack/pierce
		var/obj/effect/xenomorph/xeno_telegraph/attack/pierce/segment = new telegraph_type(path_turf, 0.6 SECONDS)
		segment.setDir(get_dir(previous_turf, path_turf))
		previous_turf = path_turf

/obj/effect/xenomorph/xeno_telegraph/attack/prae_dash
	icon_state = "xeno_telegraph_prae_dash_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/flurry
	icon_state = "xeno_telegraph_flurry_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/scissor_cut
	icon_state = "xeno_telegraph_scissor_cut_anim"

/obj/effect/xenomorph/xeno_telegraph/attack/scissor_cut/empowered/get_border()
	var/static/mutable_appearance/amber_border
	if(isnull(amber_border))
		amber_border = create_border(list("#373737" = "#D79600", "#434343" = "#E4A615", "#565656" = "#F5BA31", "#7E7E7E" = "#F7CF5F"))
	return amber_border

/obj/effect/xenomorph/acid_damage_delay
	name = "???"
	desc = ""
	icon_state = "boiler_bombard"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	var/damage = 20
	var/message = null
	var/mob/living/carbon/xenomorph/linked_xeno = null
	var/hivenumber = XENO_HIVE_NORMAL
	var/empowered = FALSE

/obj/effect/xenomorph/acid_damage_delay/New(loc, damage = 20, delay = 10, empowered = FALSE, message = null, mob/living/carbon/xenomorph/linked_xeno = null)
	..(loc)

	addtimer(CALLBACK(src, PROC_REF(die)), delay)
	src.damage = damage
	src.message = message
	src.linked_xeno = linked_xeno
	if(src.linked_xeno)
		hivenumber = src.linked_xeno.hivenumber
	if(empowered)
		icon_state = "boiler_bombard_danger"
		src.empowered = empowered

/obj/effect/xenomorph/acid_damage_delay/proc/deal_damage()
	var/xeno_empower_modifier = 1
	var/immobilized_multiplier = 1.45
	if(empowered)
		xeno_empower_modifier = 1.25
	for (var/mob/living/carbon/H in loc)
		if (H.stat == DEAD)
			continue

		if(H.ally_of_hivenumber(hivenumber))
			continue

		animation_flash_color(H)

		if(isxeno(H))
			H.apply_armoured_damage(damage * XVX_ACID_DAMAGEMULT * xeno_empower_modifier, ARMOR_BIO, BURN)
		else
			if(empowered)
				var/datum/effects/acid/acid_effect = locate() in H.effects_list
				if(acid_effect)
					acid_effect.prolong_duration()
				else
					new /datum/effects/acid(H, linked_xeno, initial(linked_xeno.caste_type))
			var/found = null
			if(found)
				H.apply_armoured_damage(damage*immobilized_multiplier, ARMOR_BIO, BURN)
			else
				H.apply_armoured_damage(damage, ARMOR_BIO, BURN)

		if (message)
			to_chat(H, SPAN_XENODANGER(message))

		. = TRUE

/obj/effect/xenomorph/acid_damage_delay/proc/die()
	deal_damage()
	qdel(src)

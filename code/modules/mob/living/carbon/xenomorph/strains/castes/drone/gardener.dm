/datum/xeno_strain/gardener
	name = DRONE_GARDENER
	summary = "Cultivate up to 6 potent fruits, reinforce resin and spread hardy weeds. You regenerate slightly faster on weeds."
	description = "We trade our choice of resin secretions, our corrosive acid, and our ability to transfer plasma for a tiny bit of extra health regeneration on weeds and several new abilities, including the ability to plant hardier weeds, temporarily reinforce structures with our plasma, and to plant up to six potent resin fruits for our sisters by secreting our vital fluids at the cost of a bit of our health for each fruit we shape. Resin Surge can force our fruits to mature rapidly. As shapers of fruits, we can harvest and feed any fruit 50% faster."
	flavor_description = "The glory of gardening: hands in the weeds, head in the dark, heart with resin."
	regen_mult = XENO_REGEN_MULTIPLIER_TIER_1

	actions_to_remove = list(
		/datum/action/xeno_action/activable/secrete_resin,
		/datum/action/xeno_action/onclick/choose_resin,
		/datum/action/xeno_action/activable/corrosive_acid/weak,
		/datum/action/xeno_action/activable/transfer_plasma,
	)
	actions_to_add = list(
		/datum/action/xeno_action/onclick/plant_weeds/gardener, // second macro
		/datum/action/xeno_action/activable/resin_surge, // third macro
		/datum/action/xeno_action/onclick/plant_resin_fruit/greater, // fourth macro
		/datum/action/xeno_action/onclick/change_fruit,
		/datum/action/xeno_action/activable/transfer_plasma,
	)

	behavior_delegate_type = /datum/behavior_delegate/drone_gardener

/datum/xeno_strain/gardener/get_preview_portrait(mob/living/carbon/xenomorph/xeno)
	var/icon/portrait = ..()
	var/icon/fruit_sac = icon('icons/mob/xenos/castes/tier_1/drone_strain_overlays.dmi', "Gardener Drone Walking", SOUTH, 1)
	fruit_sac.Blend(/obj/effect/alien/resin/fruit/greater::gardener_sac_color, ICON_MULTIPLY)
	portrait.Blend(fruit_sac, ICON_OVERLAY)
	return portrait

/datum/xeno_strain/gardener/apply_strain(mob/living/carbon/xenomorph/drone/drone)
	..() // stat modifiers
	drone.available_fruits = list(
		/obj/effect/alien/resin/fruit/greater,
		/obj/effect/alien/resin/fruit/unstable,
		/obj/effect/alien/resin/fruit/spore,
		/obj/effect/alien/resin/fruit/speed,
		/obj/effect/alien/resin/fruit/plasma
	)
	drone.selected_fruit = /obj/effect/alien/resin/fruit/greater
	drone.max_placeable = 6

	// Also change the primacy value for our place construction ability (because we want it in the same place but have another primacy ability)
	for(var/datum/action/xeno_action/action in drone.actions)
		if(istype(action, /datum/action/xeno_action/activable/place_construction))
			action.ability_primacy = XENO_NOT_PRIMARY_ACTION
			break // Don't need to keep looking

/datum/action/xeno_action/onclick/plant_resin_fruit
	ability_stats_type = /datum/xeno_ability_stats/onclick_plant_resin_fruit
	ability_description = "Spend health and plasma to grow a lesser resin fruit for the hive."
	name = "Plant Resin Fruit (50)"
	action_icon_state = "gardener_plant"
	plasma_cost = 50
	macro_path = /datum/action/xeno_action/verb/plant_resin_fruit
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_2
	xeno_cooldown = 5 SECONDS
	var/health_cost = 50

XENO_ABILITY_STATS(onclick_plant_resin_fruit, datum/action/xeno_action/onclick/plant_resin_fruit)
	return list(
		XENO_STAT_HEALTH(health_cost, "Health cost"),
	)

/datum/action/xeno_action/onclick/plant_resin_fruit/greater
	ability_description = "Spend health and plasma to grow your selected variety of potent resin fruit."
	name = "Plant Resin Fruit (100)"
	plasma_cost = 100
	ability_primacy = XENO_PRIMARY_ACTION_4

/datum/action/xeno_action/verb/plant_resin_fruit()
	set category = "Alien"
	set name = "Plant Resin Fruit"
	set hidden = TRUE
	var/action_name = "Plant Resin Fruit"
	handle_xeno_macro(src, action_name)

/datum/action/xeno_action/onclick/plant_resin_fruit/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return

	if(!action_cooldown_check())
		return

	if(!xeno.check_state())
		return
	var/turf/target_turf = xeno.loc

	if(!istype(target_turf))
		to_chat(xeno, SPAN_WARNING("We cannot plant a fruit without a weed garden."))
		return

	var/obj/effect/alien/weeds/target_weeds = locate(/obj/effect/alien/weeds) in target_turf
	if(!target_weeds)
		to_chat(xeno, SPAN_WARNING("There are no weeds to plant a fruit within!"))
		return

	if(target_weeds.hivenumber != xeno.hivenumber)
		to_chat(xeno, SPAN_WARNING("These weeds do not belong to our hive. They will reject our fruit."))
		return

	if(locate(/obj/effect/alien/resin/trap) in range(0, target_turf))
		to_chat(xeno, SPAN_XENOWARNING("We cannot plant our fruit over a resin hole!"))
		return

	if(locate(/obj/effect/alien/resin/fruit) in target_turf)
		to_chat(xeno, SPAN_XENOWARNING("Our fruit has already taken root in this space!"))
		return

	if(check_and_use_plasma_owner())
		if(length(xeno.current_fruits) >= xeno.max_placeable)
			to_chat(xeno, SPAN_XENOWARNING("We cannot sustain another fruit! One must wither away to allow this one to live!"))
			var/obj/effect/alien/resin/fruit/old_fruit = xeno.current_fruits[1]
			xeno.current_fruits.Remove(old_fruit)
			qdel(old_fruit)

		xeno.visible_message(SPAN_XENONOTICE("\The [xeno] secretes fluids and shapes it into a fruit!"),
		SPAN_XENONOTICE("We secrete a portion of our vital fluids and shape them into a fruit!"), null, 5)

		var/obj/effect/alien/resin/fruit/fruit = new xeno.selected_fruit(target_weeds.loc, target_weeds, xeno)
		if(!fruit)
			to_chat(xeno, SPAN_XENOHIGHDANGER("Couldn't find the fruit to place! Contact a coder!"))
			return
		xeno.adjustBruteLoss(health_cost)
		xeno.updatehealth()
		playsound(xeno.loc, SOUND_ALIEN_RESIN_BUILD, 25)
		xeno.current_fruits.Add(fruit)
		xeno.behavior_delegate?.on_update_icons()

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/change_fruit
	preview_icon_file = 'icons/mob/xenos/fruits.dmi'
	preview_icon_state = /obj/effect/alien/resin/fruit/greater::mature_icon_state
	ability_description = "Choose which variety of resin fruit to grow next."
	name = "Change Fruit"
	action_icon_state = "blank"
	plasma_cost = 0
	xeno_cooldown = 0
	macro_path = /datum/action/xeno_action/verb/verb_resin_surge
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_5

/datum/action/xeno_action/onclick/change_fruit/give_to(mob/living/carbon/xenomorph/xeno)
	. = ..()

	button.overlays.Cut()
	button.overlays += image(icon_file, button, action_icon_state)
	button.overlays += image('icons/mob/xenos/fruits.dmi', button, initial(xeno.selected_fruit.mature_icon_state))

/datum/action/xeno_action/onclick/change_fruit/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!xeno.check_state())
		return

	tgui_interact(xeno)
	return ..()

/datum/action/xeno_action/onclick/change_fruit/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/spritesheet/choose_fruit))

/datum/action/xeno_action/onclick/change_fruit/ui_static_data(mob/user)
	var/mob/living/carbon/xenomorph/xeno = user
	if(!istype(xeno))
		return

	. = list()

	var/list/fruits = list()
	for(var/obj/effect/alien/resin/fruit/fruit as anything in xeno.available_fruits)
		var/list/entry = list()

		entry["name"] = initial(fruit.name)
		entry["desc"] = initial(fruit.desc)
		entry["image"] = replacetext(initial(fruit.mature_icon_state), " ", "-")
		entry["id"] = "[fruit]"
		fruits += list(entry)

	.["fruits"] = fruits

/datum/action/xeno_action/onclick/change_fruit/ui_data(mob/user)
	var/mob/living/carbon/xenomorph/xeno = user
	if(!istype(xeno))
		return

	. = list()
	.["selected_fruit"] = xeno.selected_fruit


/datum/action/xeno_action/onclick/change_fruit/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ChooseFruit", "Choose Fruit")
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/action/xeno_action/onclick/change_fruit/Destroy()
	SStgui.close_uis(src)
	return ..()

/datum/action/xeno_action/onclick/change_fruit/ui_state(mob/user)
	return GLOB.always_state

/datum/action/xeno_action/onclick/change_fruit/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/living/carbon/xenomorph/xeno = usr
	if(!istype(xeno))
		return

	switch(action)
		if("choose_fruit")
			var/selected_type = text2path(params["type"])
			if(!(selected_type in xeno.available_fruits))
				return

			var/obj/effect/alien/resin/fruit/fruit = selected_type
			to_chat(xeno, SPAN_NOTICE("We will now build <b>[initial(fruit.name)]\s</b> when secreting resin."))
			//update the button's overlay with new choice
			xeno.behavior_delegate?.on_update_icons()
			button.overlays.Cut()
			button.overlays += image(icon_file, button, action_icon_state)
			button.overlays += image('icons/mob/xenos/fruits.dmi', button, initial(fruit.mature_icon_state))
			xeno.selected_fruit = selected_type
			. = TRUE

		if("refresh_ui")
			. = TRUE
/*
	Resin Surge
*/

/datum/action/xeno_action/activable/resin_surge
	ability_stats_type = /datum/xeno_ability_stats/activable_resin_surge
	ability_description = "Reinforce resin structures or rapidly ripen a resin fruit."
	name = "Resin Surge (75)"
	action_icon_state = "gardener_resin_surge"
	plasma_cost = 75
	xeno_cooldown = 10 SECONDS
	macro_path = /datum/action/xeno_action/verb/verb_resin_surge
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_3
	var/channel_in_progress = FALSE
	var/max_range = 7

XENO_ABILITY_STATS(activable_resin_surge, datum/action/xeno_action/activable/resin_surge)
	return list(
		XENO_STAT_TILES(max_range, "Range"),
	)

/datum/action/xeno_action/activable/resin_surge/use_ability(atom/target_atom, mods)
	var/mob/living/carbon/xenomorph/xeno = owner
	if(!istype(xeno))
		return

	if(!action_cooldown_check())
		return

	if(!xeno.check_state(TRUE))
		return

	if(mods[CLICK_CATCHER])
		return

	if(ismob(target_atom)) // to prevent using thermal vision to bypass clickcatcher
		if(!can_see(xeno, target_atom, max_range))
			to_chat(xeno, SPAN_XENODANGER("We cannot see that location!"))
			return
	else
		if(get_dist(xeno, target_atom) > max_range)
			to_chat(xeno, SPAN_WARNING("That's too far away!"))
			return

	if(!check_and_use_plasma_owner())
		return

	var/turf/target_turf = get_turf(target_atom)

	var/obj/effect/alien/weeds/target_weeds = locate(/obj/effect/alien/weeds) in target_turf
	var/obj/effect/alien/resin/fruit/F = locate(/obj/effect/alien/resin/fruit) in target_turf
	var/obj/structure/mineral_door/resin/door = target_atom
	var/turf/closed/wall/resin/wall = target_turf

	var/wall_present = istype(wall) && wall.hivenumber == xeno.hivenumber
	var/door_present = istype(door) && door.hivenumber == xeno.hivenumber
	// Is my tile either a wall or a door
	if(door_present || wall_present)
		var/structure_to_buff = door || wall
		var/buff_already_present = FALSE
		if(door_present)
			for(var/datum/effects/xeno_structure_reinforcement/sf in door.effects_list)
				buff_already_present = TRUE
				break
		else if(wall_present)
			for(var/datum/effects/xeno_structure_reinforcement/sf in wall.effects_list)
				buff_already_present = TRUE
				break

		if(!buff_already_present)
			new /datum/effects/xeno_structure_reinforcement(structure_to_buff, xeno, ttl = 15 SECONDS)
			xeno.visible_message(SPAN_XENODANGER("\The [xeno] surges the resin around [structure_to_buff], making it temporarily nigh unbreakable!"),
			SPAN_XENONOTICE("We surge the resin around [structure_to_buff], making it temporarily nigh unbreakable!"), null, 5)
		else
			to_chat(xeno, SPAN_XENONOTICE("We haplessly try to surge resin around [structure_to_buff], but it's already reinforced. It'll take a moment for us to recover."))
			xeno_cooldown *= 0.5

	else if(F && F.hivenumber == xeno.hivenumber)
		if(F.mature)
			to_chat(xeno, SPAN_XENONOTICE("The [F] is already mature. The [src.name] does nothing."))
			xeno_cooldown *= 0.5
		else
			to_chat(xeno, SPAN_XENONOTICE("We pour all our energy equal to [F] growth, bringing it to swift maturity!"))
			F.reduce_timer(60 SECONDS) //We want surge to mature any fruit instantly, but you receive dynamic cooldown depending on fruit growth time.
			xeno_cooldown *= dynamic_fruit_surge_cooldown(F)

	else if(target_weeds && istype(target_turf, /turf/open) && target_weeds.hivenumber == xeno.hivenumber)
		xeno.visible_message(SPAN_XENODANGER("\The [xeno] surges the resin, creating an unstable wall!"),
		SPAN_XENONOTICE("We surge the resin, creating an unstable wall!"), null, 5)
		target_turf.place_on_top(/turf/closed/wall/resin/weak)
		var/turf/closed/wall/resin/weak_wall = target_turf
		weak_wall.hivenumber = xeno.hivenumber
		set_hive_data(weak_wall, xeno.hivenumber)

	else if(target_turf)
		if(channel_in_progress)
			return
		channel_in_progress = TRUE
		if(!do_after(xeno, 1 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE))
			channel_in_progress = FALSE
			return
		channel_in_progress = FALSE
		xeno.visible_message(SPAN_XENODANGER("\The [xeno] surges deep resin, creating an unstable sticky resin patch!"),
		SPAN_XENONOTICE("We surge the deep resin, creating an unstable sticky resin patch!"), null, 5)
		for(var/turf/targetTurf in orange(1, target_turf))
			if(!locate(/obj/effect/alien/resin/sticky) in targetTurf)
				new /obj/effect/alien/resin/sticky/thin/weak(targetTurf, xeno.hivenumber)
		if(!locate(/obj/effect/alien/resin/sticky) in target_turf)
			new /obj/effect/alien/resin/sticky/thin/weak(target_turf, xeno.hivenumber)

	else
		xeno_cooldown *= 0.5

	apply_cooldown()

	xeno_cooldown = initial(xeno_cooldown)
	return ..()

/datum/action/xeno_action/activable/resin_surge/proc/dynamic_fruit_surge_cooldown(obj/effect/alien/resin/fruit/F)
	var/time_to_mature = F.time_to_mature

	var/calculate_equasion = time_to_mature / (10 SECONDS + 5 SECONDS) //xeno_cooldown + old_reduce_timer
	var/calculate_multiplier = calculate_equasion * 5 SECONDS // * old_reduce_timer
	var/calculate_pre_final = time_to_mature - calculate_multiplier
	var/calculate_final_cooldown = (calculate_pre_final / 10) * 0.1 //why divided by 10? becouse it don't support SECONDS, it see them as DECISECONDS.

	return calculate_final_cooldown

/datum/action/xeno_action/verb/verb_resin_surge()
	set category = "Alien"
	set name = "Resin Surge"
	set hidden = TRUE
	var/action_name = "Resin Surge"
	handle_xeno_macro(src, action_name)

/datum/action/xeno_action/onclick/plant_weeds/gardener
	ability_description = "Plant a hardy node that spreads tougher weeds over more kinds of surfaces."
	name = "Plant Hardy Weeds (125)"
	action_icon_state = "plant_gardener_weeds"
	plasma_cost = 125
	macro_path = /datum/action/xeno_action/verb/verb_plant_gardening_weeds
	xeno_cooldown = 2 MINUTES
	action_type = XENO_ACTION_CLICK
	ability_primacy = XENO_PRIMARY_ACTION_2
	node_type = /obj/effect/alien/weeds/node/gardener

/obj/effect/alien/weeds/node/gardener
	spread_on_semiweedable = TRUE
	fruit_growth_multiplier = 0.8
	weed_strength = WEED_LEVEL_HARDY

/obj/effect/alien/weeds/node/gardener/get_examine_text(mob/user)
	. = ..()
	if(isxeno(user) || isobserver(user))
		. += SPAN_NOTICE("We sense that this weeds will benefit our resin fruits, increasing growth speed by [SPAN_BOLDNOTICE("20%")].")

/datum/action/xeno_action/verb/verb_plant_gardening_weeds()
	set category = "Alien"
	set name = "Plant Hardy Weeds"
	set hidden = TRUE
	var/action_name = "Plant Hardy Weeds (125)"
	handle_xeno_macro(src, action_name)

/datum/behavior_delegate/drone_gardener
	name = "Gardener Drone Behavior Delegate"

	var/mutable_appearance/fruit_sac_overlay_icon

/datum/behavior_delegate/drone_gardener/on_update_icons()
	if(!fruit_sac_overlay_icon)
		fruit_sac_overlay_icon = mutable_appearance('icons/mob/xenos/castes/tier_1/drone_strain_overlays.dmi', "Gardener Drone Walking")

	bound_xeno.overlays -= fruit_sac_overlay_icon
	fruit_sac_overlay_icon.overlays.Cut()

	if(bound_xeno.stat == DEAD)
		fruit_sac_overlay_icon.icon_state = "Gardener Drone Dead"
	else if(bound_xeno.body_position == LYING_DOWN)
		if(!HAS_TRAIT(bound_xeno, TRAIT_INCAPACITATED) && !HAS_TRAIT(bound_xeno, TRAIT_FLOORED))
			fruit_sac_overlay_icon.icon_state = "Gardener Drone Sleeping"
		else
			fruit_sac_overlay_icon.icon_state = "Gardener Drone Knocked Down"
	else
		fruit_sac_overlay_icon.icon_state = "Gardener Drone Walking"

	var/fruit_sac_color = initial(bound_xeno.selected_fruit.gardener_sac_color)

	fruit_sac_overlay_icon.color = fruit_sac_color
	bound_xeno.overlays += fruit_sac_overlay_icon

/datum/behavior_delegate/drone_gardener/append_to_stat()
	. = list()
	. += "Fruits sustained: [length(bound_xeno.current_fruits)] / [bound_xeno.max_placeable]"

/*
Swapping to greater fruit changes the color to #17991B
Swapping to spore fruit changes the color to #994617
Swapping to unstable fruit changes the color to #179973
Swapping to speed fruit changes the color to #5B248C
Swapping to plasma fruit changes the color to #287A90
*/

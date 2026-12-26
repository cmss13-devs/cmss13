////////////////////////////////////////////////////////////////////////////////
/// (Mixing) Glass
////////////////////////////////////////////////////////////////////////////////

/obj/item/reagent_container/glass
	name = " "
	desc = " "
	icon = 'icons/obj/items/chemistry.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/items/bottles_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/items/bottles_righthand.dmi',
	)
	icon_state = null
	item_state = null
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,25,30,40,50,60)
	volume = 60
	flags_atom = FPRINT|OPENCONTAINER
	transparent = TRUE
	var/splashable = TRUE
	var/has_lid = TRUE
	var/base_name = " "


	var/list/can_be_placed_into = list(
		/obj/structure/machinery/chem_master/,
		/obj/structure/machinery/chem_dispenser/,
		/obj/structure/machinery/reagentgrinder,
		/obj/structure/surface/table,
		/obj/structure/closet,
		/obj/structure/sink,
		/obj/item/storage,
		/obj/item/clothing,
		/obj/structure/machinery/cryo_cell,
		/obj/item/explosive,
		/obj/item/mortar_shell/custom,
		/obj/item/ammo_magazine/rocket/custom,
		/obj/structure/machinery/bot/medbot,
		/obj/structure/machinery/computer/pandemic,
		/obj/item/storage/secure/safe,
		/obj/structure/machinery/iv_drip,
		/obj/structure/machinery/disposal,
		/mob/living/simple_animal/big/cow,
		/mob/living/simple_animal/hostile/retaliate/goat,
		/obj/structure/machinery/medical_pod/sleeper,
		/obj/structure/machinery/smartfridge/,
		/obj/structure/machinery/biogenerator,
		/obj/structure/machinery/reagent_analyzer,
		/obj/structure/machinery/centrifuge,
		/obj/structure/machinery/autodispenser,
		/obj/structure/machinery/constructable_frame,
	)

/obj/item/reagent_container/glass/Initialize()
	. = ..()
	base_name = name
	ADD_TRAIT(src, TRAIT_REACTS_UNSAFELY, TRAIT_SOURCE_INHERENT)

/obj/item/reagent_container/glass/get_examine_text(mob/user)
	. = ..()
	if(get_dist(user, src) > 2 && user != loc)
		return
	if(!is_open_container())
		. += SPAN_INFO("An airtight lid seals it completely.")

/obj/item/reagent_container/glass/attack_self()
	..()
	if(!has_lid)
		return
	if(splashable)
		if(is_open_container())
			to_chat(usr, SPAN_NOTICE("You put the lid on [src]."))
			flags_atom ^= OPENCONTAINER
		else
			to_chat(usr, SPAN_NOTICE("You take the lid off [src]."))
			flags_atom |= OPENCONTAINER
		update_icon()

/obj/item/reagent_container/glass/afterattack(obj/target, mob/user , flag)
	if(!reagents)
		create_reagents(volume)

	if(!is_open_container_or_can_be_dispensed_into() || !flag)
		return

	for(var/type in src.can_be_placed_into)
		if(istype(target, type))
			return

	if(is_open_container() && ismob(target) && target.reagents && reagents.total_volume && user.a_intent == INTENT_HARM && splashable)
		to_chat(user, SPAN_NOTICE("You splash the solution onto [target]."))
		playsound(target, 'sound/effects/slosh.ogg', 25, 1)

		var/mob/living/M = target
		var/list/injected = list()
		for(var/datum/reagent/R in src.reagents.reagent_list)
			injected += R.name
		var/contained = english_list(injected)
		M.last_damage_data = create_cause_data(initial(name), user)
		M.attack_log += text("\[[time_stamp()]\] <font color='orange'>Has been splashed with [src.name] by [user.name] ([user.ckey]). Reagents: [contained]</font>")
		user.attack_log += text("\[[time_stamp()]\] <font color='red'>Used the [src.name] to splash [M.name] ([M.key]). Reagents: [contained]</font>")
		msg_admin_attack("[user.name] ([user.ckey]) splashed [M.name] ([M.ckey]) with [src.name] (REAGENTS: [contained]) (INTENT: [uppertext(intent_text(user.a_intent))]) in [get_area(user)] ([user.loc.x],[user.loc.y],[user.loc.z]).", user.loc.x, user.loc.y, user.loc.z)

		visible_message(SPAN_WARNING("[target] has been splashed with something by [user]!"))
		reagents.reaction(target, TOUCH)
		if(!QDELETED(src))
			reagents.clear_reagents()
		return
	else if(istype(target, /obj/structure/reagent_dispensers)) //A dispenser. Transfer FROM it TO us.
		var/obj/structure/reagent_dispensers/dispenser = target
		dispenser.add_fingerprint(user)
		if(dispenser.dispensing)
			if(!target.reagents.total_volume && target.reagents)
				to_chat(user, SPAN_WARNING("\The [target] is empty."))
				return

			if(reagents.total_volume >= reagents.maximum_volume)
				to_chat(user, SPAN_WARNING("\The [src] is full."))
				return

			var/trans = target.reagents.trans_to(src, target:amount_per_transfer_from_this)

			if(!trans)
				to_chat(user, SPAN_DANGER("You fail to remove reagents from [target]."))
				return

			to_chat(user, SPAN_NOTICE("You fill [src] with [trans] units of the contents of [target]."))
		else
			if(is_open_container_or_can_be_dispensed_into())
				if(reagents && !reagents.total_volume)
					to_chat(user, SPAN_WARNING("\The [src] is empty."))
					return

				if(dispenser.reagents.total_volume >= dispenser.reagents.maximum_volume)
					to_chat(user, SPAN_WARNING("\The [dispenser] is full."))
					return

				var/trans = reagents.trans_to(dispenser, dispenser:amount_per_transfer_from_this)

				if(!trans)
					to_chat(user, SPAN_DANGER("You fail to add reagents to [target]."))
					return

				to_chat(user, SPAN_NOTICE("You fill [dispenser] with [trans] units of the contents of [src]."))
			else
				to_chat(user, SPAN_WARNING("You must open the container first!"))

	else if(is_open_container() && target.is_open_container() && target.reagents) //Something like a glass. Player probably wants to transfer TO it.

		if(!reagents.total_volume)
			to_chat(user, SPAN_WARNING("[src] is empty."))
			return

		if(target.reagents.total_volume >= target.reagents.maximum_volume)
			to_chat(user, SPAN_WARNING("\The [target] is full."))
			return

		var/trans = src.reagents.trans_to(target, amount_per_transfer_from_this)

		if(!trans)
			to_chat(user, SPAN_DANGER("You fail to add reagents to [target]."))
			return

		to_chat(user, SPAN_NOTICE("You transfer [trans] units of the solution to [target]."))

	else if(istype(target, /obj/structure/machinery/smartfridge))
		return

	else if(is_open_container() && (reagents.total_volume) && (user.a_intent == INTENT_HARM) && splashable)
		to_chat(user, SPAN_NOTICE("You splash the solution onto [target]."))
		playsound(target, 'sound/effects/slosh.ogg', 25, 1)
		reagents.reaction(target, TOUCH)
		if(!QDELETED(src))
			reagents.clear_reagents()
		return


/obj/item/reagent_container/glass/attackby(obj/item/attacking_object, mob/living/user)
	if(HAS_TRAIT(attacking_object, TRAIT_TOOL_PEN))
		var/prior_label_text
		var/datum/component/label/labelcomponent = GetComponent(/datum/component/label)
		if(labelcomponent && labelcomponent.has_label())
			prior_label_text = labelcomponent.label_name
		var/tmp_label = tgui_input_text(user, "Enter a label for [src] (or nothing to remove)", "Label", prior_label_text, MAX_NAME_LEN, ui_state=GLOB.not_incapacitated_state)
		if(isnull(tmp_label))
			return // Canceled
		if(!tmp_label)
			if(prior_label_text)
				log_admin("[key_name(usr)] has removed label from [src].")
				user.visible_message(SPAN_NOTICE("[user] removes label from [src]."),
									SPAN_NOTICE("You remove the label from [src]."))
				labelcomponent.clear_label()
			return
		if(length(tmp_label) > MAX_NAME_LEN)
			to_chat(user, SPAN_WARNING("The label can be at most [MAX_NAME_LEN] characters long."))
			return
		if(prior_label_text == tmp_label)
			to_chat(user, SPAN_WARNING("The label already says \"[tmp_label]\"."))
			return
		user.visible_message(SPAN_NOTICE("[user] labels [src] as \"[tmp_label]\"."),
		SPAN_NOTICE("You label [src] as \"[tmp_label]\"."))
		AddComponent(/datum/component/label, tmp_label)
		playsound(src, "paper_writing", 15, TRUE)
		return

	if(istype(attacking_object, /obj/item/storage/pill_bottle)) //dumping a pill bottle's contents in a container
		var/obj/item/storage/pill_bottle/pbottle = attacking_object
		if(reagents)
			if(!is_open_container())
				to_chat(user, SPAN_WARNING("[src] has a lid on it. You can't dump pills into [src] with the lid in the way."))
				return
			if(reagents?.total_volume <= 0)
				to_chat(user, SPAN_WARNING("[src] needs to contain some liquid to dissolve the pills in."))
				return
			if(reagents.total_volume >= reagents.maximum_volume)
				to_chat(user, SPAN_WARNING("[src] is full. You cannot dissolve any more pills."))
				return
			if(length(pbottle.contents) <= 0)
				to_chat(user, SPAN_WARNING("You don't have any pills to dump from \the [pbottle.name]."))
				return
			user.visible_message(SPAN_NOTICE("[user] starts to empty \the [pbottle.name] into [src]..."),
			SPAN_NOTICE("You start to empty \the [pbottle.name] into [src]..."),
			SPAN_NOTICE("You hear the emptying of a pill bottle and pills dropping into liquid."), 2)

			var/waiting_time = (length(pbottle.contents)) * 0.125 SECONDS
			if(!do_after(user, waiting_time, INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_FRIENDLY, src))
				user.visible_message(SPAN_NOTICE("[user] stops trying to empty \the [pbottle.name] into [src]."),
				SPAN_WARNING("You get distracted and stop trying to empty \the [pbottle.name] into [src]."))
				return

			var/list/reagent_list_text = list()
			for(var/obj/item/reagent_container/pill/pill in pbottle.contents)
				var/temp_reagent_text = pill.get_reagent_list_text()
				if(temp_reagent_text in reagent_list_text)
					reagent_list_text[temp_reagent_text]++
				else
					reagent_list_text += temp_reagent_text

				var/amount = pill.reagents.total_volume + reagents.total_volume
				var/loss = amount - reagents.maximum_volume

				pill.reagents.trans_to(src, reagents.total_volume)
				pbottle.forced_item_removal(pill)
				if(amount > reagents.maximum_volume)
					user.visible_message(SPAN_WARNING("[user] overflows [src], spilling some of its contents."),
					SPAN_WARNING("[src] overflows and spills [loss]u of the last pill you dissolved."))
					break

			var/output_text
			for(var/reagent_text in reagent_list_text)
				output_text += "[output_text ? "," : ":" ] [reagent_list_text[reagent_text]+1] Pill[reagent_list_text[reagent_text] > 0 ? "s" : ""] of " + reagent_text
			user.visible_message(SPAN_NOTICE("[user] finishes emptying \the [pbottle.name] into [src]."), SPAN_NOTICE("You stop emptying \the [pbottle.name] into [src]."))
			log_interact(user, null, "[key_name(user)] dissolved the contents of \the [pbottle.name] containing [output_text] into [src].")
			return // No call parent AFTER loop is done. Prevents pill bottles from attempting to gather pills.

	return ..()

/obj/item/reagent_container/glass/beaker
	name = "beaker"
	desc = "A beaker. Can hold up to 60 units."
	icon = 'icons/obj/items/chemistry.dmi'
	icon_state = "beaker"
	item_state = "beaker"
	matter = list("glass" = 500)
	attack_speed = 4

/obj/item/reagent_container/glass/beaker/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/beaker/pickup(mob/user)
	. = ..()
	update_icon()

/obj/item/reagent_container/glass/beaker/dropped(mob/user)
	..()
	update_icon()

/obj/item/reagent_container/glass/beaker/attack_hand()
	..()
	update_icon()

/obj/item/reagent_container/glass/beaker/update_icon()
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-20")

		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0)
				filling.icon_state = null
			if(1 to 20)
				filling.icon_state = "[icon_state]-20"
			if(21 to 40)
				filling.icon_state = "[icon_state]-40"
			if(41 to 60)
				filling.icon_state = "[icon_state]-60"
			if(61 to 80)
				filling.icon_state = "[icon_state]-80"
			if(81 to INFINITY)
				filling.icon_state = "[icon_state]-100"

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

	if(!is_open_container())
		var/image/lid = image(icon, src, "lid_[initial(icon_state)]")
		overlays += lid

/obj/item/reagent_container/glass/minitank
	name = "\improper MS-11 Smart Refill Tank"
	desc = "A robust little tank capable of refilling autoinjectors that previously required a nanomed system to refill. Using the wonders of microchips, it automatically sorts the correct chemicals into most single reagent autoinjectors. It is unable to partially fill them however. A valve exists on the top to transfer reagents to another container or to flush it entirely."
	icon = 'icons/obj/items/tank.dmi'
	icon_state = "mini_reagent_tank"
	matter = list("metal" = 500)
	attack_speed = 4
	volume = 180
	w_class = SIZE_MEDIUM
	splashable = FALSE
	can_be_placed_into = list(
		/obj/structure/machinery/chem_master/,
		/obj/structure/machinery/chem_dispenser/,
		/obj/structure/machinery/reagentgrinder,
		/obj/structure/surface/table,
		/obj/structure/closet,
		/obj/structure/sink,
		/obj/item/storage,
		/obj/item/clothing,
		/obj/structure/machinery/bot/medbot,
		/obj/structure/machinery/computer/pandemic,
		/obj/item/storage/secure/safe,
		/obj/structure/machinery/iv_drip,
		/obj/structure/machinery/disposal,
		/obj/structure/machinery/medical_pod/sleeper,
		/obj/structure/machinery/smartfridge/,
		/obj/structure/machinery/biogenerator,
		/obj/structure/machinery/reagent_analyzer,
		/obj/structure/machinery/centrifuge,
		/obj/structure/machinery/autodispenser,
		/obj/structure/machinery/constructable_frame,
	)
	/// A list of item types that allow reagent refilling.
	var/list/chem_refill = list(
		/obj/item/reagent_container/hypospray/autoinjector/standard,
		/obj/item/reagent_container/hypospray/autoinjector/ez,
		/obj/item/reagent_container/hypospray/autoinjector/tutorial,
	)

	//A list of stimpacks. The smart tank is smart enough to recognize a stimpack from an autoinjector.
	var/list/stimpacks = list(
		/obj/item/reagent_container/hypospray/autoinjector/ultrazine,
		/obj/item/reagent_container/hypospray/autoinjector/stimulant,
	)
/obj/item/reagent_container/glass/minitank/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/minitank/attackby(obj/item/thing as obj, mob/user as mob)
	if(istype(thing, /obj/item/reagent_container/hypospray/autoinjector))
		var/obj/item/reagent_container/hypospray/autoinjector/autoinjector = thing
		//how much to subtract from the tank to refill the autoinjector
		var/amount = (autoinjector.reagents.maximum_volume - autoinjector.reagents.total_volume)
		if(autoinjector.reagents.total_volume >= autoinjector.reagents.maximum_volume) //Autoinjector is full!
			to_chat(user, SPAN_NOTICE("[src]'s small LED blinks red and its robotic synthesizer says, 'Refill failed. Reason: [autoinjector] is full."))
			return FALSE
		if(!is_type_in_list(autoinjector, chem_refill))
			if(istype(autoinjector, /obj/item/reagent_container/hypospray/autoinjector/research)) //Autoinjector says, "Where's my pouch?"
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: Incompatibility with [autoinjector]'s pressurized reagent canister refill receiver valve.'"))
				return FALSE
			else if(is_type_in_list(autoinjector, stimpacks)) //Wait a minute...
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: Incompatibility with [autoinjector]'s stimpack refill receiver valve.'"))
				return FALSE
			else if(istype(autoinjector, /obj/item/reagent_container/hypospray/autoinjector/yautja)) //No error message. It's a crystal, right? It totally doesn't have medicine in it.
				return FALSE
			else if(autoinjector.cannot_refill)
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: [autoinjector] was not manufactured with a refill receiver valve."))
				return FALSE
			else
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: Incompatibility with [autoinjector]'s custom refill receiver valve.'"))
				return FALSE
		else
			if(autoinjector.broken_valve)
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: [autoinjector] has a defective or damaged refill receiver valve.'"))
				return FALSE
			if(!reagents.has_reagent(autoinjector.chemname, amount)) // Not enough reagents in the tank to refill the autoinjector.
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'Refill failed. [amount]u [autoinjector.chemname] is required to completely refill [autoinjector] or the next injection may underdose the next patient.'"))
				return FALSE
			else
				//FINALLY, the good shit that actually fills the autoinjector!
				reagents.trans_id_to(autoinjector, autoinjector.chemname, amount) //fill this bih
				autoinjector.uses_left = autoinjector.volume / autoinjector.amount_per_transfer_from_this
				autoinjector.update_icon()
				playsound(src.loc, 'sound/effects/refill.ogg', 25, 1, 3)
				to_chat(user, SPAN_INFO("You successfully refill [autoinjector] with [src]!"))
				to_chat(user, SPAN_HELPFUL("[src]'s small LED blinks green and its robotic synthesizer says, 'Refill completed.'"))
				return TRUE

/obj/item/reagent_container/glass/minitank/update_icon()
	overlays.Cut()
	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]10")
		var/percent = floor((reagents.total_volume / volume) * 100)
		var/round_percent = 0
		if(percent > 24)
			round_percent = round(percent, 25)
		else
			round_percent = 10
		filling.icon_state = "[icon_state][round_percent]"
		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

/obj/item/reagent_container/glass/minitank/verb/flush_tank()
	set category = "Object"
	set name = "Flush Tank"
	set desc = "Flush the minitank to empty its reagents."
	set src in usr

	if(usr.is_mob_incapacitated())
		return

	if(reagents.total_volume <= 0)
		to_chat(usr, SPAN_NOTICE("[src] buzzes and its robotic synthesizer says, 'Emergency flush protocol failed to initiate. Reason: empty tank.'"))
		return

	to_chat(usr, SPAN_WARNING("As you hold down the emergency flush button, [src]'s robotic synthesizer says, 'Emergency flush protocol initiated. Please wait three seconds...'"))

	if(!do_after(usr, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(usr, SPAN_WARNING("You get distracted and release the emergency flush button too early. [src] buzzes, then its robotic synthesizer says, 'Emergency flush protocol aborted.'"))
		return

	playsound(src.loc, 'sound/effects/slosh.ogg', 25, 1, 3)
	to_chat(usr, SPAN_WARNING("You work the flush valve and successfully flush [src]'s contents! It pings and its robotic synthesizer says, 'Emergency flush completed.'"))
	reagents.clear_reagents()
	update_icon()

/obj/item/reagent_container/glass/beaker/large
	name = "large beaker"
	desc = "A large beaker. Can hold up to 120 units."
	icon_state = "beakerlarge"
	item_state = "beakerlarge"
	matter = list("glass" = 5000)
	volume = 120
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,25,30,40,60,80,120)

/obj/item/reagent_container/glass/beaker/catalyst/silver
	name = "large silver beaker"
	desc = "A large silver beaker. Can hold up to 240 units. The beaker itself acts as a silver catalyst."
	icon_state = "beakersilver"
	item_state = "beakersilver"
	volume = 240
	matter = list("silver" = 5000)
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,30,40,60,80,120,240)
	pixel_y = 5

/obj/item/reagent_container/glass/beaker/catalyst/update_icon()
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "beakerlarge-10") //If we make another type of large beaker that acts as a catalyst for reagents, it will always use the beakerlarge fill icon.

		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0)
				filling.icon_state = null
			if(1 to 20)
				filling.icon_state = "beakerlarge-20"
			if(21 to 40)
				filling.icon_state = "beakerlarge-40"
			if(41 to 60)
				filling.icon_state = "beakerlarge-60"
			if(61 to 80)
				filling.icon_state = "beakerlarge-80"
			if(81 to INFINITY)
				filling.icon_state = "beakerlarge-100"
		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

/obj/item/reagent_container/glass/beaker/noreact
	name = "cryostasis beaker"
	desc = "A cryostasis beaker that allows for chemical storage without reactions. Can hold up to 60 units."
	icon_state = "beakernoreact"
	matter = list("glass" = 500)
	volume = 60
	amount_per_transfer_from_this = 10

	flags_atom = FPRINT|OPENCONTAINER|NOREACT

/obj/item/reagent_container/glass/beaker/bluespace
	name = "high-capacity beaker"
	desc = "A beaker with an enlarged holding capacity, made with blue-tinted plexiglass in order to withstand greater pressure. Can hold up to 500 units."
	icon_state = "beakerbluespace"
	item_state = "beakerbluespace"
	matter = list("glass" = 30000)
	volume = 500
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,30,40,60,120,240,500)

/obj/item/reagent_container/glass/beaker/vial
	name = "vial"
	desc = "A small glass vial. Can hold up to 30 units."
	icon_state = "vial"
	item_state = "vial"
	volume = 30
	amount_per_transfer_from_this = 10
	matter = list()
	possible_transfer_amounts = list(5,10,15,20,25,30)
	flags_atom = FPRINT|OPENCONTAINER
	ground_offset_x = 9
	ground_offset_y = 8


/obj/item/reagent_container/glass/beaker/vial/random
	var/tier
	is_objective = TRUE

/obj/item/reagent_container/glass/beaker/vial/random/Initialize()
	. = ..()
	var/random_chem
	if(tier)
		random_chem = pick(GLOB.chemical_gen_classes_list[tier])
	else
		random_chem = pick(GLOB.chemical_gen_classes_list["C5"])
	if(prob(4))
		random_chem = "xenogenic"
	if(random_chem)
		reagents.add_reagent(random_chem, 30)
		update_icon()
	else
		is_objective = FALSE

/obj/item/reagent_container/glass/beaker/vial/random/on_reagent_change()
	. = ..()
	if(!reagents?.total_volume)
		is_objective = FALSE

/obj/item/reagent_container/glass/beaker/vial/epinephrine
	name = "epinephrine vial"

/obj/item/reagent_container/glass/beaker/vial/epinephrine/Initialize()
	. = ..()
	reagents.add_reagent("adrenaline", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/vial/tricordrazine
	name = "tricordrazine vial"

/obj/item/reagent_container/glass/beaker/vial/tricordrazine/Initialize()
	. = ..()
	reagents.add_reagent("tricordrazine", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/vial/sedative
	name = "chloral hydrate vial"

/obj/item/reagent_container/glass/beaker/vial/sedative/Initialize()
	. = ..()
	reagents.add_reagent("chloralhydrate", 30)
	update_icon()
/obj/item/reagent_container/glass/beaker/cryoxadone
	name = "cryoxadone beaker"

/obj/item/reagent_container/glass/beaker/cryoxadone/Initialize()
	. = ..()
	reagents.add_reagent("cryoxadone", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/phoron
	name = "phoron beaker"

/obj/item/reagent_container/glass/beaker/phoron/Initialize()
	. = ..()
	reagents.add_reagent("phoron", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/cryopredmix
	name = "cryomix beaker"

/obj/item/reagent_container/glass/beaker/cryopredmix/Initialize()
	. = ..()
	reagents.add_reagent("cryoxadone", 30)
	reagents.add_reagent("clonexadone", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/sulphuric
	name = "sulphuric acid beaker"

/obj/item/reagent_container/glass/beaker/sulphuric/Initialize()
	. = ..()
	reagents.add_reagent("sulphuric acid", 60)
	update_icon()

/obj/item/reagent_container/glass/beaker/ethanol
	name = "ethanol beaker"

/obj/item/reagent_container/glass/beaker/ethanol/Initialize()
	. = ..()
	reagents.add_reagent("ethanol", 60)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/phosphorus
	name = "phosphorus beaker"

/obj/item/reagent_container/glass/beaker/large/phosphorus/Initialize()
	. = ..()
	reagents.add_reagent("phosphorus", 120)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/lithium
	name = "lithium beaker"

/obj/item/reagent_container/glass/beaker/large/lithium/Initialize()
	. = ..()
	reagents.add_reagent("lithium", 120)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/sodiumchloride
	name = "sodium chloride beaker"

/obj/item/reagent_container/glass/beaker/large/sodiumchloride/Initialize()
	. = ..()
	reagents.add_reagent("sodiumchloride", 120)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/potassiumchloride
	name = "potassium chloride beaker"

/obj/item/reagent_container/glass/beaker/large/potassiumchloride/Initialize()
	. = ..()
	reagents.add_reagent("potassium_chloride", 120)
	update_icon()

/obj/item/reagent_container/glass/canister
	name = "Hydrogen canister"
	desc = "A canister containing pressurized hydrogen. Can be used to refill storage tanks."
	icon = 'icons/obj/items/tank.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/tanks_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/tanks_righthand.dmi',
		WEAR_BACK = 'icons/mob/humans/onmob/clothing/back/misc.dmi',
	)
	icon_state = "canister_hydrogen"
	item_state = "canister_hydrogen"
	amount_per_transfer_from_this = 100
	possible_transfer_amounts = list(50,100,200,300,400)
	volume = 400
	splashable = FALSE // you can't spill a canister
	var/reagent = "hydrogen"

/obj/item/reagent_container/glass/canister/Initialize()
	. = ..()
	reagents.add_reagent(reagent, 400)

/obj/item/reagent_container/glass/canister/afterattack(obj/target, mob/user , flag)
	if(!istype(target, /obj/structure/reagent_dispensers))
		return
	. = ..()

/obj/item/reagent_container/glass/canister/ammonia
	name = "Ammonia canister"
	desc = "A canister containing pressurized ammonia. Can be used to refill storage tanks."
	icon_state = "canister_ammonia"
	item_state = "canister_ammonia"
	reagent = "ammonia"

/obj/item/reagent_container/glass/canister/methane
	name = "Methane canister"
	desc = "A canister containing pressurized methane. Can be used to refill storage tanks."
	icon_state = "canister_methane"
	item_state = "canister_methane"
	reagent = "methane"

/obj/item/reagent_container/glass/canister/pacid
	name = "Polytrinic acid canister"
	desc = "A canister containing pressurized polytrinic acid. Can be used to refill storage tanks."
	icon_state = "canister_pacid"
	item_state = "canister_pacid"
	reagent = "pacid"

/obj/item/reagent_container/glass/canister/oxygen
	name = "Oxygen canister"
	desc = "A canister containing pressurized oxygen. Can be used to refill storage tanks."
	icon_state = "canister_oxygen"
	item_state = "canister_oxygen"
	reagent = "oxygen"

/obj/item/reagent_container/glass/pressurized_canister // See the Pressurized Reagent Canister Pouch
	name = "Pressurized canister"
	desc = "A pressurized container. The inner part of a pressurized reagent canister pouch. Only compatible with its pouch, machinery or a storage tank."
	icon = 'icons/obj/items/tank.dmi'
	icon_state = "pressurized_reagent_container"
	item_state = "anesthetic"
	amount_per_transfer_from_this = 0
	possible_transfer_amounts = null
	volume = 480
	splashable = FALSE
	w_class = SIZE_MASSIVE
	flags_atom = CAN_BE_DISPENSED_INTO
	matter = list("glass" = 2000)

/obj/item/reagent_container/glass/pressurized_canister/Initialize()
	. = ..()
	update_icon()

/obj/item/reagent_container/glass/pressurized_canister/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/pressurized_canister/afterattack(obj/target, mob/user, flag)
	if(!istype(target, /obj/structure/reagent_dispensers))
		return
	. = ..()

/obj/item/reagent_container/glass/pressurized_canister/update_icon() 	 //Canister now has a clear indicator on what's inside and how much.
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling
		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(1 to 25)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-25")
			if(26 to 50)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-50")
			if(51 to 75)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-75")
			if(76 to INFINITY)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-100")
			else
				return ..()

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling
	..()

/obj/item/reagent_container/glass/pressurized_canister/verb/flush_canister()
	set category = "Object"
	set name = "Flush Canister"
	set desc = "Flush the pressurized reagent canister to empty its reagents."
	set src in usr

	if(usr.is_mob_incapacitated())
		return

	if(reagents.total_volume <= 0)
		to_chat(usr, SPAN_NOTICE("[src] is already empty."))
		return

	to_chat(usr, SPAN_NOTICE("You hold down the emergency flush button. Wait 3 seconds..."))

	if(!do_after(usr, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(usr, SPAN_WARNING("You get distracted and stop trying to empty [src]."))
		return

	playsound(src.loc, 'sound/effects/slosh.ogg', 25, 1, 3)
	to_chat(usr, SPAN_WARNING("You work the flush valve and successfully flush [src]'s contents!"))
	reagents.clear_reagents()
	update_icon()

/obj/item/reagent_container/glass/bucket
	desc = "It's a bucket. Holds 120 units."
	name = "bucket"
	icon = 'icons/obj/janitor.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/janitor_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/janitor_righthand.dmi',
	)
	icon_state = "bucket"
	item_state = "bucket"
	matter = list("metal" = 2000)
	w_class = SIZE_MEDIUM
	amount_per_transfer_from_this = 20
	possible_transfer_amounts = list(5,10,15,20,25,30,40,60,80,120)
	volume = 120
	flags_atom = FPRINT|OPENCONTAINER

/obj/item/reagent_container/glass/bucket/attackby(obj/item/something, mob/user)
	if(isprox(something))
		to_chat(user, "You add \the [something] to [src].")
		qdel(something)
		user.put_in_hands(new /obj/item/frame/bucket_sensor)
		user.drop_inv_item_on_ground(src)
		qdel(src)
	else if(istype(something, /obj/item/tool/mop))
		var/obj/item/tool/mop/mop = something
		if(reagents.total_volume < 1)
			to_chat(user, SPAN_WARNING("[src] is out of water!"))
		else
			reagents.trans_to(mop, mop.max_reagent_volume)
			mop.update_icon()
			to_chat(user, SPAN_NOTICE("You wet \the [mop] in [src]."))
			playsound(loc, 'sound/effects/slosh.ogg', 25, 1)
		return
	else
		..()

/obj/item/reagent_container/glass/bucket/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/bucket/pickup(mob/user)
	. = ..()
	update_icon()

/obj/item/reagent_container/glass/bucket/dropped(mob/user)
	..()
	update_icon()

/obj/item/reagent_container/glass/bucket/attack_hand()
	..()
	update_icon()

/obj/item/reagent_container/glass/bucket/update_icon()
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-00-65")

		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0 to 33)
				filling.icon_state = "[icon_state]-00-33"
			if(34 to 65)
				filling.icon_state = "[icon_state]-34-65"
			if(66 to INFINITY)
				filling.icon_state = "[icon_state]-66-100"

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

	if(!is_open_container())
		var/image/lid = image(icon, src, "lid_[initial(icon_state)]")
		overlays += lid

/obj/item/reagent_container/glass/bucket/mopbucket
	name = "mop bucket"
	desc = "A larger bucket, typically used with a mop. Holds 240 units."
	icon_state = "mopbucket"
	item_state = "mopbucket"
	matter = list("metal" = 4000)
	w_class = SIZE_LARGE
	amount_per_transfer_from_this = 20
	possible_transfer_amounts = list(5,10,15,20,30,40,60,80,120,240)
	volume = 240
	flags_atom = FPRINT|OPENCONTAINER

/obj/item/reagent_container/glass/bucket/janibucket
	name = "janitorial bucket"
	desc = "It's a large bucket that fits in a janitorial cart. Holds 300 units."
	icon_state = "janibucket"
	item_state = "janibucket"
	matter = list("metal" = 8000)
	volume = 300
	possible_transfer_amounts = list(5,10,15,20,30,40,60,120,240,300)
	w_class = SIZE_LARGE

/obj/item/reagent_container/glass/rag
	name = "damp rag"
	desc = "For cleaning up messes, you suppose."
	w_class = SIZE_TINY
	icon = 'icons/obj/janitor.dmi'
	icon_state = "rag"
	amount_per_transfer_from_this = 5
	possible_transfer_amounts = list(5)
	volume = 5
	can_be_placed_into = null
	flags_atom = FPRINT|OPENCONTAINER
	flags_item = NOBLUDGEON
	has_lid = FALSE

/obj/item/reagent_container/glass/rag/attack(atom/target, mob/user)
	if(ismob(target) && target.reagents && reagents.total_volume)
		user.visible_message(SPAN_DANGER("[user] smothers [target] with [src]!"), SPAN_DANGER("You smother [target] with [src]!"), "You hear some struggling and muffled cries of surprise!")
		src.reagents.reaction(target, TOUCH)
		spawn(5) src.reagents.clear_reagents()
		return
	else
		..()

/obj/item/reagent_container/glass/rag/afterattack(atom/movable/AM, mob/user, proximity)
	if(!proximity)
		return
	if(istype(AM) && (src in user))
		user.visible_message("[user] starts to wipe down [AM] with [src]!")
		if(do_after(user,30, INTERRUPT_ALL, BUSY_ICON_GENERIC))
			user.visible_message("[user] finishes wiping off [AM]!")
			AM.clean_blood()
////////////////////////////////////////////////////////////////////////////////
/// (Mixing) Glass
////////////////////////////////////////////////////////////////////////////////

/obj/item/reagent_container/glass
	name = " "
	desc = " "
	icon = 'icons/obj/items/chemistry.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/items/bottles_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/items/bottles_righthand.dmi',
	)
	icon_state = null
	item_state = null
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,25,30,40,50,60)
	volume = 60
	flags_atom = FPRINT|OPENCONTAINER
	transparent = TRUE
	var/splashable = TRUE
	var/has_lid = TRUE
	var/base_name = " "


	var/list/can_be_placed_into = list(
		/obj/structure/machinery/chem_master/,
		/obj/structure/machinery/chem_dispenser/,
		/obj/structure/machinery/reagentgrinder,
		/obj/structure/surface/table,
		/obj/structure/closet,
		/obj/structure/sink,
		/obj/item/storage,
		/obj/item/clothing,
		/obj/structure/machinery/cryo_cell,
		/obj/item/explosive,
		/obj/item/mortar_shell/custom,
		/obj/item/ammo_magazine/rocket/custom,
		/obj/structure/machinery/bot/medbot,
		/obj/structure/machinery/computer/pandemic,
		/obj/item/storage/secure/safe,
		/obj/structure/machinery/iv_drip,
		/obj/structure/machinery/disposal,
		/mob/living/simple_animal/big/cow,
		/mob/living/simple_animal/hostile/retaliate/goat,
		/obj/structure/machinery/medical_pod/sleeper,
		/obj/structure/machinery/smartfridge/,
		/obj/structure/machinery/biogenerator,
		/obj/structure/machinery/reagent_analyzer,
		/obj/structure/machinery/centrifuge,
		/obj/structure/machinery/autodispenser,
		/obj/structure/machinery/constructable_frame,
	)

/obj/item/reagent_container/glass/Initialize()
	. = ..()
	base_name = name
	ADD_TRAIT(src, TRAIT_REACTS_UNSAFELY, TRAIT_SOURCE_INHERENT)

/obj/item/reagent_container/glass/get_examine_text(mob/user)
	. = ..()
	if(get_dist(user, src) > 2 && user != loc)
		return
	if(!is_open_container())
		. += SPAN_INFO("An airtight lid seals it completely.")

/obj/item/reagent_container/glass/attack_self()
	..()
	if(!has_lid)
		return
	if(splashable)
		if(is_open_container())
			to_chat(usr, SPAN_NOTICE("You put the lid on [src]."))
			flags_atom ^= OPENCONTAINER
		else
			to_chat(usr, SPAN_NOTICE("You take the lid off [src]."))
			flags_atom |= OPENCONTAINER
		update_icon()

/obj/item/reagent_container/glass/afterattack(obj/target, mob/user , flag)
	if(!reagents)
		create_reagents(volume)

	if(!is_open_container_or_can_be_dispensed_into() || !flag)
		return

	for(var/type in src.can_be_placed_into)
		if(istype(target, type))
			return

	if(is_open_container() && ismob(target) && target.reagents && reagents.total_volume && user.a_intent == INTENT_HARM && splashable)
		to_chat(user, SPAN_NOTICE("You splash the solution onto [target]."))
		playsound(target, 'sound/effects/slosh.ogg', 25, 1)

		var/mob/living/M = target
		var/list/injected = list()
		for(var/datum/reagent/R in src.reagents.reagent_list)
			injected += R.name
		var/contained = english_list(injected)
		M.last_damage_data = create_cause_data(initial(name), user)
		M.attack_log += text("\[[time_stamp()]\] <font color='orange'>Has been splashed with [src.name] by [user.name] ([user.ckey]). Reagents: [contained]</font>")
		user.attack_log += text("\[[time_stamp()]\] <font color='red'>Used the [src.name] to splash [M.name] ([M.key]). Reagents: [contained]</font>")
		msg_admin_attack("[user.name] ([user.ckey]) splashed [M.name] ([M.ckey]) with [src.name] (REAGENTS: [contained]) (INTENT: [uppertext(intent_text(user.a_intent))]) in [get_area(user)] ([user.loc.x],[user.loc.y],[user.loc.z]).", user.loc.x, user.loc.y, user.loc.z)

		visible_message(SPAN_WARNING("[target] has been splashed with something by [user]!"))
		reagents.reaction(target, TOUCH)
		if(!QDELETED(src))
			reagents.clear_reagents()
		return
	else if(istype(target, /obj/structure/reagent_dispensers)) //A dispenser. Transfer FROM it TO us.
		var/obj/structure/reagent_dispensers/dispenser = target
		dispenser.add_fingerprint(user)
		if(dispenser.dispensing)
			if(!target.reagents.total_volume && target.reagents)
				to_chat(user, SPAN_WARNING("\The [target] is empty."))
				return

			if(reagents.total_volume >= reagents.maximum_volume)
				to_chat(user, SPAN_WARNING("\The [src] is full."))
				return

			var/trans = target.reagents.trans_to(src, target:amount_per_transfer_from_this)

			if(!trans)
				to_chat(user, SPAN_DANGER("You fail to remove reagents from [target]."))
				return

			to_chat(user, SPAN_NOTICE("You fill [src] with [trans] units of the contents of [target]."))
		else
			if(is_open_container_or_can_be_dispensed_into())
				if(reagents && !reagents.total_volume)
					to_chat(user, SPAN_WARNING("\The [src] is empty."))
					return

				if(dispenser.reagents.total_volume >= dispenser.reagents.maximum_volume)
					to_chat(user, SPAN_WARNING("\The [dispenser] is full."))
					return

				var/trans = reagents.trans_to(dispenser, dispenser:amount_per_transfer_from_this)

				if(!trans)
					to_chat(user, SPAN_DANGER("You fail to add reagents to [target]."))
					return

				to_chat(user, SPAN_NOTICE("You fill [dispenser] with [trans] units of the contents of [src]."))
			else
				to_chat(user, SPAN_WARNING("You must open the container first!"))

	else if(is_open_container() && target.is_open_container() && target.reagents) //Something like a glass. Player probably wants to transfer TO it.

		if(!reagents.total_volume)
			to_chat(user, SPAN_WARNING("[src] is empty."))
			return

		if(target.reagents.total_volume >= target.reagents.maximum_volume)
			to_chat(user, SPAN_WARNING("\The [target] is full."))
			return

		var/trans = src.reagents.trans_to(target, amount_per_transfer_from_this)

		if(!trans)
			to_chat(user, SPAN_DANGER("You fail to add reagents to [target]."))
			return

		to_chat(user, SPAN_NOTICE("You transfer [trans] units of the solution to [target]."))

	else if(istype(target, /obj/structure/machinery/smartfridge))
		return

	else if(is_open_container() && (reagents.total_volume) && (user.a_intent == INTENT_HARM) && splashable)
		to_chat(user, SPAN_NOTICE("You splash the solution onto [target]."))
		playsound(target, 'sound/effects/slosh.ogg', 25, 1)
		reagents.reaction(target, TOUCH)
		if(!QDELETED(src))
			reagents.clear_reagents()
		return


/obj/item/reagent_container/glass/attackby(obj/item/attacking_object, mob/living/user)
	if(HAS_TRAIT(attacking_object, TRAIT_TOOL_PEN))
		var/prior_label_text
		var/datum/component/label/labelcomponent = GetComponent(/datum/component/label)
		if(labelcomponent && labelcomponent.has_label())
			prior_label_text = labelcomponent.label_name
		var/tmp_label = tgui_input_text(user, "Enter a label for [src] (or nothing to remove)", "Label", prior_label_text, MAX_NAME_LEN, ui_state=GLOB.not_incapacitated_state)
		if(isnull(tmp_label))
			return // Canceled
		if(!tmp_label)
			if(prior_label_text)
				log_admin("[key_name(usr)] has removed label from [src].")
				user.visible_message(SPAN_NOTICE("[user] removes label from [src]."),
									SPAN_NOTICE("You remove the label from [src]."))
				labelcomponent.clear_label()
			return
		if(length(tmp_label) > MAX_NAME_LEN)
			to_chat(user, SPAN_WARNING("The label can be at most [MAX_NAME_LEN] characters long."))
			return
		if(prior_label_text == tmp_label)
			to_chat(user, SPAN_WARNING("The label already says \"[tmp_label]\"."))
			return
		user.visible_message(SPAN_NOTICE("[user] labels [src] as \"[tmp_label]\"."),
		SPAN_NOTICE("You label [src] as \"[tmp_label]\"."))
		AddComponent(/datum/component/label, tmp_label)
		playsound(src, "paper_writing", 15, TRUE)
		return

	if(istype(attacking_object, /obj/item/storage/pill_bottle)) //dumping a pill bottle's contents in a container
		var/obj/item/storage/pill_bottle/pbottle = attacking_object
		if(reagents)
			if(!is_open_container())
				to_chat(user, SPAN_WARNING("[src] has a lid on it. You can't dump pills into [src] with the lid in the way."))
				return
			if(reagents?.total_volume <= 0)
				to_chat(user, SPAN_WARNING("[src] needs to contain some liquid to dissolve the pills in."))
				return
			if(reagents.total_volume >= reagents.maximum_volume)
				to_chat(user, SPAN_WARNING("[src] is full. You cannot dissolve any more pills."))
				return
			if(length(pbottle.contents) <= 0)
				to_chat(user, SPAN_WARNING("You don't have any pills to dump from \the [pbottle.name]."))
				return
			user.visible_message(SPAN_NOTICE("[user] starts to empty \the [pbottle.name] into [src]..."),
			SPAN_NOTICE("You start to empty \the [pbottle.name] into [src]..."),
			SPAN_NOTICE("You hear the emptying of a pill bottle and pills dropping into liquid."), 2)

			var/waiting_time = (length(pbottle.contents)) * 0.125 SECONDS
			if(!do_after(user, waiting_time, INTERRUPT_NO_NEEDHAND|BEHAVIOR_IMMOBILE, BUSY_ICON_FRIENDLY, src))
				user.visible_message(SPAN_NOTICE("[user] stops trying to empty \the [pbottle.name] into [src]."),
				SPAN_WARNING("You get distracted and stop trying to empty \the [pbottle.name] into [src]."))
				return

			var/list/reagent_list_text = list()
			for(var/obj/item/reagent_container/pill/pill in pbottle.contents)
				var/temp_reagent_text = pill.get_reagent_list_text()
				if(temp_reagent_text in reagent_list_text)
					reagent_list_text[temp_reagent_text]++
				else
					reagent_list_text += temp_reagent_text

				var/amount = pill.reagents.total_volume + reagents.total_volume
				var/loss = amount - reagents.maximum_volume

				pill.reagents.trans_to(src, reagents.total_volume)
				pbottle.forced_item_removal(pill)
				if(amount > reagents.maximum_volume)
					user.visible_message(SPAN_WARNING("[user] overflows [src], spilling some of its contents."),
					SPAN_WARNING("[src] overflows and spills [loss]u of the last pill you dissolved."))
					break

			var/output_text
			for(var/reagent_text in reagent_list_text)
				output_text += "[output_text ? "," : ":" ] [reagent_list_text[reagent_text]+1] Pill[reagent_list_text[reagent_text] > 0 ? "s" : ""] of " + reagent_text
			user.visible_message(SPAN_NOTICE("[user] finishes emptying \the [pbottle.name] into [src]."), SPAN_NOTICE("You stop emptying \the [pbottle.name] into [src]."))
			log_interact(user, null, "[key_name(user)] dissolved the contents of \the [pbottle.name] containing [output_text] into [src].")
			return // No call parent AFTER loop is done. Prevents pill bottles from attempting to gather pills.

	return ..()

/obj/item/reagent_container/glass/beaker
	name = "beaker"
	desc = "A beaker. Can hold up to 60 units."
	icon = 'icons/obj/items/chemistry.dmi'
	icon_state = "beaker"
	item_state = "beaker"
	matter = list("glass" = 500)
	attack_speed = 4

/obj/item/reagent_container/glass/beaker/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/beaker/pickup(mob/user)
	. = ..()
	update_icon()

/obj/item/reagent_container/glass/beaker/dropped(mob/user)
	..()
	update_icon()

/obj/item/reagent_container/glass/beaker/attack_hand()
	..()
	update_icon()

/obj/item/reagent_container/glass/beaker/update_icon()
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-20")

		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0)
				filling.icon_state = null
			if(1 to 20)
				filling.icon_state = "[icon_state]-20"
			if(21 to 40)
				filling.icon_state = "[icon_state]-40"
			if(41 to 60)
				filling.icon_state = "[icon_state]-60"
			if(61 to 80)
				filling.icon_state = "[icon_state]-80"
			if(81 to INFINITY)
				filling.icon_state = "[icon_state]-100"

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

	if(!is_open_container())
		var/image/lid = image(icon, src, "lid_[initial(icon_state)]")
		overlays += lid

/obj/item/reagent_container/glass/minitank
	name = "\improper MS-11 Smart Refill Tank"
	desc = "A robust little tank capable of refilling autoinjectors that previously required a nanomed system to refill. Using the wonders of microchips, it automatically sorts the correct chemicals into most single reagent autoinjectors. It is unable to partially fill them however. A valve exists on the top to transfer reagents to another container or to flush it entirely."
	icon = 'icons/obj/items/tank.dmi'
	icon_state = "mini_reagent_tank"
	matter = list("metal" = 500)
	attack_speed = 4
	volume = 180
	w_class = SIZE_MEDIUM
	splashable = FALSE
	can_be_placed_into = list(
		/obj/structure/machinery/chem_master/,
		/obj/structure/machinery/chem_dispenser/,
		/obj/structure/machinery/reagentgrinder,
		/obj/structure/surface/table,
		/obj/structure/closet,
		/obj/structure/sink,
		/obj/item/storage,
		/obj/item/clothing,
		/obj/structure/machinery/bot/medbot,
		/obj/structure/machinery/computer/pandemic,
		/obj/item/storage/secure/safe,
		/obj/structure/machinery/iv_drip,
		/obj/structure/machinery/disposal,
		/obj/structure/machinery/medical_pod/sleeper,
		/obj/structure/machinery/smartfridge/,
		/obj/structure/machinery/biogenerator,
		/obj/structure/machinery/reagent_analyzer,
		/obj/structure/machinery/centrifuge,
		/obj/structure/machinery/autodispenser,
		/obj/structure/machinery/constructable_frame,
	)
	/// A list of item types that allow reagent refilling.
	var/list/chem_refill = list(
		/obj/item/reagent_container/hypospray/autoinjector/standard,
		/obj/item/reagent_container/hypospray/autoinjector/ez,
		/obj/item/reagent_container/hypospray/autoinjector/tutorial,
	)

	//A list of stimpacks. The smart tank is smart enough to recognize a stimpack from an autoinjector.
	var/list/stimpacks = list(
		/obj/item/reagent_container/hypospray/autoinjector/ultrazine,
		/obj/item/reagent_container/hypospray/autoinjector/stimulant,
	)
/obj/item/reagent_container/glass/minitank/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/minitank/attackby(obj/item/thing as obj, mob/user as mob)
	if(istype(thing, /obj/item/reagent_container/hypospray/autoinjector))
		var/obj/item/reagent_container/hypospray/autoinjector/autoinjector = thing
		//how much to subtract from the tank to refill the autoinjector
		var/amount = (autoinjector.reagents.maximum_volume - autoinjector.reagents.total_volume)
		if(autoinjector.reagents.total_volume >= autoinjector.reagents.maximum_volume) //Autoinjector is full!
			to_chat(user, SPAN_NOTICE("[src]'s small LED blinks red and its robotic synthesizer says, 'Refill failed. Reason: [autoinjector] is full."))
			return FALSE
		if(!is_type_in_list(autoinjector, chem_refill))
			if(istype(autoinjector, /obj/item/reagent_container/hypospray/autoinjector/research)) //Autoinjector says, "Where's my pouch?"
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: Incompatibility with [autoinjector]'s pressurized reagent canister refill receiver valve.'"))
				return FALSE
			else if(is_type_in_list(autoinjector, stimpacks)) //Wait a minute...
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: Incompatibility with [autoinjector]'s stimpack refill receiver valve.'"))
				return FALSE
			else if(istype(autoinjector, /obj/item/reagent_container/hypospray/autoinjector/yautja)) //No error message. It's a crystal, right? It totally doesn't have medicine in it.
				return FALSE
			else if(autoinjector.cannot_refill)
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: [autoinjector] was not manufactured with a refill receiver valve."))
				return FALSE
			else //if all else fails; if anyone makes a new autoinjector and it somehow does not meet any of the above conditions, this happens
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: Incompatibility with [autoinjector]'s custom refill receiver valve.'"))
				return FALSE
		else
			if(autoinjector.broken)
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'MS-11 SmartFlow Valve Compatibility Test failed. Reason: [autoinjector] has a defective or damaged refill receiver valve.'"))
				return FALSE
			if(!reagents.has_reagent(autoinjector.chemname, amount)) // Not enough reagents in the tank to refill the autoinjector.
				to_chat(user, SPAN_WARNING("[src]'s small LED blinks red and its robotic synthesizer says, 'Refill failed. [amount]u [autoinjector.chemname] is required to completely refill [autoinjector] or a partial refill may underdose the next patient.'"))
				return FALSE
			else
				//FINALLY, the good shit that actually fills the autoinjector!
				reagents.trans_id_to(autoinjector, autoinjector.chemname, amount) //fill this bih
				autoinjector.uses_left = autoinjector.volume / autoinjector.amount_per_transfer_from_this
				autoinjector.update_icon()
				playsound(src.loc, 'sound/effects/refill.ogg', 25, 1, 3)
				to_chat(user, SPAN_INFO("You successfully refill [autoinjector] with [src]!"))
				to_chat(user, SPAN_HELPFUL("[src]'s small LED blinks green and its robotic synthesizer says, 'Refill completed.'"))
				return TRUE

/obj/item/reagent_container/glass/minitank/update_icon()
	overlays.Cut()
	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]10")
		var/percent = floor((reagents.total_volume / volume) * 100)
		var/round_percent = 0
		if(percent > 24)
			round_percent = round(percent, 25)
		else
			round_percent = 10
		filling.icon_state = "[icon_state][round_percent]"
		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

/obj/item/reagent_container/glass/minitank/verb/flush_tank()
	set category = "Object"
	set name = "Flush Tank"
	set desc = "Flush the minitank to empty its reagents."
	set src in usr

	if(usr.is_mob_incapacitated())
		return

	if(reagents.total_volume <= 0)
		to_chat(usr, SPAN_NOTICE("[src] buzzes and its robotic synthesizer says, 'Emergency flush protocol failed to initiate. Reason: empty tank.'"))
		return

	to_chat(usr, SPAN_WARNING("As you hold down the emergency flush button, [src]'s robotic synthesizer says, 'Emergency flush protocol initiated. Please wait three seconds...'")

	if(!do_after(usr, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(usr, SPAN_WARNING("You get distracted and release the emergency flush bitton too early. [src] buzzes, then its robotic synthesizer says, 'Emergency flush protocol aborted.'"))
		return

	playsound(src.loc, 'sound/effects/slosh.ogg', 25, 1, 3)
	to_chat(usr, SPAN_WARNING("You work the flush valve and successfully flush [src]'s contents! It pings and its robotic synthesizer says, 'Emergency flush completed.'"))
	reagents.clear_reagents()
	update_icon()

/obj/item/reagent_container/glass/beaker/large
	name = "large beaker"
	desc = "A large beaker. Can hold up to 120 units."
	icon_state = "beakerlarge"
	item_state = "beakerlarge"
	matter = list("glass" = 5000)
	volume = 120
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,25,30,40,60,80,120)

/obj/item/reagent_container/glass/beaker/catalyst/silver
	name = "large silver beaker"
	desc = "A large silver beaker. Can hold up to 240 units. The beaker itself acts as a silver catalyst."
	icon_state = "beakersilver"
	item_state = "beakersilver"
	volume = 240
	matter = list("silver" = 5000)
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,30,40,60,80,120,240)
	pixel_y = 5

/obj/item/reagent_container/glass/beaker/catalyst/update_icon()
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "beakerlarge-10") //If we make another type of large beaker that acts as a catalyst for reagents, it will always use the beakerlarge fill icon.

		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0)
				filling.icon_state = null
			if(1 to 20)
				filling.icon_state = "beakerlarge-20"
			if(21 to 40)
				filling.icon_state = "beakerlarge-40"
			if(41 to 60)
				filling.icon_state = "beakerlarge-60"
			if(61 to 80)
				filling.icon_state = "beakerlarge-80"
			if(81 to INFINITY)
				filling.icon_state = "beakerlarge-100"
		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

/obj/item/reagent_container/glass/beaker/noreact
	name = "cryostasis beaker"
	desc = "A cryostasis beaker that allows for chemical storage without reactions. Can hold up to 60 units."
	icon_state = "beakernoreact"
	matter = list("glass" = 500)
	volume = 60
	amount_per_transfer_from_this = 10

	flags_atom = FPRINT|OPENCONTAINER|NOREACT

/obj/item/reagent_container/glass/beaker/bluespace
	name = "high-capacity beaker"
	desc = "A beaker with an enlarged holding capacity, made with blue-tinted plexiglass in order to withstand greater pressure. Can hold up to 500 units."
	icon_state = "beakerbluespace"
	item_state = "beakerbluespace"
	matter = list("glass" = 30000)
	volume = 500
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5,10,15,20,30,40,60,120,240,500)

/obj/item/reagent_container/glass/beaker/vial
	name = "vial"
	desc = "A small glass vial. Can hold up to 30 units."
	icon_state = "vial"
	item_state = "vial"
	volume = 30
	amount_per_transfer_from_this = 10
	matter = list()
	possible_transfer_amounts = list(5,10,15,20,25,30)
	flags_atom = FPRINT|OPENCONTAINER
	ground_offset_x = 9
	ground_offset_y = 8


/obj/item/reagent_container/glass/beaker/vial/random
	var/tier
	is_objective = TRUE

/obj/item/reagent_container/glass/beaker/vial/random/Initialize()
	. = ..()
	var/random_chem
	if(tier)
		random_chem = pick(GLOB.chemical_gen_classes_list[tier])
	else
		random_chem = pick(GLOB.chemical_gen_classes_list["C5"])
	if(prob(4))
		random_chem = "xenogenic"
	if(random_chem)
		reagents.add_reagent(random_chem, 30)
		update_icon()
	else
		is_objective = FALSE

/obj/item/reagent_container/glass/beaker/vial/random/on_reagent_change()
	. = ..()
	if(!reagents?.total_volume)
		is_objective = FALSE

/obj/item/reagent_container/glass/beaker/vial/epinephrine
	name = "epinephrine vial"

/obj/item/reagent_container/glass/beaker/vial/epinephrine/Initialize()
	. = ..()
	reagents.add_reagent("adrenaline", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/vial/tricordrazine
	name = "tricordrazine vial"

/obj/item/reagent_container/glass/beaker/vial/tricordrazine/Initialize()
	. = ..()
	reagents.add_reagent("tricordrazine", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/vial/sedative
	name = "chloral hydrate vial"

/obj/item/reagent_container/glass/beaker/vial/sedative/Initialize()
	. = ..()
	reagents.add_reagent("chloralhydrate", 30)
	update_icon()
/obj/item/reagent_container/glass/beaker/cryoxadone
	name = "cryoxadone beaker"

/obj/item/reagent_container/glass/beaker/cryoxadone/Initialize()
	. = ..()
	reagents.add_reagent("cryoxadone", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/phoron
	name = "phoron beaker"

/obj/item/reagent_container/glass/beaker/phoron/Initialize()
	. = ..()
	reagents.add_reagent("phoron", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/cryopredmix
	name = "cryomix beaker"

/obj/item/reagent_container/glass/beaker/cryopredmix/Initialize()
	. = ..()
	reagents.add_reagent("cryoxadone", 30)
	reagents.add_reagent("clonexadone", 30)
	update_icon()

/obj/item/reagent_container/glass/beaker/sulphuric
	name = "sulphuric acid beaker"

/obj/item/reagent_container/glass/beaker/sulphuric/Initialize()
	. = ..()
	reagents.add_reagent("sulphuric acid", 60)
	update_icon()

/obj/item/reagent_container/glass/beaker/ethanol
	name = "ethanol beaker"

/obj/item/reagent_container/glass/beaker/ethanol/Initialize()
	. = ..()
	reagents.add_reagent("ethanol", 60)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/phosphorus
	name = "phosphorus beaker"

/obj/item/reagent_container/glass/beaker/large/phosphorus/Initialize()
	. = ..()
	reagents.add_reagent("phosphorus", 120)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/lithium
	name = "lithium beaker"

/obj/item/reagent_container/glass/beaker/large/lithium/Initialize()
	. = ..()
	reagents.add_reagent("lithium", 120)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/sodiumchloride
	name = "sodium chloride beaker"

/obj/item/reagent_container/glass/beaker/large/sodiumchloride/Initialize()
	. = ..()
	reagents.add_reagent("sodiumchloride", 120)
	update_icon()

/obj/item/reagent_container/glass/beaker/large/potassiumchloride
	name = "potassium chloride beaker"

/obj/item/reagent_container/glass/beaker/large/potassiumchloride/Initialize()
	. = ..()
	reagents.add_reagent("potassium_chloride", 120)
	update_icon()

/obj/item/reagent_container/glass/canister
	name = "Hydrogen canister"
	desc = "A canister containing pressurized hydrogen. Can be used to refill storage tanks."
	icon = 'icons/obj/items/tank.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/tanks_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/tanks_righthand.dmi',
		WEAR_BACK = 'icons/mob/humans/onmob/clothing/back/misc.dmi',
	)
	icon_state = "canister_hydrogen"
	item_state = "canister_hydrogen"
	amount_per_transfer_from_this = 100
	possible_transfer_amounts = list(50,100,200,300,400)
	volume = 400
	splashable = FALSE // you can't spill a canister
	var/reagent = "hydrogen"

/obj/item/reagent_container/glass/canister/Initialize()
	. = ..()
	reagents.add_reagent(reagent, 400)

/obj/item/reagent_container/glass/canister/afterattack(obj/target, mob/user , flag)
	if(!istype(target, /obj/structure/reagent_dispensers))
		return
	. = ..()

/obj/item/reagent_container/glass/canister/ammonia
	name = "Ammonia canister"
	desc = "A canister containing pressurized ammonia. Can be used to refill storage tanks."
	icon_state = "canister_ammonia"
	item_state = "canister_ammonia"
	reagent = "ammonia"

/obj/item/reagent_container/glass/canister/methane
	name = "Methane canister"
	desc = "A canister containing pressurized methane. Can be used to refill storage tanks."
	icon_state = "canister_methane"
	item_state = "canister_methane"
	reagent = "methane"

/obj/item/reagent_container/glass/canister/pacid
	name = "Polytrinic acid canister"
	desc = "A canister containing pressurized polytrinic acid. Can be used to refill storage tanks."
	icon_state = "canister_pacid"
	item_state = "canister_pacid"
	reagent = "pacid"

/obj/item/reagent_container/glass/canister/oxygen
	name = "Oxygen canister"
	desc = "A canister containing pressurized oxygen. Can be used to refill storage tanks."
	icon_state = "canister_oxygen"
	item_state = "canister_oxygen"
	reagent = "oxygen"

/obj/item/reagent_container/glass/pressurized_canister // See the Pressurized Reagent Canister Pouch
	name = "Pressurized canister"
	desc = "A pressurized container. The inner part of a pressurized reagent canister pouch. Only compatible with its pouch, machinery or a storage tank."
	icon = 'icons/obj/items/tank.dmi'
	icon_state = "pressurized_reagent_container"
	item_state = "anesthetic"
	amount_per_transfer_from_this = 0
	possible_transfer_amounts = null
	volume = 480
	splashable = FALSE
	w_class = SIZE_MASSIVE
	flags_atom = CAN_BE_DISPENSED_INTO
	matter = list("glass" = 2000)

/obj/item/reagent_container/glass/pressurized_canister/Initialize()
	. = ..()
	update_icon()

/obj/item/reagent_container/glass/pressurized_canister/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/pressurized_canister/afterattack(obj/target, mob/user, flag)
	if(!istype(target, /obj/structure/reagent_dispensers))
		return
	. = ..()

/obj/item/reagent_container/glass/pressurized_canister/update_icon() 	 //Canister now has a clear indicator on what's inside and how much.
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling
		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(1 to 25)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-25")
			if(26 to 50)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-50")
			if(51 to 75)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-75")
			if(76 to INFINITY)
				filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-100")
			else
				return ..()

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling
	..()

/obj/item/reagent_container/glass/pressurized_canister/verb/flush_canister()
	set category = "Object"
	set name = "Flush Canister"
	set desc = "Flush the pressurized reagent canister to empty its reagents."
	set src in usr

	if(usr.is_mob_incapacitated())
		return

	if(reagents.total_volume <= 0)
		to_chat(usr, SPAN_NOTICE("[src] is already empty."))
		return

	to_chat(usr, SPAN_NOTICE("You hold down the emergency flush button. Wait 3 seconds..."))

	if(!do_after(usr, 3 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(usr, SPAN_WARNING("You get distracted and stop trying to empty [src]."))
		return

	playsound(src.loc, 'sound/effects/slosh.ogg', 25, 1, 3)
	to_chat(usr, SPAN_WARNING("You work the flush valve and successfully flush [src]'s contents!"))
	reagents.clear_reagents()
	update_icon()

/obj/item/reagent_container/glass/bucket
	desc = "It's a bucket. Holds 120 units."
	name = "bucket"
	icon = 'icons/obj/janitor.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/janitor_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/janitor_righthand.dmi',
	)
	icon_state = "bucket"
	item_state = "bucket"
	matter = list("metal" = 2000)
	w_class = SIZE_MEDIUM
	amount_per_transfer_from_this = 20
	possible_transfer_amounts = list(5,10,15,20,25,30,40,60,80,120)
	volume = 120
	flags_atom = FPRINT|OPENCONTAINER

/obj/item/reagent_container/glass/bucket/attackby(obj/item/something, mob/user)
	if(isprox(something))
		to_chat(user, "You add \the [something] to [src].")
		qdel(something)
		user.put_in_hands(new /obj/item/frame/bucket_sensor)
		user.drop_inv_item_on_ground(src)
		qdel(src)
	else if(istype(something, /obj/item/tool/mop))
		var/obj/item/tool/mop/mop = something
		if(reagents.total_volume < 1)
			to_chat(user, SPAN_WARNING("[src] is out of water!"))
		else
			reagents.trans_to(mop, mop.max_reagent_volume)
			mop.update_icon()
			to_chat(user, SPAN_NOTICE("You wet \the [mop] in [src]."))
			playsound(loc, 'sound/effects/slosh.ogg', 25, 1)
		return
	else
		..()

/obj/item/reagent_container/glass/bucket/on_reagent_change()
	update_icon()

/obj/item/reagent_container/glass/bucket/pickup(mob/user)
	. = ..()
	update_icon()

/obj/item/reagent_container/glass/bucket/dropped(mob/user)
	..()
	update_icon()

/obj/item/reagent_container/glass/bucket/attack_hand()
	..()
	update_icon()

/obj/item/reagent_container/glass/bucket/update_icon()
	overlays.Cut()

	if(reagents && reagents.total_volume)
		var/image/filling = image('icons/obj/items/reagentfillings.dmi', src, "[icon_state]-00-65")

		var/percent = floor((reagents.total_volume / volume) * 100)
		switch(percent)
			if(0 to 33)
				filling.icon_state = "[icon_state]-00-33"
			if(34 to 65)
				filling.icon_state = "[icon_state]-34-65"
			if(66 to INFINITY)
				filling.icon_state = "[icon_state]-66-100"

		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling

	if(!is_open_container())
		var/image/lid = image(icon, src, "lid_[initial(icon_state)]")
		overlays += lid

/obj/item/reagent_container/glass/bucket/mopbucket
	name = "mop bucket"
	desc = "A larger bucket, typically used with a mop. Holds 240 units."
	icon_state = "mopbucket"
	item_state = "mopbucket"
	matter = list("metal" = 4000)
	w_class = SIZE_LARGE
	amount_per_transfer_from_this = 20
	possible_transfer_amounts = list(5,10,15,20,30,40,60,80,120,240)
	volume = 240
	flags_atom = FPRINT|OPENCONTAINER

/obj/item/reagent_container/glass/bucket/janibucket
	name = "janitorial bucket"
	desc = "It's a large bucket that fits in a janitorial cart. Holds 300 units."
	icon_state = "janibucket"
	item_state = "janibucket"
	matter = list("metal" = 8000)
	volume = 300
	possible_transfer_amounts = list(5,10,15,20,30,40,60,120,240,300)
	w_class = SIZE_LARGE

/obj/item/reagent_container/glass/rag
	name = "damp rag"
	desc = "For cleaning up messes, you suppose."
	w_class = SIZE_TINY
	icon = 'icons/obj/janitor.dmi'
	icon_state = "rag"
	amount_per_transfer_from_this = 5
	possible_transfer_amounts = list(5)
	volume = 5
	can_be_placed_into = null
	flags_atom = FPRINT|OPENCONTAINER
	flags_item = NOBLUDGEON
	has_lid = FALSE

/obj/item/reagent_container/glass/rag/attack(atom/target, mob/user)
	if(ismob(target) && target.reagents && reagents.total_volume)
		user.visible_message(SPAN_DANGER("[user] smothers [target] with [src]!"), SPAN_DANGER("You smother [target] with [src]!"), "You hear some struggling and muffled cries of surprise!")
		src.reagents.reaction(target, TOUCH)
		spawn(5) src.reagents.clear_reagents()
		return
	else
		..()

/obj/item/reagent_container/glass/rag/afterattack(atom/movable/AM, mob/user, proximity)
	if(!proximity)
		return
	if(istype(AM) && (src in user))
		user.visible_message("[user] starts to wipe down [AM] with [src]!")
		if(do_after(user,30, INTERRUPT_ALL, BUSY_ICON_GENERIC))
			user.visible_message("[user] finishes wiping off [AM]!")
			AM.clean_blood()

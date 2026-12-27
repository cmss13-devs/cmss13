/obj/item/reagent_container/hypospray/autoinjector
	name = "inaprovaline autoinjector"
	var/chemname = "inaprovaline"
	var/autoinjector_type = "autoinjector" //referencing the icon state name in syringe.dmi
	//desc = "A rapid and safe way to administer small amounts of drugs by untrained or trained personnel."
	desc = "You're not supposed to see this placeholder autoinjector. It was either mapped in or spawned in by mistake. Ahelp and report it."
	icon_state = "empty"
	item_state = "autoinjector"
	item_state_slots = list(WEAR_AS_GARB = "injector")
	item_icons = list(
		WEAR_AS_GARB = 'icons/mob/humans/onmob/clothing/helmet_garb/medical.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/medical_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/medical_righthand.dmi',
	)
	flags_atom = FPRINT
	matter = list("plastic" = 300)
	amount_per_transfer_from_this = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	possible_transfer_amounts = null
	volume = (HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	magfed = FALSE
	starting_vial = null
	transparent = FALSE
	skilllock = SKILL_MEDICAL_DEFAULT
	//an identifier for where an autoinjector can be refilled. If 1, it's only refillable at Wey-Meds. If 2, it includes most wall meds. If 3, it includes all wall meds.
	var/refill_identifier = 1
	///How many uses are left in this autoinjector?
	var/uses_left = 3
	///If TRUE, this autoinjector has more than one reagent in it. Too complicated for smart tanks.
	var/mixed_chem = FALSE
	///If TRUE, this autoinjector can't be refilled by any means.
	var/cannot_refill = FALSE
	///If TRUE, it SHOULD be refillable, but its refill valve broke.
	var/broken_valve = FALSE
	///If TRUE, you can see a little bit of text underneath its icon while holding it.
	var/display_maptext = FALSE
	var/maptext_label
	maptext_height = 16
	maptext_width = 24
	maptext_x = 4
	maptext_y = 2

/obj/item/reagent_container/hypospray/autoinjector/Initialize()
	. = ..()

	if(mixed_chem)
		return
	reagents.add_reagent(chemname, volume)
	if(display_maptext == TRUE)
		verbs += /obj/item/storage/pill_bottle/verb/set_maptext
	update_icon()

/obj/item/reagent_container/hypospray/autoinjector/proc/update_uses_left()
	var/UL = reagents.total_volume / amount_per_transfer_from_this
	UL = floor(UL) == UL ? UL : floor(UL) + 1
	uses_left = UL

/obj/item/reagent_container/hypospray/autoinjector/attack(mob/person, mob/user)
	if(reagents.total_volume <= 0 || uses_left <= 0)
		to_chat(user, SPAN_WARNING("[src] is empty."))
		return
	. = ..()
	if(!.)
		return
	uses_left--
	update_icon()

/obj/item/reagent_container/hypospray/autoinjector/update_icon()
	overlays.Cut()
	if((isstorage(loc) || ismob(loc)) && display_maptext)
		maptext = SPAN_LANGCHAT("[maptext_label]")
	else
		maptext = ""

	if(uses_left && autoinjector_type)
		var/image/filling = image('icons/obj/items/syringe.dmi', src, "[autoinjector_type]_[uses_left]")
		filling.color = mix_color_from_reagents(reagents.reagent_list)
		overlays += filling
		return

/obj/item/reagent_container/hypospray/autoinjector/proc/get_autoinjector_info_text(mob/user, max_uses)
	. = list()
	var/reagent_list_text
	var/refill_text = null

	if(reagents.reagent_list)
		for(var/datum/reagent/chemical in reagents.reagent_list)
			if(length(reagents.reagent_list) == 1)
				reagent_list_text += "[chemical.volume / uses_left]u [chemical.name]"
				break
			else if(length(reagents.reagent_list) > 1)
				if(length(reagents.reagent_list) == 2)
					if(chemical != reagents.reagent_list[length(reagents.reagent_list)])
						reagent_list_text += "[chemical.volume / uses_left]u [chemical.name]"
					else
						reagent_list_text += " and [chemical.volume / uses_left]u [chemical.name]"
						break
				else if(length(reagents.reagent_list) > 2)
					if(chemical != reagents.reagent_list[length(reagents.reagent_list)])
						reagent_list_text += "[chemical.volume / uses_left]u [chemical.name],"
					else
						reagent_list_text += " and [chemical.volume / uses_left]u [chemical.name]"
						break

		if(uses_left > 0)
			if(max_uses == 1)
				. += SPAN_NOTICE("It injects its entire payload and its label says each dose contains [reagent_list_text].")
			else
				. += SPAN_NOTICE("It has [uses_left]/[max_uses] injections left and its label says each dose contains [reagent_list_text].")
			if(broken_valve)
				. += SPAN_WARNING("Its refill receiver valve is irreparably broken. It cannot be refilled after it is spent.")
			else if(cannot_refill)
				. += SPAN_WARNING("It has small label that says: 'Not refillable.'")
		else
			if(broken_valve)
				. += SPAN_WARNING("It is spent and its refill receiver valve is irreparably broken.")
			else if(cannot_refill)
				. += SPAN_WARNING("It is spent and it has small label that says: 'Not refillable.'")
			else
				if(refill_identifier)
					switch(refill_identifier)
						if(1)
							refill_text += "any Wey-Med Plus and any Wey-Med Resupply Station"
						if(2)
							refill_text += "any Wey-Med Plus, any Wey-Med Resupply Station, and most Wall-Meds"
						if(3)
							refill_text += "any Wey-Med Plus, any Wey-Med Resupply Station, and any Wall-Med"
				. += SPAN_HELPFUL("It is empty but it is refillable at [refill_text]. It is also compatible with smart tanks.")

	if(skilllock > SKILL_MEDICAL_DEFAULT)
		if(skillcheck(user, SKILL_MEDICAL, skilllock))
			. += SPAN_HELPFUL("It has a lock similar to those on pill bottles but you know how to unlock it.")
		else
			. += SPAN_WARNING("It has a lock similar to those on pill bottles but you do not have enough training in Medicine to know how to unlock it.")
	else
		. += SPAN_HELPFUL("It doesn't have a lock on it. Anyone can use it.")

/obj/item/reagent_container/hypospray/autoinjector/proc/get_autoinjector_medic_knowledge(mob/user, max_uses)
	. = list()

	if(skillcheck(user, SKILL_MEDICAL, SKILL_MEDICAL_TRAINED))
		if(reagents && reagents.reagent_list)
			var/do_not_exceed_this_amount_of_doses
			var/frequency_word
			for(var/datum/reagent/chemical in reagents.reagent_list)
				var/doses = (chemical.overdose) / (chemical.volume / uses_left)
				if(isnull(do_not_exceed_this_amount_of_doses) || doses < do_not_exceed_this_amount_of_doses)
					do_not_exceed_this_amount_of_doses = doses
				if(chemical.overdose == 0)
					. += SPAN_HELPFUL("You know [chemical.name] cannot be overdosed.")
				else if(do_not_exceed_this_amount_of_doses < 1)
					CRASH("Excessive dose for [chemical.name] detected in [src]: [chemical.volume / max_uses]u exceeds the [chemical.overdose]u overdose limit.")

			if(do_not_exceed_this_amount_of_doses > 0)
				switch(floor(do_not_exceed_this_amount_of_doses))
					if(1) frequency_word += "once"
					if(2) frequency_word += "twice"
					if(3) frequency_word += "thrice"

				if(floor(do_not_exceed_this_amount_of_doses) < 4)
					. += SPAN_HELPFUL("You know not to inject this autoinjector more than [frequency_word].")
				else
					. += SPAN_HELPFUL("You know not to exceed [floor(do_not_exceed_this_amount_of_doses)] injections.")

/obj/item/reagent_container/hypospray/autoinjector/proc/get_autoinjector_examine_text(mob/user, max_uses)
	. = list()
	. += get_autoinjector_info_text(user, max_uses)
	. += get_autoinjector_medic_knowledge(user, max_uses)

/obj/item/reagent_container/hypospray/autoinjector/get_examine_text(mob/user)
	. = ..()
	///From full, how many injections are in this autoinjector until it needs to be refilled or disposed?
	var/max_uses = initial(volume) / amount_per_transfer_from_this
	update_uses_left()

	. += get_autoinjector_examine_text(user, max_uses)

/obj/item/reagent_container/hypospray/autoinjector/equipped()
	..()
	update_icon()

/obj/item/reagent_container/hypospray/autoinjector/on_exit_storage()
	..()
	update_icon()

/obj/item/reagent_container/hypospray/autoinjector/dropped()
	..()
	update_icon()


//REGULAR AUTOINJECTORS

/obj/item/reagent_container/hypospray/autoinjector/standard
	name = "autoinjector"
	chemname = "tricordrazine"
	desc = "You're not supposed to see this placeholder autoinjector. It was either mapped in or spawned in by mistake. Ahelp and report it."
	amount_per_transfer_from_this = REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	display_maptext = TRUE
	maptext_label = "Tc"
	skilllock = SKILL_MEDICAL_MEDIC

/obj/item/reagent_container/hypospray/autoinjector/standard/tricordrazine
	name = "tricordrazine autoinjector"
	chemname = "tricordrazine"
	desc = "An autoinjector that injects a general-use medicine for slowly treating the four types of damage."
	maptext_label = "Tc"

/obj/item/reagent_container/hypospray/autoinjector/standard/tricordrazine/random_amount
	name = "roughed up tricordrazine autoinjector"
	desc = "An autoinjector that injects a general-use medicine for slowly treating the four types of damage. It has seen better days..."
	broken_valve = TRUE

/obj/item/reagent_container/hypospray/autoinjector/standard/tricordrazine/random_amount/Initialize()
	. = ..()
	var/amount = rand(1, 6)
	switch(amount)
		if(1)
			reagents.add_reagent("tricordrazine", -45)
			uses_left = 0
			update_icon()
		if(2, 3)
			reagents.add_reagent("tricordrazine", -30)
			uses_left = 1
			update_icon()
		if(4, 5)
			reagents.add_reagent("tricordrazine", -15)
			uses_left = 2
			update_icon()

/obj/item/reagent_container/hypospray/autoinjector/standard/adrenaline
	name = "epinephrine autoinjector"
	chemname = "adrenaline"
	desc = "An autoinjector that injects a nerve stimulant useful in restarting the heart after defibrillation and treating anaphylaxis. It is also a generic formulation of the registered trademarked EpiPen."
	amount_per_transfer_from_this = LOWM_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (LOWM_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	maptext_label = "Ep"

/obj/item/reagent_container/hypospray/autoinjector/standard/dexalinp
	name = "dexalin plus autoinjector"
	chemname = "dexalinp"
	desc = "An autoinjector that injects a medication designed to immediately oxygenate the entire body."
	amount_per_transfer_from_this = 1
	volume = 3
	maptext_label = "D+"

/obj/item/reagent_container/hypospray/autoinjector/standard/tramadol
	name = "tramadol autoinjector"
	chemname = "tramadol"
	desc = "An autoinjector that injects a weak but effective painkiller for trauma."
	maptext_label = "Tr"

/obj/item/reagent_container/hypospray/autoinjector/standard/tramadol/random_amount
	name = "roughed up tramadol autoinjector"
	desc = "An autoinjector that injects a weak but effective painkiller for trauma. It has seen better days..."
	broken_valve = TRUE

/obj/item/reagent_container/hypospray/autoinjector/standard/tramadol/random_amount/Initialize()
	. = ..()
	var/amount = rand(1, 6)

	switch(amount)
		if(1)
			reagents.add_reagent("tramadol", -45)
			uses_left = 0
			update_icon()
		if(2, 3)
			reagents.add_reagent("tramadol", -30)
			uses_left = 1
			update_icon()
		if(4, 5)
			reagents.add_reagent("tramadol", -15)
			uses_left = 2
			update_icon()

/obj/item/reagent_container/hypospray/autoinjector/standard/oxycodone
	name = "oxycodone autoinjector (EXTREME PAINKILLER)"
	chemname = "oxycodone"
	desc = "An autoinjector that injects a powerful painkiller intended for life-threatening situations."
	amount_per_transfer_from_this = MED_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (MED_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	maptext_label = "Ox"

/obj/item/reagent_container/hypospray/autoinjector/standard/kelotane
	name = "kelotane autoinjector"
	chemname = "kelotane"
	desc = "An autoinjector that injects a common burn-salving medicine."
	maptext_label = "Kl"

/obj/item/reagent_container/hypospray/autoinjector/standard/kelotane/random_amount
	name = "roughed up kelotane autoinjector"
	desc = "An autoinjector that injects a common burn-salving medicine. It has seen better days..."
	broken_valve = TRUE

/obj/item/reagent_container/hypospray/autoinjector/standard/kelotane/random_amount/Initialize()
	. = ..()
	var/amount = rand(1, 6)
	switch(amount)
		if(1)
			reagents.add_reagent("kelotane", -45)
			uses_left = 0
			update_icon()
		if(2 , 3)
			reagents.add_reagent("kelotane", -30)
			uses_left = 1
			update_icon()
		if(4 , 5)
			reagents.add_reagent("kelotane", -15)
			uses_left = 2
			update_icon()


/obj/item/reagent_container/hypospray/autoinjector/standard/bicaridine
	name = "bicaridine autoinjector"
	chemname = "bicaridine"
	desc = "An autoinjector that injects a common brute-mending medicine."
	maptext_label = "Bi"

/obj/item/reagent_container/hypospray/autoinjector/standard/bicaridine/random_amount
	name = "roughed up bicaridine autoinjector"
	desc = "An autoinjector that injects a common brute-mending medicine. It has seen better days..."
	broken_valve = TRUE


/obj/item/reagent_container/hypospray/autoinjector/standard/bicaridine/random_amount/Initialize()
	. = ..()
	var/amount = rand(1, 6)
	switch(amount)
		if(1)
			reagents.add_reagent("bicaridine", -45)
			uses_left = 0
			update_icon()
		if(2, 3)
			reagents.add_reagent("bicaridine", -30)
			uses_left = 1
			update_icon()
		if(4, 5)
			reagents.add_reagent("bicaridine", -15)
			uses_left = 2
			update_icon()

/obj/item/reagent_container/hypospray/autoinjector/standard/antitoxin
	name = "dylovene autoinjector"
	chemname = "anti_toxin"
	desc = "An autoinjector that injects a common toxin damage-purging medicine."
	maptext_label = "Dy"

/obj/item/reagent_container/hypospray/autoinjector/standard/meralyne
	name = "meralyne autoinjector"
	desc = "An autoinjector that injects an advanced brute-mending medicine."
	chemname = "meralyne"
	amount_per_transfer_from_this = LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	maptext_label = "Me"

/obj/item/reagent_container/hypospray/autoinjector/standard/dermaline
	name = "dermaline autoinjector"
	desc = "An autoinjector that injects an advanced burn-salving medicine."
	chemname = "dermaline"
	amount_per_transfer_from_this = LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	maptext_label = "De"

/obj/item/reagent_container/hypospray/autoinjector/standard/inaprovaline
	name = "inaprovaline autoinjector"
	chemname = "inaprovaline"
	desc = "An autoinjector that injects an emergency oxygen stabilizer for critical patients."
	amount_per_transfer_from_this = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	display_maptext = TRUE
	maptext_label = "In"

/obj/item/reagent_container/hypospray/autoinjector/standard/peridaxon
	name = "peridaxon autoinjector"
	chemname = "peridaxon"
	desc = "An autoinjector that injects an emergency medicine used to stabilize a patient's organs before surgery."
	amount_per_transfer_from_this = LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	display_maptext = TRUE
	maptext_label = "Pr"


//EZ AUTOINJECTORS
/obj/item/reagent_container/hypospray/autoinjector/ez //path made explicitly to make child paths
	name = "EZ autoinjector"
	chemname = "tricordrazine"
	desc = "You're not supposed to see this placeholder autoinjector. It was either mapped in or spawned in by mistake. Ahelp and report it."
	amount_per_transfer_from_this = REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	icon_state = "empty_ez"
	autoinjector_type = "autoinjector"
	display_maptext = TRUE
	skilllock = SKILL_MEDICAL_DEFAULT
	maptext_label = "EzTc"
	refill_identifier = 2

/obj/item/reagent_container/hypospray/autoinjector/ez/tricordrazine
	name = "tricordrazine EZ autoinjector"
	chemname = "tricordrazine"
	desc = "An EZ autoinjector that injects a general-use medicine for slowly treating the four types of damage."
	maptext_label = "EzTc"

/obj/item/reagent_container/hypospray/autoinjector/ez/inaprovaline
	name = "inaprovaline EZ autoinjector"
	chemname = "inaprovaline"
	desc = "An EZ autoinjector that injects an emergency oxygen stabilizer for critical patients."
	amount_per_transfer_from_this = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = (HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD) * INJECTOR_USES
	maptext_label = "EzIn"

/obj/item/reagent_container/hypospray/autoinjector/ez/tramadol
	name = "tramadol EZ autoinjector"
	chemname = "tramadol"
	desc = "An EZ autoinjector that injects a weak but effective painkiller for trauma."
	maptext_label = "EzTr"

/obj/item/reagent_container/hypospray/autoinjector/ez/kelotane
	name = "kelotane EZ autoinjector"
	chemname = "kelotane"
	desc = "An EZ autoinjector that injects a common burn-salving medicine."
	maptext_label = "EzKl"

/obj/item/reagent_container/hypospray/autoinjector/ez/bicaridine
	name = "bicaridine EZ autoinjector"
	chemname = "bicaridine"
	desc = "An EZ autoinjector that injects a common brute-mending medicine."
	maptext_label = "EzBi"

/obj/item/reagent_container/hypospray/autoinjector/ez/antitoxin
	name = "dylovene EZ autoinjector"
	chemname = "anti_toxin"
	desc = "An EZ autoinjector that injects a common toxin damage-purging medicine."
	maptext_label = "EzDy"

/obj/item/reagent_container/hypospray/autoinjector/ez/dexalinp
	name = "dexalin plus EZ autoinjector"
	chemname = "dexalinp"
	desc = "An EZ autoinjector that injects a common oxygen damage-purging medicine."
	maptext_label = "EzD+"
	volume = 3
	amount_per_transfer_from_this = 1


//MARINE AUTOINJECTORS
/obj/item/reagent_container/hypospray/autoinjector/ez/one_use
	name = "EZ autoinjector"
	chemname = "tricordrazine"
	desc = "You're not supposed to see this placeholder autoinjector. It was either mapped in or spawned in by mistake. Ahelp and report it."
	icon_state = "empty_single"
	autoinjector_type = "autoinjector_single"
	skilllock = SKILL_MEDICAL_DEFAULT
	uses_left = 1
	display_maptext = TRUE
	amount_per_transfer_from_this = REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	refill_identifier = 3

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/inaprovaline
	name = "crit-save EZ autoinjector"
	chemname = "inaprovaline"
	desc = "An EZ one-use autoinjector that injects a medicine for anyone to self-administer if they anticipate passing out."
	maptext_label = "OuIn"
	amount_per_transfer_from_this = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/tricordrazine
	name = "first-aid EZ autoinjector"
	chemname = "tricordrazine"
	desc = "An EZ one-use autoinjector that injects medicine for anyone to self-administer for treating basic wounds."
	maptext_label = "OuTc"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/tramadol
	name = "pain-stop EZ autoinjector"
	chemname = "tramadol"
	desc = "An EZ one-use autoinjector that injects medicine for anyone to self-administer for alleviating their pain."
	maptext_label = "OuTr"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/antitoxin
	name = "antitoxin EZ autoinjector"
	chemname = "anti_toxin"
	desc = "An EZ one-use autoinjector that injects medicine for anyone to self-administer for removing toxins from their bloodstream if they feel sick."
	maptext_label = "OuDy"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/bicaridine
	name = "wound care EZ autoinjector"
	chemname = "bicaridine"
	desc = "An EZ one-use autoinjector that injects medicine for anyone to self-administer for mending severe wounds from the inside out."
	maptext_label = "OuBi"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/kelotane
	name = "burn care EZ autoinjector"
	chemname = "kelotane"
	desc = "An EZ one-use autoinjector that injects medicine for anyone to self-administer for salving serious burns from the inside out."
	maptext_label = "OuKl"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/dexalinp
	name = "inhaler EZ autoinjector"
	chemname = "dexalinp"
	desc = "An EZ one-use autoinjector that injects medicine for anyone to self-administer for treating symptoms of oxygen deprivation."
	maptext_label = "OuD+"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/adrenaline_allergy
	name = "EpWYPen"
	chemname = "adrenaline"
	desc = "It's an Epipen--or, WY's version of one. In case of an allergic reaction, inject it in a fatty area on the stomach, thigh, or back of the arm."
	amount_per_transfer_from_this = 1
	volume = 1
	maptext_label = "OuEp"

/obj/item/reagent_container/hypospray/autoinjector/ez/one_use/adrenaline
	name = "epinephrine EZ autoinjector"
	chemname = "adrenaline"
	desc = "An ez one-use autoinjector that injects epinephrine in preparation for restarting the heart with the aid of a defibrillator."
	amount_per_transfer_from_this = 5
	volume = 5
	maptext_label = "OuEp"


//TUTORIAL AUTOINJECTORS
/obj/item/reagent_container/hypospray/autoinjector/tutorial
	name = "tricordrazine EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "tricordrazine"
	desc = "An EZ one-use autoinjector that injects a common wide-spectrum damage healer. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	icon_state = "empty_tutorial"
	autoinjector_type = "autoinjector_single"
	display_maptext = TRUE
	skilllock = SKILL_MEDICAL_DEFAULT
	amount_per_transfer_from_this = REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	uses_left = 1
	maptext_label = "OuTc"
	refill_identifier = 2

/obj/item/reagent_container/hypospray/autoinjector/tutorial/tramadol
	name = "tramadol training autoinjector (FOR TRAINING USE ONLY)"
	chemname = "tramadol"
	desc = "An EZ one-use autoinjector that injects a common pain-killing medicine. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuTr"

/obj/item/reagent_container/hypospray/autoinjector/tutorial/kelotane
	name = "kelotane EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "kelotane"
	desc = "An EZ one-use autoinjector that injects a common burn-mending medicine. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuKl"

/obj/item/reagent_container/hypospray/autoinjector/tutorial/bicaridine
	name = "bicaridine EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "bicaridine"
	desc = "An EZ one-use autoinjector that injects a common brute-mending medicine. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuBi"

/obj/item/reagent_container/hypospray/autoinjector/tutorial/dexalinp //in case we ever want to add oxygen damage to the medical tutorial
	name = "dexalin plus EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "dexalinp"
	desc = "An EZ one-use autoinjector that injects an instant oxygen damage killer. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	volume = 1
	amount_per_transfer_from_this = 1
	maptext_label = "OuD+"

/obj/item/reagent_container/hypospray/autoinjector/tutorial/antitoxin //in case we ever want to add toxin damage to the medical tutorial
	name = "dylovene EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "anti_toxin"
	desc = "An EZ one-use autoinjector that injects a common toxin damage-purging medicine. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuDy"

/obj/item/reagent_container/hypospray/autoinjector/tutorial/adrenaline //in case we ever want to add defibrillation to the medical tutorial
	name = "epinephrine EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "adrenaline"
	desc = "An EZ one-use autoinjector that injects a medicine used to stabilize defibrillated patients. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuEp"
	amount_per_transfer_from_this = LOWM_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = LOWM_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD

/obj/item/reagent_container/hypospray/autoinjector/tutorial/inaprovaline //in case we ever want to treat critical patients during the the medical tutorial
	name = "inaprovaline EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "inaprovaline"
	desc = "An EZ one-use autoinjector that injects an emergency medicine used to stabilize critical patients. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuIn"
	amount_per_transfer_from_this = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = HIGH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD

/obj/item/reagent_container/hypospray/autoinjector/tutorial/peridaxon //in case we ever want to simulate transporting somebody to surgery.
	name = "peridaxon EZ autoinjector (FOR TRAINING USE ONLY)"
	chemname = "peridaxon"
	desc = "An EZ one-use autoinjector that injects an emergency medicine used to stabilize a patient's organs before surgery. To use it, click the autoinjector while it is in your hand. You can also click any person one tile near you, or yourself, to inject its contents."
	maptext_label = "OuPr"
	amount_per_transfer_from_this = LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD
	volume = LOWH_REAGENTS_OVERDOSE * INJECTOR_PERCENTAGE_OF_OD


//MIXED/MISC AUTOINJECTORS THAT CANNOT BE REFILLED
/obj/item/reagent_container/hypospray/autoinjector/chloralhydrate
	name = "anesthetic autoinjector"
	chemname = "anesthetic"
	desc = "An autoinjector that injects a cocktail of general anesthetics. Good to quickly pacify someone--for surgery, of course! What? Are you some sort of criminal?"
	amount_per_transfer_from_this = 10
	volume = 30
	mixed_chem = TRUE
	display_maptext = TRUE
	maptext_label = "Zzz"
	cannot_refill = TRUE
	skilllock = SKILL_MEDICAL_MEDIC
	cannot_refill = TRUE

/obj/item/reagent_container/hypospray/autoinjector/chloralhydrate/Initialize()
	. = ..()
	reagents.add_reagent("chloralhydrate", 1*3)
	reagents.add_reagent("stoxin", 9*3)
	update_icon()

/obj/item/reagent_container/hypospray/autoinjector/emergency
	name = "emergency EZ one-use autoinjector"
	desc = "A massive ez one-use autoinjector that injects several strong medications at near-overdose doses to be used in life-threatening situations."
	icon_state = "empty_emergency"
	autoinjector_type = "autoinjector_single"
	chemname = "emergency"
	amount_per_transfer_from_this = (REAGENTS_OVERDOSE-1)*2 + (MED_REAGENTS_OVERDOSE-1) + 1 //dexalin plus is the +1
	volume = (REAGENTS_OVERDOSE-1)*2 + (MED_REAGENTS_OVERDOSE-1) + 1 //dexalin plus is the +1
	mixed_chem = TRUE
	uses_left = 1
	injectSFX = 'sound/items/air_release.ogg'
	injectVOL = 70 //limited-supply emergency injector with v.large injection of drugs. Variable sfx freq sometimes rolls too quiet.
	display_maptext = TRUE //see anaesthetic injector
	maptext_label = "!!"
	skilllock = SKILL_MEDICAL_DEFAULT
	cannot_refill = TRUE

/obj/item/reagent_container/hypospray/autoinjector/emergency/get_autoinjector_examine_text(mob/user, max_uses)
	. = ..()
	if(skillcheck(user, SKILL_MEDICAL, SKILL_MEDICAL_TRAINED))
		. += SPAN_NOTICE("A warning label for those untrained in medicine says: '<b>OVERDOSE WARNING: To avoid overdose, do not administer if the patient has Bicaridine, Kelotane, or Oxycodone in their bloodstream.</b>'")
	else
		. += SPAN_WARNING("A warning label says: '<b>OVERDOSE WARNING: To avoid overdose, do not administer if the patient has Bicaridine, Kelotane, or Oxycodone in their bloodstream.</b>'")

/obj/item/reagent_container/hypospray/autoinjector/emergency/Initialize() //29u bicaridine, 29u kelotane, 19u oxycodone, 1u dexalin +.
	. = ..()
	reagents.add_reagent("bicaridine", REAGENTS_OVERDOSE-1)
	reagents.add_reagent("kelotane", REAGENTS_OVERDOSE-1)
	reagents.add_reagent("oxycodone", MED_REAGENTS_OVERDOSE-1)
	reagents.add_reagent("dexalinp", 1) //I can breathe! Get me to surgery, please!
	update_icon()

/obj/item/reagent_container/hypospray/autoinjector/black_goo_cure
	name = "\"Pathogen\" cure EZ autoinjector (SINGLE-USE)"
	desc = "An EZ one-use autoinjector that injects a cure for Agent A0-3959X.91–15, also known as the 'black goo' virus."
	icon_state = "empty_research_single"
	chemname = "antiZed"
	autoinjector_type = "autoinjector_single"
	amount_per_transfer_from_this = 5
	volume = 5
	uses_left = 1
	injectSFX = 'sound/items/air_release.ogg'
	display_maptext = TRUE
	maptext_label = "!!!"
	skilllock = SKILL_MEDICAL_DEFAULT
	cannot_refill = TRUE

/obj/item/reagent_container/hypospray/autoinjector/ultrazine
	name = "ultrazine stimpack"
	chemname = "ultrazine"
	desc = "A stimpack that injects a special, illegal, and highly addictive muscle stimulant. It's 'speed' in the most literal sense."
	amount_per_transfer_from_this = 5
	volume = 25
	uses_left = 5
	icon_state = "stimpack"
	autoinjector_type = "+stimpack_custom"
	skilllock = SKILL_MEDICAL_DEFAULT
	display_maptext = FALSE //corporate secret
	cannot_refill = TRUE

/obj/item/reagent_container/hypospray/autoinjector/ultrazine/update_icon()
	. = ..()
	icon_state = uses_left ? "stimpack" : "stimpack0"
	if((isstorage(loc) || ismob(loc)) && display_maptext)
		maptext = SPAN_LANGCHAT("[maptext_label]")
	else
		maptext = ""

/obj/item/reagent_container/hypospray/autoinjector/ultrazine/empty
	name = "ultrazine stimpack"
	volume = 0
	uses_left = 0

/obj/item/reagent_container/hypospray/autoinjector/ultrazine/liaison
	name = "strange stimpack"
	desc = "You know what they say, don't jab yourself with suspicious syringes."
	maptext_label = "???"

/obj/item/reagent_container/hypospray/autoinjector/ultrazine/liaison/get_autoinjector_examine_text(mob/user, max_uses)
	. = list()

	if(reagents && reagents.reagent_list)
		. += SPAN_WARNING("It has no label! A reagent scanner can tell you what chemical is inside, but not how much the stimpack doses each injection. Better take it to research.")
	else
		. += SPAN_WARNING("It is spent and you do not know how to refill it.")

/obj/item/reagent_container/hypospray/autoinjector/ultrazine/liaison/update_icon()
	. = ..()
	icon_state = uses_left ? "stimpack" : "stimpack0"
	if((isstorage(loc) || ismob(loc)) && display_maptext)
		maptext = SPAN_LANGCHAT("[maptext_label]")
	else
		maptext = ""

	if(uses_left && autoinjector_type)
		var/image/filling = image('icons/obj/items/syringe.dmi', src, "[autoinjector_type]_[uses_left]")
		filling.color = "#FAFAFA"
		overlays += filling
		return

/obj/item/reagent_container/hypospray/autoinjector/yautja
	name = "unusual crystal"
	chemname = "thwei"
	desc = "A strange glowing crystal with a spike at one end."
	icon = 'icons/obj/items/hunter/pred_gear.dmi'
	icon_state = "crystal"
	injectSFX = 'sound/items/pred_crystal_inject.ogg'
	autoinjector_type = "thwei"
	injectVOL = 15
	amount_per_transfer_from_this = REAGENTS_OVERDOSE
	volume = REAGENTS_OVERDOSE
	uses_left = 1
	black_market_value = 25
	cannot_refill = TRUE

/obj/item/reagent_container/hypospray/autoinjector/yautja/get_autoinjector_examine_text(mob/user, max_uses)
	. = list()

	if(reagents && reagents.reagent_list)
		if(uses_left > 0)
			if(HAS_TRAIT(user, TRAIT_YAUTJA_TECH))
				. += SPAN_NOTICE("It injects its entire payload of [volume]u a special life-giving essence your kind calls 'Thwei.'")
				. += SPAN_HELPFUL("You instinctively know to avoid overdose you must not inject this more than once.")
	else
		if(HAS_TRAIT(user, TRAIT_YAUTJA_TECH))
			. += SPAN_WARNING("It is spent and it will soon disintegrate.")

/obj/item/reagent_container/hypospray/autoinjector/yautja/thrall
	name = "orange unusual crystal"
	chemname = "dathwei"
	color = "#c46b41"

/obj/item/reagent_container/hypospray/autoinjector/yautja/attack(mob/M as mob, mob/user as mob)
	if(HAS_TRAIT(user, TRAIT_YAUTJA_TECH))
		..()
	else
		to_chat(user, SPAN_DANGER("You do not know what this [src] is or what to do with it."))

	if(uses_left == 0)
		addtimer(CALLBACK(src, PROC_REF(remove_crystal)), 120 SECONDS)

/obj/item/reagent_container/hypospray/autoinjector/yautja/proc/remove_crystal()
	visible_message(SPAN_DANGER("[src] collapses into nothing."))
	qdel(src)

/obj/item/reagent_container/hypospray/autoinjector/yautja/update_icon()
	overlays.Cut()
	if(uses_left && autoinjector_type) //does not apply a colored fill overlay like the rest of the autoinjectors
		var/image/filling = image('icons/obj/items/hunter/pred_gear.dmi', src, "[autoinjector_type]_[uses_left]")
		overlays += filling
		return


//CUSTOM AUTOINJECTORS
/obj/item/reagent_container/hypospray/autoinjector/research
	name = "custom autoinjector (15u)"
	desc = "A custom-made autoinjector, likely from research."
	icon_state = "empty_research"
	skilllock = SKILL_MEDICAL_TRAINED
	amount_per_transfer_from_this = 15
	volume = 45
	uses_left = 0
	display_maptext = FALSE
	mixed_chem = TRUE

/obj/item/reagent_container/hypospray/autoinjector/research/get_autoinjector_examine_text(mob/user, max_uses)
	. = list()

	if(uses_left > 0)
		if(max_uses == 1)
			. += SPAN_NOTICE("It injects its entire payload of [amount_per_transfer_from_this]u.")
		else
			. += SPAN_NOTICE("It is currently loaded with [uses_left]/[max_uses] injections of [amount_per_transfer_from_this]u.")
	else
		. += SPAN_HELPFUL("It is empty but it can be refilled with a pressurized reagent canister pouch.")

	if(skilllock > SKILL_MEDICAL_DEFAULT)
		if(skillcheck(user, SKILL_MEDICAL, skilllock))
			. += SPAN_HELPFUL("It has a lock similar to those on pill bottles but you know how to unlock it.")
		else
			. += SPAN_WARNING("It has a lock similar to those on pill bottles but you do not have enough training in Medicine to know how to unlock it.")
	else
		. += SPAN_HELPFUL("It doesn't have a lock on it. Anyone can use it.")

/obj/item/reagent_container/hypospray/autoinjector/research/verb/flush_autoinjector()
	set category = "Object"
	set name = "Flush Autoinjector"
	set desc = "Flush the autoinjector to empty its reagents."
	set src in usr

	if(usr.is_mob_incapacitated())
		return

	if(reagents.total_volume <= 0)
		to_chat(usr, SPAN_NOTICE("[src] is already empty."))
		return

	to_chat(usr, SPAN_NOTICE("You hold down the emergency flush button. Wait 1 second..."))

	if(!do_after(usr, 1 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(usr, SPAN_WARNING("You get distracted and stop trying to empty [src]."))
		return

	playsound(src.loc, 'sound/effects/slosh.ogg', 25, 1, 3)
	to_chat(usr, SPAN_WARNING("You work the flush valve and successfully flush [src]'s contents!"))
	reagents.clear_reagents()
	uses_left = 0
	update_icon()
	return

/obj/item/reagent_container/hypospray/autoinjector/research/small
	name = "custom autoinjector (5u)"
	amount_per_transfer_from_this = 5
	volume = 15

/obj/item/reagent_container/hypospray/autoinjector/research/medium
	name = "custom autoinjector (15u)"
	amount_per_transfer_from_this = 15
	volume = 45

/obj/item/reagent_container/hypospray/autoinjector/research/large
	name = "custom autoinjector (30u)"
	amount_per_transfer_from_this = 30
	volume = 90

/obj/item/reagent_container/hypospray/autoinjector/research/huge
	name = "custom autoinjector (60u)"
	amount_per_transfer_from_this = 60
	volume = 180


//CUSTOM EZ AUTOINJECTORS
/obj/item/reagent_container/hypospray/autoinjector/research/ez
	name = "custom EZ one-use autoinjector (15u)"
	desc = "A custom-made EZ autoinjector, likely from research."
	icon_state = "empty_research_single"
	autoinjector_type = "autoinjector_single"
	amount_per_transfer_from_this = 15
	skilllock = SKILL_MEDICAL_DEFAULT
	volume = 15
	uses_left = 0

/obj/item/reagent_container/hypospray/autoinjector/research/ez/unit
	name = "custom EZ one-use autoinjector (1u)"
	amount_per_transfer_from_this = 1
	volume = 1

/obj/item/reagent_container/hypospray/autoinjector/research/ez/verysmall
	name = "custom EZ one-use autoinjector (5u)"
	volume = 5
	amount_per_transfer_from_this = 5

/obj/item/reagent_container/hypospray/autoinjector/research/ez/small
	name = "custom EZ one-use autoinjector (10u)"
	volume = 10
	amount_per_transfer_from_this = 10

/obj/item/reagent_container/hypospray/autoinjector/research/ez/medium
	name = "custom EZ one-use autoinjector (15u)"
	volume = 15
	amount_per_transfer_from_this = 15

/obj/item/reagent_container/hypospray/autoinjector/research/ez/large
	name = "custom EZ one-use autoinjector (30u)"
	volume = 30
	amount_per_transfer_from_this = 30

/obj/item/reagent_container/hypospray/autoinjector/research/ez/extralarge
	name = "custom EZ one-use autoinjector (45u)"
	volume = 45
	amount_per_transfer_from_this = 45

/obj/item/reagent_container/hypospray/autoinjector/research/ez/huge
	name = "custom EZ one-use autoinjector (60u)"
	volume = 60
	amount_per_transfer_from_this = 60

//REAGENT POUCH AUTOINJECTORS
/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch
	name = "reagent canister pouch autoinjector (15u)"
	desc = "A special autoinjector from research designed to fit inside and refill from a pressurized reagent canister pouch, provided it has a canister inside."
	skilllock = SKILL_MEDICAL_MEDIC
	volume = 90
	amount_per_transfer_from_this = 15
	autoinjector_type = "autoinjector_medic"
	icon_state = "empty_medic"
	uses_left = 0

/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch/unit
	name = "reagent canister pouch autoinjector (1u)"
	volume = 6
	amount_per_transfer_from_this = 1

/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch/extrasmall
	name = "reagent canister pouch autoinjector (5u)"
	volume = 30
	amount_per_transfer_from_this = 5

/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch/small
	name = "reagent canister pouch autoinjector (10u)"
	volume = 60
	amount_per_transfer_from_this = 10

/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch/medium
	name = "reagent canister pouch autoinjector (15u)"
	volume = 90
	amount_per_transfer_from_this = 15

/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch/large //Unused, but will still throw it here.
	name = "reagent canister pouch autoinjector (20u)"
	volume = 120
	amount_per_transfer_from_this = 20

/obj/item/reagent_container/hypospray/autoinjector/research/reagent_pouch/extralarge //haven't seen anyone use this yet.
	name = "reagent canister pouch autoinjector (30u)"
	volume = 180
	amount_per_transfer_from_this = 30



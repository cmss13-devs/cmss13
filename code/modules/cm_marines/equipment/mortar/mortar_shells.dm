/obj/item/mortar_shell
	name = "\improper 80mm mortar shell"
	desc = "An unlabeled 80mm mortar shell, probably a casing."
	icon = 'icons/obj/structures/mortar.dmi'
	icon_state = "mortar_ammo_cas"
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/weapons/ammo_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/weapons/ammo_righthand.dmi',
		)
	w_class = SIZE_HUGE
	flags_atom = FPRINT|CONDUCT
	var/datum/cause_data/cause_data
	ground_offset_x = 7
	ground_offset_y = 6
	/// is it currently on fire and about to explode?
	var/burning = FALSE
<<<<<<< HEAD
<<<<<<< HEAD
	var/ceiling_penetrating = FALSE
=======
=======
>>>>>>> 95d98bbe8d61651eec484ff9acff37db654c460d
	/// owned by the shell so its warning area is cleared on deletion
	var/datum/fire_support_warning/tacmap_warning
	var/tacmap_label = "MORTAR UNKNOWN"
	var/tacmap_radius = 0
<<<<<<< HEAD
>>>>>>> 01bd8b8b4bc6544aa4110914c8483e7842a0395d
=======
>>>>>>> 95d98bbe8d61651eec484ff9acff37db654c460d


/obj/item/mortar_shell/Destroy()
	QDEL_NULL(tacmap_warning)
	. = ..()
	cause_data = null

/obj/item/mortar_shell/proc/detonate(turf/T)
	forceMove(T)

/obj/item/mortar_shell/proc/get_tacmap_radius()
	return tacmap_radius

/obj/item/mortar_shell/he/get_tacmap_radius()
	return light_impact_range + 2

/obj/item/mortar_shell/frag/get_tacmap_radius()
	var/datum/ammo/bullet/shrapnel/breaching/shrapnel = GLOB.ammo_list[/datum/ammo/bullet/shrapnel/breaching]
	return shrapnel.max_range

/obj/item/mortar_shell/incendiary/get_tacmap_radius()
	return radius

/obj/item/mortar_shell/proc/start_tacmap_warning(turf/target, scatter, lifetime)
	QDEL_NULL(tacmap_warning)
	var/effect_radius = get_tacmap_radius()
	var/coverage = effect_radius ? effect_radius + scatter : 0
	tacmap_warning = new(target, coverage, tacmap_label, lifetime)

/obj/item/mortar_shell/proc/deploy_camera(turf/T)
	var/obj/structure/machinery/camera/mortar/old_cam = locate() in T
	if(old_cam)
		qdel(old_cam)
	new /obj/structure/machinery/camera/mortar(T)

/obj/item/mortar_shell/he
	tacmap_label = "MORTAR HE"
	name = "\improper 80mm high explosive mortar shell"
	desc = "An 80mm mortar shell, loaded with a high explosive charge."
	icon_state = "mortar_ammo_he"
	item_state = "mortar_ammo_he"
	var/light_impact_range = 5

/obj/item/mortar_shell/he/detonate(turf/T)
	explosion(T, 0, 3, light_impact_range, 7, explosion_cause_data = cause_data)

/obj/item/mortar_shell/heplus
	name = "\improper 80mm HCHE mortar shell"
	desc = "An 80mm mortar shell. This shell produces a far-larger-than-average explosion on impact."
	desc_lore = "This shell was introduced to the USCM in 2180, downsized from the US Army's HCHE shell for their 120mm mortar, which itself is the same shell design already in service with the Three World Empire. The introduction of 80mm SFAE shell midway through the Marine'70 reorganisation effort had vastly improved the Colonial Marines' firepower when fighting against entrenched enemies in difficult environments. However, field use quickly indicated that thermobaric munitions struggle in extremely cramped and enclosed spaces, and sometimes are prone to causing extreme structural damage (which isn't always desired.) In theory, a High Capacity High Explosive should deliver more consistent lethality in extremely enclosed areas at the expense of less fragmentation produced although with the benefit of causing less structural stress. The munition contains more explosive filler in exchange for a thinner metal shell."
	icon_state = "mortar_ammo_heplus"
	item_state = "mortar_ammo_heplus"

/obj/item/mortar_shell/heplus/get_examine_text(mob/user)
	. = ..()
	. += SPAN_WARNING("This shelltype is capable of gibbing and <b>permanently removing marines from the round</b>, be precise and careful with your coordinates!")

/obj/item/mortar_shell/heplus/detonate(turf/impact)
	create_shrapnel(impact, 60, cause_data = cause_data, shrapnel_type = /datum/ammo/bullet/shrapnel/breaching) //HCHE (mine) shells are shrapnel
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, 350, 30, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, create_cause_data(initial(name), null)), 0.5 SECONDS) //Massive explosion with an 8 tile radius, with the first 2 tiles being capable of gibbing marines. Incredibly scary ordnance.
	QDEL_IN(src, 0.5 SECONDS)

/obj/item/mortar_shell/frag
	tacmap_label = "MORTAR FRAG"
	name = "\improper 80mm fragmentation mortar shell"
	desc = "An 80mm mortar shell, loaded with a fragmentation charge."
	icon_state = "mortar_ammo_frag"
	item_state = "mortar_ammo_frag"

/obj/item/mortar_shell/frag/detonate(turf/T)
	create_shrapnel(T, 60, cause_data = cause_data, shrapnel_type = /datum/ammo/bullet/shrapnel/breaching)
	sleep(2)
	cell_explosion(T, 60, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, cause_data)


/obj/item/mortar_shell/incendiary
	tacmap_label = "MORTAR INCEN"
	name = "\improper 80mm incendiary mortar shell"
	desc = "An 80mm mortar shell, loaded with a Type B napalm charge. Perfect for long-range area denial."
	icon_state = "mortar_ammo_inc"
	item_state = "mortar_ammo_inc"
	var/radius = 5
	var/flame_level = BURN_TIME_TIER_5 + 5 //Type B standard, 50 base + 5 from chemfire code.
	var/burn_level = BURN_LEVEL_TIER_2
	var/flameshape = FLAMESHAPE_DEFAULT
	var/fire_type = FIRE_VARIANT_TYPE_B //Armor Shredding Greenfire

/obj/item/mortar_shell/incendiary/detonate(turf/impact)
	flame_radius(cause_data, radius, impact, flame_level, burn_level, flameshape, null, fire_type)
	playsound(impact, 'sound/weapons/gun_flamethrower2.ogg', 35, 1, 4)

//Cave-penetrating incendiary shells, yum!
/obj/item/mortar_shell/incendiary/pierce
	name = "\improper 80mm HTVSF-Incendiary mortar shell"
	desc = "An 80mm incendiary Hard-Target-Void-Sensing-Fuze mortar shell. It is calibrated before firing, and on impact burrows deep inside fortifications or cave systems. Once the target depth is reached, the onboard computer will wait until the shell is in an open space before detonating, depositing Type-B Napalm inside."
	desc_lore = "Heading into the Marine'70 program; the USCM had experienced several asymmetrical conflicts against independent or UPP-funded threat groups. Fresh in the minds of politicians, corporate executives and military planners was the Xibou rebellion. Their resistance was short-lived, but the inadequacy of Colonial Marines when attempting clear-out operations in mountainous terrain and deep cave systems sent a shockwave of fear throughout the military ecosystem. A Hard Target Void Sensing Fuze - Incendiary mortar munition was quickly brought forward as a cheap and quick-to-implement solution. Armat Battlefield Systems were awarded the contract due to their familiarity with the HTVSF system already inuse on their production line of various 158mm anti-fortification shells for M292 in use by the United Americas Colonial Guard and the United States Army. Colonial Marine Mortar Crews did not like the shell. The 80mm mortar did not receive an upgrade package for easy in-tube calibration of the shells. Crews have to input the depth-to-target via a rudimentary keypad, or use an appropriate unmanned aerial vehicle to scan the target to input the correct depth, or have foreknowledge of the target which is not always convenient or possible in a combat zone. Against complex multi-level structures such as prefabricated housing commonly seen on colony planets; mis-calibrating the shell can cause it to detonate in an undesired area."
	icon_state = "mortar_ammo_pierce"
	item_state = "mortar_ammo_pierce"
	radius = 4
	flame_level = BURN_TIME_TIER_5 + 10 //Type B standard, 50 base + 10 from chemfire code.
	burn_level = BURN_LEVEL_TIER_2
	flameshape = FLAMESHAPE_STAR
	fire_type = FIRE_VARIANT_TYPE_B //Armor Shredding Greenfire
	ceiling_penetrating = TRUE

/obj/item/mortar_shell/incendiary/pierce/get_examine_text(mob/user)
	. = ..()
	. += SPAN_HELPFUL("This shelltype is capable of being fired into roofed areas, such as inside cave systems or underground labs- but not inside the hivecore!")

/obj/item/mortar_shell/incendiary/thermobaric
	name = "\improper 80mm SFAE-Vacuum mortar shell"
	desc = "An 80mm Solid Fuel-Air Explosive Vacuum mortar shell. On impact, one canister ruptures and sprays the air with fuel across a wide zone, then a second canister is ruptured shortly after to detonate the fuel and create a vacuum effect at the impact site to pull any combatants into the shells' impact zone."
	desc_lore = "Midway through the Marine'70 program, the USCM were deployed to the jungle planet Linna 349 to assist the Three World Empire in counter insurgency operations. Although none of the new Marine'70 platoons were deployed, combat against insurgents proved extremely difficult due to poor visibility and various hit-and-run tactics employed by the rebels led by Shane Boulton. One lesson from the campaign was the inadequacy of anti-personnel area-denial weapons available to the USCM. Incinerators were vulnerable to sniper fire, causing the canisters to burst and ignite, and this was deemed a dilemma with no straight forward (and cost-effective) solution. Aiming to bridge the capabilities gap, the Department of Defense returned to a previously-rejected bunker-buster design that was overlooked in favor of the HTVSF munition. The SFAE was stripped of its' previously inadequate bunker penetrator and introduced as a standalone shell alongside the HTVSF-I. The munition functions in two stages on impact. First, a small explosive charge ruptures the first canister, spraying a fine cloud of solid fuel particles into the surrounding air, where they mix with the atmosphere. A half second later, an igniter in the second canister ignites the cloud. The resulting fireball creates a massive pressure blast, blasting outwards, followed by a second phase as the fire ball consumes oxygen and collapses, pulling anything in the blast zone inwards."
	radius = 4
	flame_level = BURN_TIME_INSTANT
	burn_level = BURN_LEVEL_TIER_8 //equivalent to blue-flame, but only a single resist
	flameshape = FLAMESHAPE_STAR
	fire_type = FIRE_VARIANT_DEFAULT
	icon_state = "mortar_ammo_thermo"
	item_state = "mortar_ammo_thermo"

/obj/item/mortar_shell/incendiary/thermobaric/get_examine_text(mob/user)
	. = ..()
	. += SPAN_WARNING("This shelltype will <b>vacuum</b> all targets in the blast radius towards the centre, be careful not to include friendlies in the target area!")

/obj/item/mortar_shell/incendiary/thermobaric/detonate(turf/impact)
	impact.ceiling_debris_check(3)
	cell_explosion(impact, 60, 20, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, cause_data) //really small explosion
	flame_radius(cause_data, radius, impact, flame_level, burn_level, flameshape, null, fire_type)
	for(var/mob/living/carbon/victim in orange(5, impact))
		victim.throw_atom(impact, 4, 20, src, TRUE) // Implosion throws affected towards center of vacuum
	QDEL_IN(src, 0.5 SECONDS)
	playsound(impact, 'sound/effects/phasein.ogg', 35, 1, 4)

/obj/item/mortar_shell/flare
	tacmap_label = "MORTAR FLARE"
	name = "\improper 80mm flare/camera mortar shell"
	desc = "An 80mm mortar shell, loaded with an illumination flare / camera combo, attached to a parachute."
	icon_state = "mortar_ammo_flr"
	item_state = "mortar_ammo_flr"

/obj/item/mortar_shell/flare/detonate(turf/T)
	new /obj/item/device/flashlight/flare/on/illumination(T)
	playsound(T, 'sound/weapons/gun_flare.ogg', 50, 1, 4)
	deploy_camera(T)

/obj/item/mortar_shell/custom
	name = "\improper 80mm custom mortar shell"
	desc = "An 80mm mortar shell."
	icon_state = "mortar_ammo_custom"
	item_state = "mortar_ammo_custom_locked"
	matter = list("metal" = 18750) //5 sheets
	var/obj/item/explosive/warhead/mortar/warhead
	var/obj/item/reagent_container/glass/fuel
	var/fuel_requirement = 60
	var/fuel_type = "hydrogen"
	var/locked = FALSE

/obj/item/mortar_shell/custom/get_examine_text(mob/user)
	. = ..()
	if(fuel)
		. += SPAN_NOTICE("Contains fuel.")
	if(warhead)
		. += SPAN_NOTICE("Contains a warhead[warhead.has_camera ? " with integrated camera drone." : ""].")

/obj/item/mortar_shell/custom/detonate(turf/T)
	if(fuel)
		var/fuel_amount = fuel.reagents.get_reagent_amount(fuel_type)
		if(fuel_amount >= fuel_requirement)
			forceMove(T)
			if(warhead?.has_camera)
				deploy_camera(T)
	if(warhead && locked && warhead.detonator)
		warhead.cause_data = cause_data
		warhead.prime()

/obj/item/mortar_shell/custom/attack_self(mob/user)
	..()

	if(locked)
		return

	if(warhead)
		user.put_in_hands(warhead)
		warhead = null
	else if(fuel)
		user.put_in_hands(fuel)
		fuel = null
	icon_state = initial(icon_state)

/obj/item/mortar_shell/custom/attackby(obj/item/W as obj, mob/user)
	if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_TRAINED))
		to_chat(user, SPAN_WARNING("You do not know how to tinker with [name]."))
		return
	if(HAS_TRAIT(W, TRAIT_TOOL_SCREWDRIVER))
		if(!warhead)
			to_chat(user, SPAN_NOTICE("[name] must contain a warhead to do that!"))
			return
		if(locked)
			to_chat(user, SPAN_NOTICE("You unlock [name]."))
			icon_state = initial(icon_state) +"_unlocked"
		else
			to_chat(user, SPAN_NOTICE("You lock [name]."))
			if(fuel && fuel.reagents.get_reagent_amount(fuel_type) >= fuel_requirement)
				icon_state = initial(icon_state) +"_locked"
			else
				icon_state = initial(icon_state) +"_no_fuel"
		locked = !locked
		playsound(loc, 'sound/items/Screwdriver.ogg', 25, 0, 6)
		return
	else if(istype(W,/obj/item/reagent_container/glass) && !locked)
		if(fuel)
			to_chat(user, SPAN_DANGER("The [name] already has a fuel container!"))
			return
		else
			user.temp_drop_inv_item(W)
			W.forceMove(src)
			fuel = W
			to_chat(user, SPAN_DANGER("You add [W] to [name]."))
			playsound(loc, 'sound/items/Screwdriver2.ogg', 25, 0, 6)
	else if(istype(W,/obj/item/explosive/warhead/mortar) && !locked)
		if(warhead)
			to_chat(user, SPAN_DANGER("The [name] already has a warhead!"))
			return
		var/obj/item/explosive/warhead/mortar/det = W
		if(det.assembly_stage < ASSEMBLY_LOCKED)
			to_chat(user, SPAN_DANGER("The [W] is not secured!"))
			return
		user.temp_drop_inv_item(W)
		W.forceMove(src)
		warhead = W
		to_chat(user, SPAN_DANGER("You add [W] to [name]."))
		icon_state = initial(icon_state) +"_unlocked"
		playsound(loc, 'sound/items/Screwdriver2.ogg', 25, 0, 6)

/obj/item/mortar_shell/ex_act(severity, explosion_direction)
	if(!burning)
		return ..()

/obj/item/mortar_shell/attack_hand(mob/user)
	if(burning)
		to_chat(user, SPAN_DANGER("[src] is on fire and might explode!"))
		return
	return ..()

/obj/item/mortar_shell/flamer_fire_act(dam, datum/cause_data/flame_cause_data)
	addtimer(VARSET_CALLBACK(src, burning, FALSE), 5 SECONDS, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_DELETE_ME)

	if(burning)
		return
	burning = TRUE
	cause_data = create_cause_data("Burning Mortar Shell", flame_cause_data.resolve_mob(), src)
	handle_fire(cause_data)

/obj/item/mortar_shell/proc/can_explode()
	return TRUE

/obj/item/mortar_shell/custom/can_explode()
	for(var/obj/item/reagent_container/glass/container in warhead?.containers)
		for(var/datum/reagent/reagent in container?.reagents?.reagent_list)
			if(reagent.explosive)
				return TRUE

	return FALSE

/obj/item/mortar_shell/flare/can_explode()
	return FALSE

/obj/item/mortar_shell/proc/handle_fire(cause_data)
	if(can_explode())
		visible_message(SPAN_WARNING("[src] catches on fire and starts cooking off! It's gonna blow!"))
		anchored = TRUE // don't want other explosions launching it elsewhere
		var/datum/effect_system/spark_spread/sparks = new()
		sparks.setup_and_start(particle_count = 10, target = loc)
		new /obj/effect/warning/explosive(loc, 5 SECONDS)

		addtimer(CALLBACK(src, PROC_REF(explode), cause_data), 5 SECONDS)
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), (src)), 5.5 SECONDS)


/obj/item/mortar_shell/proc/explode(flame_cause_data)
	cell_explosion(src, 100, 25, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, flame_cause_data)

/obj/structure/closet/crate/secure/mortar_ammo
	name = "\improper M402 mortar ammo crate"
	desc = "A crate containing live mortar shells with various payloads. DO NOT DROP. KEEP AWAY FROM FIRE SOURCES."
	icon = 'icons/obj/structures/mortar.dmi'
	icon_state = "secure_locked_mortar"
	icon_opened = "secure_open_mortar"
	icon_locked = "secure_locked_mortar"
	icon_unlocked = "secure_unlocked_mortar"
	req_one_access = list(ACCESS_MARINE_OT, ACCESS_MARINE_CARGO, ACCESS_MARINE_ENGPREP)

/obj/structure/closet/crate/secure/mortar_ammo/full/Initialize()
	. = ..()
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/mortar_shell/flare(src)

/obj/structure/closet/crate/secure/mortar_ammo/mortar_kit
	name = "\improper M402 mortar kit"
	desc = "A crate containing a basic set of a mortar and some shells, to get an engineer started."
	var/jtac_key_type = /obj/item/device/encryptionkey/jtac

/obj/structure/closet/crate/secure/mortar_ammo/mortar_kit/Initialize()
	. = ..()
	new /obj/item/mortar_kit(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/he(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/incendiary(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/mortar_shell/flare(src)
	new /obj/item/device/encryptionkey/engi(src)
	new /obj/item/device/encryptionkey/engi(src)
	new jtac_key_type(src)
	new jtac_key_type(src)
	new /obj/item/device/binoculars/range(src)
	new /obj/item/device/binoculars/range(src)

/obj/structure/closet/crate/secure/mortar_ammo/mortar_kit/hvh
	jtac_key_type = /obj/item/device/encryptionkey/upp/engi

/obj/structure/closet/crate/secure/mortar_ammo/mortar_kit/hvh/pmc
	jtac_key_type = /obj/item/device/encryptionkey/pmc/engi

/obj/structure/closet/crate/secure/mortar_ammo/mortar_kit/hvh/clf
	jtac_key_type = /obj/item/device/encryptionkey/clf/engi

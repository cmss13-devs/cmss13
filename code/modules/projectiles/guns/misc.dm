//-------------------------------------------------------
//This gun is very powerful, but also has a kick.

/obj/item/weapon/gun/minigun
	name = "\improper Ol' Painless"
	desc = "An enormous multi-barreled rotating gatling gun. This thing will no doubt pack a punch."
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/event.dmi'
	icon_state = "painless"
	item_state = "painless"
	item_icons = list(
		WEAR_BACK = 'icons/mob/humans/onmob/clothing/back/guns_by_type/machineguns.dmi',
		WEAR_J_STORE = 'icons/mob/humans/onmob/clothing/suit_storage/guns_by_type/machineguns.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/minigun_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/minigun_righthand.dmi',
	)
	inhand_x_dimension = 64
	mouse_pointer = 'icons/effects/mouse_pointer/lmg_mouse.dmi'

	fire_sound = 'sound/weapons/gun_minigun.ogg'
	cocked_sound = 'sound/weapons/gun_minigun_cocked.ogg'
	current_mag = /obj/item/ammo_magazine/minigun
	w_class = SIZE_HUGE
	force = 20
	flags_gun_features = GUN_AUTO_EJECTOR|GUN_WIELDED_FIRING_ONLY|GUN_AMMO_COUNTER|GUN_RECOIL_BUILDUP|GUN_CAN_POINTBLANK|GUN_AUTO_EJECT_CASINGS
	gun_category = GUN_CATEGORY_HEAVY
	start_semiauto = FALSE
	start_automatic = TRUE

	var/const/spinup_time = 0.5 SECONDS
	var/spinup_end = 0

/obj/item/weapon/gun/minigun/Initialize(mapload, spawn_empty)
	. = ..()
	if(current_mag && current_mag.current_rounds > 0)
		load_into_chamber()

/obj/item/weapon/gun/minigun/set_gun_config_values()
	..()
	set_fire_delay(FIRE_DELAY_TIER_12)

	accuracy_mult = BASE_ACCURACY_MULT + HIT_ACCURACY_MULT_TIER_3

	scatter = SCATTER_AMOUNT_TIER_9 // Most of the scatter should come from the recoil

	damage_mult = BASE_BULLET_DAMAGE_MULT
	recoil = RECOIL_AMOUNT_TIER_5
	recoil_buildup_limit = RECOIL_AMOUNT_TIER_3 / RECOIL_BUILDUP_VIEWPUNCH_MULTIPLIER

/obj/item/weapon/gun/minigun/proc/spin_up(mob/living/user)
	playsound(user, 'sound/weapons/minigun_windup.ogg', firesound_volume)
	spinup_end = world.time + spinup_time

/obj/item/weapon/gun/minigun/handle_fire(atom/target, mob/living/user, params, reflex = FALSE, dual_wield, check_for_attachment_fire, akimbo, fired_by_akimbo)
	if(!fa_firing && has_ammunition())
		spin_up(user)

	// Keep tracking the trigger and aim without firing a round during spin-up.
	if(world.time < spinup_end)
		return TRUE
	return ..()

// Point-blank attacks fire their first round outside the autofire loop.
/obj/item/weapon/gun/minigun/attack(mob/living/attacked_mob, mob/living/user, dual_wield)
	if((user.a_intent != INTENT_HARM && user.a_intent != INTENT_DISARM) || (attacked_mob == user && user.zone_selected == "mouth") || !has_ammunition())
		return ..()
	if(fa_firing || user.action_busy || !able_to_fire(user))
		return ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE

	var/trigger_held = user.client?.holding_click
	spin_up(user)
	if(!do_after(user, spinup_time, INTERRUPT_ALL_OUT_OF_RANGE, BUSY_ICON_HOSTILE, attacked_mob, NONE))
		return ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE
	if(fa_firing || (trigger_held && !user.client?.holding_click))
		return ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE

	. = ..()
	if(!user.client?.holding_click)
		stop_fire()
	else if(last_fired == world.time)
		set_auto_firing(TRUE)

/obj/item/weapon/gun/minigun/handle_starting_attachment()
	..()
	//invisible mag harness
	var/obj/item/attachable/magnetic_harness/Integrated = new(src)
	Integrated.hidden = TRUE
	Integrated.flags_attach_features &= ~ATTACH_REMOVABLE
	Integrated.Attach(src)
	update_attachable(Integrated.slot)

//Minigun UPP
/obj/item/weapon/gun/minigun/upp
	name = "\improper GSh-7.62 rotary machine gun"
	desc = "A gas-operated rotary machine gun used by UPP heavies. Its enormous volume of fire and ammunition capacity allows the suppression of large concentrations of enemy forces. Heavy weapons training is required control its recoil."
	flags_gun_features = GUN_AUTO_EJECTOR|GUN_SPECIALIST|GUN_WIELDED_FIRING_ONLY|GUN_AMMO_COUNTER|GUN_RECOIL_BUILDUP|GUN_CAN_POINTBLANK|GUN_AUTO_EJECT_CASINGS

/obj/item/weapon/gun/minigun/upp/able_to_fire(mob/living/user)
	. = ..()
	if(!. || !istype(user)) //Let's check all that other stuff first.
		return 0
	if(!skillcheck(user, SKILL_FIREARMS, SKILL_FIREARMS_TRAINED))
		to_chat(user, SPAN_WARNING("You don't seem to know how to use [src]..."))
		return 0
	if(!skillcheck(user, SKILL_SPEC_WEAPONS, SKILL_SPEC_ALL) && user.skills.get_skill_level(SKILL_SPEC_WEAPONS) != SKILL_SPEC_UPP)
		to_chat(user, SPAN_WARNING("You don't seem to know how to use [src]..."))
		return 0


//M60
/obj/item/weapon/gun/m60
	name = "\improper M60 General Purpose Machine Gun"
	desc = "The M60. The Pig. The Action Hero's wet dream. \n<b>Alt-click it to open the feed cover and allow for reloading.</b>"
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/colony/machineguns.dmi'
	icon_state = "m60"
	item_state = "m60"
	item_icons = list(
		WEAR_BACK = 'icons/mob/humans/onmob/clothing/back/guns_by_type/machineguns.dmi',
		WEAR_J_STORE = 'icons/mob/humans/onmob/clothing/suit_storage/guns_by_type/machineguns.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/machineguns_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/machineguns_righthand.dmi',
	)
	mouse_pointer = 'icons/effects/mouse_pointer/lmg_mouse.dmi'

	fire_sound = 'sound/weapons/gun_m60.ogg'
	cocked_sound = 'sound/weapons/gun_m60_cocked.ogg'

	current_mag = /obj/item/ammo_magazine/m60
	pixel_x = -10
	hud_offset = -10
	w_class = SIZE_LARGE
	force = 25
	flags_gun_features = GUN_WIELDED_FIRING_ONLY|GUN_CAN_POINTBLANK|GUN_AUTO_EJECT_CASINGS
	gun_category = GUN_CATEGORY_HEAVY
	attachable_allowed = list(
		/obj/item/attachable/bipod/m60,
	)
	starting_attachment_types = list(
		/obj/item/attachable/bipod/m60,
	)
	start_semiauto = FALSE
	start_automatic = TRUE

	var/cover_open = FALSE //if the gun's feed-cover is open or not.

/obj/item/weapon/gun/m60/Initialize(mapload, spawn_empty)
	. = ..()
	if(current_mag && current_mag.current_rounds > 0)
		load_into_chamber()

/obj/item/weapon/gun/m60/set_gun_attachment_offsets()
	attachable_offset = list("muzzle_x" = 37, "muzzle_y" = 16, "rail_x" = 0, "rail_y" = 0, "under_x" = 38, "under_y" = 12, "stock_x" = 10, "stock_y" = 14)

/obj/item/weapon/gun/m60/set_gun_config_values()
	..()
	set_fire_delay(FIRE_DELAY_TIER_12)
	set_burst_amount(BURST_AMOUNT_TIER_5)
	set_burst_delay(FIRE_DELAY_TIER_12)
	accuracy_mult = BASE_ACCURACY_MULT + HIT_ACCURACY_MULT_TIER_3
	accuracy_mult_unwielded = BASE_ACCURACY_MULT
	scatter = SCATTER_AMOUNT_NONE - SCATTER_AMOUNT_TIER_9
	burst_scatter_mult = SCATTER_AMOUNT_TIER_8
	scatter_unwielded = SCATTER_AMOUNT_TIER_10
	damage_mult = BASE_BULLET_DAMAGE_MULT
	recoil = RECOIL_AMOUNT_TIER_5
	empty_sound = 'sound/weapons/gun_empty.ogg'

/obj/item/weapon/gun/m60/clicked(mob/user, list/mods)
	if(!mods[ALT_CLICK] || !CAN_PICKUP(user, src))
		return ..()
	else
		if(!locate(src) in list(user.get_active_hand(), user.get_inactive_hand()))
			return TRUE
		if(user.get_active_hand() && user.get_inactive_hand())
			to_chat(user, SPAN_WARNING("You can't do that with your hands full!"))
			return TRUE
		if(!cover_open)
			playsound(src.loc, 'sound/handling/smartgun_open.ogg', 50, TRUE, 3)
			to_chat(user, SPAN_NOTICE("You open [src]'s feed cover, allowing the belt to be removed."))
			cover_open = TRUE
		else
			playsound(src.loc, 'sound/handling/smartgun_close.ogg', 50, TRUE, 3)
			to_chat(user, SPAN_NOTICE("You close [src]'s feed cover."))
			cover_open = FALSE
		update_icon()
		return TRUE

/obj/item/weapon/gun/m60/replace_magazine(mob/user, obj/item/ammo_magazine/magazine)
	if(!cover_open)
		to_chat(user, SPAN_WARNING("[src]'s feed cover is closed! You can't put a new belt in! <b>(alt-click to open it)</b>"))
		return
	return ..()

/obj/item/weapon/gun/m60/unload(mob/user, reload_override, drop_override, loc_override)
	if(!cover_open)
		to_chat(user, SPAN_WARNING("[src]'s feed cover is closed! You can't take out the belt! <b>(alt-click to open it)</b>"))
		return
	return ..()

/obj/item/weapon/gun/m60/update_icon()
	. = ..()
	if(cover_open)
		overlays += image(icon, src, "+[base_gun_icon]_cover_open", pixel_x = -2, pixel_y = 8)
	else
		overlays += image(icon, src, "+[base_gun_icon]_cover_closed", pixel_x = -10, pixel_y = 0)

/obj/item/weapon/gun/m60/able_to_fire(mob/living/user)
	. = ..()
	if(.)
		if(cover_open)
			to_chat(user, SPAN_WARNING("You can't fire [src] with the feed cover open! <b>(alt-click to close)</b>"))
			return FALSE


/obj/item/weapon/gun/pkp//misinformation it's not based on a pkp
	name = "\improper QYJ-72 General Purpose Machine Gun"
	desc = "The QYJ-72 is the standard GPMG of the Union of Progressive Peoples, chambered in 12x28mm, it fires a hard-hitting cartridge with a high rate of fire. With an extremely large box at 250 rounds, the QJY-72 is designed with overwhelming firepower and accuracy by volume of fire at its forefront. \n<b>Alt-click it to open the feed cover and allow for reloading.</b>"
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/UPP/machineguns.dmi'
	icon_state = "qjy72"
	item_state = "qjy72"
	item_icons = list(
		WEAR_BACK = 'icons/mob/humans/onmob/clothing/back/guns_by_type/machineguns.dmi',
		WEAR_J_STORE = 'icons/mob/humans/onmob/clothing/suit_storage/guns_by_type/machineguns.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/machineguns_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/machineguns_righthand.dmi',
	)
	fire_sound = 'sound/weapons/gun_mg.ogg'
	cocked_sound = 'sound/weapons/gun_m60_cocked.ogg'
	current_mag = /obj/item/ammo_magazine/pkp

	pixel_x = -10
	hud_offset = -10

	w_class = SIZE_LARGE
	force = 40 //the image of a upp machinegunner beating someone to death with a gpmg makes me laugh
	start_semiauto = FALSE
	start_automatic = TRUE
	flags_gun_features = GUN_WIELDED_FIRING_ONLY|GUN_CAN_POINTBLANK|GUN_AUTO_EJECTOR|GUN_AMMO_COUNTER
	gun_category = GUN_CATEGORY_HEAVY
	aim_slowdown = SLOWDOWN_ADS_LMG
	attachable_allowed = list(
		/obj/item/attachable/bipod/pkp,
	)
	starting_attachment_types = list(
		/obj/item/attachable/bipod/pkp,
	)
	var/cover_open = FALSE //if the gun's feed-cover is open or not.
	var/required_specialist_skill = SKILL_SPEC_UPP

/obj/item/weapon/gun/pkp/specialist
	name = "\improper QYJ-72 specialist machine gun"
	desc = "A QYJ-72 issued to UPP machinegunners. It hits harder than the standard model. Deploying the bipod activates IFF and lets sustained automatic fire build up speed. The gun holds that speed for two seconds before winding down. It accepts standard QYJ-72 boxes.\n<b>Alt-click to open the feed cover for reloading.</b>"
	unacidable = TRUE
	explo_proof = TRUE
	flags_gun_features = parent_type::flags_gun_features|GUN_SPECIALIST
	var/const/max_spin_stage = 8
	var/spin_stage = 1

/obj/item/weapon/gun/pkp/specialist/set_gun_config_values()
	..()
	if(!HAS_TRAIT(src, TRAIT_GUN_BIPODDED))
		spin_stage = 1
		set_fire_delay(FIRE_DELAY_TIER_SMG)
		set_burst_delay(FIRE_DELAY_TIER_SMG)
		recoil = RECOIL_OFF
	damage_mult = BASE_BULLET_DAMAGE_MULT + BULLET_DAMAGE_MULT_TIER_4

/obj/item/weapon/gun/pkp/specialist/apply_bullet_effects(obj/projectile/projectile_to_fire, mob/user, atom/target, reflex = 0, dual_wield = 0)
	. = ..()
	if(!HAS_TRAIT(src, TRAIT_GUN_BIPODDED))
		return
	GIVE_BULLET_TRAIT(projectile_to_fire, /datum/element/bullet_trait_iff)

	if(fa_firing)
		spin_stage = min(max_spin_stage, spin_stage + 1)
	else
		var/spindown = max(0, world.time - last_fired - 2 SECONDS)
		spin_stage = max(1, spin_stage - spindown * (max_spin_stage - 1) / (3 SECONDS))

	var/shot_delay = FIRE_DELAY_TIER_SMG
	if(gun_firemode == GUN_FIREMODE_AUTOMATIC && (floor(spin_stage) in list(4, 6, max_spin_stage)))
		shot_delay = FIRE_DELAY_TIER_12
	if(fire_delay != shot_delay)
		set_fire_delay(shot_delay)

/obj/item/weapon/gun/pkp/para
	name = "\improper QYJ-72-IM Para machine gun"
	desc = "A compact QYJ-72 for UPP reconnaissance units. It trades the bipod for a shorter barrel and stock. Enabling IFF halves its rate of fire. It accepts standard QYJ-72 boxes.\n<b>Alt-click to open the feed cover for reloading.</b>"
	icon_state = "qjy72_para"
	unacidable = TRUE
	explo_proof = TRUE
	flags_gun_features = parent_type::flags_gun_features|GUN_SPECIALIST
	required_specialist_skill = SKILL_SPEC_SMARTGUN
	attachable_allowed = list()
	starting_attachment_types = null
	actions_types = list(/datum/action/item_action/toggle_iff/para)

/datum/action/item_action/toggle_iff/para
	toggle_delay = 1 SECONDS

/obj/item/weapon/gun/pkp/para/Initialize(mapload, spawn_empty)
	. = ..()
	item_state_slots[WEAR_BACK] = "m60"
	item_state_slots[WEAR_J_STORE] = "m60"
	AddComponent(/datum/component/iff_fire_prevention)
	RegisterSignal(src, COMSIG_GUN_ALT_IFF_TOGGLED, PROC_REF(update_iff_fire_delay))
	SEND_SIGNAL(src, COMSIG_GUN_ALT_IFF_TOGGLED, TRUE)

/obj/item/weapon/gun/pkp/para/proc/update_iff_fire_delay(datum/source, iff_enabled)
	SIGNAL_HANDLER
	var/shot_delay = iff_enabled ? FIRE_DELAY_TIER_SMG * 2 : FIRE_DELAY_TIER_SMG
	set_fire_delay(shot_delay)
	set_burst_delay(shot_delay)

/obj/item/weapon/gun/pkp/para/set_gun_config_values()
	..()
	update_iff_fire_delay(src, LAZYISIN(traits_to_give, "iff"))
	set_burst_amount(BURST_AMOUNT_TIER_4)
	accuracy_mult = BASE_ACCURACY_MULT + HIT_ACCURACY_MULT_TIER_1
	fa_scatter_peak = FULL_AUTO_SCATTER_PEAK_TIER_4
	fa_max_scatter = SCATTER_AMOUNT_TIER_4
	scatter = SCATTER_AMOUNT_TIER_10
	burst_scatter_mult = SCATTER_AMOUNT_TIER_9
	damage_falloff_mult = 1.25
	recoil = RECOIL_AMOUNT_TIER_5

/obj/item/weapon/gun/pkp/handle_starting_attachment()
	..()

	//invisible mag harness
	var/obj/item/attachable/magnetic_harness/harness = new(src)
	harness.hidden = TRUE
	harness.flags_attach_features &= ~ATTACH_REMOVABLE
	harness.Attach(src)
	update_attachable(harness.slot)

/obj/item/weapon/gun/pkp/Initialize(mapload, spawn_empty)
	. = ..()
	AddElement(/datum/element/corp_label/norcomm)
	if(current_mag && current_mag.current_rounds > 0)
		load_into_chamber()

/obj/item/weapon/gun/pkp/set_gun_attachment_offsets()
	attachable_offset = list("muzzle_x" = 45, "muzzle_y" = 18, "rail_x" = 16, "rail_y" = 5, "under_x" = 37, "under_y" = 15, "stock_x" = 10, "stock_y" = 13)


/obj/item/weapon/gun/pkp/set_gun_config_values()
	..()
	var/deployed = HAS_TRAIT(src, TRAIT_GUN_BIPODDED)
	var/shot_delay = deployed ? FIRE_DELAY_TIER_SMG : FIRE_DELAY_TIER_LMG
	// Cancel the folded bipod's recoil so point-blank fire doesn't shake the camera.
	recoil = deployed ? RECOIL_AMOUNT_TIER_5 : -RECOIL_AMOUNT_TIER_5
	set_fire_delay(shot_delay)
	set_burst_amount(BURST_AMOUNT_TIER_6)
	set_burst_delay(shot_delay)
	accuracy_mult = BASE_ACCURACY_MULT + HIT_ACCURACY_MULT_TIER_3
	accuracy_mult_unwielded = BASE_ACCURACY_MULT
	fa_max_scatter = SCATTER_AMOUNT_TIER_8
	scatter = SCATTER_AMOUNT_TIER_9
	burst_scatter_mult = SCATTER_AMOUNT_TIER_8
	scatter_unwielded = SCATTER_AMOUNT_TIER_10
	empty_sound = 'sound/weapons/gun_empty.ogg'

/obj/item/weapon/gun/pkp/clicked(mob/user, list/mods)
	if(!mods[ALT_CLICK] || !CAN_PICKUP(user, src))
		return ..()
	else
		if(!locate(src) in list(user.get_active_hand(), user.get_inactive_hand()))
			return TRUE
		if(user.get_active_hand() && user.get_inactive_hand())
			to_chat(user, SPAN_WARNING("You can't do that with your hands full!"))
			return TRUE
		if(!cover_open)
			playsound(src.loc, 'sound/handling/smartgun_open.ogg', 50, TRUE, 3)
			to_chat(user, SPAN_NOTICE("You open [src]'s feed cover, allowing the belt to be removed."))
			cover_open = TRUE
		else
			playsound(src.loc, 'sound/handling/smartgun_close.ogg', 50, TRUE, 3)
			to_chat(user, SPAN_NOTICE("You close [src]'s feed cover."))
			cover_open = FALSE
		update_icon()
		return TRUE

/obj/item/weapon/gun/pkp/proc/check_feed_cover(mob/user)
	if(cover_open)
		return TRUE
	if(user)
		balloon_alert(user, "alt-click to open feed cover")
	return FALSE

/obj/item/weapon/gun/pkp/MouseDrop_T(atom/dropping, mob/living/carbon/human/user)
	if(istype(dropping, /obj/item/ammo_magazine/pkp) && !check_feed_cover(user))
		return
	return ..()

/obj/item/weapon/gun/pkp/reload(mob/user, obj/item/ammo_magazine/magazine)
	if(user && !check_feed_cover(user))
		return
	return ..()

/obj/item/weapon/gun/pkp/replace_magazine(mob/user, obj/item/ammo_magazine/magazine)
	if(!check_feed_cover(user))
		return
	return ..()

/obj/item/weapon/gun/pkp/unload(mob/user, reload_override, drop_override, loc_override)
	if(!check_feed_cover(user))
		return
	return ..()

/obj/item/weapon/gun/pkp/update_icon()
	. = ..()
	if(cover_open)
		overlays += "+[base_gun_icon]_cover_open"
	else
		overlays += "+[base_gun_icon]_cover_closed"

/obj/item/weapon/gun/pkp/able_to_fire(mob/living/user)
	. = ..()
	if(.)
		if(cover_open)
			to_chat(user, SPAN_WARNING("You can't fire [src] with the feed cover open! <b>(alt-click to close)</b>"))
			return FALSE
	if(!skillcheck(user, SKILL_FIREARMS, SKILL_FIREARMS_TRAINED))
		to_chat(user, SPAN_WARNING("You don't seem to know how to use [src]..."))
		return 0
	if((flags_gun_features & GUN_SPECIALIST) && !skillcheck(user, SKILL_SPEC_WEAPONS, required_specialist_skill))
		to_chat(user, SPAN_WARNING("You need UPP specialist training to use [src]."))
		return FALSE

//PILLGUN
/obj/item/weapon/gun/pill
	name = "pill gun"
	desc = "A spring-loaded rifle designed to fit pills, designed to inject patients from a distance."
	icon = 'icons/obj/items/weapons/guns/guns_by_faction/event.dmi'
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/equipment/medical_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/equipment/medical_righthand.dmi',
	)
	icon_state = "syringegun"
	item_state = "syringegun"
	w_class = SIZE_MEDIUM
	throw_speed = SPEED_SLOW
	throw_range = 10
	force = 4

	current_mag = /obj/item/ammo_magazine/internal/pillgun

	flags_gun_features = GUN_INTERNAL_MAG

	matter = list("metal" = 2000)

/obj/item/weapon/gun/pill/attackby(obj/item/I as obj, mob/user as mob)
	if(I.loc == current_mag)
		return

	if(!istype(I, /obj/item/reagent_container/pill))
		return

	if(current_mag.current_rounds >= current_mag.max_rounds)
		to_chat(user, SPAN_WARNING("[src] is at maximum ammo capacity!"))
		return

	user.drop_inv_item_on_ground(I)
	I.forceMove(current_mag)

/obj/item/weapon/gun/pill/update_icon()
	. = ..()
	if(!current_mag || !current_mag.current_rounds)
		icon_state = base_gun_icon
	else
		icon_state = base_gun_icon + "_e"

/obj/item/weapon/gun/pill/unload(mob/user, reload_override, drop_override, loc_override)
	var/obj/item/ammo_magazine/internal/pillgun/internal_mag = current_mag

	if(!istype(internal_mag))
		return

	if(!ishuman(user))
		return

	var/mob/living/carbon/human/H = user

	var/obj/item/reagent_container/pill/pill_to_use = LAZYACCESS(internal_mag.pills, 1)

	if(!pill_to_use)
		return

	pill_to_use.forceMove(get_turf(H.loc))
	H.put_in_active_hand(pill_to_use)

/obj/item/weapon/gun/pill/Fire(atom/target, mob/living/user, params, reflex, dual_wield)
	if(!able_to_fire(user))
		return NONE

	if(!current_mag.current_rounds)
		click_empty(user)
		return NONE

	if(!istype(current_mag, /obj/item/ammo_magazine/internal/pillgun))
		return NONE

	var/obj/item/ammo_magazine/internal/pillgun/internal_mag = current_mag
	var/obj/item/reagent_container/pill/pill_to_use = LAZYACCESS(internal_mag.pills, 1)

	if(QDELETED(pill_to_use))
		click_empty(user)
		return NONE

	var/obj/projectile/pill/P = new /obj/projectile/pill(src, user, src)
	P.generate_bullet(GLOB.ammo_list[/datum/ammo/pill], 0, 0)

	pill_to_use.forceMove(P)
	P.source_pill = pill_to_use

	playsound(user.loc, 'sound/items/syringeproj.ogg', 50, 1)

	P.fire_at(target, user, src)
	return AUTOFIRE_CONTINUE

// upgraded version, currently no way of getting it
/obj/item/weapon/gun/pill/super
	name = "large pill gun"
	current_mag = /obj/item/ammo_magazine/internal/pillgun/super

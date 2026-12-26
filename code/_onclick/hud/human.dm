/datum/hud/human
	var/list/gear = list()

/datum/hud/human/New(mob/living/carbon/human/owner, datum/custom_hud/hud_type)
	..()
	ui_datum = hud_type
	if(!istype(ui_datum))
		ui_datum = GLOB.custom_huds_list[HUD_MIDNIGHT]

	gear = list(
		"i_clothing" =   list("loc" = ui_datum.ui_iclothing, "slot" = WEAR_BODY, "state" = "uniform", "toggle" = 1, "dir" = SOUTH),
		"o_clothing" =   list("loc" = ui_datum.ui_oclothing, "slot" = WEAR_JACKET, "state" = "suit",  "toggle" = 1),
		"mask" =  list("loc" = ui_datum.ui_mask,   "slot" = WEAR_FACE, "state" = "mask", "toggle" = 1),
		"gloves" =    list("loc" = ui_datum.ui_gloves, "slot" = WEAR_HANDS, "state" = "gloves", "toggle" = 1),
		"eyes" =  list("loc" = ui_datum.ui_glasses,   "slot" = WEAR_EYES, "state" = "glasses","toggle" = 1),
		"wear_l_ear" =   list("loc" = ui_datum.ui_wear_l_ear,  "slot" = WEAR_L_EAR, "state" = "ear_left",   "toggle" = 1),
		"wear_r_ear" =   list("loc" = ui_datum.ui_wear_r_ear,  "slot" = WEAR_R_EAR, "state" = "ear_right",   "toggle" = 1),
		"head" =  list("loc" = ui_datum.ui_head,   "slot" = WEAR_HEAD, "state" = "hair",   "toggle" = 1),
		"shoes" = list("loc" = ui_datum.ui_shoes,  "slot" = WEAR_FEET, "state" = "shoes",  "toggle" = 1),
		"suit storage" = list("loc" = ui_datum.ui_s_store,   "slot" = WEAR_J_STORE, "state" = "suit_storage"),
		"back" =  list("loc" = ui_datum.ui_back,   "slot" = WEAR_BACK, "state" = "back"),
		"id" =    list("loc" = ui_datum.ui_idcard, "slot" = WEAR_ID, "state" = "id"),
		"storage1" =  list("loc" = ui_datum.ui_storage1,  "slot" = WEAR_L_STORE, "state" = "pocket"),
		"storage2" =  list("loc" = ui_datum.ui_storage2,  "slot" = WEAR_R_STORE, "state" = "pocket"),
		"belt" =  list("loc" = ui_datum.ui_belt,   "slot" = WEAR_WAIST, "state" = "belt"),
		)
	if(iszombie(owner))
		gear = list()

	for(var/slot in gear)
		equip_slots |= gear[slot]["slot"]

	equip_slots |= WEAR_L_HAND
	equip_slots |= WEAR_R_HAND
	equip_slots |= WEAR_HANDCUFFS

	if(WEAR_BACK in equip_slots)
		equip_slots |= WEAR_IN_BACK
		equip_slots |= WEAR_IN_SCABBARD

	equip_slots |= WEAR_LEGCUFFS

	if(WEAR_WAIST in equip_slots)
		equip_slots |= WEAR_IN_BELT

	if(WEAR_J_STORE in equip_slots)
		equip_slots |= WEAR_IN_J_STORE

	if(WEAR_L_STORE in equip_slots)
		equip_slots |= WEAR_IN_L_STORE

	if(WEAR_R_STORE in equip_slots)
		equip_slots |= WEAR_IN_R_STORE

	if(WEAR_BODY in equip_slots)
		equip_slots |= WEAR_ACCESSORY
		equip_slots |= WEAR_IN_ACCESSORY

	if(WEAR_JACKET in equip_slots)
		equip_slots |= WEAR_IN_JACKET

	if(WEAR_HEAD in equip_slots)
		equip_slots |= WEAR_IN_HELMET

	if(WEAR_FEET in equip_slots)
		equip_slots |= WEAR_IN_SHOES

	// Draw the various inventory equipment slots.
	draw_inventory_slots(gear, ui_datum)

	// Draw the attack intent dialogue.
	draw_act_intent(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
	draw_mov_intent(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
	draw_resist(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
	if(!iszombie(owner))
		draw_drop(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
		draw_throw(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
	draw_pull(ui_datum, ui_icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
	draw_rest(ui_datum)
	draw_right_hand(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_hands.dmi')
	draw_left_hand(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_hands.dmi')
	draw_swaphand("swap", "hud:3:-4,8:17", ui_datum, 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi')
	draw_main_window_quickbar(ui_datum)

	//warnings
	draw_oxygen(ui_datum)
	draw_healths(ui_datum, 'icons/mob/hud/cm_hud/cm_hud_zone_sel_marine_damage.dmi')
	draw_bodytemp(ui_datum)

	draw_status_effects(ui_datum)

	if(!iszombie(owner))
		draw_nutrition(ui_datum)
		draw_surgery_mode(ui_datum)
	draw_zone_sel(ui_datum, ui_icon = 'icons/mob/hud/cm_hud/cm_hud_zone_sel_marine.dmi', ui_loc = "hud:2:51,10:38")
	draw_gun_related(ui_datum)
	draw_minimap_button(ui_datum)
	draw_backhud(ui_datum)
	draw_screen_border(ui_datum)
	draw_ammo_counter(ui_datum)
	draw_pulseline(ui_datum)
	draw_locator_spot(owner, ui_datum)

/datum/hud/human/persistent_inventory_update(mob/viewer)
	if(!mymob)
		return

	. = ..()

	var/mob/living/carbon/human/H = mymob
	var/mob/screenmob = viewer || H

	if(!screenmob?.client)
		return

	if(H.hud_used)
		if(H.hud_used.hud_shown)
			if(H.s_store)
				H.s_store.screen_loc = ui_datum.ui_s_store
				screenmob.client.add_to_screen(H.s_store)

			if(H.wear_id)
				H.wear_id.screen_loc = ui_datum.ui_idcard
				screenmob.client.add_to_screen(H.wear_id)

			if(H.belt)
				H.belt.screen_loc = ui_datum.ui_belt
				screenmob.client.add_to_screen(H.belt)

			var/atom/movable/screen/inventory/mirror/mirror_box = mirror_inventory_by_slot[WEAR_WAIST]
			mirror_box?.sync_item(H.belt)

			if(H.back)
				H.back.screen_loc = ui_datum.ui_back
				screenmob.client.add_to_screen(H.back)

			if(H.l_store)
				H.l_store.screen_loc = ui_datum.ui_storage1
				screenmob.client.add_to_screen(H.l_store)

			mirror_box = mirror_inventory_by_slot[WEAR_L_STORE]
			mirror_box?.sync_item(H.l_store)

			if(H.r_store)
				H.r_store.screen_loc = ui_datum.ui_storage2
				screenmob.client.add_to_screen(H.r_store)

			mirror_box = mirror_inventory_by_slot[WEAR_R_STORE]
			mirror_box?.sync_item(H.r_store)

			if(H.glasses)
				H.glasses.screen_loc = ui_datum.ui_glasses
				screenmob.client.add_to_screen(H.glasses)

			if(H.w_uniform)
				H.w_uniform.screen_loc = ui_datum.ui_iclothing
				screenmob.client.add_to_screen(H.w_uniform)

			if(H.shoes)
				H.shoes.screen_loc = ui_datum.ui_shoes
				screenmob.client.add_to_screen(H.shoes)

			if(H.wear_l_ear)
				H.wear_l_ear.screen_loc = ui_datum.ui_wear_l_ear
				screenmob.client.add_to_screen(H.wear_l_ear)

			if(H.wear_r_ear)
				H.wear_r_ear.screen_loc = ui_datum.ui_wear_r_ear
				screenmob.client.add_to_screen(H.wear_r_ear)

			if(H.gloves)
				H.gloves.screen_loc = ui_datum.ui_gloves
				screenmob.client.add_to_screen(H.gloves)

			if(H.wear_suit)
				H.wear_suit.screen_loc = ui_datum.ui_oclothing
				screenmob.client.add_to_screen(H.wear_suit)

			if(H.head)
				H.head.screen_loc = ui_datum.ui_head
				screenmob.client.add_to_screen(H.head)

			if(H.wear_mask)
				H.wear_mask.screen_loc = ui_datum.ui_mask
				screenmob.client.add_to_screen(H.wear_mask)
		else
			if(H.s_store)
				screenmob.client.remove_from_screen(H.s_store)

			if(H.wear_id)
				screenmob.client.remove_from_screen(H.wear_id)

			if(H.belt)
				screenmob.client.remove_from_screen(H.belt)

			var/atom/movable/screen/inventory/mirror/mirror_box = mirror_inventory_by_slot[WEAR_WAIST]
			mirror_box?.sync_item(null)

			if(H.back)
				screenmob.client.remove_from_screen(H.back)

			if(H.l_store)
				screenmob.client.remove_from_screen(H.l_store)

			mirror_box = mirror_inventory_by_slot[WEAR_L_STORE]
			mirror_box?.sync_item(null)

			if(H.r_store)
				screenmob.client.remove_from_screen(H.r_store)

			mirror_box = mirror_inventory_by_slot[WEAR_R_STORE]
			mirror_box?.sync_item(null)

			if(H.head)
				screenmob.client.remove_from_screen(H.head)

			if(H.gloves)
				screenmob.client.remove_from_screen(H.gloves)

			if(H.wear_suit)
				screenmob.client.remove_from_screen(H.wear_suit)

			if(H.w_uniform)
				screenmob.client.remove_from_screen(H.w_uniform)

			if(H.wear_l_ear)
				screenmob.client.remove_from_screen(H.wear_l_ear)

			if(H.wear_r_ear)
				screenmob.client.remove_from_screen(H.wear_r_ear)

			if(H.wear_mask)
				screenmob.client.remove_from_screen(H.wear_mask)

			if(H.glasses)
				screenmob.client.remove_from_screen(H.glasses)

			if(H.shoes)
				screenmob.client.remove_from_screen(H.shoes)

	if(hud_version != HUD_STYLE_NOHUD)
		if(H.r_hand)
			H.r_hand.screen_loc = (r_hand_hud_object?.icon_state == "hand_double") ? ui_datum.ui_item_middle : ui_datum.hud_slot_offset(H.r_hand, ui_datum.ui_item_rhand)
			screenmob.client.add_to_screen(H.r_hand)
		r_hand_hud_mirror?.sync_item(H.r_hand)
		if(!H.r_hand && r_hand_hud_mirror && !length(r_hand_hud_mirror.overlays))
			r_hand_hud_mirror.overlays += "hand_r"

		if(H.l_hand)
			H.l_hand.screen_loc = (l_hand_hud_object?.icon_state == "hand_double") ? ui_datum.ui_item_middle : ui_datum.hud_slot_offset(H.l_hand, ui_datum.ui_item_lhand)
			screenmob.client.add_to_screen(H.l_hand)
		l_hand_hud_mirror?.sync_item(H.l_hand)
		if(!H.l_hand && l_hand_hud_mirror && !length(l_hand_hud_mirror.overlays))
			l_hand_hud_mirror.overlays += "hand_l"

	else
		if(H.r_hand)
			H.r_hand.screen_loc = null
		r_hand_hud_mirror?.sync_item(null)

		if(H.l_hand)
			H.l_hand.screen_loc = null
		l_hand_hud_mirror?.sync_item(null)

	if(screenmob == mymob)
		for(var/M in mymob.observers)
			persistent_inventory_update(M)

/datum/hud/human/proc/draw_inventory_slots(gear, datum/custom_hud/ui_datum, ui_icon)
	for(var/gear_slot in gear)
		var/atom/movable/screen/inventory/inv_box = new /atom/movable/screen/inventory()
		if(ui_icon)
			inv_box.icon = ui_icon
		else
			inv_box.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi'
		inv_box.layer = HUD_LAYER
		inv_box.hud = src

		var/list/slot_data =  gear[gear_slot]
		inv_box.name = gear_slot
		inv_box.screen_loc =  slot_data["loc"]
		inv_box.slot_id =  slot_data["slot"]
		inv_box.icon_state =  slot_data["state"]
		inv_box.icon_full = "template"
		inv_box.update_icon()

		if(slot_data["dir"])
			inv_box.setDir(slot_data["dir"])

		if(slot_data["toggle"])
			toggleable_inventory += inv_box
		else
			static_inventory += inv_box
		if(inv_box.slot_id)
			inventory_by_slot[inv_box.slot_id] = inv_box

// tldr a quickbar mirror of the equipment window
/datum/hud/human/proc/draw_main_window_quickbar(datum/custom_hud/ui_datum, include_gear = TRUE)
	var/list/enabled_slots = mymob?.client?.prefs?.quickbar_slots
	if(isnull(enabled_slots))
		enabled_slots = GLOB.quickbar_slot_options

	if(include_gear)
		var/list/mirror_gear = list()
		if("Belt" in enabled_slots)
			mirror_gear["belt"] = list("loc" = ui_datum.ui_main_belt, "slot" = WEAR_WAIST, "state" = "belt")
		if("Pouches" in enabled_slots)
			mirror_gear["storage1"] = list("loc" = ui_datum.ui_main_left_pouch, "slot" = WEAR_L_STORE, "state" = "pocket")
			mirror_gear["storage2"] = list("loc" = ui_datum.ui_main_right_pouch, "slot" = WEAR_R_STORE, "state" = "pocket")

		for(var/gear_slot in mirror_gear)
			var/list/slot_data = mirror_gear[gear_slot]
			var/atom/movable/screen/inventory/mirror/inv_box = new()
			inv_box.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi'
			inv_box.layer = HUD_LAYER
			inv_box.hud = src
			inv_box.name = gear_slot
			inv_box.screen_loc = slot_data["loc"]
			inv_box.slot_id = slot_data["slot"]
			inv_box.icon_state = slot_data["state"]
			inv_box.icon_full = "template"
			inv_box.update_icon()
			static_inventory += inv_box
			mirror_inventory_by_slot[inv_box.slot_id] = inv_box

	if("Hands" in enabled_slots)
		var/atom/movable/screen/inventory/mirror/r_mirror = new()

		r_mirror.name = WEAR_R_HAND
		r_mirror.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_hands.dmi'
		r_mirror.setDir(WEST)
		r_mirror.screen_loc = ui_datum.ui_main_rhand
		r_mirror.icon_state = (mymob && !mymob.hand) ? "hand_active" : "hand_inactive"
		r_mirror.layer = HUD_LAYER
		r_mirror.slot_id = WEAR_R_HAND
		r_mirror.hud = src
		// necessary stupid fucking item offset otherwise its gonna be off centre with the UI - nihi
		r_mirror.item_offset_x = 5
		r_mirror.item_offset_y = 4
		r_hand_hud_mirror = r_mirror
		static_inventory += r_mirror

		var/atom/movable/screen/inventory/mirror/l_mirror = new()

		l_mirror.name = WEAR_L_HAND
		l_mirror.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_hands.dmi'
		l_mirror.setDir(EAST)
		l_mirror.screen_loc = ui_datum.ui_main_lhand
		l_mirror.icon_state = (mymob && mymob.hand) ? "hand_active" : "hand_inactive"
		l_mirror.layer = HUD_LAYER
		l_mirror.slot_id = WEAR_L_HAND
		l_mirror.hud = src
		// ditto
		l_mirror.item_offset_x = 4
		l_mirror.item_offset_y = 4
		l_hand_hud_mirror = l_mirror
		static_inventory += l_mirror

/datum/hud/human/proc/refresh_main_window_quickbar()
	var/client/owner_client = mymob?.client
	if(!ui_datum)
		return

	for(var/slot_id in mirror_inventory_by_slot)
		var/atom/movable/screen/inventory/mirror/mirror_box = mirror_inventory_by_slot[slot_id]
		if(owner_client)
			owner_client.remove_from_screen(mirror_box)
		static_inventory -= mirror_box
		qdel(mirror_box)
	mirror_inventory_by_slot.Cut()

	if(r_hand_hud_mirror)
		if(owner_client)
			owner_client.remove_from_screen(r_hand_hud_mirror)
		static_inventory -= r_hand_hud_mirror
		QDEL_NULL(r_hand_hud_mirror)

	if(l_hand_hud_mirror)
		if(owner_client)
			owner_client.remove_from_screen(l_hand_hud_mirror)
		static_inventory -= l_hand_hud_mirror
		QDEL_NULL(l_hand_hud_mirror)

	draw_main_window_quickbar(ui_datum)

	if(r_hand_hud_mirror && r_hand_hud_object?.icon_state == "hand_double")
		r_hand_hud_mirror.icon_state = "hand_double"
		r_hand_hud_mirror.layer = HUD_UPPER_LAYER

	if(l_hand_hud_mirror && l_hand_hud_object?.icon_state == "hand_double")
		l_hand_hud_mirror.icon_state = "hand_double"
		l_hand_hud_mirror.screen_loc = ui_datum.ui_main_rhand
		l_hand_hud_mirror.layer = HUD_UPPER_LAYER

	if(owner_client && hud_version != HUD_STYLE_NOHUD)
		for(var/slot_id in mirror_inventory_by_slot)
			owner_client.add_to_screen(mirror_inventory_by_slot[slot_id])
		if(r_hand_hud_mirror)
			owner_client.add_to_screen(r_hand_hud_mirror)
		if(l_hand_hud_mirror)
			owner_client.add_to_screen(l_hand_hud_mirror)

	persistent_inventory_update(mymob)
	if(ishuman(mymob))
		var/mob/living/carbon/human/player_inv = mymob
		player_inv.update_inv_r_hand()
		player_inv.update_inv_l_hand()

/datum/hud/human/proc/draw_oxygen(datum/custom_hud/ui_datum)
	oxygen_icon = new /atom/movable/screen/oxygen()
	oxygen_icon.icon = ui_datum.ui_style_icon
	oxygen_icon.screen_loc = ui_datum.UI_OXYGEN_LOC
	infodisplay += oxygen_icon

/datum/hud/human/proc/draw_bodytemp(datum/custom_hud/ui_datum)
	bodytemp_icon = new /atom/movable/screen/bodytemp()
	bodytemp_icon.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi'
	bodytemp_icon.screen_loc = ui_datum.UI_TEMP_LOC
	infodisplay += bodytemp_icon

/datum/hud/human/proc/draw_nutrition(datum/custom_hud/ui_datum)
	nutrition_icon = new /atom/movable/screen()
	nutrition_icon.icon = ui_datum.ui_style_icon
	nutrition_icon.icon_state = "nutrition0"
	nutrition_icon.name = "nutrition"
	nutrition_icon.screen_loc = ui_datum.UI_NUTRITION_LOC
	infodisplay += nutrition_icon

/datum/hud/human/proc/draw_pulseline(datum/custom_hud/ui_datum)
	pulse_line = new /atom/movable/screen()
	pulse_line.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_pulse.dmi'
	pulse_line.icon_state = "pulse_good"
	pulse_line.screen_loc = ui_datum.UI_PULSE_LINE_LOC
	pulse_line.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	static_inventory += pulse_line

/datum/hud/human/proc/draw_locator_spot(mob/living/carbon/human/owner, datum/custom_hud/ui_datum)
	locate_leader = new /atom/movable/screen/squad_leader_locator()
	locate_leader.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi'
	locate_leader.screen_loc = ui_datum.UI_SL_LOCATOR_LOC
	infodisplay += locate_leader

/datum/hud/human/proc/draw_ammo_counter(datum/custom_hud/ui_datum)
	gun_ammo_counter = new /atom/movable/screen/gun_ammo_counter()
	gun_ammo_counter.icon = 'icons/mob/hud/cm_hud/cm_hud_ammo_counter.dmi'
	gun_ammo_counter.screen_loc = ui_datum.ui_ammo_counter
	infodisplay += gun_ammo_counter

/datum/hud/human/proc/draw_surgery_mode(datum/custom_hud/ui_datum)
	surgery_mode = new /atom/movable/screen/surgery_mode()
	surgery_mode.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi'
	surgery_mode.screen_loc = ui_datum.ui_surgery_mode
	infodisplay += surgery_mode

/datum/hud/human/proc/draw_minimap_button(datum/custom_hud/ui_datum)
	minimap_button = new /atom/movable/screen/minimap_button()
	minimap_button.icon = 'icons/mob/hud/cm_hud/cm_hud_marine_buttons.dmi'
	minimap_button.screen_loc = ui_datum.ui_minimap_button
	infodisplay += minimap_button

/datum/hud/human/proc/draw_gun_related(datum/custom_hud/ui_datum)
	use_attachment = new /atom/movable/screen/gun/attachment()
	use_attachment.screen_loc = ui_datum.ui_gun_attachment
	static_inventory += use_attachment

	eject_mag = new /atom/movable/screen/gun/eject_magazine()
	eject_mag.screen_loc = ui_datum.ui_gun_eject
	static_inventory += eject_mag

	toggle_burst = new /atom/movable/screen/gun/toggle_firemode()
	toggle_burst.screen_loc = ui_datum.ui_gun_burst
	static_inventory += toggle_burst

	unique_action = new /atom/movable/screen/gun/unique_action()
	unique_action.screen_loc = ui_datum.ui_gun_unique
	static_inventory += unique_action

/datum/hud/human/proc/draw_status_effects(datum/custom_hud/ui_datum)
	slowed_icon = new /atom/movable/screen()
	slowed_icon.icon = ui_datum.ui_style_icon
	slowed_icon.icon_state = "status_0"
	infodisplay += slowed_icon

	fracture_icon = new /atom/movable/screen()
	fracture_icon.icon = ui_datum.ui_style_icon
	fracture_icon.icon_state = "status_0"
	infodisplay += fracture_icon

	bleeding_icon = new /atom/movable/screen()
	bleeding_icon.icon = ui_datum.ui_style_icon
	bleeding_icon.icon_state = "status_0"
	infodisplay += bleeding_icon

	shrapnel_icon = new /atom/movable/screen()
	shrapnel_icon.icon = ui_datum.ui_style_icon
	shrapnel_icon.icon_state = "status_0"
	infodisplay += shrapnel_icon

	tethering_icon = new /atom/movable/screen()
	tethering_icon.icon = ui_datum.ui_style_icon
	tethering_icon.icon_state = "status_0"
	infodisplay += tethering_icon

	tethered_icon = new /atom/movable/screen()
	tethered_icon.icon = ui_datum.ui_style_icon
	tethered_icon.icon_state = "status_0"
	infodisplay += tethered_icon

	transfusion_icon = new /atom/movable/screen()
	transfusion_icon.icon = ui_datum.ui_style_icon
	transfusion_icon.icon_state = "status_0"
	infodisplay += transfusion_icon

/datum/hud/human/draw_backhud(datum/custom_hud/ui_datum)
	. = ..()
	backhud = new /atom/movable/screen/backhud/marine()
	// backhud.icon = 'icons/mob/hud/cm_hud/cmhud_marine_background.dmi'
	backhud.screen_loc = ui_datum.ui_backhud
	infodisplay += backhud

/mob/living/carbon/human/create_hud()
	if(client && client.prefs && !hud_used)
		var/ui_datum = GLOB.custom_huds_list[client.prefs.UI_style]
		hud_used = new /datum/hud/human(src, ui_datum)
	else
		hud_used = new /datum/hud/human(src)

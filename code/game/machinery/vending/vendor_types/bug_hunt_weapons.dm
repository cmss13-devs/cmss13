/obj/structure/machinery/cm_vending/sorted/cargo_guns/bug_hunt
	desc = "A public requisitions rack dispensing weapons and field equipment for the reconnaissance platoon."
	req_access = list()
	vend_y_offset = -1

/obj/structure/machinery/cm_vending/sorted/cargo_guns/bug_hunt/populate_product_list(scale)
	..()
	for(var/list/product as anything in listed_products)
		switch(product[3])
			if(/obj/item/device/motiondetector)
				product[2] += 8
			if(/obj/item/weapon/gun/rifle/m41a)
				product[2] += 6
			if(/obj/item/weapon/gun/pistol/mod88)
				if(upp_platoon_catalog)
					listed_products -= list(product)
			if(/obj/item/explosive/plastic, /obj/item/explosive/plastic/breaching_charge)
				product[2] += /obj/item/storage/box/nade_box::storage_slots
			if(/obj/item/storage/box/guncase/flamer)
				if(upp_platoon_catalog)
					product[2] += 4
			if(/obj/item/clothing/suit/storage/webbing)
				if(upp_platoon_catalog)
					listed_products.Insert(listed_products.Find(product) + 1, list(list("Black External Webbing", 5, /obj/item/clothing/suit/storage/webbing/black, VENDOR_ITEM_REGULAR)))
			if(null)
				if(upp_platoon_catalog && product[1] == "MISCELLANEOUS")
					listed_products.Insert(listed_products.Find(product) + 1, list(list("SDS-R3 Sentry Gun", 2, /obj/item/defenses/handheld/sentry/upp, VENDOR_ITEM_REGULAR)))

	if(upp_platoon_catalog)
		return

	listed_products += list(
		list("RECON EQUIPMENT", -1, null, null),
		list("M240A1 Incinerator Unit", 4, /obj/item/weapon/gun/flamer/m240, VENDOR_ITEM_REGULAR),
		list("UA 571-C Sentry Gun", 2, /obj/item/defenses/handheld/sentry, VENDOR_ITEM_REGULAR),
		list("DV9 Smartgun Battery", 1, /obj/item/smartgun_battery, VENDOR_ITEM_REGULAR),
		list("Advanced PDT/L Battle Buddy Kit", 1, /obj/item/storage/box/pdt_kit/advanced, VENDOR_ITEM_REGULAR),
		list("Green Facepaint", 1, /obj/item/facepaint/green, VENDOR_ITEM_REGULAR),
		list("Black Facepaint", 1, /obj/item/facepaint/black, VENDOR_ITEM_REGULAR),
		list("Brown Facepaint", 1, /obj/item/facepaint/brown, VENDOR_ITEM_REGULAR),
		list("Sunscreen", 1, /obj/item/facepaint/sunscreen_stick, VENDOR_ITEM_REGULAR),
	)

/obj/structure/machinery/cm_vending/sorted/cargo_ammo/bug_hunt
	desc = "A public requisitions rack dispensing ammunition for the reconnaissance platoon."
	req_access = list()
	vend_y_offset = -1
	var/list/sapper_products

/obj/structure/machinery/cm_vending/sorted/cargo_ammo/bug_hunt/populate_product_list_and_boxes(scale)
	..()
	if(!upp_platoon_catalog)
		return
	sapper_products = listed_products.Copy()
	for(var/list/product as anything in listed_products)
		if(product[3] == /obj/item/ammo_magazine/rocket/upp/at || product[3] == /obj/item/ammo_magazine/rocket/upp/wp)
			sapper_products -= list(product)

/obj/structure/machinery/cm_vending/sorted/cargo_ammo/bug_hunt/get_listed_products(mob/user)
	if(sapper_products && user?.job == JOB_SQUAD_ENGI)
		return sapper_products
	return ..()

/obj/structure/machinery/cm_vending/sorted/cargo_ammo/bug_hunt/populate_product_list(scale)
	..()
	// The vendor builds boxes from loose stock and dispenses the rifles and incinerators empty.
	var/obj/item/ammo_box/magazine/rifle_box = upp_platoon_catalog ? /obj/item/ammo_box/magazine/type71 : /obj/item/ammo_box/magazine
	var/obj/item/ammo_box/magazine/mk1_box = upp_platoon_catalog ? /obj/item/ammo_box/magazine/type71 : /obj/item/ammo_box/magazine/mk1
	var/datum/item_box_pairing/shell_box = GLOB.item_to_box_mapping.get_box_to_item_mapping(upp_platoon_catalog ? /obj/item/ammo_box/magazine/shotgun/upp : /obj/item/ammo_box/magazine/shotgun)
	var/list/bgel_tank = list("M240 Incinerator Tank (B-Gel)", /obj/item/ammo_box/magazine/flamer/bgel::num_of_magazines, /obj/item/ammo_magazine/flamer_tank/gellied, VENDOR_ITEM_REGULAR)
	for(var/list/product as anything in listed_products)
		switch(product[3])
			if(/obj/item/ammo_magazine/rifle)
				product[2] += 4 * initial(rifle_box.num_of_magazines) + 6
			if(/obj/item/ammo_magazine/rifle/ap)
				product[2] += 2 * initial(rifle_box.num_of_magazines)
			if(/obj/item/ammo_magazine/rifle/m41aMK1)
				product[2] += 3 * initial(mk1_box.num_of_magazines)
			if(/obj/item/ammo_magazine/pistol)
				product[2] += /obj/item/ammo_box/magazine/m4a3::num_of_magazines
			if(/obj/item/ammo_magazine/shotgun/buckshot, /obj/item/ammo_magazine/shotgun/slugs)
				product[2] += shell_box.items_in_box
			if(/obj/item/ammo_magazine/flamer_tank)
				product[2] += /obj/item/ammo_box/magazine/flamer::num_of_magazines + 4
				if(upp_platoon_catalog)
					listed_products.Insert(listed_products.Find(product) + 1, list(bgel_tank))

	if(upp_platoon_catalog)
		listed_products += list(list(/obj/item/ammo_box/magazine/flamer/bgel/upp::name, 0, /obj/item/ammo_box/magazine/flamer/bgel/upp, VENDOR_ITEM_REGULAR))
	else
		listed_products += list(list("RECON AMMUNITION", -1, null, null), bgel_tank)
	listed_products += list(list("Smartgun Ammunition Box (10x28mm)", 2, /obj/item/ammo_box/rounds/smartgun, VENDOR_ITEM_REGULAR))

/obj/structure/machinery/cm_vending/sorted/cargo_guns/squad_prep/bug_hunt
	name = "\improper ColMarTech Recon Weapons Rack"
	desc = "An automated rack of firearms and ammunition for Force Reconnaissance operations."

/obj/structure/machinery/cm_vending/sorted/cargo_guns/squad_prep/bug_hunt/populate_product_list(scale)
	listed_products = list(
		list("PRIMARY FIREARMS", -1, null, null),
		list("M41A MK1 Pulse Rifle", floor(scale * 15), /obj/item/weapon/gun/rifle/m41aMK1/forecon, VENDOR_ITEM_RECOMMENDED),
		list("M39 Submachine Gun", floor(scale * 10), /obj/item/weapon/gun/smg/m39, VENDOR_ITEM_REGULAR),
		list("M4RA Battle Rifle", floor(scale * 5), /obj/item/weapon/gun/rifle/m4ra, VENDOR_ITEM_REGULAR),
		list("M37A2 Pump Shotgun", floor(scale * 10), /obj/item/weapon/gun/shotgun/pump/m37a, VENDOR_ITEM_REGULAR),

		list("PRIMARY AMMUNITION", -1, null, null),
		list("M41A MK1 Magazine (10x24mm)", 2 * floor(scale * 15), /obj/item/ammo_magazine/rifle/m41aMK1, VENDOR_ITEM_RECOMMENDED),
		list("M41A MK1 AP Magazine (10x24mm)", 3, /obj/item/ammo_magazine/rifle/m41aMK1/ap, VENDOR_ITEM_REGULAR),
		list("M39 HV Magazine (10x20mm)", 2 * floor(scale * 15), /obj/item/ammo_magazine/smg/m39, VENDOR_ITEM_REGULAR),
		list("M39 AP Magazine (10x20mm)", 3, /obj/item/ammo_magazine/smg/m39/ap, VENDOR_ITEM_REGULAR),
		list("M39 Extended Magazine (10x20mm)", 2 * floor(scale * 10), /obj/item/ammo_magazine/smg/m39/extended, VENDOR_ITEM_REGULAR),
		list("M4RA Magazine (10x24mm)", 2 * floor(scale * 15), /obj/item/ammo_magazine/rifle/m4ra, VENDOR_ITEM_REGULAR),
		list("M4RA AP Magazine (10x24mm)", 3, /obj/item/ammo_magazine/rifle/m4ra/ap, VENDOR_ITEM_REGULAR),
		list("M4RA Extended Magazine (10x24mm)", 2 * floor(scale * 10), /obj/item/ammo_magazine/rifle/m4ra/extended, VENDOR_ITEM_REGULAR),
		list("Box of Buckshot Shells (12g)", 2 * floor(scale * 5), /obj/item/ammo_magazine/shotgun/buckshot, VENDOR_ITEM_REGULAR),
		list("Box of Shotgun Slugs (12g)", 2 * floor(scale * 5), /obj/item/ammo_magazine/shotgun/slugs, VENDOR_ITEM_REGULAR),
		list("Box of Flechette Shells (12g)", 2 * floor(scale * 3), /obj/item/ammo_magazine/shotgun/flechette, VENDOR_ITEM_REGULAR),

		list("SIDEARMS", -1, null, null),
		list("M48A4 Service Pistol", floor(scale * 10), /obj/item/weapon/gun/pistol/m1911/socom, VENDOR_ITEM_RECOMMENDED),
		list("M4A3 Service Pistol", floor(scale * 10), /obj/item/weapon/gun/pistol/m4a3, VENDOR_ITEM_REGULAR),
		list("M44 Combat Revolver", floor(scale * 10), /obj/item/weapon/gun/revolver/m44, VENDOR_ITEM_REGULAR),
		list("M82F Flare Gun", floor(scale * 5), /obj/item/weapon/gun/flare, VENDOR_ITEM_REGULAR),

		list("SIDEARM AMMUNITION", -1, null, null),
		list("M48A4 Magazine (.45 ACP)", 2 * floor(scale * 10), /obj/item/ammo_magazine/pistol/m1911, VENDOR_ITEM_RECOMMENDED),
		list("M4A3 Magazine (9mm)", 2 * floor(scale * 10), /obj/item/ammo_magazine/pistol, VENDOR_ITEM_REGULAR),
		list("M4A3 AP Magazine (9mm)", 2, /obj/item/ammo_magazine/pistol/ap, VENDOR_ITEM_REGULAR),
		list("M4A3 HP Magazine (9mm)", 2 * floor(scale * 2), /obj/item/ammo_magazine/pistol/hp, VENDOR_ITEM_REGULAR),
		list("M44 Speedloader (.44)", 2 * floor(scale * 10), /obj/item/ammo_magazine/revolver, VENDOR_ITEM_REGULAR),
		list("M44 Heavy Speedloader (.44)", 20, /obj/item/ammo_magazine/revolver/heavy, VENDOR_ITEM_REGULAR),
		list("M44 Marksman Speedloader (.44)", 12, /obj/item/ammo_magazine/revolver/marksman, VENDOR_ITEM_REGULAR),

		list("ATTACHMENTS", -1, null, null),
		list("M39 Folding Stock", floor(scale * 5), /obj/item/attachable/stock/smg/collapsible, VENDOR_ITEM_REGULAR),
		list("M41A Folding Stock", floor(scale * 5), /obj/item/attachable/stock/rifle/collapsible, VENDOR_ITEM_REGULAR),
		list("Rail Flashlight", floor(scale * 10), /obj/item/attachable/flashlight, VENDOR_ITEM_RECOMMENDED),
		list("Underbarrel Flashlight Grip", floor(scale * 5), /obj/item/attachable/flashlight/grip, VENDOR_ITEM_RECOMMENDED),
		list("M41A MK1 Grenade Launcher (FORECON)", floor(scale * 10), /obj/item/attachable/attached_gun/grenade/mk1/recon, VENDOR_ITEM_REGULAR),
		list("Underbarrel Flare Launcher", floor(scale * 10), /obj/item/attachable/attached_gun/flare_launcher, VENDOR_ITEM_REGULAR),

		list("UTILITIES", -1, null, null),
		list("M5 Bayonet", floor(scale * 10), /obj/item/attachable/bayonet, VENDOR_ITEM_REGULAR),
		list("M94 Marking Flare Pack", floor(scale * 5), /obj/item/storage/box/m94, VENDOR_ITEM_RECOMMENDED),
		list("M89-S Signal Flare Pack", floor(scale * 1), /obj/item/storage/box/m94/signal, VENDOR_ITEM_REGULAR),
	)

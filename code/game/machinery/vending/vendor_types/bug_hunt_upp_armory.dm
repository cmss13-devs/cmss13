GLOBAL_LIST_INIT(bug_hunt_upp_retired_stock, list(
	/obj/item/storage/backpack/marine/satchel/chestrig,
	/obj/item/storage/backpack/marine/tech,
	/obj/item/storage/backpack/marine/satchel/tech,
	/obj/item/storage/backpack/marine/engineerpack/welder_chestrig,
	/obj/item/storage/backpack/marine/engineerpack/satchel,
	/obj/item/storage/backpack/marine/medic,
	/obj/item/storage/belt/grenade,
	/obj/item/explosive/grenade/metal_foam,
	/obj/item/explosive/grenade/sebb,
	/obj/item/storage/box/packet/foam,
	/obj/item/storage/box/packet/sebb,
	/obj/item/storage/box/kit/m41aMK1_kit/forecon,
	/obj/item/storage/box/kit/dual_vp78,
	/obj/item/storage/box/guncase/vp78,
	/obj/item/ammo_magazine/pistol/vp78,
	/obj/item/ammo_magazine/pistol/ap,
	/obj/item/ammo_magazine/pistol/hp,
	/obj/item/storage/box/guncase/m10_custom_kit,
	/obj/item/ammo_magazine/pistol/m10/extended,
	/obj/item/storage/box/guncase/smartpistol,
	/obj/item/ammo_magazine/pistol/smart,
	/obj/item/ammo_box/magazine/su6,
	/obj/item/storage/box/guncase/xm88,
	/obj/item/ammo_magazine/lever_action/xm88,
	/obj/item/ammo_box/magazine/lever_action/xm88,
	/obj/item/storage/box/guncase/m56d,
	/obj/item/ammo_magazine/m56d,
	/obj/item/ammo_box/magazine/m56d,
	/obj/item/ammo_magazine/rocket/brute,
	/obj/item/ammo_magazine/smg/m39/ap,
	/obj/item/ammo_magazine/smg/m39/extended,
	/obj/item/ammo_magazine/rifle/m4ra/extended,
	/obj/item/ammo_box/magazine/m4ra/ap,
	/obj/item/ammo_box/magazine/m4ra/ext,
))

GLOBAL_LIST_INIT(bug_hunt_upp_shared_items, list(
	/obj/item/storage/box/guncase/m2c = /obj/item/storage/box/guncase/t37,
	/obj/item/storage/box/guncase/m85a1 = /obj/item/storage/box/guncase/og74,
	/obj/item/ammo_magazine/rifle/ap = /obj/item/ammo_magazine/rifle/type71/ap,
	/obj/item/storage/belt/gun/m4a3 = /obj/item/storage/belt/gun/type47,
	/obj/item/storage/belt/gun/m44 = /obj/item/storage/belt/gun/type47,
	/obj/item/clothing/mask/gas = /obj/item/clothing/mask/gas/upp_pfb,
	/obj/item/device/motiondetector = /obj/item/device/motiondetector/upp,
	/obj/item/storage/box/guncase/flamer = /obj/item/storage/box/guncase/flamer/upp,
	/obj/item/ammo_magazine/flamer_tank = /obj/item/ammo_magazine/flamer_tank/upp,
	/obj/item/ammo_magazine/flamer_tank/gellied = /obj/item/ammo_magazine/flamer_tank/gellied/upp,
	/obj/item/explosive/grenade/high_explosive = /obj/item/explosive/grenade/high_explosive/upp,
	/obj/item/explosive/grenade/high_explosive/m15 = /obj/item/explosive/grenade/high_explosive/upp,
	/obj/item/explosive/grenade/incendiary = /obj/item/explosive/grenade/phosphorus/upp,
	/obj/item/explosive/grenade/phosphorus = /obj/item/explosive/grenade/phosphorus/upp,
	/obj/item/explosive/grenade/smokebomb = /obj/item/explosive/grenade/smokebomb/upp,
	/obj/item/explosive/grenade/smokebomb/airburst = /obj/item/explosive/grenade/smokebomb/upp,
	/obj/item/explosive/grenade/high_explosive/airburst = /obj/item/explosive/grenade/high_explosive/impact/upp,
	/obj/item/explosive/grenade/high_explosive/airburst/hornet_shell = /obj/item/explosive/grenade/high_explosive/airburst/upp,
	/obj/item/explosive/grenade/incendiary/airburst = /obj/item/explosive/grenade/incendiary/impact/upp,
	/obj/item/storage/box/packet/high_explosive = /obj/item/storage/box/packet/high_explosive/upp,
	/obj/item/storage/box/packet/hefa = /obj/item/storage/box/packet/high_explosive/upp,
	/obj/item/storage/box/packet/m15 = /obj/item/storage/box/packet/high_explosive/upp,
	/obj/item/storage/box/packet/incendiary = /obj/item/storage/box/packet/phosphorus/upp,
	/obj/item/storage/box/packet/phosphorus = /obj/item/storage/box/packet/phosphorus/upp,
	/obj/item/storage/box/packet/phosphorus/strong = /obj/item/storage/box/packet/phosphorus/upp,
	/obj/item/storage/box/packet/smoke = /obj/item/storage/box/packet/high_explosive/upp/smoke,
	/obj/item/storage/box/packet/airburst_smoke = /obj/item/storage/box/packet/high_explosive/upp/smoke,
	/obj/item/storage/box/packet/airburst_he = /obj/item/storage/box/packet/high_explosive/upp/impact,
	/obj/item/storage/box/packet/hornet = /obj/item/storage/box/packet/high_explosive/upp/canister,
	/obj/item/storage/box/packet/airburst_incen = /obj/item/storage/box/packet/high_explosive/upp/incend,
))

/proc/bug_hunt_upp_armory_products(scale, list/products, include_fpa = FALSE)
	var/static/list/replacements = list(
		/obj/item/weapon/gun/rifle/m41aMK1/forecon = /obj/item/weapon/gun/rifle/type71,
		/obj/item/weapon/gun/rifle/m41a = /obj/item/weapon/gun/rifle/type71,
		/obj/item/weapon/gun/rifle/m4ra = /obj/item/weapon/gun/rifle/ag80,
		/obj/item/weapon/gun/smg/m39 = /obj/item/weapon/gun/smg/bizon/upp,
		/obj/item/weapon/gun/shotgun/pump/m37a = /obj/item/weapon/gun/shotgun/pump/ks29,
		/obj/item/weapon/gun/pistol/m10 = /obj/item/weapon/gun/pistol/np92,
		/obj/item/weapon/gun/pistol/m1911/socom = /obj/item/weapon/gun/pistol/np92,
		/obj/item/weapon/gun/pistol/mod88 = /obj/item/weapon/gun/pistol/np92/suppressed,
		/obj/item/weapon/gun/pistol/m4a3 = /obj/item/weapon/gun/pistol/t73,
		/obj/item/weapon/gun/revolver/m44 = /obj/item/weapon/gun/revolver/upp,
		/obj/item/storage/box/guncase/m41aMK1 = /obj/item/weapon/gun/rifle/type71/carbine,
		/obj/item/storage/box/guncase/lmg = /obj/item/storage/box/guncase/pkp,
		/obj/item/ammo_magazine/rifle = /obj/item/ammo_magazine/rifle/type71,
		/obj/item/ammo_magazine/rifle/m41aMK1 = /obj/item/ammo_magazine/rifle/type71,
		/obj/item/ammo_magazine/rifle/m41aMK1/ap = /obj/item/ammo_magazine/rifle/type71/ap,
		/obj/item/ammo_magazine/rifle/m4ra = /obj/item/ammo_magazine/sniper/svd,
		/obj/item/ammo_magazine/smg/m39 = /obj/item/ammo_magazine/smg/bizon,
		/obj/item/ammo_magazine/shotgun/buckshot = /obj/item/ammo_magazine/shotgun/heavy/buckshot,
		/obj/item/ammo_magazine/shotgun/slugs = /obj/item/ammo_magazine/shotgun/heavy/slug,
		/obj/item/ammo_magazine/shotgun/flechette = /obj/item/ammo_magazine/shotgun/heavy/flechette,
		/obj/item/ammo_magazine/pistol/m10 = /obj/item/ammo_magazine/pistol/np92,
		/obj/item/ammo_magazine/pistol/m1911 = /obj/item/ammo_magazine/pistol/np92,
		/obj/item/ammo_magazine/pistol = /obj/item/ammo_magazine/pistol/t73,
		/obj/item/ammo_magazine/revolver = /obj/item/ammo_magazine/revolver/upp,
		/obj/item/ammo_magazine/revolver/heavy = /obj/item/ammo_magazine/revolver/upp/shrapnel,
		/obj/item/ammo_magazine/revolver/marksman = /obj/item/ammo_magazine/revolver/upp/shrapnel,
		/obj/item/ammo_magazine/rifle/lmg = /obj/item/ammo_magazine/pkp,
		/obj/item/ammo_magazine/rifle/lmg/holo_target = /obj/item/ammo_magazine/pkp/holo_target,
		/obj/item/ammo_magazine/m2c = /obj/item/ammo_magazine/m2c/t37,
		/obj/item/ammo_magazine/smartgun = /obj/item/ammo_magazine/smartgun/upp,
		/obj/item/attachable/bayonet = /obj/item/attachable/bayonet/upp,
		/obj/item/attachable/stock/synth/collapsible = /obj/item/attachable/stock/type23,
		/obj/item/storage/backpack/marine = /obj/item/storage/backpack/lightpack/upp,
		/obj/item/storage/backpack/marine/engineerpack = /obj/item/storage/backpack/marine/engineerpack/upp,
		/obj/item/storage/belt/marine = /obj/item/storage/belt/marine/upp,
		/obj/item/storage/belt/gun/m10 = /obj/item/storage/belt/gun/type47,
		/obj/item/storage/belt/shotgun = /obj/item/storage/belt/shotgun/upp,
		/obj/item/ammo_box/magazine = /obj/item/ammo_box/magazine/type71,
		/obj/item/ammo_box/magazine/ap = /obj/item/ammo_box/magazine/type71/ap,
		/obj/item/ammo_box/magazine/mk1 = /obj/item/ammo_box/magazine/ag80,
		/obj/item/ammo_box/magazine/mk1/ap = /obj/item/ammo_box/magazine/ag80/ap,
		/obj/item/ammo_box/magazine/m4ra = /obj/item/ammo_box/magazine/svd,
		/obj/item/ammo_box/magazine/m39 = /obj/item/ammo_box/magazine/type64,
		/obj/item/ammo_box/magazine/m4a3 = /obj/item/ammo_box/magazine/type73,
		/obj/item/ammo_box/magazine/m44 = /obj/item/ammo_box/magazine/zhnk,
		/obj/item/ammo_box/magazine/m44/heavy = /obj/item/ammo_box/magazine/zhnk/shrapnel,
		/obj/item/ammo_box/magazine/m41ae2 = /obj/item/ammo_box/magazine/pkp,
		/obj/item/ammo_box/magazine/m41ae2/holo = /obj/item/ammo_box/magazine/pkp/holo,
		/obj/item/ammo_box/magazine/m2c = /obj/item/ammo_box/magazine/m2c/t37,
		/obj/item/ammo_box/magazine/m56a2 = /obj/item/ammo_box/magazine/rfvs37,
		/obj/item/ammo_box/magazine/flamer = /obj/item/ammo_box/magazine/flamer/upp,
		/obj/item/ammo_box/magazine/shotgun/buckshot = /obj/item/ammo_box/magazine/shotgun/upp/buckshot,
		/obj/item/ammo_box/magazine/shotgun/flechette = /obj/item/ammo_box/magazine/shotgun/upp/flechette,
		/obj/item/ammo_box/magazine/shotgun = /obj/item/ammo_box/magazine/shotgun/upp,
		/obj/item/storage/belt/gun/m39 = /obj/item/storage/belt/gun/m39/upp,
		/obj/item/storage/large_holster/m37 = /obj/item/storage/large_holster/m37/upp,
		/obj/item/storage/box/kit/mini_jtac = /obj/item/storage/box/kit/mini_jtac/upp,
	)

	var/static/list/omitted = list(
		/obj/item/storage/box/guncase/mou53,
		/obj/item/ammo_box/magazine/vp78,
		/obj/item/ammo_magazine/pistol/mod88,
		/obj/item/ammo_magazine/rifle/extended,
		/obj/item/ammo_magazine/rifle/m4ra/ap,
		/obj/item/attachable/stock/m10_solid,
		/obj/item/attachable/stock/pistol/collapsible,
		/obj/item/attachable/stock/smg/collapsible/brace,
		/obj/item/attachable/stock/smg/collapsible,
		/obj/item/attachable/stock/smg,
		/obj/item/attachable/stock/rifle,
		/obj/item/attachable/stock/rifle/collapsible,
		/obj/item/attachable/stock/revolver,
		/obj/item/attachable/compensator,
		/obj/item/attachable/compensator/m10,
		/obj/item/attachable/shotgun_choke,
		/obj/item/attachable/alt_iff_scope,
		/obj/item/attachable/lasersight/micro,
		/obj/item/attachable/attached_gun/flare_launcher,
		/obj/item/attachable/attached_gun/grenade/mk1/recon,
		/obj/item/ammo_box/magazine/m10,
		/obj/item/ammo_box/magazine/m10/extended,
		/obj/item/ammo_box/magazine/m39/ap,
		/obj/item/ammo_box/magazine/m39/ext,
		/obj/item/ammo_box/magazine/ext,
		/obj/item/ammo_box/magazine/m4a3/ap,
		/obj/item/ammo_box/magazine/m4a3/hp,
		/obj/item/ammo_box/magazine/mod88,
		/obj/item/ammo_box/magazine/m44/marksman,
	)
	var/list/converted = list()
	var/list/products_by_type = list()
	var/list/category
	for(var/list/product as anything in products)
		var/item_type = product[3]
		if(!item_type)
			category = product
			continue
		if((item_type in GLOB.bug_hunt_upp_retired_stock) || (item_type in omitted) || ispath(item_type, /obj/item/storage/box/nade_box))
			continue
		var/obj/item/replacement = replacements[item_type] || GLOB.bug_hunt_upp_shared_items[item_type]
		if(replacement)
			product[1] = initial(replacement.name)
			product[3] = replacement
		var/list/previous_product = products_by_type[product[3]]
		if(previous_product)
			previous_product[2] += product[2]
			continue
		if(category)
			converted += list(category)
			category = null
		products_by_type[product[3]] = product
		converted += list(product)
		if(include_fpa && product[3] == /obj/item/weapon/gun/rifle/ag80)
			converted += list(list("FPA-299 Designated Marksman Rifle", floor(scale * 3), /obj/item/weapon/gun/rifle/sniper/svd, VENDOR_ITEM_REGULAR))
		else if(product[3] == /obj/item/ammo_magazine/rifle/type71/ap)
			converted += list(list("AG80 AP Magazine (9.7x16mm)", floor(scale * 4), /obj/item/ammo_magazine/rifle/ag80/ap, VENDOR_ITEM_REGULAR))
	return converted

/proc/bug_hunt_upp_armaments(scale, list/products)
	return bug_hunt_upp_armory_products(scale, products, include_fpa = TRUE)

/proc/bug_hunt_upp_squad_weapons(scale, list/products)
	var/list/converted = bug_hunt_upp_armory_products(scale, products, include_fpa = TRUE)
	for(var/list/product as anything in converted)
		switch(product[3])
			if(null)
				if(product[1] == "ATTACHMENTS")
					product[1] = "UTILITIES"
				else if(product[1] == "UTILITIES")
					converted -= list(product)
			if(/obj/item/weapon/gun/rifle/ag80, /obj/item/ammo_magazine/rifle/type71/ap)
				product[2] *= 2
			if(/obj/item/ammo_magazine/rifle/ag80/ap)
				converted.Insert(converted.Find(product), list(list("AG80 Magazine (9.7x16mm)", 2 * floor(scale * 15), /obj/item/ammo_magazine/rifle/ag80, VENDOR_ITEM_REGULAR)))
	return converted

/proc/bug_hunt_upp_support_ammunition(scale)
	return list(
		list("SUPPORT AMMUNITION", -1, null, null),
		list("QYJ-72 Ammunition Belt (12x28mm)", floor(scale * 8), /obj/item/ammo_magazine/pkp, VENDOR_ITEM_REGULAR),
		list("LPO80 Incinerator Tank", floor(scale * 3), /obj/item/ammo_magazine/flamer_tank/upp, VENDOR_ITEM_REGULAR),
		list("VOG-73 HE Grenade Packet", floor(scale * 3), /obj/item/storage/box/packet/high_explosive/upp/impact, VENDOR_ITEM_REGULAR),
		list("VPG-77 AP Grenade Packet", floor(scale * 3), /obj/item/storage/box/packet/high_explosive/upp/ap, VENDOR_ITEM_REGULAR),
	)

/proc/bug_hunt_upp_dropship_weapons(scale, list/products)
	for(var/list/product as anything in products)
		if(product[3] == /obj/item/attachable/attached_gun/grenade)
			product[1] = "Mini Flamethrower"
			product[3] = /obj/item/attachable/attached_gun/flamer
	return bug_hunt_upp_armory_products(scale, products) + bug_hunt_upp_support_ammunition(scale) + list(
		list("AG80 Magazine (9.7x16mm)", 2 * floor(scale * 15), /obj/item/ammo_magazine/rifle/ag80, VENDOR_ITEM_REGULAR),
		list("AG80 AP Magazine (9.7x16mm)", floor(scale * 4), /obj/item/ammo_magazine/rifle/ag80/ap, VENDOR_ITEM_REGULAR),
		list("RFVS37 Smartgun Drum", floor(scale * 2), /obj/item/ammo_magazine/smartgun/upp, VENDOR_ITEM_REGULAR),
		list("GSh-7.62 Drum", floor(scale * 4), /obj/item/ammo_magazine/minigun, VENDOR_ITEM_REGULAR),
	)

// Requisitions carries the combined stock from the Halcyon's four squad weapons racks.
#define BUG_HUNT_SQUAD_WEAPONS_RACKS 4

/proc/bug_hunt_upp_attachments(scale, list/products)
	for(var/list/product as anything in products)
		if(product[3] == /obj/item/attachable/attached_gun/flamer)
			product[2] += BUG_HUNT_SQUAD_WEAPONS_RACKS * floor(scale * 10)
			break
	return bug_hunt_upp_armory_products(scale, products)

/proc/bug_hunt_upp_ammunition(scale, list/products)
	var/list/support = bug_hunt_upp_support_ammunition(scale * BUG_HUNT_SQUAD_WEAPONS_RACKS)
	support += list(list("RFVS37 Power Pack", floor(scale * 2), /obj/item/smartgun_battery, VENDOR_ITEM_REGULAR))
	for(var/list/product as anything in products)
		switch(product[3])
			if(null)
				if(product[1] == "RESTRICTED FIREARM AMMUNITION")
					products.Insert(products.Find(product) + 1, list(
						list("HJRA-12 High-Explosive Rocket", floor(scale * 3), /obj/item/ammo_magazine/rocket/upp, VENDOR_ITEM_REGULAR),
						list("HJRA-12 AP Rocket", floor(scale), /obj/item/ammo_magazine/rocket/upp/at, VENDOR_ITEM_REGULAR),
						list("HJRA-12 WP Rocket", floor(scale), /obj/item/ammo_magazine/rocket/upp/wp, VENDOR_ITEM_REGULAR),
						list("GSh-7.62 Drum", floor(scale * 8), /obj/item/ammo_magazine/minigun, VENDOR_ITEM_REGULAR),
					))
			if(/obj/item/ammo_magazine/rifle/lmg, /obj/item/ammo_magazine/flamer_tank)
				products -= list(product)
				support += list(product)
	var/list/converted = bug_hunt_upp_armory_products(scale, products + support)
	var/type71_ap_stock
	for(var/list/product as anything in converted)
		switch(product[3])
			if(/obj/item/ammo_magazine/rifle/type71)
				converted.Insert(2, list(list("AG80 Magazine (9.7x16mm)", product[2] * 0.5, /obj/item/ammo_magazine/rifle/ag80, VENDOR_ITEM_REGULAR)))
			if(/obj/item/ammo_magazine/rifle/type71/ap)
				type71_ap_stock = product[2]
			if(/obj/item/ammo_magazine/rifle/ag80/ap)
				product[2] = type71_ap_stock * 0.5
				break
	return converted

#undef BUG_HUNT_SQUAD_WEAPONS_RACKS

/proc/bug_hunt_upp_squad_ammunition(scale, list/products)
	return bug_hunt_upp_armory_products(scale, products) + list(
		list("SUPPORT AMMUNITION", -1, null, null),
		list("GSh-7.62 Drum", floor(scale * 4), /obj/item/ammo_magazine/minigun, VENDOR_ITEM_REGULAR),
	)

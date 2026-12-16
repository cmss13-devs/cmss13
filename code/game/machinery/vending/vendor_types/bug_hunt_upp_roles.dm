/obj/structure/machinery/cm_vending/proc/bug_hunt_upp_role_products(datum/equipment_preset/preset)
	if(type == /obj/structure/machinery/cm_vending/gear/commanding_officer/bug_hunt)
		return bug_hunt_upp_command_gear()
	if(type == /obj/structure/machinery/cm_vending/clothing/commanding_officer/bug_hunt)
		return bug_hunt_upp_command_clothing()
	var/list/products
	if(type == /obj/structure/machinery/cm_vending/clothing/senior_officer/bug_hunt)
		products = deep_copy_list(GLOB.cm_vending_clothing_xo)
		for(var/list/ops_product as anything in products.Copy())
			if(ops_product[4] == MARINE_CAN_BUY_SECONDARY || ops_product[1] == "PERSONAL WEAPON (CHOOSE 1)" || ops_product[1] == "Formal Uniform")
				products -= list(ops_product)
				continue
			var/original_type = ops_product[3]
			switch(original_type)
				if(/obj/item/clothing/head/marine/peaked/service)
					ops_product[1] = "UL3 Armored UPP Peaked Cap"
					ops_product[3] = /obj/item/clothing/head/uppcap/peaked
					products.Insert(products.Find(ops_product) + 1, list(list("UPP Officer Beret", 0, /obj/item/clothing/head/ivanberet, MARINE_CAN_BUY_HELMET, VENDOR_ITEM_REGULAR)))
					continue
				if(/obj/item/storage/belt/gun/utility/full)
					ops_product[3] = /obj/item/storage/belt/utility/full
				if(/obj/item/storage/belt/security/MP/full)
					ops_product[3] = /obj/item/storage/belt/security/MP/UPP/full
				if(/obj/item/storage/belt/marine)
					products.Insert(products.Find(ops_product) + 1, list(list("Type 47 Pistol Holster Rig (Empty)", 0, /obj/item/storage/belt/gun/type47, MARINE_CAN_BUY_BELT, VENDOR_ITEM_REGULAR)))
				if(/obj/item/clothing/accessory/patch/falcon)
					ops_product[3] = /obj/item/clothing/accessory/patch/upp/airborne
				if(/obj/item/clothing/accessory/patch/falconalt)
					ops_product[3] = /obj/item/clothing/accessory/patch/upp/naval
				if(/obj/item/clothing/accessory/patch/uscmlarge, /obj/item/clothing/accessory/patch/uscmpatch)
					ops_product[1] = "UPP Patch (Right Shoulder)"
					ops_product[3] = /obj/item/clothing/accessory/patch/upp
					continue
				if(/obj/item/clothing/accessory/patch/ua, /obj/item/clothing/accessory/patch/uasquare)
					ops_product[1] = "UPP Patch (Left Shoulder)"
					ops_product[3] = /obj/item/clothing/accessory/patch/upp/alt
					continue
			if(ops_product[3] != original_type)
				var/atom/replacement = ops_product[3]
				ops_product[1] = initial(replacement.name)
	else
		products = deep_copy_list(get_listed_products())

	var/static/list/rifleman_only = list(
		/obj/item/storage/box/guncase/vp78,
		/obj/item/ammo_magazine/pistol/vp78,
		/obj/item/ammo_magazine/pistol/hp,
		/obj/item/ammo_magazine/pistol/ap,
		/obj/item/ammo_magazine/smg/m39/ap,
		/obj/item/ammo_magazine/smg/m39/extended,
	)
	var/list/converted = list()
	var/list/seen = list()
	var/list/category
	var/crew_rack = type == /obj/structure/machinery/cm_vending/clothing/vehicle_crew/bug_hunt
	var/machinegunner_clothing = type == /obj/structure/machinery/cm_vending/clothing/smartgun/bug_hunt
	for(var/list/product as anything in products)
		if(!product[3])
			if(product[1] == "SMARTGUN SET (MANDATORY)")
				product[1] = "MACHINEGUN SET (CHOOSE 1)"
			else if(product[1] == "SQUAD LEADER KIT (CHOOSE 1)")
				product[1] = "PLATOON SERGEANT KIT (CHOOSE 1)"
			else if(type == /obj/structure/machinery/cm_vending/gear/engi/bug_hunt && product[1] == "HANDHELD DEFENSE (CHOOSE 1)")
				product[1] = "HANDHELD DEFENSE / DEMOLITION (CHOOSE 1)"
			else if(machinegunner_clothing && product[1] == "BELT")
				product[1] = "BELT (CHOOSE 1)"
			product[1] = replacetext(product[1], "CAPTAIN'S", "OFFICER'S")
			category = product
			continue
		var/original = product[3]
		if(original == /obj/item/ammo_magazine/rifle/m4ra/ap && preset.job_title == JOB_SQUAD_MARINE)
			product[1] = "AG80 AP Magazine (9.7x16mm)"
			original = /obj/item/ammo_magazine/rifle/ag80/ap
		else if(original in GLOB.bug_hunt_upp_retired_stock)
			continue
		if(preset.job_title != JOB_SQUAD_MARINE && (original in rifleman_only))
			continue
		if(crew_rack)
			switch(original)
				if(/obj/item/attachable/stock/m10_solid, /obj/item/attachable/stock/pistol/collapsible, /obj/item/attachable/stock/synth/collapsible, /obj/item/attachable/stock/smg, /obj/item/attachable/stock/rifle)
					continue
				if(/obj/item/weapon/gun/pistol/mod88, /obj/item/weapon/gun/pistol/vp78)
					continue
		if(ispath(original, /obj/item/ammo_magazine/revolver))
			continue
		switch(original)
			if(/obj/item/ammo_magazine/rifle/m41aMK1, /obj/item/ammo_magazine/rifle/extended)
				continue
			if(/obj/item/ammo_magazine/shotgun/buckshot, /obj/item/ammo_magazine/shotgun/slugs, /obj/item/ammo_magazine/shotgun/flechette)
				continue
		if(category)
			converted += list(category)
			category = null
		if(original == /obj/item/storage/box/kit/mini_sniper)
			converted += list(bug_hunt_upp_primary_kit("FPA-299 Marksman Kit (IFF)", /obj/item/weapon/gun/rifle/sniper/svd/iff, /obj/item/ammo_magazine/sniper/svd, product[4]))
			continue
		if(original == /obj/item/storage/box/guncase/mou53)
			product[1] = "Type 23 Shotgun Kit"
			product[3] = list(/obj/item/weapon/gun/shotgun/type23, /obj/item/ammo_magazine/shotgun/heavy/buckshot, /obj/item/ammo_magazine/shotgun/heavy/slug, /obj/item/ammo_magazine/shotgun/heavy/flechette)
			converted += list(product)
			continue
		if(preset.job_title == JOB_SQUAD_SMARTGUN && ispath(original, /obj/item/storage/box/m56a2_system))
			product[1] = "GSh-7.62 Rotary Machine Gun Kit"
			product[3] = /obj/effect/essentials_set/bug_hunt_upp_gsh
			converted += list(
				product,
				list("RFVS37 Smartgun System", 0, /obj/effect/essentials_set/bug_hunt_upp_rfvs37, MARINE_CAN_BUY_ESSENTIALS, VENDOR_ITEM_MANDATORY),
				list("QYJ-72-IM Para Kit", 0, /obj/effect/essentials_set/bug_hunt_upp_qyj, MARINE_CAN_BUY_ESSENTIALS, VENDOR_ITEM_MANDATORY),
			)
			continue
		if(original == /obj/item/clothing/suit/storage/marine/smartgunner)
			converted += list(list("COMBAT HARNESS", 0, null, null, null))
		if(product[2] > 0 && ispath(original, /obj/item/clothing/suit/storage/marine))
			product[3] = /obj/item/clothing/suit/storage/marine/faction/UPP/heavy
		else
			product[3] = bug_hunt_upp_role_item(original, preset)
		if(crew_rack || type == /obj/structure/machinery/cm_vending/gear/executive_officer/bug_hunt)
			switch(original)
				if(/obj/item/attachable/angledgrip)
					product[3] = crew_rack ? /obj/item/attachable/flashlight/under_barrel : /obj/item/attachable/flashlight/grip
				if(/obj/item/attachable/gyro)
					product[3] = /obj/item/attachable/magnetic_harness
				if(/obj/item/attachable/attached_gun/shotgun)
					product[3] = crew_rack ? /obj/item/attachable/attached_gun/extinguisher : /obj/item/attachable/flashlight/under_barrel
				if(/obj/item/attachable/attached_gun/flamer)
					product[3] = /obj/item/ammo_magazine/flamer_tank
				if(/obj/item/attachable/attached_gun/grenade)
					product[3] = /obj/item/attachable/flashlight
				if(/obj/item/attachable/compensator)
					product[3] = /obj/item/attachable/heavy_barrel
				if(/obj/item/attachable/compensator/m10)
					product[3] = /obj/item/attachable/bayonet/upp
		if(islist(original))
			product[1] = replacetext(replacetext(product[1], "FORECON", "UPP"), "Marine", "UPP")
		else if(original == /obj/effect/essentials_set/leader)
			product[1] = "Essential Platoon Sergeant Kit"
		else if(original == /obj/effect/essentials_set/tl)
			product[1] = "Essential Squad Sergeant Utilities"
		else if(product[3] != original)
			if(product[3] == /obj/effect/essentials_set/medic/upp)
				product[1] = "Essential Sanitar Set"
			else if(product[3] == /obj/item/clothing/head/uppcap)
				product[1] = "UL2 Armored Cap"
			else if(ispath(product[3]))
				var/atom/item_type = product[3]
				product[1] = initial(item_type.name)
			else if(original == /obj/item/storage/box/kit/m41a_kit || ispath(original, /obj/item/storage/box/guncase/m41aMK1))
				product[1] = "Type 71 Rifle Kit"
			else
				product[1] = "NP92 Pistol Kit"
		if(ispath(product[3]))
			var/key = "[product[3]]:[product[4]]"
			if(key in seen)
				var/list/previous = seen[key]
				previous[2] = min(previous[2], product[2])
				continue
			seen[key] = product
		if(product[3] == /obj/item/clothing/suit/storage/marine/faction/UPP/heavy)
			product[1] = "UH7 Heavy Plated Armor and Helmet"
			product[3] = list(product[3], /obj/item/clothing/head/helmet/marine/veteran/UPP/heavy)
		else if(product[3] == /obj/item/storage/backpack/lightpack/upp/ucbp4/medic)
			converted += list(list("UCP3 Combat Pack", 0, /obj/item/storage/backpack/lightpack/upp, MARINE_CAN_BUY_BACKPACK, VENDOR_ITEM_RECOMMENDED))
			product[5] = VENDOR_ITEM_REGULAR
		converted += list(product)
		if(product[3] == /obj/item/storage/belt/marine/upp/drum_rig)
			converted += list(list("Type 41 QYJ-72 Ammunition Rig", 0, /obj/item/storage/belt/marine/upp/machinegunner, MARINE_CAN_BUY_BELT, VENDOR_ITEM_MANDATORY))
		else if(type == /obj/structure/machinery/cm_vending/gear/engi/bug_hunt && original == /obj/item/storage/belt/gun/brutepack/full)
			converted += list(list("HJRA-12 Demolition Kit", 0, /obj/effect/essentials_set/bug_hunt_upp_demolition, MARINE_CAN_BUY_ATTACHMENT, VENDOR_ITEM_REGULAR))
	if(type == /obj/structure/machinery/cm_vending/gear/executive_officer/bug_hunt)
		converted = list(
			list("OFFICER'S SIDEARM (CHOOSE 1)", 0, null, null, null),
			list("Type 74 Officer Pistol Belt", 0, /obj/item/storage/belt/gun/type47/t73/leader/standard, MARINE_CAN_BUY_SECONDARY, VENDOR_ITEM_MANDATORY),
			list("ZHNK-72 Shrapnel Revolver Belt", 0, /obj/item/storage/belt/gun/type47/revolver/shrapnel, MARINE_CAN_BUY_SECONDARY, VENDOR_ITEM_MANDATORY),

			list("SIDEARM AMMUNITION", 0, null, null, null),
			list("NP92 Magazine (8.6x20mm)", 15, /obj/item/ammo_magazine/pistol/np92, null, VENDOR_ITEM_REGULAR),
			list("NP92 Magazine (8.6x20mm, Recent Production)", 15, /obj/item/ammo_magazine/pistol/np92/suppressed, null, VENDOR_ITEM_REGULAR),
			list("Type 73 Magazine (10mm)", 15, /obj/item/ammo_magazine/pistol/t73, null, VENDOR_ITEM_REGULAR),
		) + converted
	else if(type == /obj/structure/machinery/cm_vending/gear/medic)
		converted = list(
			list("COMPACT PRIMARY (CHOOSE 1)", 0, null, null, null),
			bug_hunt_upp_primary_kit("Type 71-C Carbine Kit", /obj/item/weapon/gun/rifle/type71/carbine, /obj/item/ammo_magazine/rifle/type71),
			bug_hunt_upp_primary_kit("PPZ-49/64 Submachinegun Kit", /obj/item/weapon/gun/smg/bizon/upp, /obj/item/ammo_magazine/smg/bizon),
		) + converted
	return converted

/proc/bug_hunt_upp_field_equipment(list/products, role)
	var/list/headwear = list()
	if(role != JOB_XO && role != JOB_SQUAD_SMARTGUN)
		headwear += list(
			list("HEADWEAR (OPTIONAL)", 0, null, null, null),
			list("UL2 Armored Cap", 0, /obj/item/clothing/head/uppcap, MARINE_CAN_BUY_HELMET, VENDOR_ITEM_REGULAR),
		)
	if(role == JOB_SYNTH)
		return products + headwear

	var/list/remaining = list()
	var/list/armor = list()
	var/list/helmets = list()
	var/armor_category
	var/insert_at
	for(var/list/product as anything in products)
		var/item = product[3]
		if(!item)
			if(!insert_at && (armor_category || length(helmets)))
				insert_at = length(remaining) + 1
			if(product[1] == "ARMOR (CHOOSE 1)" || product[1] == "HELMET (CHOOSE 1)")
				continue
		else if(ispath(item, /obj/item/clothing/suit/storage/marine/faction/UPP))
			armor_category = product[4]
			if(item != /obj/item/clothing/suit/storage/marine/faction/UPP/naval && item != /obj/item/clothing/suit/storage/marine/faction/UPP/support/naval)
				armor += list(product)
			continue
		else if(ispath(item, /obj/item/clothing/head/helmet/marine/veteran/UPP))
			product[4] = MARINE_CAN_BUY_COMBAT_HELMET
			helmets += list(product)
			continue
		else if(product[4] == MARINE_CAN_BUY_UNIFORM && islist(item))
			var/list/apparel = item
			for(var/obj/item/part as anything in apparel)
				if(!ispath(part, /obj/item/clothing/head/helmet/marine/veteran/UPP))
					continue
				apparel -= part
				helmets += list(list(initial(part.name), 0, part, MARINE_CAN_BUY_COMBAT_HELMET, VENDOR_ITEM_MANDATORY))
				break
		remaining += list(product)

	if(armor_category)
		armor.Insert(1, list(list("ARMOR (CHOOSE 1)", 0, null, null, null)))
		armor += list(
			list("6B90 Naval Infantry Armor", 0, /obj/item/clothing/suit/storage/marine/faction/UPP/naval, armor_category, VENDOR_ITEM_REGULAR),
			list("6B72-03 Light Armor", 0, /obj/item/clothing/suit/storage/marine/faction/UPP/support/naval, armor_category, VENDOR_ITEM_REGULAR),
			list("6B85-02 Recon Armor", 0, /obj/item/clothing/suit/storage/marine/faction/UPP/recon, armor_category, VENDOR_ITEM_REGULAR),
		)
	helmets.Insert(1, list(list("HELMET", 0, null, null, null)))
	remaining.Insert(insert_at, armor, helmets, headwear)
	return remaining

/proc/bug_hunt_upp_primary_kit(label, weapon, magazine, category = MARINE_CAN_BUY_KIT)
	return list(label, 0, list(weapon, magazine, magazine, magazine, magazine), category, VENDOR_ITEM_REGULAR)

/proc/bug_hunt_upp_command_gear()
	return list(
		list("COMMANDER'S PRIMARY (CHOOSE 1)", 0, null, null, null),
		bug_hunt_upp_primary_kit("AG80 Pulse Rifle Kit", /obj/item/weapon/gun/rifle/ag80, /obj/item/ammo_magazine/rifle/ag80/ap, MARINE_CAN_BUY_SECONDARY),
		list("RFVS37 Command Smartgun", 0, /obj/item/storage/box/m56a2_system/upp, MARINE_CAN_BUY_SECONDARY, VENDOR_ITEM_MANDATORY),

		list("COMMANDER'S SIDEARM", 0, null, null, null),
		list("Type 74 Officer Pistol Belt (High Impact)", 0, /obj/item/storage/belt/gun/type47/t73/leader, MARINE_CAN_BUY_KIT, VENDOR_ITEM_MANDATORY),

		list("COMMAND EQUIPMENT", 0, null, null, null),
		list("Command Pouch", 0, /obj/item/storage/pouch/pistol/command, MARINE_CAN_BUY_SPECIALIZATION, VENDOR_ITEM_REGULAR),

		list("PRIMARY AMMUNITION", 0, null, null, null),
		list("AG80 AP Magazine (9.7x16mm)", 20, /obj/item/ammo_magazine/rifle/ag80/ap, null, VENDOR_ITEM_REGULAR),
		list("RFVS37 Smartgun Drum", 20, /obj/item/ammo_magazine/smartgun/upp, null, VENDOR_ITEM_REGULAR),

		list("SIDEARM AMMUNITION", 0, null, null, null),
		list("Type 74 High Impact Magazine (10mm)", 15, /obj/item/ammo_magazine/pistol/t73_impact, null, VENDOR_ITEM_REGULAR),

		list("EXPLOSIVES", 0, null, null, null),
		list("Type 6 Shrapnel Grenade Packet", 15, /obj/item/storage/box/packet/high_explosive/upp, null, VENDOR_ITEM_REGULAR),
		list("Type 8 White Phosphorus Grenade Packet", 15, /obj/item/storage/box/packet/phosphorus/upp, null, VENDOR_ITEM_REGULAR),
		list("G2 Electroshock Grenade Packet", 15, /obj/item/storage/box/packet/sebb, null, VENDOR_ITEM_REGULAR),

		list("HELMET VISORS", 0, null, null, null),
		list("Night Vision Visor", 10, /obj/item/device/helmet_visor/night_vision, null, VENDOR_ITEM_REGULAR),
		list("Advanced Medical Optic", 5, /obj/item/device/helmet_visor/medical/advanced, null, VENDOR_ITEM_REGULAR),
		list("Welding Visor", 5, /obj/item/device/helmet_visor/welding_visor, null, VENDOR_ITEM_REGULAR),

		list("WEAPON ATTACHMENTS", 0, null, null, null),
		list("Red-Dot Sight", 15, /obj/item/attachable/reddot, null, VENDOR_ITEM_REGULAR),
		list("Reflex Sight", 15, /obj/item/attachable/reflex, null, VENDOR_ITEM_REGULAR),
		list("S4 2x Telescopic Mini-Scope", 15, /obj/item/attachable/scope/mini, null, VENDOR_ITEM_REGULAR),
		list("Laser Sight", 15, /obj/item/attachable/lasersight, null, VENDOR_ITEM_REGULAR),
		list("Vertical Grip", 15, /obj/item/attachable/verticalgrip, null, VENDOR_ITEM_REGULAR),
		list("Extended Barrel", 15, /obj/item/attachable/extended_barrel, null, VENDOR_ITEM_REGULAR),
		list("Suppressor", 15, /obj/item/attachable/suppressor, null, VENDOR_ITEM_REGULAR),
	)

/proc/bug_hunt_upp_command_clothing()
	var/list/products = deep_copy_list(GLOB.cm_vending_clothing_upp_commanding_officer)
	products.Insert(1, list(
		list("UNIFORM (CHOOSE ONE)", 0, null, null, null),
		list("UPP Officer Fatigues", 0, /obj/item/clothing/under/marine/veteran/UPP/officer, MARINE_CAN_BUY_UNIFORM, VENDOR_ITEM_RECOMMENDED),
		list("UPP Operations Boilersuit", 0, /obj/item/clothing/under/marine/veteran/UPP/boiler, MARINE_CAN_BUY_UNIFORM, VENDOR_ITEM_REGULAR),
		list("HATS (CHOOSE 1)", 0, null, null, null),
		list("UL3 Armored UPP Peaked Cap", 0, /obj/item/clothing/head/uppcap/peaked, MARINE_CAN_BUY_HELMET, VENDOR_ITEM_RECOMMENDED),
		list("UPP Officer Beret", 0, /obj/item/clothing/head/ivanberet, MARINE_CAN_BUY_HELMET, VENDOR_ITEM_REGULAR),
	))
	for(var/list/product as anything in products.Copy())
		if(product[1] == "COMMANDING OFFICER ESSENTIALS KIT (TAKE ALL)")
			product[1] = "PLATOON COMMANDER ESSENTIALS KIT (TAKE ALL)"
		switch(product[3])
			if(/obj/effect/essentials_set/upp_commanding_officer)
				product[1] = "Platoon Commander Essentials Kit"
			if(/obj/item/device/radio/headset/distress/UPP/command)
				product[1] = "173rd Recon Command Headset"
				product[3] = /obj/item/device/radio/headset/distress/UPP/bug_hunt/command
			if(/obj/item/storage/backpack/lightpack)
				product[1] = "UPP Combat Pack"
				product[3] = /obj/item/storage/backpack/lightpack/upp
			if(/obj/item/storage/belt/security/MP/full)
				product[1] = "Type 43 Military Police Rig (Full)"
				product[3] = /obj/item/storage/belt/security/MP/UPP/full
			if(/obj/item/storage/belt/gun/utility/full)
				product[1] = "Toolbelt (Full)"
				product[3] = /obj/item/storage/belt/utility/full
			if(/obj/item/clothing/suit/storage/marine/faction/UPP/support)
				product[1] = "6B90 Command Armor (Smartgun Harness)"
				product[3] = /obj/item/clothing/suit/storage/marine/faction/UPP/naval/command
				product[4] = MARINE_CAN_BUY_COMBAT_ARMOR
			if(/obj/item/clothing/head/helmet/marine/veteran/UPP)
				product[1] = "6B82 Command Helmet"
				product[3] = /obj/item/clothing/head/helmet/marine/veteran/UPP/naval/command
				product[4] = MARINE_CAN_BUY_COMBAT_HELMET
			if(/obj/item/clothing/accessory/storage/black_vest/waistcoat)
				products -= list(product)
			if(/obj/item/storage/backpack/satchel/lockable)
				products.Insert(products.Find(product) + 1, list(list("R-559 'Bagulnik' Radio Telephone Pack", 0, /obj/item/storage/backpack/marine/satchel/rto/upp_net, MARINE_CAN_BUY_BACKPACK, VENDOR_ITEM_REGULAR)))
			if(/obj/item/storage/belt/marine/upp)
				products.Insert(products.Find(product) + 1, list(list("UPP Lifesaver Bag (Full)", 0, /obj/item/storage/belt/medical/lifesaver/upp/full, MARINE_CAN_BUY_BELT, VENDOR_ITEM_REGULAR)))
	products += list(
		list("MASK (CHOOSE 1)", 0, null, null, null),
		list("Gas Mask", 0, /obj/item/clothing/mask/gas, MARINE_CAN_BUY_MASK, VENDOR_ITEM_REGULAR),
		list("Heat Absorbent Coif", 0, /obj/item/clothing/mask/rebreather/scarf, MARINE_CAN_BUY_MASK, VENDOR_ITEM_REGULAR),
		list("Rebreather", 0, /obj/item/clothing/mask/rebreather, MARINE_CAN_BUY_MASK, VENDOR_ITEM_REGULAR),
		list("PATCHES (DISCRETIONARY)", 0, null, null, null),
		list("UPP Patch (Right Shoulder)", 0, /obj/item/clothing/accessory/patch/upp, null, VENDOR_ITEM_REGULAR),
		list("UPP Patch (Left Shoulder)", 0, /obj/item/clothing/accessory/patch/upp/alt, null, VENDOR_ITEM_REGULAR),
		list("173rd Airborne Reconnaissance Patch", 0, /obj/item/clothing/accessory/patch/upp/airborne, null, VENDOR_ITEM_REGULAR),
		list("UPP Naval Infantry Patch", 0, /obj/item/clothing/accessory/patch/upp/naval, null, VENDOR_ITEM_REGULAR),
	)
	return products

/proc/bug_hunt_upp_backpack(item)
	if(item == /obj/item/storage/backpack/satchel || item == /obj/item/storage/backpack/marine/satchel)
		return /obj/item/storage/backpack/lightpack/upp/ucbp4
	if(item == /obj/item/storage/backpack/marine/satchel/medic)
		return /obj/item/storage/backpack/lightpack/upp/ucbp4/medic
	if(ispath(item, /obj/item/storage/backpack/marine/satchel/rto/small))
		return /obj/item/storage/backpack/marine/satchel/rto/small/upp_net
	if(ispath(item, /obj/item/storage/backpack/marine/satchel/rto))
		return /obj/item/storage/backpack/marine/satchel/rto/upp_net
	if(ispath(item, /obj/item/storage/backpack/marine/engineerpack))
		return /obj/item/storage/backpack/marine/engineerpack/upp
	if(item == /obj/item/storage/backpack/marine || item == /obj/item/storage/backpack/mcommander)
		return /obj/item/storage/backpack/lightpack/upp
	return item

/proc/bug_hunt_upp_role_item(item, datum/equipment_preset/preset)
	if(islist(item))
		var/list/bundle = item
		for(var/index in 1 to length(bundle))
			bundle[index] = bug_hunt_upp_role_item(bundle[index], preset)
		return bundle
	if(!ispath(item))
		return item
	var/role = preset.job_title
	if(item == /obj/item/clothing/under/marine/officer/boiler)
		return /obj/item/clothing/under/marine/veteran/UPP/boiler
	if(ispath(item, /obj/item/clothing/under/marine))
		return preset.utility_under[1]
	if(ispath(item, /obj/item/clothing/shoes/marine))
		return /obj/item/clothing/shoes/marine/upp/knife
	if(ispath(item, /obj/item/clothing/gloves/marine/insulated))
		return /obj/item/clothing/gloves/marine/veteran/insulated
	if(item == /obj/item/clothing/gloves/marine/medical)
		return item
	if(ispath(item, /obj/item/clothing/gloves/marine))
		return /obj/item/clothing/gloves/marine/veteran/upp
	if(ispath(item, /obj/item/clothing/head/helmet/marine))
		if(role == JOB_SQUAD_SMARTGUN)
			return /obj/item/clothing/head/helmet/marine/veteran/UPP/heavy
		if(role == JOB_SQUAD_ENGI || role == JOB_TANK_CREW)
			return /obj/item/clothing/head/helmet/marine/veteran/UPP/naval/engi
		if(role == JOB_SQUAD_MEDIC)
			return /obj/item/clothing/head/helmet/marine/veteran/UPP/naval/medic
		return /obj/item/clothing/head/helmet/marine/veteran/UPP/naval
	if(ispath(item, /obj/item/clothing/head/cmcap))
		return (role == JOB_CO || role == JOB_XO) ? /obj/item/clothing/head/uppcap/peaked : /obj/item/clothing/head/uppcap
	if(ispath(item, /obj/item/clothing/head/beret/cm) || ispath(item, /obj/item/clothing/head/beret/marine))
		return /obj/item/clothing/head/uppcap/beret
	if(role == JOB_SQUAD_SMARTGUN)
		if(item == /obj/item/clothing/head/cmbandana/tan)
			return /obj/item/clothing/head/uppcap/beret
		if(item == /obj/item/clothing/head/beanie/gray)
			return /obj/item/clothing/head/uppcap/ushanka
	if(ispath(item, /obj/item/clothing/accessory/patch/forecon) || ispath(item, /obj/item/clothing/accessory/patch/falcon))
		return /obj/item/clothing/accessory/patch/upp/airborne
	if(ispath(item, /obj/item/clothing/suit/storage/marine))
		if(role == JOB_SYNTH)
			return /obj/item/clothing/suit/storage/marine/faction/UPP/support/synth
		if(ispath(item, /obj/item/clothing/suit/storage/marine/light))
			return /obj/item/clothing/suit/storage/marine/faction/UPP/support/naval
		if(ispath(item, /obj/item/clothing/suit/storage/marine/smartgunner))
			return /obj/item/clothing/suit/storage/marine/faction/UPP/heavy/smartgunner/naval
		return /obj/item/clothing/suit/storage/marine/faction/UPP/naval
	if(ispath(item, /obj/item/device/radio/headset/almayer) || ispath(item, /obj/item/device/radio/headset/distress/forecon))
		return preset.get_bug_hunt_upp_headset()
	if(ispath(item, /obj/item/storage/backpack))
		return bug_hunt_upp_backpack(item)
	if(ispath(item, /obj/item/storage/large_holster/m37))
		return /obj/item/storage/large_holster/m37/upp
	if(ispath(item, /obj/item/storage/large_holster/m39))
		return /obj/item/storage/large_holster/m39/upp
	if(ispath(item, /obj/item/storage/belt/medical/lifesaver))
		return role == JOB_SYNTH ? /obj/item/storage/belt/medical/lifesaver/upp/synth : /obj/item/storage/belt/medical/lifesaver/upp/full
	if(ispath(item, /obj/item/storage/belt/marine/smartgunner))
		if(role == JOB_SQUAD_SMARTGUN)
			return /obj/item/storage/belt/marine/upp/drum_rig
		return /obj/item/storage/belt/marine/upp/machinegunner
	if(ispath(item, /obj/item/storage/belt/marine))
		return /obj/item/storage/belt/marine/upp
	if(ispath(item, /obj/item/storage/belt/shotgun))
		if(ispath(item, /obj/item/storage/belt/shotgun/full))
			return /obj/item/storage/belt/shotgun/upp/heavyslug
		return /obj/item/storage/belt/shotgun/upp
	if(ispath(item, /obj/item/storage/belt/gun/smartgunner))
		if(role == JOB_SQUAD_SMARTGUN)
			return /obj/item/storage/belt/gun/type47/np92/machinegunner
		return /obj/item/storage/belt/gun/type47/np92
	if(ispath(item, /obj/item/storage/belt/gun/m39) || ispath(item, /obj/item/storage/belt/gun/m10))
		return /obj/item/storage/belt/gun/m39/upp
	if(item == /obj/item/storage/belt/gun/m4a3 || item == /obj/item/storage/belt/gun/m44)
		return /obj/item/storage/belt/gun/type47
	if(ispath(item, /obj/item/storage/belt/gun/m4a3))
		return /obj/item/storage/belt/gun/type47/np92
	if(ispath(item, /obj/item/storage/belt/gun/m44))
		return /obj/item/storage/belt/gun/type47/revolver/shrapnel
	if(ispath(item, /obj/item/storage/pouch/bayonet))
		return /obj/item/storage/pouch/bayonet/upp
	if(ispath(item, /obj/item/storage/box/mre))
		return /obj/item/storage/box/mre/upp
	if(item == /obj/item/device/motiondetector)
		return /obj/item/device/motiondetector/m717/hacked
	if(ispath(item, /obj/item/device/encryptionkey))
		return /obj/item/device/encryptionkey/upp
	if(ispath(item, /obj/item/defenses/handheld/planted_flag))
		return /obj/item/defenses/handheld/planted_flag/upp
	if(ispath(item, /obj/item/defenses/handheld/sentry/flamer))
		return /obj/item/defenses/handheld/sentry/flamer/upp
	if(ispath(item, /obj/item/defenses/handheld/sentry))
		return /obj/item/defenses/handheld/sentry/upp
	if(item == /obj/effect/essentials_set/medic)
		return /obj/effect/essentials_set/medic/upp
	if(item == /obj/item/storage/box/packet/high_explosive || item == /obj/item/storage/box/packet/hefa)
		return /obj/item/storage/box/packet/high_explosive/upp
	if(item == /obj/item/storage/box/packet/phosphorus)
		return /obj/item/storage/box/packet/phosphorus/upp
	if(ispath(item, /obj/item/storage/box/guncase/m41aMK1AP))
		return /obj/item/storage/box/kit/ag80
	if(item == /obj/item/ammo_magazine/rifle/m41aMK1/ap && role == JOB_XO)
		return /obj/item/ammo_magazine/rifle/ag80/ap
	if(item == /obj/effect/essentials_set/xo/shotgunpreset)
		return /obj/item/storage/box/kit/type23
	if(ispath(item, /obj/item/storage/box/guncase/m41aMK1))
		return list(/obj/item/weapon/gun/rifle/type71, /obj/item/ammo_magazine/rifle/type71/ap, /obj/item/ammo_magazine/rifle/type71/ap, /obj/item/ammo_magazine/rifle/type71/ap)
	if(item == /obj/item/storage/box/kit/m41a_kit)
		return list(/obj/item/weapon/gun/rifle/type71, /obj/item/ammo_magazine/rifle/type71, /obj/item/ammo_magazine/rifle/type71, /obj/item/ammo_magazine/rifle/type71)
	if(item == /obj/item/storage/box/guncase/m2c)
		return /obj/item/storage/box/guncase/t37
	if(item == /obj/item/storage/box/guncase/m85a1)
		return /obj/item/storage/box/guncase/og74
	if(item == /obj/item/storage/box/guncase/vp78)
		return list(/obj/item/weapon/gun/pistol/np92, /obj/item/ammo_magazine/pistol/np92, /obj/item/ammo_magazine/pistol/np92, /obj/item/ammo_magazine/pistol/np92)
	if(ispath(item, /obj/item/ammo_magazine/rifle/m41aMK1/ap) || item == /obj/item/ammo_magazine/rifle/ap)
		return /obj/item/ammo_magazine/rifle/type71/ap
	if(ispath(item, /obj/item/ammo_magazine/smartgun))
		return /obj/item/ammo_magazine/smartgun/upp
	if(ispath(item, /obj/item/ammo_magazine/smg/m39))
		return /obj/item/ammo_magazine/smg/bizon
	if(ispath(item, /obj/item/ammo_magazine/pistol/deagle) || ispath(item, /obj/item/ammo_magazine/pistol/m1911))
		return /obj/item/ammo_magazine/pistol/t73
	if(item == /obj/item/ammo_magazine/pistol || ispath(item, /obj/item/ammo_magazine/pistol/hp) || ispath(item, /obj/item/ammo_magazine/pistol/ap) || ispath(item, /obj/item/ammo_magazine/pistol/vp78))
		return /obj/item/ammo_magazine/pistol/np92
	return item

/obj/effect/essentials_set/bug_hunt_upp_demolition
	spawned_gear_list = list(
		/obj/item/weapon/gun/launcher/rocket/upp,
		/obj/item/ammo_magazine/rocket/upp,
		/obj/item/ammo_magazine/rocket/upp,
	)

/obj/effect/essentials_set/bug_hunt_upp_rfvs37
	spawned_gear_list = list(
		/obj/item/weapon/gun/smartgun/upp,
		/obj/item/clothing/glasses/night/m56_goggles/upp,
		/obj/item/smartgun_battery,
		/obj/item/tool/screwdriver,
		/obj/item/ammo_magazine/smartgun/upp,
		/obj/item/ammo_magazine/smartgun/upp,
		/obj/item/ammo_magazine/smartgun/upp,
		/obj/item/ammo_magazine/smartgun/upp,
		/obj/item/ammo_magazine/smartgun/upp,
	)

/obj/effect/essentials_set/bug_hunt_upp_gsh
	spawned_gear_list = list(
		/obj/item/weapon/gun/minigun/upp,
		/obj/item/ammo_magazine/minigun,
		/obj/item/ammo_magazine/minigun,
		/obj/item/ammo_magazine/minigun,
		/obj/item/ammo_magazine/minigun,
		/obj/item/ammo_magazine/minigun,
	)

/obj/effect/essentials_set/bug_hunt_upp_qyj
	spawned_gear_list = list(
		/obj/item/weapon/gun/pkp/para,
		/obj/item/ammo_magazine/pkp,
		/obj/item/ammo_magazine/pkp,
		/obj/item/ammo_magazine/pkp,
		/obj/item/ammo_magazine/pkp,
	)

/obj/structure/machinery/cm_vending/sorted/proc/configure_bug_hunt_upp_support()
	switch(type)
		if(/obj/structure/machinery/cm_vending/sorted/medical)
			name = "\improper UPP Medical Equipment Vendor"
			desc = "A pharmaceutical dispenser supplying medical equipment for the UPP platoon."
		if(/obj/structure/machinery/cm_vending/sorted/medical/blood)
			name = "\improper UPP Blood Dispenser"
			desc = "A blood pack dispenser supplying the UPP platoon's medical bay."
		if(/obj/structure/machinery/cm_vending/sorted/medical/chemistry)
			name = "\improper UPP Chemistry Vendor"
			desc = "A chemistry dispenser supplying medicines and laboratory equipment for the UPP platoon."
		if(/obj/structure/machinery/cm_vending/sorted/medical/wall_med)
			name = "\improper UPP First Aid Station"
			desc = "A wall-mounted dispenser of basic medical supplies for UPP personnel."
		if(/obj/structure/machinery/cm_vending/sorted/medical/vehicle)
			name = "\improper UPP Medical Resupply Station"
			desc = "A compact field resupply station for the UPP platoon's medical personnel."
		if(/obj/structure/machinery/cm_vending/sorted/medical/blood/vehicle)
			name = "\improper UPP Vehicle Blood Dispenser"
			desc = "A compact blood pack dispenser for the UPP platoon's armored transport."
		if(/obj/structure/machinery/cm_vending/sorted/medical/wall_med/vehicle)
			name = "\improper UPP Vehicle First Aid Station"
			desc = "A wall-mounted medical dispenser supplying the UPP platoon's armored transport."
		if(/obj/structure/machinery/cm_vending/sorted/tech/comtech_tools)
			name = "\improper UnionAraratCorp Sapper Tools Vendor"
			desc = "A supply rack of field engineering tools for UPP sappers."
		if(/obj/structure/machinery/cm_vending/sorted/tech/comp_storage)
			name = "\improper UnionAraratCorp Component Storage"
			desc = "A storage machine containing repair and assembly components for the UPP platoon."
		if(/obj/structure/machinery/cm_vending/sorted/tech/tool_storage)
			name = "\improper UnionAraratCorp Tool Storage"
			desc = "A storage machine containing general repair tools for the UPP platoon."
		if(/obj/structure/machinery/cm_vending/sorted/tech/electronics_storage)
			name = "\improper UnionAraratCorp Electronics Vendor"
			desc = "A supply rack of batteries, electronics and maintenance equipment for the UPP platoon."
		if(/obj/structure/machinery/cm_vending/sorted/marine_food)
			name = "\improper Norcomm Food Vendor"
			desc = "A food vendor containing individual food rations and field dining supplies for UPP personnel."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_food_catalog)
		else
			return FALSE
	if(is_mainship_level(z))
		switch(type)
			if(/obj/structure/machinery/cm_vending/sorted/medical, /obj/structure/machinery/cm_vending/sorted/medical/blood, /obj/structure/machinery/cm_vending/sorted/medical/chemistry, /obj/structure/machinery/cm_vending/sorted/tech/comp_storage, /obj/structure/machinery/cm_vending/sorted/tech/tool_storage, /obj/structure/machinery/cm_vending/sorted/tech/electronics_storage)
				var/list/roles = /datum/game_mode/bug_hunt::role_mappings
				vendor_role = list()
				for(var/job_path in roles)
					var/datum/job/job = GLOB.RoleAuthority.roles_by_path[job_path]
					var/datum/equipment_preset/preset = GLOB.equipment_presets.gear_path_presets_list[initial(job.gear_preset)]
					if(check_access_list(preset.access))
						vendor_role += roles[job_path]
	vendor_theme = VENDOR_THEME_UPP
	return TRUE

/proc/bug_hunt_upp_food_catalog(scale)
	return list(
		list("FIELD RATIONS", -1, null, null),
		list("UPP Individual Food Ration", 30, /obj/item/storage/box/mre/upp, VENDOR_ITEM_REGULAR),
		list("Canned Rice and Beef", 15, /obj/item/reagent_container/food/drinks/cans/food/upp/rice, VENDOR_ITEM_REGULAR),
		list("Canned Buckwheat and Pork", 15, /obj/item/reagent_container/food/drinks/cans/food/upp/buckwheat, VENDOR_ITEM_REGULAR),
		list("Canned Navy Pasta", 15, /obj/item/reagent_container/food/drinks/cans/food/upp/pasta, VENDOR_ITEM_REGULAR),
		list("Canned Vegetables", 15, /obj/item/reagent_container/food/drinks/cans/food/upp/vegetables, VENDOR_ITEM_REGULAR),
		list("UPP Biscuits", 50, /obj/item/reagent_container/food/snacks/wrapped/upp_biscuits, VENDOR_ITEM_REGULAR),
		list("Compact Can Opener", 10, /obj/item/tool/kitchen/can_opener/compact, VENDOR_ITEM_REGULAR),
		list("FLASKS", -1, null, null),
		list("Canteen", 15, /obj/item/reagent_container/food/drinks/flask/canteen, VENDOR_ITEM_REGULAR),
		list("Metal Flask", 15, /obj/item/reagent_container/food/drinks/flask, VENDOR_ITEM_REGULAR),
	)

/proc/bug_hunt_upp_uniforms(scale)
	var/list/products = list()
	var/list/um4_helmet
	for(var/list/product as anything in upp_squad_uniforms(scale))
		if(product[1] == "RESTRICTED BACKPACKS")
			continue
		if(product[3] == /obj/item/clothing/head/helmet/marine/veteran/UPP)
			um4_helmet = product
			continue
		products += list(product)
		switch(product[1])
			if("HEADWEAR")
				products += list(list("UL2 armored cap", 15, /obj/item/clothing/head/uppcap, VENDOR_ITEM_REGULAR))
			if("ARMOR")
				products += list(
					list("6B90 Naval Infantry Armor", floor(scale * 10), /obj/item/clothing/suit/storage/marine/faction/UPP/naval, VENDOR_ITEM_REGULAR),
					list("6B72-03 Light Armor", floor(scale * 10), /obj/item/clothing/suit/storage/marine/faction/UPP/support/naval, VENDOR_ITEM_REGULAR),
					list("6B82 Naval Infantry Helmet", floor(scale * 10), /obj/item/clothing/head/helmet/marine/veteran/UPP/naval, VENDOR_ITEM_REGULAR),
					um4_helmet,
					list("UM4-V Helmet", floor(scale * 10), /obj/item/clothing/head/helmet/marine/veteran/UPP/engi, VENDOR_ITEM_REGULAR),
					list("UH7 Heavy Helmet", floor(scale * 10), /obj/item/clothing/head/helmet/marine/veteran/UPP/heavy, VENDOR_ITEM_REGULAR),
				)
		switch(product[3])
			if(/obj/item/clothing/glasses/mgoggles/prescription)
				products += list(list("Prescription Glasses", product[2], /obj/item/clothing/glasses/regular/hipster, VENDOR_ITEM_REGULAR))
			if(/obj/item/device/radio/headset/distress/UPP)
				product[1] = "173rd Recon Headset"
				product[3] = /obj/item/device/radio/headset/distress/UPP/bug_hunt
			if(/obj/item/clothing/accessory/patch/upp)
				product[1] = "UPP Patch (Right Shoulder)"
				products += list(list("UPP Patch (Left Shoulder)", product[2], /obj/item/clothing/accessory/patch/upp/alt, VENDOR_ITEM_REGULAR))
			if(/obj/item/device/helmet_visor/medical/advanced)
				product[1] = "Advanced Medical Optic (SANITAR ONLY)"
			if(/obj/item/storage/belt/shotgun)
				product[1] = "Type 42 Shotgun Shell Loading Rig"
				product[3] = /obj/item/storage/belt/shotgun/upp
			if(/obj/item/storage/belt/gun/flaregun)
				product[2] = floor(scale * 5)
	return products + list(
		list("SPARE APPAREL", -1, null, null),
		list("UL4 Naval Infantry Beret", floor(scale * 15), /obj/item/clothing/head/uppcap/beret/naval, VENDOR_ITEM_REGULAR),
		list("Black Combat Boots", floor(scale * 15), /obj/item/clothing/shoes/marine/upp/black/knife, VENDOR_ITEM_REGULAR),
		list("Insulated Combat Gloves", floor(scale * 15), /obj/item/clothing/gloves/marine/insulated/black, VENDOR_ITEM_REGULAR),
		list("UPP Sapper Fatigues", floor(scale * 15), /obj/item/clothing/under/marine/veteran/UPP/engi, VENDOR_ITEM_REGULAR),
		list("UPP Medic Fatigues", floor(scale * 15), /obj/item/clothing/under/marine/veteran/UPP/medic, VENDOR_ITEM_REGULAR),
		list("UPP Operations Boilersuit", floor(scale * 15), /obj/item/clothing/under/marine/veteran/UPP/boiler, VENDOR_ITEM_REGULAR),
		list("PACKS AND LOAD-BEARING EQUIPMENT", -1, null, null),
		list("Field Satchel", floor(scale * 15), /obj/item/storage/backpack/marine/satchel, VENDOR_ITEM_REGULAR),
		list("Field Chestrig", floor(scale * 15), /obj/item/storage/backpack/marine/satchel/chestrig, VENDOR_ITEM_REGULAR),
		list("UPP Medical Pack", floor(scale * 15), /obj/item/storage/backpack/marine/medic/upp, VENDOR_ITEM_REGULAR),
		list("Medical Satchel", floor(scale * 15), /obj/item/storage/backpack/marine/satchel/medic, VENDOR_ITEM_REGULAR),
		list("Technician Backpack", floor(scale * 15), /obj/item/storage/backpack/marine/tech, VENDOR_ITEM_REGULAR),
		list("Technician Satchel", floor(scale * 15), /obj/item/storage/backpack/marine/satchel/tech, VENDOR_ITEM_REGULAR),
		list("Technician Welder Chestrig", floor(scale * 15), /obj/item/storage/backpack/marine/engineerpack/welder_chestrig, VENDOR_ITEM_REGULAR),
		list("Technician Welder-Satchel", floor(scale * 2), /obj/item/storage/backpack/marine/engineerpack/satchel, VENDOR_ITEM_REGULAR),
		list("UPP Shotgun Scabbard", floor(scale * 5), /obj/item/storage/large_holster/m37/upp, VENDOR_ITEM_REGULAR),
		list("UPP SMG Holster", floor(scale * 15), /obj/item/storage/large_holster/m39/upp, VENDOR_ITEM_REGULAR),
		list("UPP SMG Holster Rig", floor(scale * 10), /obj/item/storage/belt/gun/m39/upp, VENDOR_ITEM_REGULAR),
		list("Type 46 Grenade Rig", floor(scale * 10), /obj/item/storage/belt/grenade/upp, VENDOR_ITEM_REGULAR),
		list("Knife Rig (Full)", floor(scale * 15), /obj/item/storage/belt/knifepouch, VENDOR_ITEM_REGULAR),
		list("Leg Pouch", 1, /obj/item/clothing/accessory/storage/black_vest/leg_pouch, VENDOR_ITEM_REGULAR),
		list("Black Leg Pouch", 1, /obj/item/clothing/accessory/storage/black_vest/black_leg_pouch, VENDOR_ITEM_REGULAR),
		list("Black Webbing", floor(scale * 2), /obj/item/clothing/accessory/storage/webbing/black, VENDOR_ITEM_REGULAR),
		list("FIELD ELECTRONICS", -1, null, null),
		list("UPP Squad Optic", floor(scale * 15), /obj/item/device/helmet_visor/upp, VENDOR_ITEM_REGULAR),
		list("Overwatch Camera", floor(scale * 2), /obj/item/device/overwatch_camera, VENDOR_ITEM_REGULAR),
	)

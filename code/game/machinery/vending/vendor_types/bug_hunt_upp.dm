/obj/structure/machinery/cm_vending/proc/configure_bug_hunt_upp()
	var/clothing_rack = istype(src, /obj/structure/machinery/cm_vending/clothing)
	if(!clothing_rack && !istype(src, /obj/structure/machinery/cm_vending/gear))
		return
	var/role = length(vendor_role) ? vendor_role[1] : null
	if(type == /obj/structure/machinery/cm_vending/clothing/marine/bug_hunt)
		role = JOB_SQUAD_MARINE
	else if(type == /obj/structure/machinery/cm_vending/clothing/senior_officer/bug_hunt)
		role = JOB_XO
	var/preset_type = GLOB.bug_hunt_upp_presets[role]
	var/datum/equipment_preset/preset = GLOB.equipment_presets.gear_path_presets_list[preset_type]
	if(!preset)
		return
	platoon_products = bug_hunt_upp_role_products(preset)
	if(clothing_rack)
		vend_flags &= ~VEND_UNIFORM_RANKS
		if(role != JOB_CO)
			platoon_products = bug_hunt_upp_field_equipment(platoon_products, role)
	var/rack_type = clothing_rack ? "Equipment" : "Gear"
	name = "\improper UnionAraratCorp [preset.manifest_title] [rack_type] Rack"
	desc = "An automated rack dispensing [lowertext(rack_type)] to the UPP's 173rd Airborne Reconnaissance."
	vendor_theme = VENDOR_THEME_UPP

/obj/structure/machinery/cm_vending/clothing/dress/configure_bug_hunt_upp()
	name = "\improper UnionAraratCorp Commander Uniform Closet"
	desc = "An automated closet that dispenses the commander's authorized UPP uniforms."
	vendor_theme = VENDOR_THEME_UPP

/obj/structure/machinery/cm_vending/own_points/experimental_tools/configure_bug_hunt_upp()
	name = "\improper UnionAraratCorp Experimental Tools Vendor"
	desc = "An automated rack of experimental tools for the UPP platoon's synthetic."
	vendor_theme = VENDOR_THEME_UPP

/obj/structure/machinery/cm_vending/sorted/configure_bug_hunt_upp()
	if(configure_bug_hunt_upp_support())
		return
	switch(type)
		if(/obj/structure/machinery/cm_vending/sorted/cargo_guns, /obj/structure/machinery/cm_vending/sorted/cargo_guns/bug_hunt)
			name = "\improper UnionAraratCorp Armaments Vendor"
			desc = "A requisitions rack of firearms, explosives and field equipment for UPP personnel."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_armaments)
		if(/obj/structure/machinery/cm_vending/sorted/cargo_guns/squad)
			name = "\improper UnionAraratCorp Squad Utility Vendor"
			desc = "A squad supply rack for tools, rations and field equipment."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_squad_utilities)
		if(/obj/structure/machinery/cm_vending/sorted/cargo_guns/squad_prep/bug_hunt)
			name = "\improper UnionAraratCorp Squad Weapons Rack"
			desc = "A rack of firearms and ammunition for UPP personnel."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_squad_weapons)
		if(/obj/structure/machinery/cm_vending/sorted/cargo_guns/squad_prep/dropship)
			name = "\improper UD-6 UPP Armory"
			desc = "The Omaha's onboard supply rack of UPP firearms and ammunition."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_dropship_weapons)
		if(/obj/structure/machinery/cm_vending/sorted/cargo_ammo, /obj/structure/machinery/cm_vending/sorted/cargo_ammo/bug_hunt)
			name = "\improper UnionAraratCorp Ammunition Vendor"
			desc = "A supply rack for ammunition used by the UPP platoon."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_ammunition)
		if(/obj/structure/machinery/cm_vending/sorted/cargo_ammo/squad)
			name = "\improper UnionAraratCorp Squad Ammunition Vendor"
			desc = "A squad supply rack for specialist and support ammunition."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_squad_ammunition)
		if(/obj/structure/machinery/cm_vending/sorted/attachments, /obj/structure/machinery/cm_vending/sorted/attachments/bug_hunt)
			name = "\improper UnionAraratCorp Attachments Vendor"
			desc = "A requisitions rack of weapon attachments for UPP personnel."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_armory_products)
		if(/obj/structure/machinery/cm_vending/sorted/attachments/squad)
			name = "\improper UnionAraratCorp Squad Attachments Vendor"
			desc = "A squad supply rack of weapon attachments for UPP personnel."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_armory_products)
		if(/obj/structure/machinery/cm_vending/sorted/uniform_supply/squad_prep/bug_hunt)
			name = "\improper UnionAraratCorp Surplus Uniform Vendor"
			desc = "A supply rack of spare UPP uniforms and field equipment."
			upp_platoon_catalog = GLOBAL_PROC_REF(bug_hunt_upp_uniforms)
		else
			return
	vendor_theme = VENDOR_THEME_UPP

/proc/bug_hunt_upp_squad_utilities(scale, list/products)
	for(var/list/product as anything in products)
		switch(product[3])
			if(/obj/item/storage/box/mre)
				product[1] = "UPP Individual Food Ration"
				product[3] = /obj/item/storage/box/mre/upp
			if(/obj/item/ammo_box/magazine/misc/mre)
				product[1] = "Box of UPP Rations"
				product[3] = /obj/item/ammo_box/magazine/misc/mre/upp
	products += list(list("R-559 'Bagulnik' Radio Telephone Pack", floor(scale * 2), /obj/item/storage/backpack/marine/satchel/rto/upp_net, VENDOR_ITEM_REGULAR))
	return products

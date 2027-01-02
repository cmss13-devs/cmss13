/datum/supply_packs/upp/sandbags
	name = "UPP empty sandbags crate (x50)"
	contains = list(/obj/item/stack/sandbags_empty/full)
	cost = 20
	containertype = /obj/structure/closet/crate/supply
	containername = "empty sandbags crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/sandbagskit
	name = "UPP sandbags construction kit (sandbags x50, etool x2)"
	contains = list(
		/obj/item/stack/sandbags_empty/full,
		/obj/item/tool/shovel/etool,
		/obj/item/tool/shovel/etool,
	)
	cost = 30
	containertype = /obj/structure/closet/crate/supply
	containername = "sandbags construction kit"
	group = "UPP Engineering"

/datum/supply_packs/upp/metal
	name = "UPP metal sheets (x50)"
	contains = list(/obj/item/stack/sheet/metal/large_stack)
	cost = 20
	containertype = /obj/structure/closet/crate/supply
	containername = "metal sheets crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/plas
	name = "UPP plasteel sheets (x40)"
	contains = list(/obj/item/stack/sheet/plasteel/med_large_stack)
	cost = 30
	containertype = /obj/structure/closet/crate/supply
	containername = "plasteel sheets crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/glass
	name = "UPP glass sheets (x50)"
	contains = list(/obj/item/stack/sheet/glass/large_stack)
	cost = 20
	containertype = /obj/structure/closet/crate/supply
	containername = "glass sheets crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/wood50
	name = "UPP wooden planks (x50)"
	contains = list(/obj/item/stack/sheet/wood/large_stack)
	cost = 20
	containertype = /obj/structure/closet/crate/supply
	containername = "wooden planks crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/folding_barricades
	name = "UPP Folding Barricades (x3)"
	contains = list(
		/obj/item/stack/folding_barricade/three/upp,
	)
	cost = 20
	containertype = /obj/structure/closet/crate/supply
	containername = "folding barricades crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/smescoil
	name = "UPP superconducting magnetic coil crate (x1)"
	contains = list(/obj/item/stock_parts/smes_coil)
	cost = 30
	containertype = /obj/structure/closet/crate/construction
	containername = "superconducting magnetic coil crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/flashlights
	name = "UPP Flashlights (x8)"
	contains = list(
		/obj/item/ammo_box/magazine/misc/flashlight,
	)
	cost = 10
	containertype = /obj/structure/closet/crate/supply
	containername = "flashlights crate"
	group = "UPP Engineering"

/datum/supply_packs/upp/batteries
	name = "UPP High-Capacity Power Cells (x8)"
	contains = list(
		/obj/item/ammo_box/magazine/misc/power_cell,
	)
	cost = 10
	containertype = /obj/structure/closet/crate/supply
	containername = "battery crate"
	group = "UPP Engineering"

/obj/item/ammo_magazine/hardpoint/towlauncher
	name = "TOW Launcher Magazine"
	icon = 'icons/obj/items/weapons/guns/ammo_by_faction/event.dmi'
	desc = "A secondary armament rocket magazine."
	caliber = "rocket" //correlates to any rocket mags
	icon_state = "quad_rocket"
	w_class = SIZE_LARGE
	default_ammo = /datum/ammo/rocket/ap/tank_towlauncher
	max_rounds = 5
	gun_type = /obj/item/hardpoint/secondary/towlauncher

/obj/item/ammo_magazine/hardpoint/towlauncher/hj35
	name = "HJ-35 Launcher Magazine"
	desc = "A magazine of three missiles for the UPP HJ-35 launcher."
	icon = 'icons/obj/items/weapons/guns/ammo_by_faction/UPP/vehicles.dmi'
	icon_state = "hj35"
	default_ammo = /datum/ammo/rocket/ap/tank_towlauncher/hj35
	max_rounds = 3
	gun_type = /obj/item/hardpoint/secondary/towlauncher/hj35

/obj/item/ammo_magazine/hardpoint/turret_smoke
	name = "Turret Smoke Screen Magazine"
	desc = "A smoke grenades magazine used by tank turret."
	caliber = "grenade"
	icon = 'icons/obj/items/weapons/guns/ammo_by_faction/USCM/vehicles.dmi'
	icon_state = "slauncher_1"
	w_class = SIZE_LARGE
	default_ammo = /datum/ammo/grenade_container/smoke
	max_rounds = 10
	gun_type = /obj/item/hardpoint/holder/tank_turret

/obj/item/ammo_magazine/hardpoint/turret_smoke/update_icon()
	icon_state = "slauncher_[current_rounds <= 0 ? "0" : "1"]"

/obj/item/ammo_magazine/hardpoint/turret_smoke/upp
	name = "ZSL-68 Smoke Screen Magazine"
	desc = "A magazine of smoke grenades for the ZSL-68 turret."
	icon = 'icons/obj/items/weapons/guns/ammo_by_faction/UPP/vehicles.dmi'
	icon_state = "upp_slauncher_1"
	default_ammo = /datum/ammo/grenade_container/smoke/upp
	gun_type = /obj/item/hardpoint/holder/tank_turret/upp

/obj/item/ammo_magazine/hardpoint/turret_smoke/upp/update_icon()
	icon_state = "upp_slauncher_[current_rounds > 0]"

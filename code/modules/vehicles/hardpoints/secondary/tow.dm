/obj/item/hardpoint/secondary/towlauncher
	name = "\improper TOW Launcher"
	desc = "A secondary weapon for tanks that shoots rockets. It loads multiple rockets at once."

	icon_state = "tow_launcher"
	disp_icon = "tank"
	disp_icon_state = "towlauncher"

	health = 500
	firing_arc = 60

	ammo = new /obj/item/ammo_magazine/hardpoint/towlauncher
	max_clips = 1

	px_offsets = list(
		"1" = list(1, 10),
		"2" = list(-1, 5),
		"4" = list(0, 0),
		"8" = list(0, 18),
	)

	muzzle_flash_pos = list(
		"1" = list(8, -1),
		"2" = list(-8, -16),
		"4" = list(5, -8),
		"8" = list(-5, 10),
	)

	scatter = 4
	fire_delay = 15.0 SECONDS

/obj/item/hardpoint/secondary/towlauncher/hj35
	name = "\improper HJ-35 Launcher"
	desc = "A turret-mounted, three-round missile launcher for UPP armored vehicles."
	icon = 'icons/obj/vehicles/hardpoints/uppapc.dmi'
	icon_state = "hj35launcher"
	disp_icon = "uppapc"
	disp_icon_state = "apc_hj35"
	px_offsets = null

	allowed_seat = VEHICLE_DRIVER
	health = 2000
	firing_arc = 120
	ammo = new /obj/item/ammo_magazine/hardpoint/towlauncher/hj35
	fire_delay = 5 SECONDS

	use_muzzle_flash = TRUE
	angle_muzzleflash = FALSE
	muzzle_flash_pos = list(
		"1" = list(0, 18),
		"2" = list(32, -14),
		"4" = list(32, 16),
		"8" = list(2, -12),
	)

/obj/item/hardpoint/secondary/towlauncher/hj35/set_bullet_traits()
	..()
	LAZYADD(traits_to_give, list(
		BULLET_TRAIT_ENTRY(/datum/element/bullet_trait_iff),
		BULLET_TRAIT_ENTRY_ID("vehicles", /datum/element/bullet_trait_damage_boost, 350, GLOB.damage_boost_vehicles),
	))


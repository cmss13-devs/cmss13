/obj/item/hardpoint/holder/tank_turret
	name = "\improper M34A2-A Multipurpose Turret"
	desc = "The centerpiece of the tank. Designed to support quick installation and deinstallation of various tank weapon modules. Has inbuilt smoke screen deployment system."

	icon = 'icons/obj/vehicles/tank.dmi'
	icon_state = "tank_turret_0"
	disp_icon = "tank"
	disp_icon_state = "tank_turret"
	activation_sounds = list('sound/weapons/vehicles/smokelauncher_fire.ogg')
	pixel_x = -48
	pixel_y = -48

	density = TRUE //come on, it's huge

	activatable = TRUE

	ammo = new /obj/item/ammo_magazine/hardpoint/turret_smoke
	max_clips = 2
	use_muzzle_flash = FALSE

	w_class = SIZE_MASSIVE
	density = TRUE
	anchored = TRUE

	allowed_seat = VEHICLE_DRIVER

	slot = HDPT_TURRET

	// big beefy chonk of metal
	health = 450
	damage_multiplier = 0.05

	accepted_hardpoints = list(
		// primaries
		/obj/item/hardpoint/primary/flamer,
		/obj/item/hardpoint/primary/cannon,
		/obj/item/hardpoint/primary/minigun,
		/obj/item/hardpoint/primary/autocannon,
		// secondaries
		/obj/item/hardpoint/secondary/small_flamer,
		/obj/item/hardpoint/secondary/towlauncher,
		/obj/item/hardpoint/secondary/m56cupola,
		/obj/item/hardpoint/secondary/grenade_launcher,
	)

	hdpt_layer = HDPT_LAYER_TURRET
	px_offsets = list(
		"1" = list(0, -10),
		"2" = list(0, 10),
		"4" = list(-10, 0),
		"8" = list(10, 0),
	)

	var/gyro = FALSE
	var/smoke_screen_name = "M34A2-A Turret Smoke Screen"

	// How long the windup is before the turret rotates
	var/rotation_windup = 1.5 SECONDS
	// Used during the windup
	var/rotating = FALSE

	scatter = 4
	gun_firemode = GUN_FIREMODE_BURSTFIRE
	gun_firemode_list = list(
		GUN_FIREMODE_BURSTFIRE,
	)
	burst_amount = 2
	burst_delay = 1.0 SECONDS
	extra_delay = 13.0 SECONDS

/obj/item/hardpoint/holder/tank_turret/update_icon()
	icon_state = "[disp_icon_state]_[health <= 0]"
	..()

/obj/item/hardpoint/holder/tank_turret/get_icon_image(x_offset, y_offset, new_dir)
	var/image/turret = image(icon = disp_icon, icon_state = "[disp_icon_state]_[health <= 0]", pixel_x = x_offset, pixel_y = y_offset, dir = new_dir)
	if(health < initial(health))
		var/image/damage_overlay = image(icon, icon_state = "damaged_turret")
		damage_overlay.alpha = 255 * (1 - (health / initial(health)))
		turret.overlays += damage_overlay
	return turret

// no picking this big beast up
/obj/item/hardpoint/holder/tank_turret/attack_hand(mob/user)
	return

/obj/item/hardpoint/holder/tank_turret/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/powerloader_clamp))
		var/obj/item/powerloader_clamp/PC = I
		if(!PC.linked_powerloader)
			qdel(PC)
			return TRUE

		if(health < 1)
			visible_message(SPAN_WARNING("\The [src] disintegrates into useless pile of scrap under the damage it suffered!"))
			qdel(src)
			return TRUE

		PC.grab_object(user, src, "vehicle_module", 'sound/machines/hydraulics_2.ogg')
		update_icon()
		return TRUE
	..()


/obj/item/hardpoint/holder/tank_turret/get_tgui_info()
	var/list/data = ..()
	data.Insert(1, list(list(
		"name" = smoke_screen_name,
		"health" = health <= 0 ? null : floor(get_integrity_percent()),
		"uses_ammo" = TRUE,
		"current_rounds" = ammo.current_rounds / 2,
		"max_rounds" = ammo.max_rounds / 2,
		"mags" = LAZYLEN(backup_clips),
		"max_mags" = max_clips,
	)))
	return data

//gyro ON locks the turret in one direction, OFF will make turret turning when tank turns
/obj/item/hardpoint/holder/tank_turret/proc/toggle_gyro(mob/user)
	if(health <= 0)
		to_chat(user, SPAN_WARNING("\The [src]'s stabilization systems are busted!"))
		return

	gyro = !gyro
	to_chat(user, SPAN_NOTICE("You toggle \the [src]'s gyroscopic stabilizer [gyro ? "ON" :"OFF"]."))

/obj/item/hardpoint/holder/tank_turret/proc/user_rotation(mob/user, deg)
	// no rotating a broken turret
	if(health <= 0)
		return

	if(rotating)
		return

	rotating = TRUE
	to_chat(user, SPAN_NOTICE("You begin rotating the turret towards the [dir2text(turn(dir,deg))]."))

	var/completed = do_after(user, rotation_windup, INTERRUPT_ALL, BUSY_ICON_GENERIC, src, INTERRUPT_DIFF_LOC)
	rotating = FALSE
	if(!completed || health <= 0 || !owner?.get_mob_seat(user))
		return

	rotate(deg, override_gyro = TRUE)
	owner.update_icon()

/obj/item/hardpoint/holder/tank_turret/rotate(deg, override_gyro = FALSE)
	if(gyro && !override_gyro)
		return

	..(deg)

	var/obj/item/hardpoint/support/artillery_module/artillery = locate() in owner.hardpoints
	if(!artillery?.is_active)
		return
	var/mob/gunner = owner.seats[VEHICLE_GUNNER]
	if(gunner?.client)
		gunner.client.change_view(artillery.view_buff, src)
		artillery.offset_view(gunner.client, dir)

/obj/item/hardpoint/holder/tank_turret/try_fire(atom/target, mob/living/user, params)
	var/turf/L
	var/turf/R
	switch(owner.dir)
		if(NORTH)
			L = locate(owner.x - 2, owner.y + 4, owner.z)
			R = locate(owner.x + 2, owner.y + 4, owner.z)
		if(SOUTH)
			L = locate(owner.x + 2, owner.y - 4, owner.z)
			R = locate(owner.x - 2, owner.y - 4, owner.z)
		if(EAST)
			L = locate(owner.x + 4, owner.y + 2, owner.z)
			R = locate(owner.x + 4, owner.y - 2, owner.z)
		else
			L = locate(owner.x - 4, owner.y + 2, owner.z)
			R = locate(owner.x - 4, owner.y - 2, owner.z)

	if(shots_fired)
		target = R
	else
		target = L

	return ..()

/obj/item/hardpoint/holder/tank_turret/upp
	name = "\improper ZSL-68 Turret"
	desc = "The BM-7 Universal Equipment Module is a remotely controlled turret developed by Ukraine and China for the ZSL-68. It includes a pair of smoke grenade launchers."
	icon = 'icons/obj/vehicles/uppapc.dmi'
	icon_state = "apc_turret_0"
	disp_icon = "uppapc"
	disp_icon_state = "apc_turret"
	pixel_x = -65
	pixel_y = -65

	health = 1500
	rotation_windup = 0.5 SECONDS
	accepted_hardpoints = list(
		/obj/item/hardpoint/primary/minigun/gshk,
		/obj/item/hardpoint/secondary/towlauncher/hj35,
	)
	px_offsets = list(
		"1" = list(0, 10),
		"2" = list(0, 10),
		"4" = list(0, 27),
		"8" = list(0, 27),
	)

	smoke_screen_name = "ZSL-68 Turret Smoke Screen"
	ammo = new /obj/item/ammo_magazine/hardpoint/turret_smoke/upp
	max_clips = 5
	scatter = 2
	extra_delay = 5 SECONDS

/obj/item/hardpoint/holder/tank_turret/upp/set_bullet_traits()
	..()
	LAZYADD(traits_to_give, list(
		BULLET_TRAIT_ENTRY(/datum/element/bullet_trait_iff),
	))

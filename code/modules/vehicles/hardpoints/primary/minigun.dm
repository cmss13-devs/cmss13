/obj/item/hardpoint/primary/minigun
	name = "\improper LTAA-AP Minigun"
	desc = "A primary LTAA Minigun utilizing AP ammo for tanks. Its six barrels are heavy and take a bit to fully spin up."

	icon_state = "ltaaap_minigun"
	disp_icon = "tank"
	disp_icon_state = "ltaaap_minigun"

	health = 350
	firing_arc = 90

	ammo = new /obj/item/ammo_magazine/hardpoint/ltaaap_minigun
	max_clips = 1

	px_offsets = list(
		"1" = list(0, 21),
		"2" = list(0, -32),
		"4" = list(32, 0),
		"8" = list(-32, 0),
	)

	muzzle_flash_pos = list(
		"1" = list(0, 57),
		"2" = list(0, -67),
		"4" = list(77, 0),
		"8" = list(-77, 0),
	)

	scatter = 18 //base scatter, modified by stake_delay_mult
	gun_firemode = GUN_FIREMODE_AUTOMATIC
	gun_firemode_list = list(
		GUN_FIREMODE_AUTOMATIC,
	)
	fire_delay = 0.7 SECONDS //base fire rate, modified by stage_delay_mult

	activation_sounds = list('sound/weapons/gun_minigun.ogg')
	/// Active firing time to reach max spin_stage.
	var/spinup_time = 10 SECONDS
	/// Whether the grouping tightens as the barrels spin up.
	var/reduce_scatter_on_spinup = TRUE
	/// Grace period before losing spin_stage.
	var/spindown_grace_time = 2 SECONDS
	COOLDOWN_DECLARE(spindown_grace_cooldown)
	/// Cooldown time to reach min spin_stage.
	var/spindown_time = 3 SECONDS
	/// Index of stage_rate.
	var/spin_stage = 1
	/// Shots fired per fire_delay at a particular spin_stage.
	var/list/stage_rate = list(1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 5)
	/// Fire delay multiplier for current spin_stage.
	var/stage_delay_mult = 1
	/// When it was last fired, related to world.time.
	var/last_fired = 0

/obj/item/hardpoint/primary/minigun/set_fire_delay(value)
	fire_delay = value
	SEND_SIGNAL(src, COMSIG_GUN_AUTOFIREDELAY_MODIFIED, fire_delay * stage_delay_mult, scatter * stage_delay_mult)

/obj/item/hardpoint/primary/minigun/set_fire_cooldown()
	calculate_stage_delay_mult() //needs to check grace_cooldown before refreshed
	last_fired = world.time
	COOLDOWN_START(src, spindown_grace_cooldown, spindown_grace_time)
	COOLDOWN_START(src, fire_cooldown, fire_delay * stage_delay_mult)

/obj/item/hardpoint/primary/minigun/proc/calculate_stage_delay_mult()
	var/stage_rate_len = length(stage_rate)
	var/delta_time = world.time - last_fired

	var/old_spin_stage = spin_stage
	if(auto_firing || burst_firing) //spinup if continuing fire
		var/delta_stage = delta_time * (stage_rate_len - 1)
		spin_stage += delta_stage / spinup_time
	else if(COOLDOWN_FINISHED(src, spindown_grace_cooldown)) //spindown if initiating fire after grace
		var/delta_stage = (delta_time - spindown_grace_time) * (stage_rate_len - 1)
		spin_stage -= delta_stage / spindown_time
	else
		return
	spin_stage = clamp(spin_stage, 1, stage_rate_len)

	var/old_stage_rate = stage_rate[floor(old_spin_stage)]
	var/new_stage_rate = stage_rate[floor(spin_stage)]

	if(old_stage_rate != new_stage_rate)
		stage_delay_mult = 1 / new_stage_rate
		if(reduce_scatter_on_spinup)
			scatter = initial(scatter) * stage_delay_mult
		SEND_SIGNAL(src, COMSIG_GUN_AUTOFIREDELAY_MODIFIED, fire_delay * stage_delay_mult)

/obj/item/hardpoint/primary/minigun/set_bullet_traits()
	LAZYADD(traits_to_give, list(
		BULLET_TRAIT_ENTRY(/datum/element/bullet_trait_iff)
	))

/obj/item/hardpoint/primary/minigun/gshk
	name = "\improper GShK-5000.K Minigun"
	desc = "An electrically driven rotary gun adapted from a man-portable design. The GShK-5000.K provides sustained anti-personnel fire from a vehicle mount."
	icon = 'icons/obj/vehicles/hardpoints/uppapc.dmi'
	icon_state = "apc_minigun"
	disp_icon = "uppapc"
	disp_icon_state = "apc_minigun"
	px_offsets = null

	allowed_seat = VEHICLE_DRIVER
	health = 1000
	ammo = new /obj/item/ammo_magazine/hardpoint/ltaaap_minigun/gshk
	max_clips = 2
	scatter = 3
	fire_delay = 0.2 SECONDS
	spinup_time = 8 SECONDS
	reduce_scatter_on_spinup = FALSE

	use_muzzle_flash = TRUE
	angle_muzzleflash = FALSE
	muzzle_flash_pos = list(
		"1" = list(16, 40),
		"2" = list(16, -40),
		"4" = list(56, 0),
		"8" = list(-24, 0),
	)

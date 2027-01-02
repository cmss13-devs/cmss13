#define CODEX_ARMOR_MAX 50
#define CODEX_ARMOR_STEP 5

/obj/item/weapon/gun
	name = "gun"
	desc = "It's a gun. It's pretty terrible, though."
	icon_state = ""
	item_state = "gun"
	pickup_sound = "gunequip"
	drop_sound = "gunrustle"
	pickupvol = 7
	dropvol = 15
	matter = null
	w_class = SIZE_MEDIUM //Guns generally have their own unique levels.
	throwforce = 5
	throw_speed = SPEED_VERY_FAST
	throw_range = 5
	force = 5
	attack_verb = null
	item_icons = list(
		WEAR_WAIST = 'icons/mob/humans/onmob/clothing/belts/guns.dmi',
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/misc_weapons_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/weapons/guns/misc_weapons_righthand.dmi',
		)
	flags_atom = FPRINT|QUICK_DRAWABLE|CONDUCT
	flags_item = TWOHANDED
	light_system = DIRECTIONAL_LIGHT

	///A custom mouse pointer icon to use when wielded
	var/mouse_pointer = 'icons/effects/mouse_pointer/rifle_mouse.dmi'

	var/accepted_ammo = list()
	///Determines what kind of bullet is created when the gun is unloaded - used to match rounds to magazines. Set automatically when reloading. Can be used in a list.
	var/list/caliber
	var/muzzle_flash = "muzzle_flash"
	///muzzle flash brightness
	var/muzzle_flash_lum = 3
	///Color of the muzzle flash light effect.
	var/muzzle_flash_color = COLOR_VERY_SOFT_YELLOW

	var/fire_sound = 'sound/weapons/Gunshot.ogg'
	/// If fire_sound is null, it will pick a sound from the list here instead.
	var/list/fire_sounds = list('sound/weapons/Gunshot.ogg', 'sound/weapons/gun_uzi.ogg')
	var/firesound_volume = 60 //Volume of gunshot, adjust depending on volume of shot
	///Does our gun have a unique empty mag sound? If so use instead of pitch shifting.
	var/fire_rattle = null
	var/unload_sound = 'sound/weapons/flipblade.ogg'
	var/empty_sound = 'sound/weapons/smg_empty_alarm.ogg'
	/// Sound for when you try to shoot but the gun is empty.
	var/list/dry_fire_sound = list('sound/weapons/gun_empty.ogg')
	/// We don't want these for guns that don't have them.
	var/reload_sound = null
	var/cocked_sound = null
	///world.time value, to prevent COCK COCK COCK COCK
	var/cock_cooldown = 0
	///Delay before we can cock again, in tenths of seconds
	var/cock_delay = 30

	/**How the bullet will behave once it leaves the gun, also used for basic bullet damage and effects, etc.
	Ammo will be replaced on New() for things that do not use mags.**/
	var/datum/ammo/ammo = null
	///What is currently in the chamber. Most guns will want something in the chamber upon creation.
	var/obj/projectile/in_chamber = null
	/*Ammo mags may or may not be internal, though the difference is a few additional variables. If they are not internal, don't call
	on those unique vars. This is done for quicker pathing. Just keep in mind most mags aren't internal, though some are.
	This is also the default magazine path loaded into a projectile weapon for reverse lookups on New(). Leave this null to do your own thing.*/
	var/obj/item/ammo_magazine/internal/current_mag = null

	//Basic stats.
	///Multiplier. Increased and decreased through attachments. Multiplies the projectile's accuracy by this number.
	var/accuracy_mult = 0
	///Multiplier. Increased and decreased through attachments. Multiplies the projectile's damage by this number.
	var/damage_mult = 1
	///Multiplier. Increased and decreased through attachments. Multiplies the projectile's damage bleed (falloff) by this number.
	var/damage_falloff_mult = 1
	///Multiplier. Increased and decreased through attachments. Multiplies the projectile's damage bleed (buildup) by this number.
	var/damage_buildup_mult = 1
	///Screen shake when the weapon is fired.
	var/recoil = 0
	///How much the bullet scatters when fired.
	var/scatter = 0
	///How much scatter is modified for bonus projectiles. Mainly used for shotguns.
	var/bonus_proj_scatter = 0
	/// Added velocity to fired bullet.
	var/velocity_add = 0
	///Multiplier. Increases or decreases how much bonus scatter is added with each bullet during burst fire (wielded only).
	var/burst_scatter_mult = 4

	///Modifier for how far the weapon's projectile can travel before it disappears.
	var/projectile_max_range_add = 0
	///What minimum range the weapon deals full damage, builds up the closer you get. 0 for no minimum.
	var/effective_range_min = 0
	///What maximum range the weapon deals full damage, tapers off using damage_falloff after hitting this value. 0 for no maximum.
	var/effective_range_max = 0

	///Multiplier. Increased and decreased through attachments. Multiplies the projectile's accuracy when unwielded by this number.
	var/accuracy_mult_unwielded = 1
	///Multiplier. Increased and decreased through attachments. Multiplies the gun's recoil when unwielded by this number.
	var/recoil_unwielded = 0
	///Multiplier. Increased and decreased through attachments. Multiplies the projectile's scatter when the gun is unwielded by this number.
	var/scatter_unwielded = 0

	///Multiplier. Increased and decreased through attachments. Multiplies the accuracy/scatter penalty of the projectile when firing onehanded while moving.
	var/movement_onehanded_acc_penalty_mult = 5 //Multiplier. Increased and decreased through attachments. Multiplies the accuracy/scatter penalty of the projectile when firing onehanded while moving.

	///For regular shots, how long to wait before firing again. Use modify_fire_delay and set_fire_delay instead of modifying this on the fly
	VAR_PROTECTED/fire_delay = 0
	///When it was last fired, related to world.time.
	var/last_fired = 0

	///Self explanatory. How much does aiming (wielding the gun) slow you
	var/aim_slowdown = 0
	///How long between wielding and firing in tenths of seconds
	var/wield_delay = WEAPON_DELAY_FAST
	///Storing value for wield delay.
	var/wield_time = 0
	///Storing value for guaranteed delay
	var/guaranteed_delay_time = 0
	///Storing value for how long pulling a gun takes before you can use it
	var/pull_time = 0

	///Determines what happens when you fire a gun before its wield or pull time has finished. This one is extra scatter and an acc. malus.
	var/delay_style = WEAPON_DELAY_SCATTER_AND_ACCURACY

	//Burst fire.
	///How many shots can the weapon shoot in burst? Anything less than 2 and you cannot toggle burst. Use modify_burst_amount and set_burst_amount instead of modifying this
	VAR_PROTECTED/burst_amount = 1
	///The delay in between shots. Lower = less delay = faster. Use modify_burst_delay and set_burst_delay instead of modifying this
	VAR_PROTECTED/burst_delay = 1
	///When burst-firing, this number is extra time before the weapon can fire again. Depends on number of rounds fired.
	var/extra_delay = 0
	///When PB burst firing and handing off to /fire after a target moves out of range, this is how many bullets have been fired.
	var/PB_burst_bullets_fired = 0

	// Full auto
	///Whether or not the gun is firing full-auto
	var/fa_firing = FALSE
	///How many full-auto shots to get to max scatter?
	var/fa_scatter_peak = 4
	///How bad does the scatter get on full auto?
	var/fa_max_scatter = 6.5

	///Used to determine if you can target multiple people.
	var/automatic = 0
	///So that it doesn't spam them with the fact they cannot hit them.
	var/tmp/told_cant_shoot = 0

	//Attachments.
	///List of all current attachments on the gun.
	var/list/attachments = list()
	///List of overlays so we can switch them in an out, instead of using Cut() on overlays.
	var/attachable_overlays[] = null
	///Is a list, see examples of from the other files. Initiated on New() because lists don't initial() properly.
	var/attachable_offset[] = null
	///Must be the exact path to the attachment present in the list. Empty list for a default.
	var/list/attachable_allowed = list()
	///Chance for random attachments to spawn in general.
	var/random_spawn_chance = 50
	///Chance for random spawn to give this gun a rail attachment.
	var/random_rail_chance = 100
	//Used when a gun will have a chance to spawn with attachments.
	var/list/random_spawn_rail = list()
	///Chance for random spawn to give this gun a muzzle attachment.
	var/random_muzzle_chance = 100
	///Used when a gun will have a chance to spawn with attachments.
	var/list/random_spawn_muzzle = list()
	///Chance for random spawn to give this gun a underbarrel attachment.
	var/random_under_chance = 100
	///Used when a gun will have a chance to spawn with attachments.
	var/list/random_spawn_under = list()
	///Chance for random spawn to give this gun a stock attachment.
	var/random_stock_chance = 100
	///Used when a gun will have a chance to spawn with attachments.
	var/list/random_spawn_stock = list()
	///Chance for random spawn to give this gun a cosmetic attachment.
	var/random_cosmetic_chance = 100
	///Used when a gun will have a chance to spawn with attachments.
	var/list/random_spawn_cosmetic = list()
	///This will link to one of the attachments, or remain null.
	var/obj/item/attachable/attached_gun/active_attachable = null
	///What attachments this gun starts with THAT CAN BE REMOVED. Important to avoid nuking the attachments on restocking! Added on New()
	var/list/starting_attachment_types = null

	var/flags_gun_features = GUN_AUTO_EJECTOR|GUN_CAN_POINTBLANK|GUN_AUTO_EJECT_CASINGS
	///Only guns of the same category can be fired together while dualwielding.
	var/gun_category
	var/rail_light_stowed = FALSE // This is set to true when the weapon is in the suit storage slot or back slot to dim the attached rail flashlight

	///the default gun icon_state. change to reskin the gun
	var/base_gun_icon
	/// whether gun has icon state of (base_gun_icon)_e
	var/has_empty_icon = TRUE
	/// whether gun has icon state of (base_gun_icon)_o
	var/has_open_icon = FALSE
	var/bonus_overlay_x = 0
	var/bonus_overlay_y = 0

	/// How much recoil_buildup is lost per second. Builds up as time passes, and is set to 0 when a single shot is fired
	var/recoil_loss_per_second = 10
	/// The recoil on a dynamic recoil gun
	var/recoil_buildup = 0

	///The limit at which the recoil on a gun can reach. Usually the maximum value
	var/recoil_buildup_limit = 0

	var/last_recoil_update = 0

	var/auto_retrieval_slot

	/** An assoc list in the format list(/datum/element/bullet_trait_to_give = list(...args))
	that will be given to a projectile with the current ammo datum**/
	var/list/list/traits_to_give

	/**
	* The group or groups of the gun where a fire delay is applied and the delays applied to each group when the gun is dropped
	* after being fired
	*
	* Guns with this var set will apply the gun's remaining fire delay to any other guns in the same group
	*
	* Set as null (does not apply any fire delays to any other gun group) or a list of fire delay groups (string defines)
	* matched with the corresponding fire delays applied
	*/
	var/list/fire_delay_group
	var/additional_fire_group_delay = 0 // adds onto the fire delay of the above

	// Set to TRUE or FALSE, it overrides the is_civilian_usable check with its value. Does nothing if null.
	var/civilian_usable_override = null
	///Current selected firemode of the gun.
	var/gun_firemode = GUN_FIREMODE_SEMIAUTO
	///List of allowed firemodes.
	var/list/gun_firemode_list = list()
	///How many bullets the gun fired while bursting/auto firing
	var/shots_fired = 0

	/// Currently selected target to fire at. Set with set_target()
	VAR_PRIVATE/atom/target
	/// Current user (holding) of the gun. Set with set_gun_user()
	VAR_PRIVATE/mob/gun_user
	/// If this gun should spawn with semi-automatic fire. Protected due to it never needing to be edited.
	VAR_PROTECTED/start_semiauto = TRUE
	/// If this gun should spawn with automatic fire. Protected due to it never needing to be edited.
	VAR_PROTECTED/start_automatic = FALSE
	/// The type of projectile that this gun should shoot
	var/projectile_type = /obj/projectile
	/// The multiplier for how much slower this should fire in automatic mode. 1 is normal, 1.2 is 20% slower, 2 is 100% slower, etc. Protected due to it never needing to be edited.
	VAR_PROTECTED/autofire_slow_mult = 1

	/// How many empty shell casings are in the gun?
	var/list/spent_casings = list()

	/// Whether the weapon has expended it's "second wind" and lost its acid protection.
	var/has_second_wind = TRUE

	/// the icon for spinning the gun
	var/temp_icon = null

	/// for referencing the timer subsystem, such as the wield queue timer
	var/gun_timer_id

/**
 * An assoc list where the keys are fire delay group string defines
 * and the keys are when the guns of the group can be fired again
 */
/mob/var/list/fire_delay_next_fire


//----------------------------------------------------------
				// \\
				// NECESSARY PROCS  \\
				// \\
				// \\
//----------------------------------------------------------

/obj/item/weapon/gun/Initialize(mapload, spawn_empty) //You can pass on spawn_empty to make the sure the gun has no bullets or mag or anything when created.
	. = ..() //This only affects guns you can get from vendors for now. Special guns spawn with their own things regardless.
	base_gun_icon = icon_state
	attachable_overlays = list("muzzle" = null, "rail" = null, "under" = null, "stock" = null, "mag" = null, "special" = null, "cosmetic" = null)

	LAZYSET(item_state_slots, WEAR_BACK, item_state)
	LAZYSET(item_state_slots, WEAR_J_STORE, item_state)

	if(current_mag)
		if(spawn_empty && !(flags_gun_features & GUN_INTERNAL_MAG)) //Internal mags will still spawn, but they won't be filled.
			current_mag = null
		else
			current_mag = new current_mag(src, spawn_empty? 1:0)
			replace_ammo(null, current_mag)
	else
		ammo = GLOB.ammo_list[ammo] //If they don't have a mag, they fire off their own thing.

	set_gun_attachment_offsets()
	set_gun_config_values()
	set_bullet_traits()
	setup_firemodes()
	update_force_list() //This gives the gun some unique attack verbs for attacking.
	handle_starting_attachment()
	handle_random_attachments()
	GLOB.gun_list += src
	if(auto_retrieval_slot)
		AddElement(/datum/element/drop_retrieval/gun, auto_retrieval_slot)
	if(flags_gun_features & GUN_CAN_WARNING_SHOT)
		AddComponent(/datum/component/gun_hush)
	update_icon() //for things like magazine overlays
	gun_firemode = gun_firemode_list[1] || GUN_FIREMODE_SEMIAUTO
	AddComponent(/datum/component/automatedfire/autofire, fire_delay, burst_delay, burst_amount, gun_firemode, autofire_slow_mult, CALLBACK(src, PROC_REF(set_bursting)), CALLBACK(src, PROC_REF(reset_fire)), CALLBACK(src, PROC_REF(fire_wrapper)), CALLBACK(src, PROC_REF(set_auto_firing))) //This should go after handle_starting_attachment() and setup_firemodes() to get the proper values set.

/obj/item/weapon/gun/proc/set_gun_attachment_offsets()
	attachable_offset = null

/obj/item/weapon/gun/Destroy()
	in_chamber = null
	ammo = null
	QDEL_NULL(current_mag)
	target = null
	if(flags_gun_features & GUN_FLASHLIGHT_ON)//Handle flashlight.
		flags_gun_features &= ~GUN_FLASHLIGHT_ON
	attachments = null
	attachable_overlays = null
	QDEL_NULL(active_attachable)
	GLOB.gun_list -= src
	set_gun_user(null)
	. = ..()

/*
* Called by the gun's New(), set the gun variables' values.
* Each gun gets its own version of the proc instead of adding/substracting
* amounts to get specific values in each gun subtype's New().
* This makes reading each gun's values MUCH easier.
*/
/obj/item/weapon/gun/proc/set_gun_config_values()
	set_fire_delay(FIRE_DELAY_TIER_5)
	accuracy_mult = BASE_ACCURACY_MULT
	accuracy_mult_unwielded = BASE_ACCURACY_MULT
	scatter = SCATTER_AMOUNT_TIER_6
	burst_scatter_mult = SCATTER_AMOUNT_TIER_7
	set_burst_amount(BURST_AMOUNT_TIER_1)
	scatter_unwielded = SCATTER_AMOUNT_TIER_6
	damage_mult = BASE_BULLET_DAMAGE_MULT
	damage_falloff_mult = DAMAGE_FALLOFF_TIER_10
	damage_buildup_mult = DAMAGE_BUILDUP_TIER_1
	velocity_add = BASE_VELOCITY_BONUS
	recoil = RECOIL_OFF
	recoil_unwielded = RECOIL_OFF
	movement_onehanded_acc_penalty_mult = MOVEMENT_ACCURACY_PENALTY_MULT_TIER_1

	effective_range_min = EFFECTIVE_RANGE_OFF
	effective_range_max = EFFECTIVE_RANGE_OFF

	recoil_buildup_limit = RECOIL_AMOUNT_TIER_1 / RECOIL_BUILDUP_VIEWPUNCH_MULTIPLIER

	//reset initial define-values
	aim_slowdown = initial(aim_slowdown)
	wield_delay = initial(wield_delay)
	projectile_max_range_add = initial(projectile_max_range_add)
	bonus_proj_scatter = initial(bonus_proj_scatter)

/// Populate traits_to_give in this proc
/obj/item/weapon/gun/proc/set_bullet_traits()
	return

/// @bullet_trait_entries: A list of bullet trait entries
/obj/item/weapon/gun/proc/add_bullet_traits(list/list/bullet_trait_entries)
	LAZYADD(traits_to_give, bullet_trait_entries)
	for(var/entry in bullet_trait_entries)
		if(!in_chamber)
			break
		var/list/L
		// Check if this is an ID'd bullet trait
		if(istext(entry))
			L = bullet_trait_entries[entry].Copy()
		else
			// Prepend the bullet trait to the list
			L = list(entry) + bullet_trait_entries[entry]
		// Apply bullet traits from gun to current projectile
		in_chamber.apply_bullet_trait(L)

/// @bullet_traits: A list of bullet trait typepaths or ids
/obj/item/weapon/gun/proc/remove_bullet_traits(list/bullet_traits)
	for(var/entry in bullet_traits)
		if(!LAZYISIN(traits_to_give, entry))
			continue
		var/list/L
		if(istext(entry))
			L = traits_to_give[entry].Copy()
		else
			L = list(entry) + traits_to_give[entry]
		LAZYREMOVE(traits_to_give, entry)
		if(in_chamber)
			// Remove bullet traits of gun from current projectile
			// Need to use the proc instead of the wrapper because each entry is a list
			in_chamber._RemoveElement(L)

/obj/item/weapon/gun/proc/recalculate_attachment_bonuses()
	//reset weight and force mods
	force = initial(force)
	w_class = initial(w_class)

	//reset HUD and pixel offsets
	hud_offset = initial(hud_offset)
	pixel_x = initial(hud_offset)

	//reset traits from attachments
	for(var/slot in attachments)
		REMOVE_TRAITS_IN(src, TRAIT_SOURCE_ATTACHMENT(slot))

	//Get default gun config values
	set_gun_config_values()

	var/hitsound_override = FALSE
	var/attack_verb_override = FALSE
	//Add attachment bonuses
	for(var/slot in attachments)
		var/obj/item/attachable/attached_attachment = attachments[slot]
		if(!attached_attachment)
			continue
		modify_fire_delay(attached_attachment.delay_mod)
		accuracy_mult += attached_attachment.accuracy_mod
		accuracy_mult_unwielded += attached_attachment.accuracy_unwielded_mod
		scatter += attached_attachment.scatter_mod
		scatter_unwielded += attached_attachment.scatter_unwielded_mod
		bonus_proj_scatter += attached_attachment.bonus_proj_scatter_mod
		damage_mult += attached_attachment.damage_mod
		velocity_add += attached_attachment.velocity_mod
		damage_falloff_mult += attached_attachment.damage_falloff_mod
		damage_buildup_mult += attached_attachment.damage_buildup_mod
		effective_range_min += attached_attachment.range_min_mod
		effective_range_max += attached_attachment.range_max_mod
		projectile_max_range_add += attached_attachment.projectile_max_range_mod
		recoil += attached_attachment.recoil_mod
		burst_scatter_mult += attached_attachment.burst_scatter_mod
		modify_burst_amount(attached_attachment.burst_mod)
		recoil_unwielded += attached_attachment.recoil_unwielded_mod
		aim_slowdown += attached_attachment.aim_speed_mod
		wield_delay += attached_attachment.wield_delay_mod
		movement_onehanded_acc_penalty_mult += attached_attachment.movement_onehanded_acc_penalty_mod
		force += attached_attachment.melee_mod
		w_class += attached_attachment.size_mod
		if(attached_attachment.hitsound && attached_attachment.sound_override)
			hitsound = attached_attachment.hitsound
			hitsound_override = TRUE
		if(attached_attachment.attack_verb && attached_attachment.verb_override)
			attack_verb = attached_attachment.attack_verb
			attack_verb_override = TRUE
		if(!attached_attachment.hidden)
			hud_offset += attached_attachment.hud_offset_mod
			pixel_x += attached_attachment.hud_offset_mod

		for(var/trait in attached_attachment.gun_traits)
			ADD_TRAIT(src, trait, TRAIT_SOURCE_ATTACHMENT(slot))
	if(!hitsound_override)
		hitsound = initial(hitsound)
	if(!attack_verb_override)
		attack_verb = initial(attack_verb)

	//Refresh location in HUD.
	if(ishuman(loc))
		var/mob/living/carbon/human/human_user = loc
		if(human_user.l_hand == src)
			human_user.update_inv_l_hand()
		else if(human_user.r_hand == src)
			human_user.update_inv_r_hand()

	setup_firemodes()

	SEND_SIGNAL(src, COMSIG_GUN_RECALCULATE_ATTACHMENT_BONUSES)

/obj/item/weapon/gun/proc/handle_random_attachments()
	#ifdef AUTOWIKI // no randomness for my gun pictures, please
	return
	#endif

	var/attachmentchoice

	var/randchance = random_spawn_chance
	if(!prob(randchance))
		return

	var/railchance = random_rail_chance
	if(prob(railchance) && !attachments["rail"]) // Rail
		attachmentchoice = SAFEPICK(random_spawn_rail)
		if(attachmentchoice)
			var/obj/item/attachable/attached_attachment = new attachmentchoice(src)
			attached_attachment.Attach(src)
			update_attachable(attached_attachment.slot)
			attachmentchoice = FALSE

	var/muzzlechance = random_muzzle_chance
	if(prob(muzzlechance) && !attachments["muzzle"]) // Muzzle
		attachmentchoice = SAFEPICK(random_spawn_muzzle)
		if(attachmentchoice)
			var/obj/item/attachable/attached_muzzle = new attachmentchoice(src)
			attached_muzzle.Attach(src)
			update_attachable(attached_muzzle.slot)
			attachmentchoice = FALSE

	var/underchance = random_under_chance
	if(prob(underchance) && !attachments["under"]) // Underbarrel
		attachmentchoice = SAFEPICK(random_spawn_under)
		if(attachmentchoice)
			var/obj/item/attachable/attached_under = new attachmentchoice(src)
			attached_under.Attach(src)
			update_attachable(attached_under.slot)
			attachmentchoice = FALSE

	var/stockchance = random_stock_chance
	if(prob(stockchance) && !attachments["stock"]) // Stock
		attachmentchoice = SAFEPICK(random_spawn_stock)
		if(attachmentchoice)
			var/obj/item/attachable/attached_stock = new attachmentchoice(src)
			attached_stock.Attach(src)
			update_attachable(attached_stock.slot)
			attachmentchoice = FALSE

	var/cosmeticchance = random_cosmetic_chance
	if(prob(cosmeticchance) && !attachments["cosmetic"]) // Cosmetic
		attachmentchoice = SAFEPICK(random_spawn_cosmetic)
		if(attachmentchoice)
			var/obj/item/attachable/attached_cosmetic = new attachmentchoice(src)
			attached_cosmetic.Attach(src)
			update_attachable(attached_cosmetic.slot)
			attachmentchoice = FALSE

/obj/item/weapon/gun/proc/handle_starting_attachment()
	if(LAZYLEN(starting_attachment_types))
		for(var/path in starting_attachment_types)
			var/obj/item/attachable/A = new path(src)
			A.Attach(src)
			update_attachable(A.slot)

/obj/item/weapon/gun/emp_act(severity)
	. = ..()
	for(var/obj/O in contents)
		O.emp_act(severity)

/*
Note: pickup and dropped on weapons must have both the ..() to update zoom AND twohanded,
As sniper rifles have both and weapon mods can change them as well. ..() deals with zoom only.
*/
/obj/item/weapon/gun/equipped(mob/living/user, slot)
	if(flags_item & NODROP)
		return

	unwield(user)
	pull_time = world.time + wield_delay
	if(HAS_TRAIT(user, TRAIT_DAZED))
		pull_time += 3
	guaranteed_delay_time = world.time + WEAPON_GUARANTEED_DELAY

	var/delay_left = (last_fired + fire_delay + additional_fire_group_delay) - world.time
	if(fire_delay_group && delay_left > 0)
		LAZYSET(user.fire_delay_next_fire, src, world.time + delay_left)

	if(slot in list(WEAR_L_HAND, WEAR_R_HAND))
		dim_rail_light(FALSE)
		if(user.get_active_hand() == src)
			set_gun_user(user)
		if(HAS_TRAIT_FROM_ONLY(src, TRAIT_GUN_LIGHT_FORCE_DEACTIVATED, WEAKREF(user)))
			force_light(on = TRUE)
			REMOVE_TRAIT(src, TRAIT_GUN_LIGHT_FORCE_DEACTIVATED, WEAKREF(user))
	else
		set_gun_user(null)

		if(slot in list(WEAR_J_STORE, WEAR_BACK)) //When you stow your weapon on your back or in the suit storage slot, you're not shoving it up your ass. The light should stay on and keep illuminating (unless you're putting a shotgun in a scabbard)
			dim_rail_light(TRUE)
			if(HAS_TRAIT_FROM_ONLY(src, TRAIT_GUN_LIGHT_FORCE_DEACTIVATED, WEAKREF(user)))
				REMOVE_TRAIT(src, TRAIT_GUN_LIGHT_FORCE_DEACTIVATED, WEAKREF(user))
			return ..()

		dim_rail_light(FALSE)
		// we force the light off and turn it back on again when the gun is equipped. Otherwise bad things happen.
		if(light_sources())
			force_light(on = FALSE)
			ADD_TRAIT(src, TRAIT_GUN_LIGHT_FORCE_DEACTIVATED, WEAKREF(user))

	return ..()

/obj/item/weapon/gun/proc/dim_rail_light(weapon_stowed)
	if(rail_light_stowed == weapon_stowed)
		return

	var/obj/item/attachable/flashlight/dimmed_flashlight
	for(var/attachment_slot in attachments)
		var/obj/item/attachable/flashlight/attached_flashlight = attachments[attachment_slot]
		if(istype(attached_flashlight) && attached_flashlight.dim_light)
			dimmed_flashlight = attached_flashlight
			break

	if(dimmed_flashlight?.light_on)
		var/light_range_dim = dimmed_flashlight.light_mod * (1 - DIMMED_RAIL_LIGHT_MULT)
		var/light_power_dim = light_range_dim * 0.5
		if(weapon_stowed)
			set_light_range(light_range - light_range_dim)
			set_light_power(light_power - light_power_dim)
		else
			set_light_range(light_range + light_range_dim)
			set_light_power(light_power + light_power_dim)
	rail_light_stowed = weapon_stowed

/obj/item/weapon/gun/dropped(mob/user)
	dim_rail_light(FALSE)
	. = ..()

	if(gun_timer_id) // just in case too
		deltimer(gun_timer_id)
		gun_timer_id = null

	var/delay_left = (last_fired + fire_delay + additional_fire_group_delay) - world.time
	if(fire_delay_group && delay_left > 0)
		LAZYSET(user.fire_delay_next_fire, src, world.time + delay_left)

	for(var/obj/item/attachable/stock/smg/collapsible/brace/current_stock in contents) //SMG armbrace folds to stop it getting stuck on people
		if(current_stock.stock_activated)
			current_stock.activate_attachment(src, user, turn_off = TRUE)

	unwield(user)
	set_gun_user(null)

/obj/item/weapon/gun/update_icon()
	if(overlays)
		overlays.Cut()
	else
		overlays = list()
	..()
	if(blood_overlay) //need to reapply bloodstain because of the Cut.
		overlays += blood_overlay

	var/new_icon_state = base_gun_icon

	if(!isnull(base_gun_icon))
		if(has_empty_icon && (!current_mag || current_mag.current_rounds <= 0))
			new_icon_state += "_e"

		if(has_open_icon && (!current_mag || !current_mag.chamber_closed))
			new_icon_state += "_o"

	icon_state = new_icon_state
	update_mag_overlay()
	update_attachables()

// procedure for fetching properly formatted gun examines, for the most part
/obj/item/weapon/gun/proc/ammo_desc(mob/user)
	var/dat = ""
	var/adjacent = user && Adjacent(user)
	if(flags_gun_features & GUN_INTERNAL_MAG)
		if(!has_open_icon && current_mag)
			if(flags_gun_features & GUN_AMMO_COUNTER)
				if(adjacent)
					dat += SPAN_NOTICE("Ammo counter shows [SPAN_BOLD(SPAN_ORANGE(current_mag.current_rounds))] round[current_mag.current_rounds == 1 ? "" : "s"] remaining with [in_chamber ? SPAN_HELPFUL("a [in_chamber.name]") : SPAN_RED("nothing")] chambered.<br>")
				else
					dat += SPAN_NOTICE("Ammo counter shows [SPAN_BOLD(SPAN_ORANGE(current_mag.current_rounds))] round[current_mag.current_rounds == 1 ? "" : "s"] remaining.<br>")
			else
				if(adjacent)
					dat += SPAN_NOTICE((in_chamber ? "It has [SPAN_ORANGE("a [in_chamber.name]")] chambered." : "It's [SPAN_RED("empty")].") + "<br>") // kind of annoying but w/e, this entire codeblock has been pretty annoying
	else
		if(current_mag)
			if(flags_gun_features & GUN_AMMO_COUNTER)
				if(adjacent)
					dat += SPAN_NOTICE("Ammo counter shows [SPAN_BOLD(SPAN_ORANGE(current_mag.current_rounds))] round[current_mag.current_rounds == 1 ? "" : "s"] remaining with [in_chamber ? SPAN_HELPFUL("a [in_chamber.name]") : SPAN_RED("nothing")] chambered.<br>")
				else
					dat += SPAN_NOTICE("Ammo counter shows [SPAN_BOLD(SPAN_ORANGE(current_mag.current_rounds))] round[current_mag.current_rounds == 1 ? "" : "s"] remaining.<br>")
			else
				if(adjacent)
					if(current_mag.current_rounds > 0)
						dat += SPAN_NOTICE("It's loaded[in_chamber ? " and has [SPAN_ORANGE("a [in_chamber.name]")] chambered" : ", but [SPAN_RED("nothing")] is chambered"].<br>")
					else
						dat += SPAN_NOTICE("It's [SPAN_RED("unloaded")][in_chamber ? " but has [SPAN_ORANGE("a [in_chamber.name]")] chambered" : ""].<br>")
				else
					dat += SPAN_NOTICE("It's loaded with a magazine.<br>")
		else
			if(adjacent)
				dat += SPAN_NOTICE("It's [SPAN_RED("unloaded")][in_chamber ? " but has [SPAN_ORANGE("a [in_chamber.name]")] chambered" : ""].<br>")
			else
				dat += SPAN_NOTICE("It's [SPAN_RED("unloaded")].<br>")
	return dat

/obj/item/weapon/gun/get_examine_text(mob/user)
	. = ..()
	if(flags_gun_features & GUN_NO_DESCRIPTION)
		return .
	var/dat = ""

	if(!(flags_gun_features & GUN_UNUSUAL_DESIGN))
		dat += ammo_desc(user)

	for(var/slot in attachments)
		var/obj/item/attachable/attached_attachment = attachments[slot]
		if(!attached_attachment)
			continue
		dat += attached_attachment.handle_attachment_description(user)

	if(user && Adjacent(user))
		if(flags_gun_features & GUN_TRIGGER_SAFETY)
			dat += SPAN_HELPFUL("The safety's on!<br>")
		else
			dat += SPAN_RED("The safety's off!<br>")

	if(!unacidable && !explo_proof)
		dat += SPAN_INFO("It looks like it [has_second_wind ? SPAN_GREEN("can") : SPAN_RED("can no longer")] survive a significant attack.<br>")

	if(!(flags_gun_features & GUN_UNUSUAL_DESIGN))
		dat += "<a href='byond://?src=\ref[src];list_stats=1'>\[See combat statistics]</a>"

	if(dat)
		. += dat

	if(flags_gun_features & GUN_TRICKSTER)
		. += SPAN_NOTICE("You feel like tricks with it can be done easily.")
		. += SPAN_INFO ("To perform tricks, swap on <span class='corp_label_blue'>disarm</span> intent.")

	if(flags_gun_features & GUN_CAN_WARNING_SHOT)
		. += SPAN_INFO ("To perform a warning shot, swap on <span class='corp_label_yellow'>grab</span> intent.")

/obj/item/weapon/gun/Topic(href, href_list)
	. = ..()
	if(.)
		return
	if(!ishuman(usr) && !isobserver(usr))
		return

	if(href_list["list_stats"]&& !(flags_gun_features & GUN_UNUSUAL_DESIGN))
		var/obj/item/weapon/gun/revolver/current_revolver = src
		if(istype(current_revolver) && current_revolver.russian_roulette)
			to_chat(usr, SPAN_WARNING("You can't check the stats while playing Russian Roulette!"))
			return
		tgui_interact(usr)

// TGUI GOES HERE \\

/obj/item/weapon/gun/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if (!ui)
		ui = new(user, src, "WeaponStats", name)
		ui.open()

/obj/item/weapon/gun/ui_state(mob/user)
	return GLOB.always_state // can't interact why should I care

/obj/item/weapon/gun/ui_data(mob/user)
	var/list/data = list()

	var/obj/item/weapon/gun/revolver/current_revolver = src
	if(istype(current_revolver) && current_revolver.russian_roulette)
		return data // essentially freezes the ui until russian roulette is over

	var/ammo_name = "bullet"
	var/damage = 0
	var/bonus_projectile_amount = 0
	var/falloff = 0
	var/gun_recoil = src.recoil

	if(flags_gun_features & GUN_RECOIL_BUILDUP)
		update_recoil_buildup() // Need to update recoil values
		gun_recoil = recoil_buildup

	var/penetration = 0
	var/accuracy = 0
	var/min_accuracy = 0
	var/max_range = 0
	var/effective_range = 0
	var/scatter = 0
	var/list/damage_armor_profile_xeno = list()
	var/list/damage_armor_profile_marine = list()
	var/list/damage_armor_profile_headers = list()

	var/datum/ammo/in_ammo
	if(in_chamber && in_chamber.ammo)
		in_ammo = in_chamber.ammo
	else if(current_mag && current_mag.current_rounds > 0)
		if(istype(current_mag) && length(current_mag.chamber_contents) && current_mag.chamber_contents[current_mag.chamber_position] != "empty")
			in_ammo = GLOB.ammo_list[current_mag.chamber_contents[current_mag.chamber_position]]
			if(!istype(in_ammo))
				in_ammo = GLOB.ammo_list[current_mag.default_ammo]
		else if(!istype(current_mag) && ammo)
			in_ammo = ammo

	var/has_ammo = istype(in_ammo)
	if(has_ammo)
		ammo_name = in_ammo.name

		damage = in_ammo.damage * damage_mult
		bonus_projectile_amount = in_ammo.bonus_projectiles_amount
		falloff = max(0, in_ammo.damage_falloff * damage_falloff_mult)

		penetration = in_ammo.penetration

		accuracy = in_ammo.accurate_range // not to be confused with the accuracy variable, as it contains the rest of the buffs that accurate_range does not calculate

		min_accuracy = in_ammo.accurate_range_min

		max_range = in_ammo.max_range
		effective_range = in_ammo.effective_range_max
		scatter = in_ammo.scatter

		for(var/i = 0; i<=CODEX_ARMOR_MAX; i+=CODEX_ARMOR_STEP)
			damage_armor_profile_headers.Add(i)
			damage_armor_profile_marine.Add(floor(armor_damage_reduction(GLOB.marine_ranged_stats, damage, i, penetration)))
			damage_armor_profile_xeno.Add(floor(armor_damage_reduction(GLOB.xeno_ranged_stats, damage, i, penetration)))

	var/rpm = max(fire_delay, 1)
	var/burst_rpm = max((fire_delay * 1.5 + (burst_amount - 1) * burst_delay)/max(burst_amount, 1), 0.0001)

	// weapon info

	data["icon"] = base_gun_icon
	data["name"] = name
	data["desc"] = desc
	data["two_handed_only"] = (flags_gun_features & GUN_WIELDED_FIRING_ONLY)
	data["recoil"] = max(gun_recoil, 0.1)
	data["unwielded_recoil"] = max(recoil_unwielded, 0.1)
	data["firerate"] = floor(1 MINUTES / rpm) // 3 minutes so that the values look greater than they actually are
	data["burst_firerate"] = floor(1 MINUTES / burst_rpm)
	data["firerate_second"] = round(1 SECONDS / rpm, 0.01)
	data["burst_firerate_second"] = round(1 SECONDS / burst_rpm, 0.01)
	data["scatter"] = max(0.1, scatter + src.scatter)
	data["unwielded_scatter"] = max(0.1, scatter + scatter_unwielded)
	data["burst_scatter"] = src.burst_scatter_mult
	data["burst_amount"] = burst_amount

	// ammo info

	data["has_ammo"] = has_ammo
	data["ammo_name"] = ammo_name
	data["damage"] = damage
	data["falloff"] = falloff
	data["total_projectile_amount"] = bonus_projectile_amount+1
	data["penetration"] = penetration
	data["accuracy"] = accuracy * accuracy_mult
	data["unwielded_accuracy"] = accuracy * accuracy_mult_unwielded
	data["min_accuracy"] = min_accuracy
	data["max_range"] = max_range
	data["projectile_max_range_add"] = projectile_max_range_add
	data["effective_range_max_mod"] = effective_range_max
	data["effective_range"] = effective_range

	// damage table data

	data["damage_armor_profile_headers"] = damage_armor_profile_headers
	data["damage_armor_profile_marine"] = damage_armor_profile_marine
	data["damage_armor_profile_xeno"] = damage_armor_profile_xeno

	return data

/obj/item/weapon/gun/ui_static_data(mob/user)
	var/list/data = list()

	// consts (maxes)

	data["recoil_max"] = RECOIL_AMOUNT_TIER_1
	data["scatter_max"] = SCATTER_AMOUNT_TIER_1
	data["firerate_max"] = 1 MINUTES / FIRE_DELAY_TIER_12
	data["damage_max"] = 100
	data["accuracy_max"] = 32
	data["range_max"] = 32
	data["effective_range_max"] = EFFECTIVE_RANGE_MAX_TIER_4
	data["falloff_max"] = DAMAGE_FALLOFF_TIER_1
	data["penetration_max"] = ARMOR_PENETRATION_TIER_10
	data["punch_max"] = 5
	data["automatic"] = (GUN_FIREMODE_AUTOMATIC in gun_firemode_list)
	data["auto_only"] = ((length(gun_firemode_list) == 1) && (GUN_FIREMODE_AUTOMATIC in gun_firemode_list))

	return data

/obj/item/weapon/gun/ui_assets(mob/user)
	. = ..() || list()
	. += get_asset_datum(/datum/asset/spritesheet/gun_lineart_modes)
	. += get_asset_datum(/datum/asset/spritesheet/gun_lineart)

// END TGUI \\

/obj/item/weapon/gun/wield(mob/living/user)

	if(!(flags_item & TWOHANDED) || flags_item & WIELDED)
		return

	// dont want a wield when it's not on the user, obviously
	if(loc != user)
		return

	if(user.get_active_hand() != src) // obviously this isnt the case, but this is required for toggle_wield_assist shenanigans
		if(gun_timer_id)
			deltimer(gun_timer_id)
			gun_timer_id = null

			to_chat(user, SPAN_WARNING("You stop trying to wield \the [src]."))

		return

	if(world.time < pull_time) //Need to wait until it's pulled out to aim
		if(user.client?.prefs?.toggle_prefs & TOGGLE_WIELD_ASSIST)
			if(gun_timer_id)
				return TRUE

			gun_timer_id = addtimer(CALLBACK(src, PROC_REF(wield), user), pull_time - world.time, TIMER_UNIQUE|TIMER_STOPPABLE|TIMER_DELETE_ME)

			if(wield_delay > WEAPON_DELAY_VERY_FAST) // dont want the message to play when you can instantly wield it anyway
				to_chat(user, SPAN_NOTICE("You start readying yourself to wield \the [src]..."))
			if(wield_delay >= WEAPON_DELAY_SLOW) // for the more slower wielding weapons
				user.balloon_alert(user, "wielding")

			return TRUE
		return

	gun_timer_id = null

	var/obj/item/item = user.get_inactive_hand()
	if(item)
		if(!user.drop_inv_item_on_ground(item))
			return

	if(ishuman(user))
		var/check_hand = user.r_hand == src ? "l_hand" : "r_hand"
		var/mob/living/carbon/human/wielder = user
		var/obj/limb/hand = wielder.get_limb(check_hand)
		if(!istype(hand) || !hand.is_usable())
			to_chat(user, SPAN_WARNING("Your other hand can't hold \the [src]!"))
			return

	flags_item ^= WIELDED
	name += " (Wielded)"
	item_state += "_w"
	slowdown = initial(slowdown) + aim_slowdown
	place_offhand(user, initial(name))
	wield_time = world.time + wield_delay
	if(HAS_TRAIT(user, TRAIT_DAZED))
		wield_time += 5
	guaranteed_delay_time = world.time + WEAPON_GUARANTEED_DELAY
	//slower or faster wield delay depending on skill.
	if(user.skills)
		if(user.skills.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_CIVILIAN && !is_civilian_usable(user))
			wield_time += 3
		else if (user.skills.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_TRAINED)
			wield_time -= 2*1
		else if (user.skills.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_SKILLED)
			wield_time -= 2*1.5
		else //Max level skill of firearms.
			wield_time -= 2*2

	update_mouse_pointer(user, TRUE)
	if(user.client)
		RegisterSignal(user.client, COMSIG_CLIENT_RESET_VIEW, PROC_REF(handle_view))

	return TRUE

/obj/item/weapon/gun/unwield(mob/user)
	. = ..()
	if(.)
		update_mouse_pointer(user, FALSE)
		if(user.client)
			UnregisterSignal(user.client, COMSIG_CLIENT_RESET_VIEW)
		slowdown = initial(slowdown)

/// SIGNAL_HANDLER for COMSIG_CLIENT_RESET_VIEW to ensure the mouse_pointer is set correctly
/obj/item/weapon/gun/proc/handle_view(client/user, atom/target)
	SIGNAL_HANDLER
	update_mouse_pointer(user.mob, flags_item & WIELDED)

///Turns the mouse cursor into a crosshair if new_cursor is set to TRUE. If set to FALSE, returns the cursor to its initial icon.
/obj/item/weapon/gun/proc/update_mouse_pointer(mob/user, new_cursor)
	if(!user.client?.prefs.custom_cursors)
		return

	user.client.mouse_pointer_icon = new_cursor ? mouse_pointer : initial(user.client.mouse_pointer_icon)

//----------------------------------------------------------
			// \\
			// LOADING, RELOADING, AND CASINGS  \\
			// \\
			// \\
//----------------------------------------------------------

/obj/item/weapon/gun/proc/replace_ammo(mob/user = null, obj/item/ammo_magazine/magazine)
	if(!magazine.default_ammo)
		to_chat(user, "Something went horribly wrong. Ahelp the following: ERROR CODE A1: null ammo while reloading.")
		log_debug("ERROR CODE A1: null ammo while reloading. User: [SPAN_BOLD(user)] Weapon: [SPAN_BOLD(src)] Magazine: [SPAN_BOLD(magazine)]")
		ammo = GLOB.ammo_list[/datum/ammo/bullet] //Looks like we're defaulting it.
	else
		ammo = GLOB.ammo_list[magazine.default_ammo]
	if(!magazine.caliber)
		to_chat(user, "Something went horribly wrong. Ahelp the following: ERROR CODE A2: null calibre while reloading.")
		log_debug("ERROR CODE A2: null calibre while reloading. User: [SPAN_BOLD(user)] Weapon: [SPAN_BOLD(src)] Magazine: [SPAN_BOLD(magazine)]")
		caliber = "bugged calibre"
	else if(!islist(caliber)) // if a gun is already assigned as a list, then you dont really need to update it obviously
		caliber = magazine.caliber

//Hardcoded and horrible
/obj/item/weapon/gun/proc/cock_gun(mob/user)
	set waitfor = 0
	if(cocked_sound)
		addtimer(CALLBACK(src, PROC_REF(cock_sound), user), 0.5 SECONDS)

/obj/item/weapon/gun/proc/cock_sound(mob/user)
	if(user && loc)
		playsound(user, cocked_sound, 25, TRUE)

/*
Reload a gun using a magazine.
This sets all the initial datum's stuff. The bullet does the rest.
User can be passed as null, (a gun reloading itself for instance), so we need to watch for that constantly.
*/
/obj/item/weapon/gun/proc/reload(mob/user, obj/item/ammo_magazine/magazine) //override for guns who use more special mags.
	if(flags_gun_features & (GUN_BURST_FIRING|GUN_UNUSUAL_DESIGN|GUN_INTERNAL_MAG))
		return

	//code for manually inserting a bullet into a chamber
	if(magazine.flags_magazine & AMMUNITION_HANDFUL)
		if(in_chamber)
			to_chat(user, SPAN_WARNING("[src] needs to be unchambered first."))
			return
		insert_bullet(user)
		return

	if(!magazine || !istype(magazine))
		to_chat(user, SPAN_WARNING("That's not a magazine!"))
		return

	if(magazine.current_rounds <= 0)
		to_chat(user, SPAN_WARNING("[magazine] is empty!"))
		return

	if(!istype(src, magazine.gun_type) && !((magazine.type) in src.accepted_ammo))
		to_chat(user, SPAN_WARNING("That magazine doesn't fit in there!"))
		return

	if(current_mag)
		to_chat(user, SPAN_WARNING("It's still got something loaded."))
		return

	if(user)
		if(magazine.reload_delay > 1)
			to_chat(user, SPAN_NOTICE("You begin reloading [src]. Hold still..."))
			if(!do_after(user, magazine.reload_delay, INTERRUPT_ALL, BUSY_ICON_FRIENDLY))
				to_chat(user, SPAN_WARNING("Your reload was interrupted!"))
				return
		replace_magazine(user, magazine)
		SEND_SIGNAL(user, COMSIG_MOB_RELOADED_GUN, src)
	else
		current_mag = magazine
		magazine.forceMove(src)
		replace_ammo(,magazine)
		if(!in_chamber)
			load_into_chamber()

	update_icon()
	return TRUE

/obj/item/weapon/gun/proc/insert_bullet(mob/user)
	if(!current_mag && !in_chamber)
		var/obj/item/ammo_magazine/handful/bullet = user.get_active_hand()
		var/match = FALSE
		// evil and foreboding bullet matching code for list calibers
		if(istype(bullet))
			if(islist(bullet.caliber))
				match = islist(caliber) ? length(bullet.caliber & caliber) : (caliber in bullet.caliber)
			else
				match = islist(caliber) ? (bullet.caliber in caliber) : (bullet.caliber == caliber)

		if(match)
			if(bullet.current_rounds > 0)
				in_chamber = create_bullet(bullet.ammo_source, initial(name))
				apply_traits(in_chamber)
				user.visible_message(SPAN_NOTICE(("[user] loads a [bullet.singular_name] into [src]'s chamber!")),
					SPAN_NOTICE(("You load a [SPAN_ORANGE(bullet.singular_name)] into [src]'s chamber.")))
				bullet.current_rounds--
				bullet.update_icon()
				if(bullet.current_rounds <= 0)
					QDEL_NULL(bullet)
				playsound(src, 'sound/weapons/handling/gun_boltaction_close.ogg', 15)
		else
			to_chat(user, SPAN_WARNING("\The [bullet] doesn't match [src]'s caliber!"))

/obj/item/weapon/gun/proc/replace_magazine(mob/user, obj/item/ammo_magazine/magazine)
	user.drop_inv_item_to_loc(magazine, src) //Click!
	current_mag = magazine
	replace_ammo(user,magazine)
	if(!in_chamber)
		ready_in_chamber()
		cock_gun(user)
	user.visible_message(SPAN_NOTICE("[user] loads [magazine] into [src]!"),
		SPAN_NOTICE("You load [magazine] into [src]!"), null, 3, CHAT_TYPE_COMBAT_ACTION)
	if(reload_sound)
		playsound(user, reload_sound, 25, 1, 5)


//Drop out the magazine. Keep the ammo type for next time so we don't need to replace it every time.
//This can be passed with a null user, so we need to check for that as well.
/obj/item/weapon/gun/proc/unload(mob/user, reload_override = 0, drop_override = 0, loc_override = 0) //Override for reloading mags after shooting, so it doesn't interrupt burst. Drop is for dropping the magazine on the ground.
	if(!reload_override && (flags_gun_features & (GUN_BURST_FIRING|GUN_UNUSUAL_DESIGN|GUN_INTERNAL_MAG)))
		return

	if(!current_mag || QDELETED(current_mag) || (current_mag.loc != src && !loc_override))
		cock(user)
		current_mag = null
		update_icon()
		return

	if(drop_override || !user) //If we want to drop it on the ground or there's no user.
		current_mag.forceMove(get_turf(src))//Drop it on the ground.
	else
		user.put_in_hands(current_mag)

	playsound(user, unload_sound, 25, 1, 5)
	user.visible_message(SPAN_NOTICE("[user] unloads [current_mag] from [src]."),
	SPAN_NOTICE("You unload [current_mag] from [src]."), null, 4, CHAT_TYPE_COMBAT_ACTION)
	current_mag.update_icon()
	current_mag = null

	update_icon()

///Unload a chambered round, if one exists, and empty the chamber.
/obj/item/weapon/gun/proc/unload_chamber(mob/user, force_hand = FALSE)
	if(!in_chamber)
		return

	var/ammo_type = get_ammo_type_chambered(user)
	var/bullet_caliber = caliber
	if(islist(bullet_caliber))
		var/found_caliber = FALSE
		if(current_mag && current_mag.default_ammo == ammo_type)
			bullet_caliber = current_mag.caliber
			found_caliber = TRUE
		else
			for(var/mag_type in accepted_ammo)
				var/obj/item/ammo_magazine/mag = mag_type
				if(mag.default_ammo == ammo_type)
					bullet_caliber = mag.caliber
					found_caliber = TRUE
					break
		if(!found_caliber && length(caliber))
			bullet_caliber = caliber[1]

	var/obj/item/ammo_magazine/handful/new_handful = new()
	new_handful.generate_handful(ammo_type, bullet_caliber, 1, type)

	for(var/obj/item/ammo_magazine/handful/hand in user.get_hands())
		if(hand.default_ammo == new_handful.default_ammo && hand.current_rounds < hand.max_rounds) // fetching the caliber was somewhat redundant, and honestly seemed safer to just fetch default_ammo overall
			hand.transfer_ammo(new_handful, user, 1)
			qdel(new_handful)
			new_handful = null
			break

	if(new_handful)
		if(force_hand || (user.client?.prefs?.toggle_prefs & TOGGLE_COCKING_TO_HAND))
			user.put_in_hands(new_handful)
		else
			new_handful.forceMove(get_turf(src)) // just drop it

	QDEL_NULL(in_chamber)

//Funny fix for smatrgun
/obj/item/weapon/gun/proc/get_ammo_type_chambered(mob/user)
	return in_chamber.ammo.type

//Manually cock the gun
//This only works on weapons NOT marked with UNUSUAL_DESIGN or INTERNAL_MAG
/obj/item/weapon/gun/proc/cock(mob/user)
	if(flags_gun_features & (GUN_BURST_FIRING|GUN_UNUSUAL_DESIGN|GUN_INTERNAL_MAG))
		return
	if(cock_cooldown > world.time)
		return

	cock_cooldown = world.time + cock_delay
	cock_gun(user)
	if(in_chamber)
		if(user.client?.prefs?.toggle_prefs & TOGGLE_COCKING_TO_HAND && !user.get_inactive_hand())
			user.visible_message(SPAN_NOTICE("[user] cocks [src], catching the [in_chamber.name] after it leaves its chamber!"),
			SPAN_NOTICE("You cock [src], catching the [in_chamber.name] after leaving its chamber!"), null, 4, CHAT_TYPE_COMBAT_ACTION)
		else
			user.visible_message(SPAN_NOTICE("[user] cocks [src], clearing a [in_chamber.name] from its chamber."),
			SPAN_NOTICE("You cock [src], clearing a [in_chamber.name] from its chamber."), null, 4, CHAT_TYPE_COMBAT_ACTION)
		unload_chamber(user)
	else
		user.visible_message(SPAN_NOTICE("[user] cocks [src]."),
		SPAN_NOTICE("You cock [src]."), null, 4, CHAT_TYPE_COMBAT_ACTION)
	display_ammo(user)
	ready_in_chamber() //This will already check for everything else, loading the next bullet.


//----------------------------------------------------------
			// \\
			// AFTER ATTACK AND CHAMBERING  \\
			// \\
			// \\
//----------------------------------------------------------

/**
load_into_chamber(), reload_into_chamber(), and clear_jam() do all of the heavy lifting.
If you need to change up how a gun fires, just change these procs for that subtype
and you're good to go.
**/
/obj/item/weapon/gun/proc/load_into_chamber(mob/user)
	//The workhorse of the bullet procs.
	//If we have a round chambered and no active attachable, we're good to go.
	if(in_chamber && !active_attachable)
		return in_chamber //Already set!

	//Let's check on the active attachable. It loads ammo on the go, so it never chambers anything
	if(active_attachable)
		if(shots_fired >= 1) // This is what you'll want to remove if you want automatic underbarrel guns in the future
			SEND_SIGNAL(src, COMSIG_GUN_INTERRUPT_FIRE)
			return

		if(active_attachable.current_rounds > 0) //If it's still got ammo and stuff.
			active_attachable.current_rounds--
			var/obj/projectile/bullet = create_bullet(active_attachable.ammo, initial(name))
			// For now, only bullet traits from the attachment itself will apply to its projectiles
			for(var/entry in active_attachable.traits_to_give_attached)
				var/list/L
				// Check if this is an ID'd bullet trait
				if(istext(entry))
					L = active_attachable.traits_to_give_attached[entry].Copy()
				else
					// Prepend the bullet trait to the list
					L = list(entry) + active_attachable.traits_to_give_attached[entry]
				bullet.apply_bullet_trait(L)
			return bullet
		else
			to_chat(user, SPAN_WARNING("[active_attachable] is empty!"))
			to_chat(user, SPAN_NOTICE("You disable [active_attachable]."))
			playsound(user, active_attachable.activation_sound, 15, 1)
			active_attachable.activate_attachment(src, null, TRUE)
	else
		return ready_in_chamber()//We're not using the active attachable, we must use the active mag if there is one.

/obj/item/weapon/gun/proc/apply_traits(obj/projectile/P)
	// Apply bullet traits from gun
	for(var/entry in traits_to_give)
		var/list/L
		// Check if this is an ID'd bullet trait
		if(istext(entry))
			L = traits_to_give[entry].Copy()
		else
			// Prepend the bullet trait to the list
			L = list(entry) + traits_to_give[entry]
		P.apply_bullet_trait(L)

	// Apply bullet traits from attachments
	for(var/slot in attachments)
		if(!attachments[slot])
			continue

		var/obj/item/attachable/AT = attachments[slot]
		for(var/entry in AT.traits_to_give)
			var/list/L
			// Check if this is an ID'd bullet trait
			if(istext(entry))
				L = AT.traits_to_give[entry].Copy()
			else
				// Prepend the bullet trait to the list
				L = list(entry) + AT.traits_to_give[entry]
			P.apply_bullet_trait(L)

/obj/item/weapon/gun/proc/ready_in_chamber()
	QDEL_NULL(in_chamber)
	if(current_mag && current_mag.current_rounds > 0)
		in_chamber = create_bullet(ammo, initial(name))
		apply_traits(in_chamber)
		current_mag.current_rounds-- //Subtract the round from the mag.
		return in_chamber


/obj/item/weapon/gun/proc/create_bullet(datum/ammo/chambered, bullet_source)
	if(!chambered)
		to_chat(usr, "Something has gone horribly wrong. Ahelp the following: ERROR CODE I2: null ammo while create_bullet()")
		log_debug("ERROR CODE I2: null ammo while create_bullet(). User: [SPAN_BOLD(usr)] Weapon: [SPAN_BOLD(src)] Magazine: [SPAN_BOLD(current_mag)]")
		chambered = GLOB.ammo_list[/datum/ammo/bullet] //Slap on a default bullet if somehow ammo wasn't passed.

	var/weapon_source_mob = null
	if(isliving(loc))
		var/mob/M = loc
		weapon_source_mob = M
	var/obj/projectile/P = new projectile_type(src, create_cause_data(bullet_source, weapon_source_mob))
	P.generate_bullet(chambered, 0, NO_FLAGS)

	return P

//This proc is needed for firearms that chamber rounds after firing.
/obj/item/weapon/gun/proc/reload_into_chamber(mob/user)
	/*
	ATTACHMENT POST PROCESSING
	This should only apply to the masterkey, since it's the only attachment that shoots through Fire()
	instead of its own thing through fire_attachment(). If any other bullet attachments are added, they would fire here.
	*/
	if(!active_attachable) //We don't need to check for the mag if an attachment was used to shoot.
		in_chamber = null //If we didn't fire from attachable, let's set this so the next pass doesn't think it still exists.
		if(current_mag) //If there is no mag, we can't reload.
			ready_in_chamber()

			// This is where the magazine is auto-ejected
			if(current_mag.current_rounds <= 0 && flags_gun_features & GUN_AUTO_EJECTOR)
				if((user.client?.prefs?.toggle_prefs & TOGGLE_AUTO_EJECT_MAGAZINE_OFF))
					update_icon()
				else
					var/drop_to_ground = TRUE
					if(user.client?.prefs?.toggle_prefs & TOGGLE_AUTO_EJECT_MAGAZINE_TO_HAND)
						if(!(flags_gun_features & GUN_BURST_FIRING) || ((flags_gun_features & GUN_BURST_FIRING) && burst_amount >= shots_fired)) //Don't mess with our hands if we're not done with the burst yet.
							drop_to_ground = FALSE
							unwield(user)
							user.swap_hand()
					unload(user, TRUE, drop_to_ground) // We want to quickly autoeject the magazine. This proc does the rest based on magazine type. User can be passed as null.
					playsound(src, empty_sound, 25, 1)
					SEND_SIGNAL(user, COMSIG_MOB_GUN_EMPTY, src)
		else // Just fired a chambered bullet with no magazine in the gun
			update_icon()

	return in_chamber //Returns the projectile if it's actually successful.

/obj/item/weapon/gun/proc/delete_bullet(obj/projectile/projectile_to_fire, refund = 0)
	if(active_attachable) //Attachables don't chamber rounds, so we want to delete it right away.
		qdel(projectile_to_fire) //Getting rid of it. Attachables only use ammo after the cycle is over.
		if(refund)
			active_attachable.current_rounds++ //Refund the bullet.
		return 1

/obj/item/weapon/gun/proc/clear_jam(obj/projectile/projectile_to_fire, mob/user as mob) //Guns jamming, great.
	flags_gun_features &= ~GUN_BURST_FIRING // Also want to turn off bursting, in case that was on. It probably was.
	delete_bullet(projectile_to_fire, 1) //We're going to clear up anything inside if we need to.
	//If it's a regular bullet, we're just going to keep it chambered.
	extra_delay = 2 + (burst_delay + extra_delay)*2 // Some extra delay before firing again.
	to_chat(user, SPAN_WARNING("[src] jammed! You'll need a second to get it fixed!"))

//----------------------------------------------------------
		//    \\
		// FIRE BULLET AND POINT BLANK \\
		//    \\
		//    \\
//----------------------------------------------------------

/obj/item/weapon/gun/proc/Fire(atom/target, mob/living/user, params, reflex = FALSE, dual_wield)
	set waitfor = FALSE

	if(!gun_user)
		set_gun_user(user)

	// Check if watching a ladder
	if(user.interactee && istype(user.interactee, /obj/structure/ladder))
		var/obj/structure/ladder/ladder = user.interactee
		if(ladder.is_watching)
			to_chat(user, SPAN_WARNING("You can't shoot while looking from the ladder!"))
			return NONE

	if(!able_to_fire(user) || !target || !get_turf(user) || !get_turf(target) || user.contains(target))
		return NONE

	/*
	This is where the grenade launcher and flame thrower function as attachments.
	This is also a general check to see if the attachment can fire in the first place.
	*/
	var/check_for_attachment_fire = FALSE

	if(active_attachable?.flags_attach_features & ATTACH_WEAPON) //Attachment activated and is a weapon.
		check_for_attachment_fire = TRUE
		if(!(active_attachable.flags_attach_features & ATTACH_PROJECTILE)) //If it's unique projectile, this is where we fire it.
			if((active_attachable.current_rounds <= 0) && !(active_attachable.flags_attach_features & ATTACH_IGNORE_EMPTY))
				click_empty(user) //If it's empty, let them know.
				to_chat(user, SPAN_WARNING("[active_attachable] is empty!"))
				to_chat(user, SPAN_NOTICE("You disable [active_attachable]."))
				active_attachable.activate_attachment(src, null, TRUE)
			else
				if(active_attachable.fire_attachment(target, src, user)) //Fire it.
					active_attachable.last_fired = world.time
			return NONE
			//If there's more to the attachment, it will be processed farther down, through in_chamber and regular bullet act.
	/*
	This is where burst is established for the proceeding section. Which just means the proc loops around that many times.
	If burst = 1, you must null it if you ever RETURN during the for() cycle. If for whatever reason burst is left on while
	the gun is not firing, it will break a lot of stuff. BREAK is fine, as it will null it.
	*/
	else if((gun_firemode == GUN_FIREMODE_BURSTFIRE) && burst_amount > BURST_AMOUNT_TIER_1)
		flags_gun_features |= GUN_BURST_FIRING
		if(PB_burst_bullets_fired) //Has a burst been carried over from a PB?
			PB_burst_bullets_fired = 0 //Don't need this anymore. The torch is passed.

	var/fired_by_akimbo = FALSE
	if(dual_wield)
		fired_by_akimbo = TRUE

	//Dual wielding. Do we have a gun in the other hand and is it the same category?
	var/obj/item/weapon/gun/akimbo = user.get_inactive_hand()
	if(!reflex && !dual_wield && user)
		if(istype(akimbo) && akimbo.gun_category == gun_category && !(akimbo.flags_gun_features & GUN_WIELDED_FIRING_ONLY))
			dual_wield = TRUE //increases recoil, increases scatter, and reduces accuracy.

	var/fire_return = handle_fire(target, user, params, reflex, dual_wield, check_for_attachment_fire, akimbo, fired_by_akimbo)
	if((gun_firemode == GUN_FIREMODE_AUTOMATIC && current_mag?.current_rounds % 8 == 0) || (gun_firemode == GUN_FIREMODE_BURSTFIRE && burst_amount <= shots_fired) || gun_firemode == GUN_FIREMODE_SEMIAUTO)
		display_ammo(user)

	if(!fire_return)
		return fire_return

	flags_gun_features &= ~GUN_BURST_FIRING // We always want to turn off bursting when we're done, mainly for when we break early mid-burstfire.
	return AUTOFIRE_CONTINUE

/obj/item/weapon/gun/proc/handle_fire(atom/target, mob/living/user, params, reflex = FALSE, dual_wield, check_for_attachment_fire, akimbo, fired_by_akimbo)
	var/turf/curloc = get_turf(user) //In case the target or we are expired.
	var/turf/targloc = get_turf(target)

	var/atom/original_target = target //This is for burst mode, in case the target changes per scatter chance in between fired bullets.

	if(loc != user || (flags_gun_features & GUN_WIELDED_FIRING_ONLY && !(flags_item & WIELDED)))
		return TRUE

	//The gun should return the bullet that it already loaded from the end cycle of the last Fire().
	var/obj/projectile/projectile_to_fire = load_into_chamber(user) //Load a bullet in or check for existing one.
	if(!projectile_to_fire) //If there is nothing to fire, click.
		click_empty(user)
		flags_gun_features &= ~GUN_BURST_FIRING
		return NONE

	var/original_scatter = projectile_to_fire.scatter
	var/original_accuracy = projectile_to_fire.accuracy
	var/scatter_angle = apply_bullet_scatter(projectile_to_fire, user, reflex, dual_wield)

	curloc = get_turf(user)
	if(QDELETED(original_target)) //If the target's destroyed, shoot at where it was last.
		target = targloc
	else
		target = original_target
		targloc = get_turf(target)

	projectile_to_fire.original = target

	// turf-targeted projectiles are fired without scatter, because proc would raytrace them further away
	var/ammo_flags = projectile_to_fire.ammo.flags_ammo_behavior | projectile_to_fire.projectile_override_flags
	if(!(ammo_flags & AMMO_HITS_TARGET_TURF))
		target = simulate_scatter(scatter_angle, target, curloc, targloc)

	var/bullet_velocity = projectile_to_fire?.ammo?.shell_speed + velocity_add

	if(params) // Apply relative clicked position from the mouse info to offset projectile
		if(!params[CLICK_CATCHER])
			if(params[VIS_X])
				projectile_to_fire.p_x = text2num(params[VIS_X])
			else if(params[ICON_X])
				projectile_to_fire.p_x = text2num(params[ICON_X])
			if(params[VIS_Y])
				projectile_to_fire.p_y = text2num(params[VIS_Y])
			else if(params[ICON_Y])
				projectile_to_fire.p_y = text2num(params[ICON_Y])
			var/atom/movable/clicked_target = original_target
			if(istype(clicked_target))
				projectile_to_fire.p_x -= clicked_target.bound_width / 2
				projectile_to_fire.p_y -= clicked_target.bound_height / 2
			else
				projectile_to_fire.p_x -= world.icon_size / 2
				projectile_to_fire.p_y -= world.icon_size / 2
		else
			projectile_to_fire.p_x -= world.icon_size / 2
			projectile_to_fire.p_y -= world.icon_size / 2

	//Finally, make with the pew pew!
	if(QDELETED(projectile_to_fire) || !isobj(projectile_to_fire))
		to_chat(user, "ERROR CODE I1: Gun malfunctioned due to invalid chambered projectile, clearing it. AHELP if this persists.")
		log_debug("ERROR CODE I1: projectile malfunctioned while firing. User: [SPAN_BOLD(user)] Weapon: [SPAN_BOLD(src)] Magazine: [SPAN_BOLD(current_mag)]")
		flags_gun_features &= ~GUN_BURST_FIRING
		in_chamber = null
		click_empty(user)
		return NONE

	var/before_fire_cancel = SEND_SIGNAL(src, COMSIG_GUN_BEFORE_FIRE, projectile_to_fire, target, user)
	if(before_fire_cancel)

		//yeah we revert these since we are not going to shoot anyway
		projectile_to_fire.scatter = original_scatter
		projectile_to_fire.accuracy = original_accuracy

		if(before_fire_cancel & COMPONENT_CANCEL_GUN_BEFORE_FIRE)
			return TRUE

		if(before_fire_cancel & COMPONENT_HARD_CANCEL_GUN_BEFORE_FIRE)
			return NONE

	apply_bullet_effects(projectile_to_fire, user, target, reflex, dual_wield) //User can be passed as null.
	SEND_SIGNAL(projectile_to_fire, COMSIG_BULLET_USER_EFFECTS, user)

	projectile_to_fire.firer = user
	if(isliving(user))
		projectile_to_fire.def_zone = user.zone_selected

	play_firing_sounds(projectile_to_fire, user)

	var/datum/ammo/fired_ammo = projectile_to_fire.ammo // reference for casing logic

	if(!MODE_HAS_MODIFIER(/datum/gamemode_modifier/disable_bullet_casing))
		if(flags_gun_features & (GUN_INTERNAL_MAG|GUN_MANUAL_EJECT_CASINGS)) //snowflake define for bolt actions or other weird guns that eject casings manually
			if(fired_ammo.shell_casing)
				spent_casings += fired_ammo.shell_casing // accurate case ejections for these guns would be better

		else if(prob(15) && flags_gun_features & GUN_AUTO_EJECT_CASINGS) // dont want to litter the ground too much, also dont want to unnecessarily increase the count for caseless weapons
			if(fired_ammo.shell_casing)
				spent_casings += fired_ammo.shell_casing

	if((flags_gun_features & GUN_AUTO_EJECT_CASINGS))
		eject_casing()

	simulate_recoil(dual_wield, user, target)

	//This is where the projectile leaves the barrel and deals with projectile code only.
	//vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
	in_chamber = null // It's not in the gun anymore
	INVOKE_ASYNC(projectile_to_fire, TYPE_PROC_REF(/obj/projectile, fire_at), target, user, src, projectile_to_fire?.ammo?.max_range + projectile_max_range_add, bullet_velocity, original_target, null, damage_mult, projectile_max_range_add, bonus_proj_scatter)
	projectile_to_fire = null // Important: firing might have made projectile collide early and ALREADY have deleted it. We clear it too.
	//^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

	if(check_for_attachment_fire)
		active_attachable.last_fired = world.time
	else
		last_fired = world.time
		var/delay_left = (last_fired + fire_delay + additional_fire_group_delay) - world.time
		if(fire_delay_group && delay_left > 0)
			LAZYSET(user.fire_delay_next_fire, src, world.time + delay_left)
	SEND_SIGNAL(user, COMSIG_MOB_FIRED_GUN, src)

	shots_fired++

	if(dual_wield && !fired_by_akimbo)
		var/preference = user?.client?.prefs?.dual_wield_pref
		if(!isnull(preference))
			if(preference == DUAL_WIELD_SWAP && gun_firemode != GUN_FIREMODE_AUTOMATIC)
				user.swap_hand()
			else if(preference != DUAL_WIELD_NONE) //DUAL_WIELD_FIRE, Akimbo firing. Forced if weapons are automatic because it doesn't make sense.
				INVOKE_ASYNC(akimbo, PROC_REF(Fire), target, user, params, 0, TRUE)


	//>>POST PROCESSING AND CLEANUP BEGIN HERE.<<
	var/angle = floor(Get_Angle(user,target)) //Let's do a muzzle flash.
	muzzle_flash(angle,user)

	//This is where we load the next bullet in the chamber. We check for attachments too, since we don't want to load anything if an attachment is active.
	if(!check_for_attachment_fire && !reload_into_chamber(user)) // It has to return a bullet, otherwise it's empty. Unless it's an undershotgun.
		click_empty(user)
		return TRUE //Nothing else to do here, time to cancel out.
	return TRUE

#define EXECUTION_CHECK (attacked_mob.stat == UNCONSCIOUS || attacked_mob.is_mob_restrained()) && (user.zone_selected=="head") && ((user.a_intent == INTENT_DISARM) || (user.a_intent == INTENT_GRAB))

/obj/item/weapon/gun/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!proximity_flag)
		return

	if(active_attachable && (active_attachable.flags_attach_features & ATTACH_MELEE))
		active_attachable.last_fired = world.time
		active_attachable.fire_attachment(target, src, user)
		return

	. = ..()


/obj/item/weapon/gun/attack(mob/living/attacked_mob, mob/living/user, dual_wield)
	if(active_attachable && (active_attachable.flags_attach_features & ATTACH_MELEE)) //this is expected to do something in melee.
		active_attachable.last_fired = world.time
		active_attachable.fire_attachment(attacked_mob, src, user)
		return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

	if(!(flags_gun_features & GUN_CAN_POINTBLANK)) // If it can't point blank, you can't suicide and such.
		return ..()

	if(attacked_mob != user) // i found this out the hard way
		var/can_battlefield_execute = (user.zone_selected in list("head", "eyes", "mouth")) // apparently i cant do this inline of the check itself so whatever
		if((flags_gun_features & GUN_BATTLEFIELD_EXECUTION) && can_battlefield_execute && ishuman(user) && user.a_intent == INTENT_HARM) // skillcheck not included here, since start_fire already handles the initial checks, and the rest are just in case by this point
			if(user.action_busy)
				to_chat(user, SPAN_WARNING("You are a bit preoccupied to execute someone at the moment."))
				return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

			handle_battlefield_execution(user, attacked_mob)
			return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

	if(attacked_mob == user && user.zone_selected == "mouth" && ishuman(user))
		if(user.action_busy)
			to_chat(user, SPAN_WARNING("You are a bit preoccupied to commit suicide at the moment."))
			return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

		handle_suicide(user)
		return

	if(EXECUTION_CHECK) //Execution
		if(!able_to_fire(user, TRUE)) //Can they actually use guns in the first place?
			return ..()
		if(flags_gun_features & GUN_CANT_EXECUTE)
			return ..()
		user.visible_message(SPAN_DANGER("[user] puts [src] up to [attacked_mob], steadying their aim."), SPAN_WARNING("You put [src] up to [attacked_mob], steadying your aim."),null, null, CHAT_TYPE_COMBAT_ACTION)
		if(!do_after(user, 3 SECONDS, INTERRUPT_ALL|INTERRUPT_DIFF_INTENT, BUSY_ICON_HOSTILE))
			return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)
	else if(user.a_intent != INTENT_HARM && user.a_intent != INTENT_DISARM) //Thwack them
		return ..()

	if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/disable_attacking_corpses) && attacked_mob.stat == DEAD) // don't shoot dead people
		return afterattack(attacked_mob, user, TRUE)

	user.next_move = world.time //No click delay on PBs.

	//Point blanking doesn't actually fire the projectile. Instead, it simulates firing the bullet proper.
	if(flags_gun_features & GUN_BURST_FIRING || !able_to_fire(user)) //If it's a valid PB aside from that you can't fire the gun, do nothing.
		return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

	// Backend to make PB scale off of fire_delay instead of attack_speed
	user.next_move = world.time - attack_speed + fire_delay

	//The following relating to bursts was borrowed from Fire code.
	var/check_for_attachment_fire = FALSE
	if(active_attachable)
		if(active_attachable.flags_attach_features & ATTACH_PROJECTILE)
			check_for_attachment_fire = TRUE
		else
			active_attachable.activate_attachment(src, null, TRUE)//No way.
			return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE) //do nothing

	var/fired_by_akimbo = FALSE
	if(dual_wield)
		fired_by_akimbo = TRUE

	//Dual wielding. Do we have a gun in the other hand and is it the same category?
	var/obj/item/weapon/gun/akimbo = user.get_inactive_hand()
	if(!dual_wield && user)
		if(istype(akimbo) && akimbo.gun_category == gun_category && !(akimbo.flags_gun_features & GUN_WIELDED_FIRING_ONLY))
			dual_wield = TRUE //increases recoil, increases scatter, and reduces accuracy.

	var/bullets_to_fire = 1

	if(!check_for_attachment_fire && (gun_firemode == GUN_FIREMODE_BURSTFIRE) && burst_amount > BURST_AMOUNT_TIER_1)
		bullets_to_fire = burst_amount
		flags_gun_features |= GUN_BURST_FIRING

	var/bullets_fired
	for(bullets_fired = 1 to bullets_to_fire)
		if(loc != user || (flags_gun_features & GUN_WIELDED_FIRING_ONLY && !(flags_item & WIELDED)))
			break //If you drop it while bursting, for example.

		if (bullets_fired > 1 && !(flags_gun_features & GUN_BURST_FIRING)) // No longer burst firing somehow
			break

		if(QDELETED(attacked_mob)) //Target deceased.
			break

		var/obj/projectile/projectile_to_fire = load_into_chamber(user)
		if(!projectile_to_fire)
			click_empty(user)
			break

		//Checking if we even can PB the mob, only for the first projectile because why check the rest
		if(bullets_fired == 1)
			var/before_fire_cancel = SEND_SIGNAL(src, COMSIG_GUN_BEFORE_FIRE, projectile_to_fire, attacked_mob, user)
			if(before_fire_cancel)
				if(before_fire_cancel & COMPONENT_CANCEL_GUN_BEFORE_FIRE)
					return TRUE
				if(before_fire_cancel & COMPONENT_HARD_CANCEL_GUN_BEFORE_FIRE)
					return NONE

		//We actually have a projectile, let's move on. We're going to simulate the fire cycle.
		if(projectile_to_fire.ammo.on_pointblank(attacked_mob, projectile_to_fire, user, src))
			flags_gun_features &= ~GUN_BURST_FIRING
			return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)


		var/damage_buff = BASE_BULLET_DAMAGE_MULT
		//if target is lying or unconscious - add damage bonus
		if(!(attacked_mob.mobility_flags & MOBILITY_STAND) || attacked_mob.stat == UNCONSCIOUS)
			damage_buff += BULLET_DAMAGE_MULT_TIER_4
		projectile_to_fire.damage *= damage_buff //Multiply the damage for point blank.
		if(bullets_fired == 1) //First shot gives the PB message.
			if(user == attacked_mob)
				user.visible_message(SPAN_DANGER("[user] fires [src] point blank at themselves!"),
					SPAN_WARNING("You fire [src] point blank at yourself!"), null, null, CHAT_TYPE_WEAPON_USE)
			else
				user.visible_message(SPAN_DANGER("[user] fires [src] point blank at [attacked_mob]!"),
					SPAN_WARNING("You fire [src] point blank at [attacked_mob]!"), null, null, CHAT_TYPE_WEAPON_USE)

		user.track_shot(initial(name))
		apply_bullet_effects(projectile_to_fire, user, target, bullets_fired, dual_wield) //We add any damage effects that we need.

		// eject casing logic for PBs
		if(!MODE_HAS_MODIFIER(/datum/gamemode_modifier/disable_bullet_casing))
			if(flags_gun_features & (GUN_INTERNAL_MAG|GUN_MANUAL_EJECT_CASINGS))
				if(projectile_to_fire.ammo.shell_casing)
					spent_casings += projectile_to_fire.ammo.shell_casing

			else if(prob(15) && flags_gun_features & GUN_AUTO_EJECT_CASINGS)
				if(projectile_to_fire.ammo.shell_casing)
					spent_casings += projectile_to_fire.ammo.shell_casing

		if((flags_gun_features & GUN_AUTO_EJECT_CASINGS))
			eject_casing()
		//end

		SEND_SIGNAL(projectile_to_fire, COMSIG_BULLET_USER_EFFECTS, user)
		SEND_SIGNAL(user, COMSIG_BULLET_DIRECT_HIT, attacked_mob)
		simulate_recoil(1, user)


		projectile_to_fire.firer = user
		if(isliving(user))
			projectile_to_fire.def_zone = user.zone_selected

		play_firing_sounds(projectile_to_fire, user)

		if(projectile_to_fire.ammo.bonus_projectiles_amount)
			var/obj/projectile/BP
			for(var/i in 1 to projectile_to_fire.ammo.bonus_projectiles_amount)
				BP = new /obj/projectile(null, create_cause_data(initial(name), user))
				BP.generate_bullet(GLOB.ammo_list[projectile_to_fire.ammo.bonus_projectiles_type], 0, NO_FLAGS)
				BP.accuracy = floor(BP.accuracy * projectile_to_fire.accuracy/initial(projectile_to_fire.accuracy)) //Modifies accuracy of pellets per fire_bonus_projectiles.
				BP.damage *= damage_buff * damage_mult

				BP.bonus_projectile_check = PROJECTILE_BONUS
				projectile_to_fire.bonus_projectile_check = PROJECTILE_ORIGINAL

				projectile_to_fire.give_bullet_traits(BP)
				if(bullets_fired > 1)
					BP.original = attacked_mob //original == the original target of the projectile. If the target is downed and this isn't set, the projectile will try to fly over it. Of course, it isn't going anywhere, but it's the principle of the thing. Very embarrassing.
					if(!BP.handle_mob(attacked_mob) && attacked_mob.body_position == LYING_DOWN) //This is the 'handle impact' proc for a flying projectile, including hit RNG, on_hit_mob and bullet_act. If it misses, it doesn't go anywhere. We'll pretend it slams into the ground or punches a hole in the ceiling, because trying to make it bypass the xeno or shoot from the tile beyond it is probably more spaghet than my life is worth.
						if(BP.ammo.sound_bounce)
							playsound(attacked_mob.loc, BP.ammo.sound_bounce, 35, 1)
						attacked_mob.visible_message(SPAN_AVOIDHARM("[BP] slams into [get_turf(attacked_mob)]!"), //Managing to miss an immobile target flat on the ground deserves some recognition, don't you think?
							SPAN_AVOIDHARM("[BP] narrowly misses you!"), null, 4, CHAT_TYPE_TAKING_HIT)
				else
					BP.ammo.on_hit_mob(attacked_mob, BP, user)
					BP.def_zone = user.zone_selected
					attacked_mob.bullet_act(BP)
				qdel(BP)

		if(bullets_fired > 1)
			projectile_to_fire.original = attacked_mob
			if(!projectile_to_fire.handle_mob(attacked_mob) && attacked_mob.body_position == LYING_DOWN)
				if(projectile_to_fire.ammo.sound_bounce)
					playsound(attacked_mob.loc, projectile_to_fire.ammo.sound_bounce, 35, 1)
				attacked_mob.visible_message(SPAN_AVOIDHARM("[projectile_to_fire] slams into [get_turf(attacked_mob)]!"),
					SPAN_AVOIDHARM("[projectile_to_fire] narrowly misses you!"), null, 4, CHAT_TYPE_TAKING_HIT)
		else
			projectile_to_fire.ammo.on_hit_mob(attacked_mob, projectile_to_fire, user)
			attacked_mob.bullet_act(projectile_to_fire)

		if(check_for_attachment_fire)
			active_attachable.last_fired = world.time
		else
			last_fired = world.time
			var/delay_left = (last_fired + fire_delay + additional_fire_group_delay) - world.time
			if(fire_delay_group && delay_left > 0)
				LAZYSET(user.fire_delay_next_fire, src, world.time + delay_left)

		SEND_SIGNAL(user, COMSIG_MOB_FIRED_GUN, src)

		if(dual_wield && !fired_by_akimbo)
			var/preference = user?.client?.prefs?.dual_wield_pref
			if(!isnull(preference))
				if(preference == DUAL_WIELD_SWAP && gun_firemode != GUN_FIREMODE_AUTOMATIC)
					user.swap_hand()
				else if(preference != DUAL_WIELD_NONE) //DUAL_WIELD_FIRE, Akimbo firing. Forced if weapons are automatic because it doesn't make sense.
					INVOKE_ASYNC(akimbo, PROC_REF(attack), attacked_mob, user, TRUE)

		var/executed = FALSE
		if(EXECUTION_CHECK) //Continue execution if on the correct intent. Accounts for change via the earlier do_after
			user.visible_message(SPAN_DANGER("[user] has executed [attacked_mob] with [src]!"), SPAN_DANGER("You have executed [attacked_mob] with [src]!"), message_flags = CHAT_TYPE_WEAPON_USE)
			attacked_mob.death()
			bullets_to_fire = bullets_fired //Giant bursts are not compatible with precision killshots.
			executed = TRUE
		// No projectile code to handhold us, we do the cleaning ourselves:
		QDEL_NULL(projectile_to_fire)
		in_chamber = null

		//This is where we load the next bullet in the chamber. We check for attachments too, since we don't want to load anything if an attachment is active.
		if(!check_for_attachment_fire && !reload_into_chamber(user)) // It has to return a bullet, otherwise it's empty. Unless it's an undershotgun.
			click_empty(user)
			break //Nothing else to do here, time to cancel out.

		if(bullets_fired < bullets_to_fire) // We still have some bullets to fire.
			// Use fire_delay for point blank timing instead of attack_speed
			var/pb_delay = fire_delay
			// And burst delay instead of fire delay for burst fire pb
			if(gun_firemode == GUN_FIREMODE_BURSTFIRE)
				pb_delay = burst_delay
			sleep(pb_delay)
			if(get_dist(user, attacked_mob) > 1) //We can each move around while burst-PBing, but if we get too far from the target, we'll have to shoot at them normally.
				PB_burst_bullets_fired = bullets_fired
				break

		// For full auto weapons, transition to auto fire after a PB if they're still holding down lmb
		if(gun_firemode == GUN_FIREMODE_AUTOMATIC && bullets_fired == 1 && !executed)
			PB_burst_bullets_fired = bullets_fired
			break

	flags_gun_features &= ~GUN_BURST_FIRING

	// After a successful point blank, set proper fire delay to prevent bypassing gun's fire_delay during the auto fire transition
	if(!check_for_attachment_fire)
		last_fired = world.time

	display_ammo(user)

	if(PB_burst_bullets_fired)
		if(gun_firemode == GUN_FIREMODE_AUTOMATIC)
			set_target(get_turf(attacked_mob))
			gun_user = user
			// Trigger the autofire component AFTER the fire_delay from the point blank shot
			addtimer(CALLBACK(src, PROC_REF(delayed_autofire_trigger)), fire_delay)
		else
			Fire(get_turf(attacked_mob), user, reflex = TRUE) //Reflex prevents dual-wielding.

		// Clear the PB burst tracking variable now that we've handled the transition
		PB_burst_bullets_fired = 0

	return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

///Delayed autofire trigger for automatic weapons after point blank attacks
/obj/item/weapon/gun/proc/delayed_autofire_trigger()
	// Only trigger if we're still in automatic mode and have a valid target/user
	if(gun_firemode == GUN_FIREMODE_AUTOMATIC && target && gun_user)
		SEND_SIGNAL(src, COMSIG_GUN_FIRE)


#undef EXECUTION_CHECK

/obj/item/weapon/gun/proc/handle_suicide(mob/living/carbon/human/user)
	if(!able_to_fire(user))
		return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

	var/ffl = " [ADMIN_JMP(user)] [ADMIN_PM(user)]"

	var/obj/item/weapon/gun/revolver/current_revolver = src
	if(istype(current_revolver) && current_revolver.russian_roulette)
		user.visible_message(SPAN_WARNING("[user] puts their [name] to their head, ready to pull the trigger."))
	else
		user.visible_message(SPAN_WARNING("[user] sticks their [name] in their mouth, ready to pull the trigger."))

	if(!do_after(user, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE) || !able_to_fire(user))
		user.visible_message(SPAN_NOTICE("[user] decided life was worth living."))
		return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)

	// suicide code block
	if(active_attachable && !(active_attachable.flags_attach_features & ATTACH_PROJECTILE))
		active_attachable.activate_attachment(src, null, TRUE)//We're not firing off a nade into our mouth.
	var/obj/projectile/projectile_to_fire = load_into_chamber(user)
	if(projectile_to_fire) //We actually have a projectile, let's move on.
		user.visible_message(SPAN_WARNING("[user] pulls the trigger!"))
		var/actual_sound

		if(active_attachable && active_attachable.fire_sound)
			actual_sound = active_attachable.fire_sound
		else if(!isnull(fire_sound))
			actual_sound = fire_sound
		else actual_sound = pick(fire_sounds)

		var/sound_volume = (flags_gun_features & GUN_SILENCED && !active_attachable) ? 25 : 60
		playsound(user, actual_sound, sound_volume, 1)
		simulate_recoil(2, user)
		var/time
		var/datum/cause_data/cause_data

		if(projectile_to_fire.ammo.damage <= 0)
			time += "\[[time_stamp()]\] [SPAN_BOLD(key_name(user))] tried to commit suicide with a [name]"
			cause_data = create_cause_data("failed suicide by [initial(name)]")
			to_chat(user, SPAN_HIGHDANGER("Ow..."))
			msg_admin_ff("[key_name(user)] tried to commit suicide with a [name] in [get_area(user)] [ffl]", TRUE, user.loc.z)
			user.apply_damage(200, HALLOSS)
		else
			time += "\[[time_stamp()]\] [SPAN_BOLD(key_name(user))] committed suicide with [SPAN_BOLD(src)]" //Log it.
			cause_data = create_cause_data("suicide by [initial(name)]")
			var/used_weapon_text = "Point blank shot in the mouth with \a [projectile_to_fire]"
			var/admin_msg = "[key_name(user)] committed suicide with \a [name] in [get_area(user)] [ffl]"

			if(istype(current_revolver) && current_revolver.russian_roulette) //If it's a revolver set to Russian Roulette.
				time += " after playing Russian Roulette"
				used_weapon_text = "An unlucky pull of the trigger during Russian Roulette!"
				cause_data = create_cause_data("russian roulette with \a [name]", user)
				admin_msg = "[key_name(user)] lost at Russian Roulette with \a [name] in [get_area(user)] [ffl]"

			var/obj/limb/head = user.get_limb("head") // carnage
			if(projectile_to_fire.ammo.bonus_projectiles_type || (projectile_to_fire.ammo.damage * damage_mult) >= 80)
				if(issynth(user))
					user.visible_message(SPAN_HIGHDANGER(uppertext("[user]'s head explodes into a cloud of white circulating fluids and carbon fiber by their [name]! Oh, God!")))
				else
					user.visible_message(SPAN_HIGHDANGER(uppertext("[user]'s head explodes into a cloud of blood and bone by their [name], oh God.")))
				head.droplimb(FALSE, TRUE)
				user.spawn_gibs()
			else
				user.update_headshot_overlay(projectile_to_fire.ammo.headshot_state) //Add headshot overlay.

			playsound(user, 'sound/effects/crackandbleed.ogg', 50, 1) // replace this with another eventually

			user.apply_damage(projectile_to_fire.damage * 3, projectile_to_fire.ammo.damage_type, "head", used_weapon = used_weapon_text, no_limb_loss = TRUE, permanent_kill = TRUE)
			user.apply_damage(200, OXY) //Fill out the rest of their healthbar.
			user.death(cause_data) //Make sure they're dead. permanent_kill above will make them unrevivable.

			msg_admin_ff(admin_msg, FALSE, user.loc.z)
			to_chat(user, SPAN_HIGHDANGER("Your life flashes before you as your spirit is torn from your body!"))

		user.last_damage_data = cause_data
		user.attack_log += time //Apply the attack log.
		last_fired = world.time //This is incorrect if firing an attached undershotgun, but the user is too dead to care.
		SEND_SIGNAL(user, COMSIG_MOB_FIRED_GUN, src)

		projectile_to_fire.play_hit_effect(user)

		var/datum/ammo/fired_ammo = projectile_to_fire.ammo

		// intended no gamemode modifier check here, let them witness the carnage that happened here...
		if(flags_gun_features & (GUN_INTERNAL_MAG|GUN_MANUAL_EJECT_CASINGS))
			if(fired_ammo.shell_casing)
				spent_casings += fired_ammo.shell_casing
		else if(flags_gun_features & GUN_AUTO_EJECT_CASINGS)
			if(fired_ammo.shell_casing)
				spent_casings += fired_ammo.shell_casing

		if(flags_gun_features & GUN_AUTO_EJECT_CASINGS)
			eject_casing()

		// No projectile code to handhold us, we do the cleaning ourselves:
		QDEL_NULL(projectile_to_fire)
		in_chamber = null
		reload_into_chamber(user) //Reload the sucker.
	else
		click_empty(user)//If there's no projectile, we can't do much.
		if(istype(current_revolver) && current_revolver.russian_roulette && current_revolver.current_mag && current_revolver.current_mag.current_rounds)
			msg_admin_niche("[key_name(user)] played live Russian Roulette with \a [name] in [get_area(user)] [ffl]") //someone might want to know anyway...

	return (ATTACKBY_HINT_NO_AFTERATTACK|ATTACKBY_HINT_UPDATE_NEXT_MOVE)
//----------------------------------------------------------
				// \\
				// FIRE CYCLE RELATED PROCS \\
				// \\
				// \\
//----------------------------------------------------------

/**Returns TRUE if the weapon is loaded. Separate proc because there's no single way to check this for all weapons: chamber isn't always loaded,
not all weapons use normal magazines etc. load_into_chamber() itself is designed to be called immediately before firing, and isn't suitable.**/
/obj/item/weapon/gun/proc/has_ammunition()
	if(in_chamber)
		return TRUE //Chambered round.
	if(current_mag?.current_rounds > 0)
		return TRUE //Loaded magazine.

/obj/item/weapon/gun/proc/able_to_fire(mob/user, is_point_blank = FALSE)
	/*
	Removed ishuman() check. There is no reason for it, as it just eats up more processing, and adding fingerprints during the fire cycle is silly.
	Consequently, predators are able to fire while cloaked.
	*/

	if(flags_gun_features & GUN_BURST_FIRING)
		return TRUE
	if(user.is_mob_incapacitated())
		return
	if(HAS_TRAIT(user, TRAIT_HAULED))
		return
	if(world.time < guaranteed_delay_time)
		return
	if((world.time < wield_time || world.time < pull_time) && (delay_style & WEAPON_DELAY_NO_FIRE > 0))
		return //We just put the gun up. Can't do it that fast

	if(ismob(user)) //Could be an object firing the gun.
		if(!user.IsAdvancedToolUser() && !HAS_TRAIT(user, TRAIT_OPPOSABLE_THUMBS))
			to_chat(user, SPAN_WARNING("You don't have the dexterity to do this!"))
			return

		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			if(HAS_TRAIT(H, TRAIT_HUMAN_DISABLE_GUNS))
				if(issynth(user))
					to_chat(user, SPAN_WARNING("Your programming does not allow you to use firearms."))
				else if(isthrall(user))
					to_chat(user, SPAN_WARNING("Your master probably wouldn't be happy if you used this."))
				else
					to_chat(user, SPAN_WARNING("You are unable to use firearms."))
				return
			if(MODE_HAS_MODIFIER(/datum/gamemode_modifier/ceasefire))
				to_chat(user, SPAN_WARNING("You will not break the ceasefire by doing that!"))
				return FALSE

		if(flags_gun_features & GUN_TRIGGER_SAFETY)
			to_chat(user, SPAN_WARNING("The safety is on!"))
			user.balloon_alert(user, "safety on")
			return

		if(user.client?.prefs?.toggle_prefs & TOGGLE_HELP_INTENT_SAFETY && (user.a_intent == INTENT_HELP))
			if(world.time % 3) // Limits how often this message pops up, saw this somewhere else and thought it was clever
				to_chat(user, SPAN_DANGER("Help intent safety is on! Switch to another intent to fire your weapon."))
				user.balloon_alert(user, "help intent safety")
				click_empty(user)
			return FALSE

		if(active_attachable)
			if(active_attachable.flags_attach_features & ATTACH_PROJECTILE)
				if(!(active_attachable.flags_attach_features & ATTACH_WIELD_OVERRIDE) && !(flags_item & WIELDED))
					to_chat(user, SPAN_WARNING("You must wield [src] to fire [active_attachable]!"))
					return
		if((flags_gun_features & GUN_WIELDED_FIRING_ONLY) && !(flags_item & WIELDED) && !active_attachable) //If we're not holding the weapon with both hands when we should.
			to_chat(user, SPAN_WARNING("You need a more secure grip to fire this weapon!"))
			return

		if((flags_gun_features & GUN_WY_RESTRICTED) && !wy_allowed_check(user))
			return

		//Has to be on the bottom of the stack to prevent delay when failing to fire the weapon for the first time.
		//Can also set last_fired through New(), but honestly there's not much point to it.

		// The rest is delay-related. If we're firing full-auto it doesn't matter
		if(fa_firing)
			return TRUE

		// For point blank attacks, use gun's actual fire rate instead of attack_speed timing
		if(is_point_blank)
			var/time_since_last = world.time - last_fired
			var/required_delay = fire_delay

			if(time_since_last >= required_delay)
				return TRUE
			else if(PB_burst_bullets_fired && !(flags_gun_features & GUN_BURST_FIRING)) // Allow continuation of point blank bursts, but not during active bursts
				return TRUE
			return

		var/next_shot

		if(active_attachable) //Underbarrel attached weapon?
			next_shot += active_attachable.last_fired + active_attachable.attachment_firing_delay
		else //Normal fire.
			next_shot += last_fired + fire_delay

		if(world.time >= next_shot + extra_delay) //check the last time it was fired.
			extra_delay = 0
		else if(!PB_burst_bullets_fired) //Special delay exemption for handed-off PB bursts. It's the same burst, after all.
			return

		if(fire_delay_group)
			for(var/group in fire_delay_group)
				for(var/obj/item/weapon/gun/cycled_gun in user.fire_delay_next_fire)
					if(cycled_gun == src)
						continue

					for(var/cycled_gun_group in cycled_gun.fire_delay_group)
						if(group != cycled_gun_group)
							continue

						if(user.fire_delay_next_fire[cycled_gun] < world.time)
							user.fire_delay_next_fire -= cycled_gun
							continue

						return

	return TRUE

/obj/item/weapon/gun/proc/click_empty(mob/user)
	var/actual_sound = pick(dry_fire_sound)
	var/dry_fire_text
	var/obj/item/weapon/gun/current_gun = src
	if(istype(current_gun, /obj/item/weapon/gun/flamer))
		dry_fire_text = SPAN_BOLD("*pshhhh*")
	else
		dry_fire_text = SPAN_BOLD("*click*")

	if(user)
		to_chat(user, SPAN_WARNING(dry_fire_text))
		playsound(user, actual_sound, 25, 1, 5) //5 tile range
	else
		playsound(current_gun, actual_sound, 25, 1, 5)

/obj/item/weapon/gun/proc/display_ammo(mob/user)
	// Do not display ammo if you have an attachment
	// currently activated
	if(active_attachable)
		return

	if(!current_mag)
		return

	if(!user)
		return

	if(flags_gun_features & GUN_AMMO_COUNTER)
		// toggleable spam control.
		if(user.client?.prefs?.toggle_prefs & TOGGLE_AMMO_DISPLAY_TYPE && gun_firemode == GUN_FIREMODE_SEMIAUTO && current_mag.current_rounds % 5 != 0 && current_mag.current_rounds > 15)
			return
		var/chambered = in_chamber ? TRUE : FALSE
		to_chat(user, SPAN_DANGER("[current_mag.current_rounds][chambered ? " + 1" : ""] / [current_mag.max_rounds] ROUNDS REMAINING."))

//This proc applies some bonus effects to the shot/makes the message when a bullet is actually fired.
/obj/item/weapon/gun/proc/apply_bullet_effects(obj/projectile/projectile_to_fire, mob/user, atom/target, reflex = 0, dual_wield = 0)
	if(wield_delay > 0 && (world.time < wield_time || world.time < pull_time))
		var/old_time = max(wield_time, pull_time) - wield_delay
		var/new_time = world.time
		var/pct_settled = 1 - (new_time-old_time + 1)/wield_delay
		if(delay_style & WEAPON_DELAY_ACCURACY)
			var/accuracy_debuff = 1 + (SETTLE_ACCURACY_MULTIPLIER - 1) * pct_settled
			projectile_to_fire.accuracy /=accuracy_debuff
		if(delay_style & WEAPON_DELAY_SCATTER)
			var/scatter_debuff = 1 + (SETTLE_SCATTER_MULTIPLIER - 1) * pct_settled
			projectile_to_fire.scatter *= scatter_debuff

	projectile_to_fire.damage = round(projectile_to_fire.damage * damage_mult, 0.1) // Apply gun damage multiplier to projectile damage

	// Apply effective range and falloffs/buildups
	projectile_to_fire.damage_falloff = max(0, damage_falloff_mult * projectile_to_fire.ammo.damage_falloff)
	projectile_to_fire.damage_buildup = damage_buildup_mult * projectile_to_fire.ammo.damage_buildup

	projectile_to_fire.effective_range_min = effective_range_min + projectile_to_fire.ammo.effective_range_min //Add on ammo-level value, if specified.
	projectile_to_fire.effective_range_max = effective_range_max + projectile_to_fire.ammo.effective_range_max //Add on ammo-level value, if specified.

	projectile_to_fire.shot_from = src

	return  TRUE

/// Apply projectile modifiers and return the maximum deviation in degrees.
/obj/item/weapon/gun/proc/apply_bullet_scatter(obj/projectile/projectile_to_fire, mob/user, reflex = 0, dual_wield = 0)
	var/gun_accuracy_mult = accuracy_mult_unwielded
	var/gun_scatter = scatter_unwielded

	if(flags_item & WIELDED || flags_gun_features & GUN_ONE_HAND_WIELDED)
		gun_accuracy_mult = accuracy_mult
		gun_scatter = scatter
	else if(user && world.time - user.l_move_time < 5) //moved during the last half second
		//accuracy and scatter penalty if the user fires unwielded right after moving
		gun_accuracy_mult = max(0.1, gun_accuracy_mult - max(0,movement_onehanded_acc_penalty_mult * HIT_ACCURACY_MULT_TIER_3))
		gun_scatter += max(0, movement_onehanded_acc_penalty_mult * SCATTER_AMOUNT_TIER_10)

	if(dual_wield && !(flags_gun_features & GUN_AKIMBO_ALLOWED)) //akimbo firing gives terrible accuracy
		gun_accuracy_mult = max(0.1, gun_accuracy_mult - 0.1*rand(5,7))
		gun_scatter += SCATTER_AMOUNT_TIER_3

	// Apply any skill-based bonuses to accuracy
	if(user && user.mind && user.skills)
		var/skill_accuracy = 0
		if(user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_CIVILIAN && !is_civilian_usable(user))
			skill_accuracy = -1
		else if (user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_TRAINED)
			skill_accuracy = 1
		else  if(user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_SKILLED)
			skill_accuracy = 1.5
		else // Max level skill of firearms.
			skill_accuracy = 2
		if(skill_accuracy)
			gun_accuracy_mult += skill_accuracy * HIT_ACCURACY_MULT_TIER_3 // Accuracy mult increase/decrease per level is equal to attaching/removing a red dot sight

		var/mob/living/carbon/human/focused_human = user
		if(focused_human.marksman_aura >= 1) //adjust scatter based on focus aura
			var/focus_mult = focused_human.marksman_aura * 1.5 //Flat decrease of 3 % scatter per aura level
			gun_scatter -= focus_mult

	projectile_to_fire.scatter += gun_scatter
	var/scatter_angle = get_scatter_angle(projectile_to_fire, user)
	var/shot_accuracy = projectile_to_fire.accuracy * gun_accuracy_mult
	if(ishuman(user))
		var/mob/living/carbon/human/shooter = user
		var/datum/brain_damage_stage/stage = shooter.get_brain_damage_stage()
		if(stage.aim_penalty)
			shot_accuracy = min(shot_accuracy, HIT_ACCURACY_TIER_MAX) * (1 - stage.aim_penalty)
		scatter_angle += max(stage.scatter_penalty, scatter_angle * stage.aim_penalty)
	projectile_to_fire.accuracy = floor(shot_accuracy)
	return scatter_angle

/// When the gun is about to shoot this is called to play the specific gun's firing sound. Requires the firing projectile and the gun's user as the first and second argument
/obj/item/weapon/gun/proc/play_firing_sounds(obj/projectile/projectile_to_fire, mob/user)
	if(!user) //The gun only messages when fired by a user.
		return

	var/actual_sound = fire_sound
	if(isnull(fire_sound))
		actual_sound = pick(fire_sounds)

	if(projectile_to_fire.ammo && projectile_to_fire.ammo.sound_override)
		actual_sound = projectile_to_fire.ammo.sound_override

	//Guns with low ammo have their firing sound
	var/firing_sndfreq = (current_mag && (current_mag.current_rounds / current_mag.max_rounds) > GUN_LOW_AMMO_PERCENTAGE) ? FALSE : SOUND_FREQ_HIGH

	//firing from an attachment
	if(active_attachable && active_attachable.flags_attach_features & ATTACH_PROJECTILE)
		if(active_attachable.fire_sound) //If we're firing from an attachment, use that noise instead.
			playsound(user, active_attachable.fire_sound, 50)
	else
		if(!(flags_gun_features & GUN_SILENCED))
			if (firing_sndfreq && fire_rattle)
				playsound(user, fire_rattle, firesound_volume, FALSE)//if the gun has a unique 'mag rattle' SFX play that instead of pitch shifting.
			else
				playsound(user, actual_sound, firesound_volume, firing_sndfreq)
		else
			playsound(user, actual_sound, 25, firing_sndfreq)

/obj/item/weapon/gun/proc/simulate_scatter(total_scatter_angle, atom/target, turf/curloc, turf/targloc)
	if(curloc.z != targloc.z || total_scatter_angle <= 0)
		return target

	var/fire_angle = Get_Angle(curloc, targloc) + rand(-total_scatter_angle, total_scatter_angle)
	return get_angle_target_turf(curloc, fire_angle, 30)

/// Maximum deviation in either direction after firing mode and shooter modifiers.
/obj/item/weapon/gun/proc/get_scatter_angle(obj/projectile/projectile_to_fire, mob/user)
	var/total_scatter_angle = projectile_to_fire.scatter

	if((gun_firemode == GUN_FIREMODE_BURSTFIRE))//Much higher scatter on burst. Each additional bullet adds scatter
		var/bullet_amt_scat = min(burst_amount - 1, SCATTER_AMOUNT_TIER_6)//capped so we don't penalize large bursts too much.
		if(flags_item & WIELDED)
			total_scatter_angle += max(0, bullet_amt_scat * burst_scatter_mult)
		else
			total_scatter_angle += max(0, 2 * bullet_amt_scat * burst_scatter_mult)

	// Full auto fucks your scatter up big time
	// Note that full auto uses burst scatter multipliers
	if(gun_firemode == GUN_FIREMODE_AUTOMATIC)
		// The longer you fire full-auto, the worse the scatter gets
		var/bullet_amt_scat = min((shots_fired / fa_scatter_peak) * fa_max_scatter, fa_max_scatter)
		if(flags_item & WIELDED)
			total_scatter_angle += max(0, bullet_amt_scat * burst_scatter_mult)
		else
			total_scatter_angle += max(0, 2 * bullet_amt_scat * burst_scatter_mult)

	if(user && user.mind && user.skills)
		if(user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_CIVILIAN && !is_civilian_usable(user))
			total_scatter_angle += SCATTER_AMOUNT_TIER_7
		else if (user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_TRAINED)
			total_scatter_angle -= 1*SCATTER_AMOUNT_TIER_8
		else if (user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_SKILLED)
			total_scatter_angle -= 1.5*SCATTER_AMOUNT_TIER_8
		else // Max level skill of firearms.
			total_scatter_angle -= 2*SCATTER_AMOUNT_TIER_8

	return max(0, total_scatter_angle)

/obj/item/weapon/gun/proc/update_recoil_buildup()
	var/seconds_since_fired = max(world.timeofday - last_recoil_update, 0) * 0.1

	seconds_since_fired = max(seconds_since_fired - (fire_delay * 0.3), 0) // Takes into account firerate, so that recoil cannot fall whilst firing.
	// You have to be shooting at a third of the firerate of a gun to not build up any recoil if the recoil_loss_per_second is greater than the recoil_gain_per_second

	recoil_buildup = max(recoil_buildup - recoil_loss_per_second*seconds_since_fired, 0)

	last_recoil_update = world.timeofday

/obj/item/weapon/gun/proc/simulate_recoil(total_recoil = 0, mob/user, atom/target)
	if(flags_gun_features & GUN_RECOIL_BUILDUP)
		update_recoil_buildup()

		recoil_buildup = min(recoil + recoil_buildup, recoil_buildup_limit)
		total_recoil += (recoil_buildup*RECOIL_BUILDUP_VIEWPUNCH_MULTIPLIER)

	if(flags_item & WIELDED)
		if(!(flags_gun_features & GUN_RECOIL_BUILDUP)) // We're nesting this if loop, because we don't want the "else" to run if we are wielding
			total_recoil += recoil
	else
		total_recoil += recoil_unwielded
		if(flags_gun_features & GUN_BURST_FIRING)
			total_recoil++

	if(user && user.mind && user.skills)
		if(user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_CIVILIAN && !is_civilian_usable(user))
			total_recoil += RECOIL_AMOUNT_TIER_5
		else if (user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_TRAINED)
			total_recoil -= 1*RECOIL_AMOUNT_TIER_5
		else if (user?.skills?.get_skill_level(SKILL_FIREARMS) == SKILL_FIREARMS_SKILLED)
			total_recoil -= 1.5*RECOIL_AMOUNT_TIER_5
		else // Max level skill of firearms.
			total_recoil -= 2*RECOIL_AMOUNT_TIER_5

		var/mob/living/carbon/human/focused_human = user
		if(focused_human.marksman_aura >= 1) //adjust recoil based on focus aura
			var/focus_mult = focused_human.marksman_aura * 0.5 //set this by a lot and you wont be getting any camera recoil whatsoever, in fact leadership level 4 is pretty cracked as is
			total_recoil -= focus_mult

	if(total_recoil > 0 && (ishuman(user) || HAS_TRAIT(user, TRAIT_OPPOSABLE_THUMBS)))
		if(total_recoil >= 4)
			shake_camera(user, total_recoil * 0.5, total_recoil)
		else
			shake_camera(user, 1, total_recoil)
		return TRUE

	return FALSE

/obj/item/weapon/gun/proc/muzzle_flash(angle,mob/user)
	if(!muzzle_flash || flags_gun_features & GUN_SILENCED || isnull(angle))
		return //We have to check for null angle here, as 0 can also be an angle.
	if(!istype(user) || !isturf(user.loc))
		return

	var/prev_light = light_range
	if(!light_on && (light_range <= muzzle_flash_lum))
		set_light_range(muzzle_flash_lum)
		set_light_on(TRUE)
		set_light_color(muzzle_flash_color)
		addtimer(CALLBACK(src, PROC_REF(reset_light_range), prev_light), 0.5 SECONDS)

	var/image/I = image('icons/obj/items/weapons/projectiles.dmi', user, muzzle_flash, user.dir == NORTH ? ABOVE_LYING_MOB_LAYER : FLOAT_LAYER)
	var/matrix/rotate = matrix() //Change the flash angle.
	if(iscarbonsizexeno(user))
		var/mob/living/carbon/xenomorph/xeno = user
		I.pixel_x = xeno.xeno_inhand_item_offset //To center it on the xeno sprite without being thrown off by rotation.
	rotate.Translate(0, 5) //Y offset to push the flash overlay outwards.
	rotate.Turn(angle)
	I.transform = rotate
	I.flick_overlay(user, 3)

/// called by a timer to remove the light range from muzzle flash
/obj/item/weapon/gun/proc/reset_light_range(lightrange)
	set_light_range(lightrange)
	if(lightrange <= 0)
		set_light_on(FALSE)


/obj/item/weapon/gun/attack_alien(mob/living/carbon/xenomorph/xeno)
	..()
	var/slashed_light = FALSE
	for(var/slot in attachments)
		if(istype(attachments[slot], /obj/item/attachable/flashlight))
			var/obj/item/attachable/flashlight/flashlight = attachments[slot]
			if(flashlight.activate_attachment(src, xeno, TRUE))
				slashed_light = TRUE
	if(slashed_light)
		playsound(loc, "alien_claw_metal", 25, 1)
		xeno.animation_attack_on(src)
		xeno.visible_message(SPAN_XENOWARNING("[xeno] slashes the lights on [src]!"), SPAN_XENONOTICE("You slash the lights on [src]!"))
	return XENO_ATTACK_ACTION

/// Setter proc to toggle burst firing
/obj/item/weapon/gun/proc/set_bursting(bursting = FALSE)
	if(bursting)
		flags_gun_features |= GUN_BURST_FIRING
	else
		flags_gun_features &= ~GUN_BURST_FIRING

///Clean all references
/obj/item/weapon/gun/proc/reset_fire()
	shots_fired = 0//Let's clean everything
	set_target(null)
	set_auto_firing(FALSE)

/// adder for fire_delay
/obj/item/weapon/gun/proc/modify_fire_delay(value)
	fire_delay += value
	SEND_SIGNAL(src, COMSIG_GUN_AUTOFIREDELAY_MODIFIED, fire_delay)

/// setter for fire_delay
/obj/item/weapon/gun/proc/set_fire_delay(value)
	fire_delay = value
	SEND_SIGNAL(src, COMSIG_GUN_AUTOFIREDELAY_MODIFIED, fire_delay)

/// getter for fire_delay
/obj/item/weapon/gun/proc/get_fire_delay(value)
	return fire_delay

/// setter for burst_amount
/obj/item/weapon/gun/proc/set_burst_amount(value, mob/user)
	burst_amount = value
	SEND_SIGNAL(src, COMSIG_GUN_BURST_SHOTS_TO_FIRE_MODIFIED, burst_amount)

/// adder for burst_amount
/obj/item/weapon/gun/proc/modify_burst_amount(value, mob/user)
	burst_amount += value
	SEND_SIGNAL(src, COMSIG_GUN_BURST_SHOTS_TO_FIRE_MODIFIED, burst_amount)

/// Adder for burst_delay
/obj/item/weapon/gun/proc/modify_burst_delay(value, mob/user)
	burst_delay += value
	SEND_SIGNAL(src, COMSIG_GUN_BURST_SHOT_DELAY_MODIFIED, burst_delay)

/// Setter for burst_delay
/obj/item/weapon/gun/proc/set_burst_delay(value, mob/user)
	burst_delay = value
	SEND_SIGNAL(src, COMSIG_GUN_BURST_SHOT_DELAY_MODIFIED, burst_delay)

///Set the target and take care of hard delete
/obj/item/weapon/gun/proc/set_target(atom/object)
	active_attachable?.set_target(object)
	if(object == target || object == loc)
		return
	if(target)
		UnregisterSignal(target, COMSIG_PARENT_QDELETING)
	target = object
	if(target)
		RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(clean_target))

///Set the target to its turf, so we keep shooting even when it was qdeled
/obj/item/weapon/gun/proc/clean_target()
	SIGNAL_HANDLER
	active_attachable?.clean_target()
	target = get_turf(target)

/obj/item/weapon/gun/proc/stop_fire()
	SIGNAL_HANDLER
	if(!target || (gun_user.get_active_hand() != src))
		return

	if(gun_firemode == GUN_FIREMODE_AUTOMATIC)
		reset_fire()
		display_ammo(gun_user)
	else if(gun_firemode == GUN_FIREMODE_BURSTFIRE && (flags_gun_features & GUN_BURST_FIRING))
		return
	SEND_SIGNAL(src, COMSIG_GUN_STOP_FIRE)

/obj/item/weapon/gun/proc/set_gun_user(mob/to_set)
	if(to_set == gun_user)
		return
	if(gun_user)
		UnregisterSignal(gun_user, list(COMSIG_MOB_MOUSEUP, COMSIG_MOB_MOUSEDOWN, COMSIG_MOB_MOUSEDRAG))

	gun_user = to_set
	if(gun_user)
		RegisterSignal(gun_user, COMSIG_MOB_MOUSEDOWN, PROC_REF(start_fire))
		RegisterSignal(gun_user, COMSIG_MOB_MOUSEDRAG, PROC_REF(change_target))
		RegisterSignal(gun_user, COMSIG_MOB_MOUSEUP, PROC_REF(stop_fire))

/obj/item/weapon/gun/hands_swapped(mob/living/carbon/swapper_of_hands)
	if(src == swapper_of_hands.get_active_hand())
		set_gun_user(swapper_of_hands)
		return

	set_gun_user(null)

///Update the target if you draged your mouse
/obj/item/weapon/gun/proc/change_target(datum/source, atom/src_object, atom/over_object, turf/src_location, turf/over_location, src_control, over_control, params)
	SIGNAL_HANDLER
	set_target(get_turf_on_clickcatcher(over_object, gun_user, params))
	gun_user?.face_atom(target)

///Check if the gun can fire and add it to bucket auto_fire system if needed, or just fire the gun if not
/// SIGNAL_HANDLER for COMSIG_MOB_MOUSEDOWN
/obj/item/weapon/gun/proc/start_fire(datum/source, atom/object, turf/location, control, params, bypass_checks = FALSE)
	SIGNAL_HANDLER

	if(!gun_user)
		set_gun_user(source)

	var/list/modifiers = params2list(params)
	if(modifiers[CTRL_CLICK] || modifiers[SHIFT_CLICK] || modifiers[MIDDLE_CLICK] || modifiers[BUTTON4] || modifiers[BUTTON5]) // if we dont remove 'modifiers[RIGHT_CLICK]' here, we will get access to faultless PB with shotguns
		return FALSE
	if(ishuman(gun_user))
		var/mob/living/carbon/human/H = gun_user // basically there so that we DON'T shoot while tryna use spec gun abilities via RMB !AND! so that we DO shoot if we use spec stuff via MMB/shift+LMB
		if(H.selected_ability && modifiers[RIGHT_CLICK] && H.client.prefs.xeno_ability_click_mode == XENO_ABILITY_CLICK_RIGHT)
			return FALSE

	// Don't allow doing anything else if inside a container of some sort, like a locker.
	if(!isturf(gun_user.loc))
		return FALSE

	if(istype(object, /atom/movable/screen))
		return FALSE

	if(!bypass_checks)
		if(gun_user.get_active_hand() != src) // If the object in our active hand is not this gun, abort, also shouldn't ever
			return FALSE

		if(gun_user.throw_mode)
			return FALSE

		if(gun_user.Adjacent(object))
			if((gun_user.a_intent != INTENT_HARM) || gun_user.loc == get_turf(object)) //Dealt with by click.adjacent/attack code
				return FALSE

			if(HAS_TRAIT(src, TRAIT_GUN_BAYONET))
				if(isturf(object))
					var/turf/turf_flag_check = object
					if(turf_flag_check.turf_flags & TURF_ORGANIC)
						return FALSE
				if(isobj(object))
					var/obj/object_flag_check = object
					if(object_flag_check.flags_obj & OBJ_ORGANIC)
						if(!(istypestrict(object, /obj/effect/alien/weeds)))
							return FALSE

			if(isliving(object))
				if(flags_gun_features & GUN_BATTLEFIELD_EXECUTION)
					var/can_battlefield_execute = (gun_user.zone_selected in list("head", "eyes", "mouth"))
					if(can_battlefield_execute && ishuman(gun_user) && gun_user.a_intent == INTENT_HARM && skillcheck(gun_user, SKILL_EXECUTION, SKILL_EXECUTION_TRAINED))
						return FALSE

	if(QDELETED(object))
		return FALSE

	if(gun_user.client?.prefs?.toggle_prefs & TOGGLE_HELP_INTENT_SAFETY && (gun_user.a_intent == INTENT_HELP))
		if(world.time % 3) // Limits how often this message pops up, saw this somewhere else and thought it was clever
			to_chat(gun_user, SPAN_DANGER("Help intent safety is on! Switch to another intent to fire your weapon."))
			gun_user.balloon_alert(gun_user, "help intent safety")
			click_empty(gun_user)
		return FALSE

	set_target(get_turf_on_clickcatcher(object, gun_user, params))
	if((gun_firemode == GUN_FIREMODE_SEMIAUTO) || active_attachable)
		if(Fire(object, gun_user, modifiers))
			reset_fire()
		return COMSIG_MOB_CLICK_HANDLED
	else if(gun_firemode == GUN_FIREMODE_BURSTFIRE && (flags_gun_features & GUN_BURST_FIRING))
		return FALSE
	SEND_SIGNAL(src, COMSIG_GUN_FIRE)
	return COMSIG_MOB_CLICK_HANDLED

/// Wrapper proc for the autofire subsystem to ensure the important args aren't null
/obj/item/weapon/gun/proc/fire_wrapper(atom/target, mob/living/user, params, reflex = FALSE, dual_wield)
	SHOULD_NOT_OVERRIDE(TRUE)
	if(!target)
		target = src.target
	if(!user)
		user = gun_user
	if(!target || !user)
		return NONE
	return Fire(target, user, params, reflex, dual_wield)

/// Setter proc for fa_firing
/obj/item/weapon/gun/proc/set_auto_firing(auto = FALSE)
	SIGNAL_HANDLER
	fa_firing = auto

/// Getter for gun_user
/obj/item/weapon/gun/proc/get_gun_user()
	return gun_user

/obj/item/weapon/gun/animation_spin(speed, loop_amount, clockwise, sections, angular_offset, pixel_fuzz)
	if(!temp_icon)
		temp_icon = icon
		var/icon/spin_32 = icon(icon, icon_state)
		spin_32.Crop(1,1,44,32)
		spin_32.Scale(38, 32)
		icon = spin_32

	. = ..()
	addtimer(CALLBACK(src, PROC_REF(icon_reset)),(speed*loop_amount)-0.8, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)

/obj/item/weapon/gun/proc/icon_reset()
	if(temp_icon)
		icon = temp_icon
	temp_icon = null

/obj/item/weapon/gun/ex_act(severity, explosion_direction)
	var/msg = pick("is destroyed by the blast!", "is obliterated by the blast!", "shatters as the explosion engulfs it!", "disintegrates in the blast!", "perishes in the blast!", "is mangled into uselessness by the blast!")
	explosion_throw(severity, explosion_direction)
	switch(severity)
		if(0 to EXPLOSION_THRESHOLD_LOW)
			if(prob(5))
				if(!explo_proof && !has_second_wind)
					visible_message(SPAN_DANGER(SPAN_UNDERLINE("[src] [msg]")))
					deconstruct(FALSE)
				else
					has_second_wind = FALSE
					visible_message(SPAN_DANGER(SPAN_UNDERLINE("[src] barely survives the blast!")))
		if(EXPLOSION_THRESHOLD_LOW to EXPLOSION_THRESHOLD_MEDIUM)
			if(prob(50))
				if(!explo_proof && !has_second_wind)
					deconstruct(FALSE)
					visible_message(SPAN_DANGER(SPAN_UNDERLINE("[src] [msg]")))
				else
					has_second_wind = FALSE
					visible_message(SPAN_DANGER(SPAN_UNDERLINE("[src] barely survives the blast!")))
		if(EXPLOSION_THRESHOLD_MEDIUM to INFINITY)
			if(!explo_proof) // heavy explosions don't care if the weapon has it's protection left; else you'd get weird situations where OBs/yautja SD/etc leave damaged but working guns everywhere.
				visible_message(SPAN_DANGER(SPAN_UNDERLINE("[src] [msg]")))
				deconstruct(FALSE)

// CO GUN STUFF

/obj/item/weapon/gun/proc/fire_into_air(mob/user)
	if(!user || !isturf(user.loc))
		return

	var/turf/gun_turf = user.loc
	var/area/gun_area = gun_turf.loc

	if(user.a_intent != INTENT_GRAB)
		return TRUE

	if(!skillcheck(user, SKILL_LEADERSHIP, SKILL_LEAD_MASTER)) // XO and CO
		return TRUE

	user.visible_message(SPAN_DANGER(uppertext("[user] AIMS THEIR [name] INTO THE AIR...")),
	SPAN_DANGER(uppertext("YOU AIM YOUR [name] INTO THE AIR...")))

	if(user.action_busy)
		return

	if(!do_after(user, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE))
		return

	// this code block handles when the gun is actually 'fired'
	if(flags_gun_features & GUN_TRIGGER_SAFETY) // i mean it HAS to be a deliberate action to be on safety like this right
		user.visible_message(SPAN_HIGHDANGER(uppertext("...but [user] just leaves the [name] raised in the air...")),
	SPAN_HIGHDANGER(uppertext("...but you leave the [name] raised in the air as a warning, not like you can fire it when it's on safety anyway...")))
		return

	if(flags_gun_features & GUN_INTERNAL_MAG)
		if(!current_mag.chamber_closed)
			user.visible_message(SPAN_HIGHDANGER(uppertext("...but the [name] refuses to fire due to the cylinder being open, embarassing...")),
	SPAN_HIGHDANGER(uppertext("...but your [name] refuses to fire due to the cylinder being open, embarassing...")))
			return

	var/obj/projectile/projectile_to_fire = load_into_chamber(user)
	if(!projectile_to_fire)
		click_empty(user)
		user.visible_message(SPAN_HIGHDANGER(uppertext("...but the [name] dry fires with a resolute click! Embarassing...")),
			SPAN_HIGHDANGER(uppertext("...but your [name] dry fires with quite the authoratitively embarassing click...")))
		balloon_alert_to_viewers("<b>*click*</b>")
		return

	var/datum/ammo/fired_ammo = projectile_to_fire.ammo

	// intended no gamemode modifier check here, let them witness the carnage that happened here...
	if(flags_gun_features & (GUN_INTERNAL_MAG|GUN_MANUAL_EJECT_CASINGS))
		if(fired_ammo.shell_casing)
			spent_casings += fired_ammo.shell_casing
	else if(flags_gun_features & GUN_AUTO_EJECT_CASINGS)
		if(fired_ammo.shell_casing)
			spent_casings += fired_ammo.shell_casing

	if(flags_gun_features & GUN_AUTO_EJECT_CASINGS)
		eject_casing()

	QDEL_NULL(projectile_to_fire)
	reload_into_chamber(user)

	if(gun_area.ceiling <= CEILING_GLASS)
		gun_turf.ceiling_debris()

	user.visible_message(SPAN_HIGHDANGER(uppertext("[user] FIRES THEIR [name] INTO THE AIR!")),
	SPAN_HIGHDANGER(uppertext("YOU FIRE YOUR [name] INTO THE AIR!")))

	playsound(user, fire_sound, 120, FALSE)

	var/datum/component/gun_hush/hush_comp = GetComponent(/datum/component/gun_hush)
	FOR_DVIEW(var/mob/mob, world.view, user, HIDE_INVISIBLE_OBSERVER)
		if(hush_comp?.hush_enabled && isliving(mob))
			var/mob/living/audience = mob
			if(!HAS_TRAIT(audience, TRAIT_LEADERSHIP) && !skillcheck(audience, SKILL_LEADERSHIP, SKILL_LEAD_TRAINED))
				if(user.faction == audience.faction && !(audience.mob_flags & MUTINY_MUTINEER))
					audience.set_hushed(10 DECISECONDS)
					to_chat(audience, SPAN_WARNING("You hush yourself as [user] fires their [name] authoritatively!"))
				else
					to_chat(audience, SPAN_WARNING("You hear [user] firing their [name] authoritatively... but you don't particularly care for it."))

		if(mob.client && ishuman(mob))
			shake_camera(mob, 3, 4)
	FOR_DVIEW_END

	last_fired = world.time
	SEND_SIGNAL(user, COMSIG_MOB_FIRED_GUN, src)

	update_icon()

	if(is_mainship_level(gun_turf.z) && gun_area.ceiling >= CEILING_METAL && prob(1))
		for(var/turf/open/floor/landing_turf in shuffle(RANGE_TURFS(4, gun_turf)))
			var/area/landing_area = get_area(landing_turf)
			if(landing_area.ceiling >= CEILING_METAL)
				new /obj/effect/falling_pipe(landing_turf, user)
				break
	else if(is_ground_level(gun_turf.z) && gun_area.ceiling == CEILING_NONE && prob(1))
		for(var/turf/open/landing_turf in shuffle(RANGE_TURFS(4, gun_turf)))
			var/area/landing_area = get_area(landing_turf)
			if(landing_area.ceiling == CEILING_NONE && !istype(landing_turf, /turf/open/space))
				new /obj/effect/falling_bird(landing_turf, user)
				break

/obj/item/weapon/gun/proc/handle_battlefield_execution(mob/living/user, mob/living/carbon/human/hit_mob)

	if(!skillcheck(user, SKILL_EXECUTION, SKILL_EXECUTION_TRAINED)) // just in case
		to_chat(user, SPAN_DANGER("You don't know how to execute someone correctly."))
		return

	var/mob/living/carbon/human/execution_target = hit_mob

	if(execution_target.status_flags & PERMANENTLY_DEAD)
		to_chat(user, SPAN_DANGER("[execution_target] looks to be pretty dead."))
		return

	user.affected_message(execution_target,
		SPAN_HIGHDANGER("You aim [src] at [execution_target]'s head!"),
		SPAN_HIGHDANGER("[user] aims [src] directly at your head!"),
		SPAN_DANGER("[user] aims [src] at [execution_target]'s head!"))

	if(!do_after(user, 1.5 SECONDS, INTERRUPT_ALL, BUSY_ICON_HOSTILE) || !user.Adjacent(execution_target))
		return

	if(flags_gun_features & GUN_TRIGGER_SAFETY)
		user.visible_message(SPAN_HIGHDANGER(uppertext("...but [user] just holds the [name] against [execution_target]'s head...")),
			SPAN_HIGHDANGER(uppertext("...but you just hold the [name] against [execution_target]'s head, realizing the safety is on...")))
		return

	if((flags_gun_features & GUN_INTERNAL_MAG) && !current_mag.chamber_closed)
		user.visible_message(SPAN_HIGHDANGER(uppertext("...but the [name] refuses to fire due to the cylinder being open, embarassing...")),
			SPAN_HIGHDANGER(uppertext("...but your [name] refuses to fire due to the cylinder being open, embarassing...")))
		return

	var/obj/projectile/projectile_to_fire = load_into_chamber(user)
	if(!projectile_to_fire)
		click_empty(user)
		user.visible_message(SPAN_HIGHDANGER(uppertext("...but the [name] dry fires with a resolute click! Embarassing...")),
			SPAN_HIGHDANGER(uppertext("...but your [name] dry fires with quite the authoratitively embarassing click...")))
		balloon_alert_to_viewers("<b>*click*</b>")
		return

	var/actual_sound
	if(active_attachable && active_attachable.fire_sound)
		actual_sound = active_attachable.fire_sound
	else if(!isnull(fire_sound))
		actual_sound = fire_sound
	else
		actual_sound = pick(fire_sounds)

	var/sound_volume = (flags_gun_features & GUN_SILENCED && !active_attachable) ? 25 : 60
	playsound(user, actual_sound, sound_volume, 1)

	simulate_recoil(2, user)

	var/obj/limb/head = execution_target.get_limb("head")
	if(projectile_to_fire.ammo.bonus_projectiles_type || (projectile_to_fire.ammo.damage * damage_mult) >= 80)
		if(issynth(execution_target))
			execution_target.visible_message(SPAN_HIGHDANGER(uppertext("[execution_target]'s head explodes into a cloud of milky circulating fluids and carbon fiber by [user]'s [name]! Oh, God!")),
			SPAN_HIGHDANGER("Your head explodes into a cloud of milky circulating fluids and carbon fiber. God damn."))
		else
			execution_target.visible_message(SPAN_HIGHDANGER(uppertext("[execution_target]'s head explodes into a cloud of blood and bone by [user]'s [name], oh God.")),
			SPAN_HIGHDANGER("Your head explodes into a cloud of blood and bone, goddamn.")) // lol
		head.droplimb(FALSE, TRUE)
		execution_target.spawn_gibs()
	else
		execution_target.update_headshot_overlay(projectile_to_fire.ammo.headshot_state) //...and add a gory headshot overlay.
		FOR_DVIEW(var/mob/mob, world.view, user, HIDE_INVISIBLE_OBSERVER)
			if(mob && mob.client)
				if(ishuman(mob))
					shake_camera(mob, 3, 4)
		FOR_DVIEW_END

	playsound(user, 'sound/effects/crackandbleed.ogg', 50, 1)

	var/used_weapon_text = "Battlefield execution with \a [projectile_to_fire]"
	execution_target.apply_damage(projectile_to_fire.ammo.damage * 3, projectile_to_fire.ammo.damage_type, "head", used_weapon = used_weapon_text, no_limb_loss = TRUE, permanent_kill = TRUE) //Apply gobs of damage and make sure they can't be revived later...
	execution_target.apply_damage(200, OXY) //...fill out the rest of their health bar with oxyloss...
	execution_target.death(create_cause_data("battlefield execution", user)) //...make certain they're properly dead...

	execution_target.visible_message(SPAN_HIGHDANGER(uppertext("[execution_target] WAS EXECUTED!")),
		SPAN_HIGHDANGER("You WERE EXECUTED!"))

	user.count_niche_stat(STATISTICS_NICHE_EXECUTION, 1, projectile_to_fire.weapon_cause_data?.cause_name)

	var/area/execution_area = get_area(execution_target)
	msg_admin_ff("[key_name(user)] [ADMIN_JMP_USER(user)] [ADMIN_PM(user)] has [SPAN_BOLD("battlefield executed")] [key_name(execution_target)] [ADMIN_JMP(execution_target)] [ADMIN_PM(execution_target)] at [get_area(user)] ([user.loc.x],[user.loc.y],[user.loc.z]) using [src].")
	log_attack("[key_name(user)] battlefield executed [key_name(execution_target)] at [execution_area.name].")

	last_fired = world.time
	SEND_SIGNAL(user, COMSIG_MOB_FIRED_GUN, src)

	// so we actually expend a bullet this time, whaaaat
	projectile_to_fire.play_hit_effect(execution_target)

	var/datum/ammo/fired_ammo = projectile_to_fire.ammo

	// intended no gamemode modifier check here, let them witness the carnage that happened here...
	if(flags_gun_features & (GUN_INTERNAL_MAG|GUN_MANUAL_EJECT_CASINGS))
		if(fired_ammo.shell_casing)
			spent_casings += fired_ammo.shell_casing
	else if(flags_gun_features & GUN_AUTO_EJECT_CASINGS)
		if(fired_ammo.shell_casing)
			spent_casings += fired_ammo.shell_casing

	if(flags_gun_features & GUN_AUTO_EJECT_CASINGS)
		eject_casing()

	QDEL_NULL(projectile_to_fire)

	if(!active_attachable)
		in_chamber = null

	reload_into_chamber(user)

/datum/action/item_action/toggle_iff
	listen_signal = COMSIG_KB_HUMAN_WEAPON_TOGGLE_IFF
	var/toggle_delay = 0

/datum/action/item_action/toggle_iff/New(obj/item/weapon/gun/gun)
	gun.add_bullet_trait(BULLET_TRAIT_ENTRY_ID("iff", /datum/element/bullet_trait_iff))
	. = ..()
	set_name("Toggle IFF")

/datum/action/item_action/toggle_iff/action_activate()
	. = ..()
	if(!ishuman(owner))
		return
	var/mob/living/carbon/human/user = owner
	var/obj/item/weapon/gun/gun = holder_item
	if(user.is_mob_incapacitated() || !isturf(user.loc) || user.get_active_hand() != gun || (gun.flags_gun_features & GUN_BURST_FIRING))
		return

	if(toggle_delay)
		if(user.action_busy || gun.fa_firing)
			return
		var/last_shot = gun.last_fired
		if(!do_after(user, toggle_delay, INTERRUPT_ALL, BUSY_ICON_FRIENDLY, gun) || gun.last_fired != last_shot)
			return

	var/iff_enabled = !LAZYISIN(gun.traits_to_give, "iff")
	if(iff_enabled)
		gun.add_bullet_trait(BULLET_TRAIT_ENTRY_ID("iff", /datum/element/bullet_trait_iff))
	else
		gun.remove_bullet_trait("iff")
	SEND_SIGNAL(gun, COMSIG_GUN_ALT_IFF_TOGGLED, iff_enabled)
	to_chat(user, SPAN_NOTICE("[icon2html(gun, user)] You [iff_enabled ? "enable" : "disable"] the IFF on [gun]."))
	playsound(gun.loc, 'sound/machines/click.ogg', 25, TRUE)
	update_button_icon()

/datum/action/item_action/toggle_iff/update_button_icon()
	var/obj/item/weapon/gun/gun = holder_item
	action_icon_state = LAZYISIN(gun.traits_to_give, "iff") ? "iff_toggle_on" : "iff_toggle_off"
	button.overlays.Cut()
	button.overlays += image(icon_file, button, action_icon_state)

/datum/component/gun_hush // yes im lazy to make another file in the components folder
	var/hush_enabled = TRUE

/datum/component/gun_hush/Initialize()
	. = ..()
	hush_enabled = TRUE
	var/datum/action/item_action/gun_hush/hush_action = new(parent)
	hush_action.update_button_icon()

/datum/component/gun_hush/proc/toggle_hush(mob/user)
	if(!skillcheck(user, SKILL_LEADERSHIP, SKILL_LEAD_TRAINED))
		to_chat(user, SPAN_WARNING("You do not have the authority required to hush your peers."))
		return

	hush_enabled = !hush_enabled
	to_chat(user, SPAN_NOTICE("You toggle the hush function [hush_enabled ? "on" : "off"]."))
	playsound(parent, 'sound/weapons/handling/safety_toggle.ogg', 25, 1, 6)

	var/datum/action/item_action/gun_hush/action = locate() in parent:actions
	if(action)
		action.update_button_icon()

/datum/action/item_action/gun_hush
	action_icon_state = "hush_on"

/datum/action/item_action/gun_hush/New(Target, obj/item/holder)
	..()
	name = "Toggle Gun Hushing"
	button.name = name

/datum/action/item_action/gun_hush/action_activate()
	. = ..()
	var/obj/item/weapon/gun/authoritative_gun = holder_item
	if(!istype(authoritative_gun))
		return

	var/datum/component/gun_hush/hush_comp = authoritative_gun.GetComponent(/datum/component/gun_hush)
	if(hush_comp)
		hush_comp.toggle_hush(owner)

/datum/action/item_action/gun_hush/update_button_icon()
	var/obj/item/weapon/gun/authoritative_gun = holder_item
	var/datum/component/gun_hush/hush_comp = authoritative_gun.GetComponent(/datum/component/gun_hush)

	if(hush_comp)
		if(hush_comp?.hush_enabled)
			action_icon_state = "hush_on"
		else
			action_icon_state = "hush_off"
	else // component shenanigans
		action_icon_state = "hush_on"

	button.overlays.Cut()
	button.overlays += image('icons/mob/hud/actions.dmi', button, action_icon_state)

// CO GUN STUFF END

/obj/item/weapon/gun/check_can_ignite()
	return active_attachable && HAS_TRAIT(active_attachable, TRAIT_IGNITER) && active_attachable.check_can_ignite()
/// For ejecting the spent casing from corresponding guns
/obj/item/weapon/gun/proc/eject_casing()
	if(!length(spent_casings))
		return

	var/turf/ejection_turf = get_turf(src)
	if(!ejection_turf)
		return

	for(var/casing_type in spent_casings)
		var/obj/effect/decal/cleanable/ammo_casing/casing = new casing_type(ejection_turf)

		var/eject_noise = casing.ejection_sfx
		playsound(loc, eject_noise, 25, TRUE)

	spent_casings.Cut()

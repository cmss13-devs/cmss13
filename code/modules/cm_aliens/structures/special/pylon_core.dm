#define PYLON_REPAIR_TIME (4 SECONDS)
#define PYLON_WEEDS_REGROWTH_TIME (15 SECONDS)

//Hive Pylon - Remote building location for other structures, generates strong weeds

/obj/effect/alien/resin/special/pylon
	name = XENO_STRUCTURE_PYLON
	desc = "A towering spike of resin. Its base pulsates with large tendrils."
	icon_state = "pylon"
	health = 1800
	light_range = 2
	block_range = 0
	var/cover_range = WEED_RANGE_PYLON
	var/node_type = /obj/effect/alien/weeds/node/pylon
	var/obj/effect/alien/weeds/node/node
	var/list/linked_turfs

	var/damaged = FALSE
	var/plasma_stored = 0
	var/plasma_required_to_repair = 1000
	var/repair_spawn_delay = 0
	var/repair_cutoff = 0

	protection_level = TURF_PROTECTION_CAS

	/// How many lesser drone spawns this pylon is able to spawn currently
	var/lesser_drone_spawns = 0
	/// The maximum amount of lesser drone spawns this pylon can hold
	var/lesser_drone_spawn_limit = 5

	plane = GAME_PLANE
	layer = WINDOW_LAYER

/obj/effect/alien/resin/special/pylon/endgame/update_icon()
	if(protection_level == TURF_PROTECTION_OB)
		icon_state = "pylon_active"
		return

	icon_state = "pylon"


/obj/effect/alien/resin/special/pylon/Initialize(mapload, hive_ref)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return

	node = place_node()
	var/radius = floor(cover_range * PYLON_COVERAGE_MULT)
	linked_turfs = RANGE_TURFS(radius, loc)
	for(var/turf/tile as anything in linked_turfs)
		LAZYADD(tile.linked_pylons, src)
		tile.update_resin_drips()

	if(light_range)
		set_light(light_range)

/obj/effect/alien/resin/special/pylon/Destroy()
	for(var/turf/tile as anything in linked_turfs)
		LAZYREMOVE(tile.linked_pylons, src)
		tile.update_resin_drips()
	linked_turfs = null

	QDEL_NULL(node)
	return ..()

/// Overlapping cores, pylons and active clusters share one resin ceiling.
/turf/proc/update_resin_drips()
	var/obj/effect/weather_vfx_holder/resin_drip/drip = locate() in vis_contents
	if(!protected_by_pylon(TURF_PROTECTION_CAS, src))
		if(drip)
			vis_contents -= drip
		return
	if(drip)
		return
	// Share staggered client side loops across the hive without a timer or object per tile.
	var/static/list/drips[128]
	var/index = rand(1, length(drips))
	if(!drips[index])
		drips[index] = new /obj/effect/weather_vfx_holder/resin_drip()
	vis_contents += drips[index]

/obj/effect/weather_vfx_holder/resin_drip
	icon = 'icons/effects/particles/generic_particles.dmi'
	icon_state = "drip"
	vis_flags = NONE
	color = "#4A5C65"
	alpha = 0
	pixel_y = 11
	blocks_emissive = EMISSIVE_BLOCK_NONE

/obj/effect/weather_vfx_holder/resin_drip/Initialize(mapload)
	. = ..()
	pixel_x = rand(-10, 10)
	var/size = rand(65, 95) * 0.01
	var/matrix/bead = matrix().Scale(size, 0.3)
	transform = bead
	// Resin drip animation
	animate(src, alpha = 0, time = rand(1, 25 SECONDS), loop = -1)
	animate(alpha = 185, transform = matrix().Scale(size, size), time = 0.5 SECONDS)
	animate(pixel_y = rand(-11, -5), transform = matrix().Scale(size, 1.25), time = rand(0.8 SECONDS, 1.2 SECONDS), easing = QUAD_EASING | EASE_IN)
	animate(transform = matrix().Scale(1.4, 0.3), time = 0.1 SECONDS)
	animate(alpha = 0, time = 0.4 SECONDS)
	animate(pixel_y = initial(pixel_y), transform = bead, time = rand(20 SECONDS, 40 SECONDS))

/obj/effect/alien/resin/special/pylon/process(delta_time)
	if(lesser_drone_spawns < lesser_drone_spawn_limit)
		// One every 10 seconds while on ovi, one every 120-ish seconds while off ovi
		lesser_drone_spawns = min(lesser_drone_spawns + ((linked_hive.living_xeno_queen?.ovipositor ? 0.1 : 0.008) * delta_time), lesser_drone_spawn_limit)

/obj/effect/alien/resin/special/pylon/attack_alien(mob/living/carbon/xenomorph/M)
	if(isxeno_builder(M) && M.a_intent == INTENT_HELP && M.hivenumber == linked_hive.hivenumber)
		do_repair(M) //This handles the delay itself.
		return XENO_NO_DELAY_ACTION
	else
		return ..()

/obj/effect/alien/resin/special/pylon/get_examine_text(mob/user)
	. = ..()

	if(!lesser_drone_spawn_limit || (!isobserver(user) && !isxeno(user)))
		return

	var/lesser_count = count_by_type(linked_hive.totalXenos, /mob/living/carbon/xenomorph/lesser_drone)

	. += "Currently holding [SPAN_NOTICE("[floor(lesser_drone_spawns)]")]/[SPAN_NOTICE("[lesser_drone_spawn_limit]")] lesser drones."
	. += "There are currently [SPAN_NOTICE("[lesser_count]")] lesser drones in the hive. The hive can support a total of [SPAN_NOTICE("[linked_hive.get_lesser_drone_limit()]")] lesser drones at present."

/obj/effect/alien/resin/special/pylon/attack_ghost(mob/dead/observer/user)
	. = ..()
	if(!istype(src, /obj/effect/alien/resin/special/pylon/core/bug_hunt))
		spawn_lesser_drone(user)

/obj/effect/alien/resin/special/pylon/proc/can_repair(mob/living/carbon/xenomorph/xeno)
	if(health <= maxhealth * repair_cutoff)
		to_chat(xeno, SPAN_XENOWARNING("\The [name] is too damaged to repair!"))
		return FALSE
	if(health >= maxhealth && !damaged)
		to_chat(xeno, SPAN_XENONOTICE("\The [name] is in good condition, you don't need to repair it."))
		return FALSE
	return TRUE

/obj/effect/alien/resin/special/pylon/proc/do_repair(mob/living/carbon/xenomorph/xeno)
	if(!xeno.plasma_max || !can_repair(xeno))
		return

	var/time_left = xeno.creation_time + repair_spawn_delay - world.time
	if(time_left > 0)
		to_chat(xeno, SPAN_XENOWARNING("We must wait [DisplayTimeText(time_left)] before repairing \the [src]."))
		return

	to_chat(xeno, SPAN_XENONOTICE("We begin adding the plasma to \the [name] to repair it."))
	xeno_attack_delay(xeno)
	if(!do_after(xeno, PYLON_REPAIR_TIME, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD, src) || !can_repair(xeno))
		return

	var/amount_to_use = min(xeno.plasma_stored, (plasma_required_to_repair - plasma_stored))
	plasma_stored += amount_to_use
	xeno.plasma_stored -= amount_to_use

	if(plasma_stored < plasma_required_to_repair)
		to_chat(xeno, SPAN_WARNING("\The [name] requires [plasma_required_to_repair - plasma_stored] more plasma to repair it."))
		return

	damaged = FALSE
	plasma_stored = 0
	health = initial(health)

	if(node?.can_regrow)
		for(var/obj/effect/alien/weeds/weed as anything in node.children)
			if(istype(weed, /obj/effect/alien/weeds/weedwall) || get_dist(node, weed) >= node.node_range)
				continue
			addtimer(CALLBACK(weed, TYPE_PROC_REF(/obj/effect/alien/weeds, weed_expand)), PYLON_WEEDS_REGROWTH_TIME, TIMER_UNIQUE)

	to_chat(xeno, SPAN_XENONOTICE("We have successfully repaired \the [name]."))
	playsound(loc, "alien_resin_build", 25)

/obj/effect/alien/resin/special/pylon/proc/place_node()
	var/obj/effect/alien/weeds/node/pylon/pylon_node = new node_type(loc, null, null, linked_hive)
	pylon_node.resin_parent = src
	return pylon_node

/obj/effect/alien/resin/special/pylon/proc/claim_spawn(mob/xeno_candidate)
	return TRUE

/obj/effect/alien/resin/special/pylon/proc/spawn_lesser_drone(mob/xeno_candidate)
	if(!linked_hive.can_spawn_as_lesser_drone(xeno_candidate, src))
		return FALSE

	if(tgui_alert(xeno_candidate, "Are you sure you want to become a lesser drone?", "Confirmation", list("Yes", "No")) != "Yes")
		return FALSE

	if(QDELETED(src) || !linked_hive.can_spawn_as_lesser_drone(xeno_candidate, src) || !claim_spawn(xeno_candidate))
		return FALSE

	var/mob/living/carbon/xenomorph/lesser_drone/new_drone = new(loc, null, linked_hive.hivenumber)
	xeno_candidate.mind.transfer_to(new_drone, TRUE)
	lesser_drone_spawns -= 1
	new_drone.visible_message(SPAN_XENODANGER("A lesser drone emerges out of [src]!"), SPAN_XENODANGER("You emerge out of [src] and awaken from your slumber. For the Hive!"))
	playsound(new_drone, 'sound/effects/xeno_newlarva.ogg', 25, TRUE)
	new_drone.generate_name()

	msg_admin_niche("[key_name(new_drone)] has joined as a lesser drone at ([x],[y],[z]).")

	return TRUE

/obj/effect/alien/resin/special/pylon/endgame
	cover_range = WEED_RANGE_CORE
	protection_level = TURF_PROTECTION_CAS
	var/activated = FALSE

/obj/effect/alien/resin/special/pylon/endgame/Initialize(mapload, mob/builder)
	. = ..()
	LAZYADD(linked_hive.active_endgame_pylons, src)

/obj/effect/alien/resin/special/pylon/endgame/Destroy()
	LAZYREMOVE(linked_hive.active_endgame_pylons, src)
	if(istype(SSticker.mode, /datum/game_mode/colonialmarines/forward_base))
		var/datum/game_mode/colonialmarines/forward_base/mode = SSticker.mode
		mode.update_hive_surge(linked_hive)
	if(activated)
		activated = FALSE

		if(hijack_delete)
			return ..()

		marine_announcement("ALERT.\n\nEnergy build up around communication relay at [get_area_name(src)] halted.", "[MAIN_AI_SYSTEM] Biological Scanner")

		for(var/hivenumber in GLOB.hive_datum)
			var/datum/hive_status/checked_hive = GLOB.hive_datum[hivenumber]
			if(!length(checked_hive.totalXenos))
				continue

			if(checked_hive == linked_hive)
				xeno_announcement(SPAN_XENOANNOUNCE("We have lost our control of the tall's communication relay at [get_area_name(src)]."), hivenumber, XENO_GENERAL_ANNOUNCE)
			else
				xeno_announcement(SPAN_XENOANNOUNCE("Another hive has lost control of the tall's communication relay at [get_area_name(src)]."), hivenumber, XENO_GENERAL_ANNOUNCE)
		linked_hive.hive_ui.update_pylon_status()
	return ..()

/// Checks if all comms towers are connected and then starts end game content on all pylons if they are
/obj/effect/alien/resin/special/pylon/endgame/proc/comms_relay_connection()
	marine_announcement("ALERT.\n\nIrregular build up of energy around communication relays at [get_area_name(src)], biological hazard detected.\n\nDANGER: Hazard is strengthening xenomorphs, advise urgent termination of hazard by ground forces.", "[MAIN_AI_SYSTEM] Biological Scanner")

	for(var/hivenumber in GLOB.hive_datum)
		var/datum/hive_status/checked_hive = GLOB.hive_datum[hivenumber]
		if(!length(checked_hive.totalXenos))
			continue

		if(checked_hive == linked_hive)
			xeno_announcement(SPAN_XENOANNOUNCE("We have harnessed the tall's communication relay at [get_area_name(src)].\n\nWe will now grow royal resin from this pylon. Hold it!"), hivenumber, XENO_GENERAL_ANNOUNCE)
		else
			xeno_announcement(SPAN_XENOANNOUNCE("Another hive has harnessed the tall's communication relay at [get_area_name(src)].[linked_hive.faction_is_ally(checked_hive.name) ? "" : " Stop them!"]"), hivenumber, XENO_GENERAL_ANNOUNCE)

	activated = TRUE
	if(istype(SSticker.mode, /datum/game_mode/colonialmarines/forward_base))
		var/datum/game_mode/colonialmarines/forward_base/mode = SSticker.mode
		mode.update_hive_surge(linked_hive)
	addtimer(CALLBACK(src, PROC_REF(give_royal_resin)), XENO_PYLON_ACTIVATION_COOLDOWN, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_LOOP|TIMER_DELETE_ME)

/// Looped proc via timer to give larva after time
/obj/effect/alien/resin/special/pylon/endgame/proc/give_royal_resin()
	if(!activated)
		return

	if(!linked_hive.hive_location || !linked_hive.living_xeno_queen)
		return

	if(linked_hive.buff_points < linked_hive.max_buff_points)
		linked_hive.buff_points += 1

//Hive Core - Generates strong weeds, supports other buildings
/obj/effect/alien/resin/special/pylon/core
	name = XENO_STRUCTURE_CORE
	desc = "A giant pulsating mound of mass. It looks very much alive."
	icon_state = "core"
	health = 1200
	light_range = 4
	cover_range = WEED_RANGE_CORE
	node_type = /obj/effect/alien/weeds/node/pylon/core
	var/hardcore = FALSE
	var/next_attacked_message = 5 SECONDS
	var/last_attacked_message = 0
	var/warn = TRUE // should we warn of hivecore destruction?
	var/heal_amount = 100
	var/heal_interval = 10 SECONDS
	var/last_healed = 0
	var/last_attempt = 0 // logs time of last attempt to prevent spam. if you want to destroy it, you must commit.
	var/last_larva_time = 0
	var/last_larva_pool_time = 0
	var/last_surge_time = 0
	var/spawn_cooldown = 30 SECONDS
	var/surge_cooldown = 90 SECONDS
	var/surge_incremental_reduction = 3 SECONDS

	plane = FLOOR_PLANE

	protection_level = TURF_PROTECTION_OB

	lesser_drone_spawn_limit = 10

/obj/effect/alien/resin/special/pylon/core/bug_hunt
	health = 6000
	repair_spawn_delay = 20 SECONDS
	repair_cutoff = 0.33
	cover_range = /obj/effect/alien/weeds/node/pylon/core/bug_hunt::node_range
	node_type = /obj/effect/alien/weeds/node/pylon/core/bug_hunt
	var/attack_announced = FALSE
	var/obj/structure/tunnel/hive_core/tunnel
	COOLDOWN_DECLARE(xeno_spawn_cooldown)

/obj/effect/alien/resin/special/pylon/core/bug_hunt/Initialize(mapload, datum/hive_status/hive_ref)
	if(!(locate(/obj/effect/landmark/queen_spawn) in loc))
		protection_level = TURF_PROTECTION_MORTAR
	. = ..(mapload, hive_ref || GLOB.hive_datum[XENO_HIVE_NORMAL])
	if(. == INITIALIZE_HINT_QDEL)
		return
	tunnel = new(loc, linked_hive.hivenumber)
	addtimer(CALLBACK(src, PROC_REF(lay_egg)), 30 SECONDS, TIMER_LOOP|TIMER_DELETE_ME)
	var/datum/game_mode/bug_hunt/mode = SSticker.mode
	if(istype(mode))
		mode.update_hive_core_count(linked_hive)

/obj/effect/alien/resin/special/pylon/core/bug_hunt/Destroy()
	QDEL_NULL(tunnel)
	return ..()

/obj/effect/alien/resin/special/pylon/core/bug_hunt/get_examine_text(mob/user)
	. = ..()
	if(isobserver(user))
		. += SPAN_XENONOTICE("Click the core to spawn as a Drone, or use the 'Join as Lesser Drone' button on your HUD.")
	else if(isxeno(user))
		. += SPAN_XENONOTICE("Alt-click to enter or exit the tunnel.")

/obj/effect/alien/resin/special/pylon/core/bug_hunt/attack_ghost(mob/dead/observer/user)
	. = ..()
	var/datum/game_mode/bug_hunt/mode = SSticker.mode
	if(istype(mode))
		mode.attempt_to_join_as_xeno(user, selected_core = src)

/obj/effect/alien/resin/special/pylon/core/bug_hunt/attack_alien(mob/living/carbon/xenomorph/xeno)
	if(xeno.a_intent == INTENT_HELP)
		return ..()
	return XENO_NO_DELAY_ACTION

/obj/effect/alien/resin/special/pylon/core/bug_hunt/clicked(mob/user, list/mods)
	if(QDELETED(tunnel))
		return ..()
	if(user.loc == tunnel && (mods[ALT_CLICK] || mods[CTRL_CLICK]))
		return tunnel.clicked(user, mods)
	var/mob/living/carbon/xenomorph/xeno = user
	if(!mods[ALT_CLICK] || !istype(xeno) || xeno.hivenumber != linked_hive.hivenumber)
		return ..()
	if(isturf(xeno.loc) && xeno.next_move < world.time && !xeno.is_mob_incapacitated() && Adjacent(xeno))
		xeno.click_adjacent(tunnel, null, mods)
	return TRUE

/obj/effect/alien/resin/special/pylon/core/bug_hunt/attackby(obj/item/attack_item, mob/user)
	if(isxeno(user))
		return
	return ..()

/obj/effect/alien/resin/special/pylon/core/bug_hunt/hitby(atom/movable/thrown)
	if(isxeno(thrown.launch_metadata?.thrower) || istype(thrown, /obj/item/clothing/mask/facehugger))
		return
	return ..()

/obj/effect/alien/resin/special/pylon/core/bug_hunt/get_projectile_hit_boolean(obj/projectile/firing_projectile)
	if(isxeno(firing_projectile.firer) || (firing_projectile.ammo?.flags_ammo_behavior & AMMO_XENO))
		return FALSE
	return ..()

/obj/effect/alien/resin/special/pylon/core/bug_hunt/proc/lay_egg()
	if(length(loc.contents) <= 25)
		new /obj/item/xeno_egg(loc, linked_hive.hivenumber)

/obj/effect/alien/resin/special/pylon/core/bug_hunt/proc/can_spawn_xeno()
	return health > 0 && !COOLDOWN_TIMELEFT(src, xeno_spawn_cooldown)

/obj/effect/alien/resin/special/pylon/core/bug_hunt/claim_spawn(mob/xeno_candidate)
	if(!can_spawn_xeno())
		to_chat(xeno_candidate, SPAN_WARNING("That hive core isn't ready."))
		return FALSE
	COOLDOWN_START(src, xeno_spawn_cooldown, 5 SECONDS)
	return TRUE

/obj/effect/alien/resin/special/pylon/core/bug_hunt/healthcheck()
	if(!attack_announced && health < maxhealth)
		attack_announced = TRUE
		xeno_announcement("Our hive core at [get_area_name(src)] is under attack!", linked_hive.hivenumber, XENO_GENERAL_ANNOUNCE)
	return ..()

/obj/effect/alien/resin/special/pylon/core/bug_hunt/announce_destruction()
	var/datum/game_mode/bug_hunt/mode = SSticker.mode
	if(istype(mode))
		mode.update_hive_core_count(linked_hive)
	xeno_announcement("Our hive core at [get_area_name(src)] has been destroyed! Vengeance!", linked_hive.hivenumber, XENO_GENERAL_ANNOUNCE)

/obj/effect/alien/resin/special/pylon/core/Initialize(mapload, datum/hive_status/hive_ref)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		linked_hive = null
		return

	if(hive_ref)
		hive_ref.set_hive_location(src)

/obj/effect/alien/resin/special/pylon/core/set_hive_data(atom/focused_atom, hivenumber)
	. = ..()
	SSminimaps.remove_marker(src)
	var/hud_flags = get_minimap_flag_for_faction(hivenumber)
	var/datum/game_mode/bug_hunt/mode = SSticker.mode
	if(istype(mode))
		hud_flags |= get_minimap_flag_for_faction(mode.human_faction)
	SSminimaps.add_marker(src, hud_flags, image('icons/ui_icons/map_blips.dmi', null, "core"))

/obj/effect/alien/resin/special/pylon/core/process(delta_time)
	. = ..()

	// Handle spawning larva if core is connected to a hive
	if(linked_hive)
		for(var/mob/living/carbon/xenomorph/larva/worm in range(2, src))
			if((!worm.ckey || worm.stat == DEAD) && worm.burrowable && (worm.hivenumber == linked_hive.hivenumber) && !QDELETED(worm))
				visible_message(SPAN_XENODANGER("[worm] quickly burrows into \the [src]."))
				if(!worm.banished)
					// Goob job bringing her back home, but no doubling please
					linked_hive.stored_larva++
					linked_hive.hive_ui.update_burrowed_larva()
				qdel(worm)

	if(linked_hive?.allow_core_larva_spawning)
		var/count_spawned = 0
		var/spawning_larva = last_larva_time + spawn_cooldown < world.time && can_spawn_larva()
		if(spawning_larva)
			last_larva_time = world.time
		if(spawning_larva || last_larva_pool_time + spawn_cooldown * 4 < world.time)
			last_larva_pool_time = world.time
			var/list/players_with_xeno_pref = get_alien_candidates(linked_hive)
			if(spawning_larva)
				var/i = 0
				while(i < length(players_with_xeno_pref) && can_spawn_larva())
					if(spawn_burrowed_larva(players_with_xeno_pref[++i]))
						// We were in spawning_larva mode and successfully spawned someone
						count_spawned++
			// Update everyone's queue status
			message_alien_candidates(players_with_xeno_pref, dequeued = count_spawned)

		if(linked_hive.hijack_burrowed_surge && (last_surge_time + surge_cooldown) < world.time)
			last_surge_time = world.time
			linked_hive.stored_larva++
			linked_hive.hijack_burrowed_left--
			if(GLOB.larva_pool_candidate_count < 1 + count_spawned)
				notify_ghosts(header = "Claim Xeno", message = "The Hive has gained another burrowed larva! Click to take it.", source = src, action = NOTIFY_JOIN_XENO, enter_link = "join_xeno=1")
			if(surge_cooldown > 30 SECONDS) //mostly for sanity purposes
				surge_cooldown = surge_cooldown - surge_incremental_reduction //ramps up over time
			if(linked_hive.hijack_burrowed_left < 1)
				linked_hive.hijack_burrowed_surge = FALSE
				xeno_message(SPAN_XENOANNOUNCE("The hive's power wanes. We will no longer gain burrowed larva over time."), 3, linked_hive.hivenumber)

	// Hive core can repair itself over time
	if(health < maxhealth && last_healed <= world.time && health > maxhealth * repair_cutoff)
		health += min(heal_amount, maxhealth-health)
		last_healed = world.time + heal_interval

/obj/effect/alien/resin/special/pylon/core/proc/can_spawn_larva()
	if(!linked_hive.allow_core_larva_spawning || linked_hive.hardcore)
		return FALSE

	return linked_hive.stored_larva

/obj/effect/alien/resin/special/pylon/core/proc/spawn_burrowed_larva(mob/xeno_candidate)
	if(can_spawn_larva() && xeno_candidate)
		var/mob/living/carbon/xenomorph/larva/new_xeno = spawn_hivenumber_larva(loc, linked_hive.hivenumber)
		if(isnull(new_xeno))
			return FALSE

		new_xeno.visible_message(SPAN_XENODANGER("A larva suddenly emerges from [src]!"),
		SPAN_XENODANGER("We emerge from [src] and awaken from our slumber. For the Hive!"))
		msg_admin_niche("[key_name(new_xeno)] emerged from \a [src]. [ADMIN_JMP(src)]")
		playsound(new_xeno, 'sound/effects/xeno_newlarva.ogg', 50, 1)
		if(!SSticker.mode.transfer_xeno(xeno_candidate, new_xeno))
			qdel(new_xeno)
			return FALSE
		to_chat(new_xeno, SPAN_XENOANNOUNCE("You are a xenomorph larva awakened from slumber!"))
		to_chat(new_xeno, SPAN_XENOANNOUNCE("Remember you should not be leaving the safety of the hive unless under threat, and should be keeping yourself safe until you evolve!"))
		playsound(new_xeno, 'sound/effects/xeno_newlarva.ogg', 50, 1)
		if(new_xeno.client)
			if(new_xeno.client.prefs.toggles_flashing & FLASH_POOLSPAWN)
				window_flash(new_xeno.client)

		linked_hive.stored_larva--
		linked_hive.hive_ui.update_burrowed_larva()

		return TRUE
	return FALSE

/obj/effect/alien/resin/special/pylon/core/attackby(obj/item/attack_item, mob/user)
	if(!istype(attack_item, /obj/item/grab) || !isxeno(user))
		return ..(attack_item, user)

	var/larva_amount = 0 // The amount of larva they get

	var/obj/item/grab/grab = attack_item
	if(!isxeno(grab.grabbed_thing))
		return
	var/mob/living/carbon/carbon_mob = grab.grabbed_thing
	if(carbon_mob.buckled)
		to_chat(user, SPAN_XENOWARNING("Unbuckle first!"))
		return
	if(!linked_hive || carbon_mob.stat != DEAD)
		return

	if(SSticker.mode && !(SSticker.mode.flags_round_type & MODE_XVX))
		return // For now, disabled on gamemodes that don't support it (primarily distress signal)

	// Will probably allow for hives to slowly gain larva by killing hostile xenos and taking them to the hive core
	// A self sustaining cycle until one hive kills more of the other hive to tip the balance

	// Makes attacking hives very profitable if they can successfully wipe them out without suffering any significant losses
	var/mob/living/carbon/xenomorph/xeno = carbon_mob
	if(xeno.hivenumber != linked_hive.hivenumber)
		if(isqueen(xeno))
			larva_amount = 5
		else
			larva_amount += max(xeno.tier, 1) // Now you always gain larva.
	else
		return

	if(!do_after(user, 10, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_GENERIC))
		return

	visible_message(SPAN_DANGER("[src] engulfs [xeno] in resin!"))
	playsound(src, "alien_resin_build", 25, 1)
	qdel(xeno)

	linked_hive.stored_larva += larva_amount
	linked_hive.hive_ui.update_burrowed_larva()

/obj/effect/alien/resin/special/pylon/core/attack_alien(mob/living/carbon/xenomorph/M)
	if(M.a_intent != INTENT_HELP && M.can_destroy_special() && M.hivenumber == linked_hive.hivenumber)
		if(!hardcore && last_attempt + 6 SECONDS > world.time)
			to_chat(M,SPAN_WARNING("We have attempted to destroy \the [src] too recently! Wait a bit!")) // no spammy
			return XENO_NO_DELAY_ACTION

		else if(warn && world.time > XENOMORPH_PRE_SETUP_CUTOFF)
			if((alert(M, "Are we sure that you want to destroy the hive core? (There will be a 5 minute cooldown before you can build another one.)", , "Yes", "No") != "Yes"))
				return XENO_NO_DELAY_ACTION

			INVOKE_ASYNC(src, PROC_REF(startDestroying),M)
			return XENO_NO_DELAY_ACTION

		else if(world.time < XENOMORPH_PRE_SETUP_CUTOFF)
			if((alert(M, "Are we sure that we want to remove the hive core? No cooldown will be applied.", , "Yes", "No") != "Yes"))
				return XENO_NO_DELAY_ACTION

			INVOKE_ASYNC(src, PROC_REF(startDestroying),M)
			return XENO_NO_DELAY_ACTION

	if(linked_hive)
		var/current_health = health
		if(hardcore && HIVE_ALLIED_TO_HIVE(M.hivenumber, linked_hive.hivenumber))
			return XENO_NO_DELAY_ACTION
		. = ..()

		if(hardcore && last_attacked_message < world.time && current_health > health)
			xeno_message(SPAN_XENOANNOUNCE("The hive core is under attack!"), 2, linked_hive.hivenumber)
			last_attacked_message = world.time + next_attacked_message
	else
		. = ..()

/obj/effect/alien/resin/special/pylon/core/Destroy()
	if(linked_hive)
		visible_message(SPAN_XENOHIGHDANGER("The resin roof withers away as \the [src] dies!"), max_distance = WEED_RANGE_CORE)
		if(linked_hive.hive_location == src)
			linked_hive.hive_location = null
			for(var/obj/effect/alien/resin/special/pylon/core/core as anything in linked_hive.hive_structures[XENO_STRUCTURE_CORE])
				if(QDELETED(core))
					continue
				linked_hive.set_hive_location(core)
				break
		if(world.time < XENOMORPH_PRE_SETUP_CUTOFF && !hardcore)
			. = ..()
			return
		if(linked_hive.hive_structures_limit[XENO_STRUCTURE_CORE])
			linked_hive.hivecore_cooldown = TRUE
			INVOKE_ASYNC(src, PROC_REF(cooldownFinish), linked_hive)
		if(hardcore)
			xeno_message(SPAN_XENOANNOUNCE("We can no longer gain new sisters or another Queen. Additionally, we are unable to heal if our Queen is dead."), 2, linked_hive.hivenumber)
			linked_hive.hardcore = TRUE
			linked_hive.allow_queen_evolve = FALSE
			linked_hive.hive_structures_limit[XENO_STRUCTURE_CORE] = 0
			xeno_announcement("\The [linked_hive.name] has lost their hive core!", "everything", HIGHER_FORCE_ANNOUNCE)

		if(linked_hive.hijack_burrowed_surge)
			visible_message(SPAN_XENODANGER("We hear something resembling a scream from [src] as it's destroyed!"))
			xeno_message(SPAN_XENOANNOUNCE("Psychic pain storms throughout the hive as [src] is destroyed! We will no longer gain burrowed larva over time."), 3, linked_hive.hivenumber)
			linked_hive.hijack_burrowed_surge = FALSE

	return ..()

/obj/effect/alien/resin/special/pylon/core/proc/startDestroying(mob/living/carbon/xenomorph/M)
	xeno_message(SPAN_XENOANNOUNCE("[M] is destroying \the [src]!"), 3, linked_hive.hivenumber)
	visible_message(SPAN_DANGER("[M] starts destroying \the [src]!"))
	last_attempt = world.time //spamcheck
	if(!do_after(M, 5 SECONDS , INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_HOSTILE))
		to_chat(M,SPAN_WARNING("You stop destroying \the [src]."))
		visible_message(SPAN_WARNING("[M] stops destroying \the [src]."))
		last_attempt = world.time // update the spam check
		return XENO_NO_DELAY_ACTION
	qdel(src)

/obj/effect/alien/resin/special/pylon/core/proc/cooldownFinish(datum/hive_status/linked_hive)
	sleep(HIVECORE_COOLDOWN)
	if(linked_hive.hivecore_cooldown) // check if its true so we don't double set it.
		linked_hive.hivecore_cooldown = FALSE
		xeno_message(SPAN_XENOANNOUNCE("The weeds have recovered! A new hive core can be built!"), 3, linked_hive.hivenumber)
	else
		log_admin("Hivecore cooldown reset proc aborted due to hivecore cooldown var being set to false before the cooldown has finished!")
		// Tell admins that this condition is reached so they know what has happened if it fails somehow
		return

#undef PYLON_REPAIR_TIME
#undef PYLON_WEEDS_REGROWTH_TIME

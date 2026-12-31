#define XENO_QUEEN_AGE_TIME (10 MINUTES)
#define XENO_QUEEN_TEMP_AGE_DURATION (1 MINUTES)
#define XENO_QUEEN_TEMP_AGE_EXTENSION (15 SECONDS)
#define XENO_QUEEN_DEATH_DELAY (5 MINUTES)
#define YOUNG_QUEEN_HEALTH_MULTIPLIER 0.5

/datum/caste_datum/queen
	var/screech_close_range = 4
	var/screech_range = 7
	var/screech_close_stun = 4
	var/screech_far_stun = 3
	/// Abilities gained after maturing
	var/list/mature_actions = list(
		/datum/action/xeno_action/onclick/screech, //custom macro, Screech
		/datum/action/xeno_action/activable/xeno_spit/queen_macro, //third macro
		/datum/action/xeno_action/onclick/shift_spits, //second macro
	)
	caste_type = XENO_CASTE_QUEEN
	playstyle = "Direct the hive with orders and pheromones. Grow an ovipositor to lay eggs and use overwatch to heal sisters and build resin around them. Weak while immature, gain more health and unlock the powerful Screech and Spit abilities once mature."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/place_construction/not_primary, //normally fifth macro but not as important for queen
		/datum/action/xeno_action/activable/corrosive_acid,
		/datum/action/xeno_action/onclick/emit_pheromones,
		/datum/action/xeno_action/activable/gut,
		/datum/action/xeno_action/onclick/plant_weeds, //first macro, and fits near the resin structure buttons
		/datum/action/xeno_action/onclick/choose_resin/queen_macro, //fourth macro
		/datum/action/xeno_action/activable/secrete_resin/queen_macro, //fifth macro
		/datum/action/xeno_action/onclick/grow_ovipositor,
		/datum/action/xeno_action/onclick/queen_word,
		/datum/action/xeno_action/onclick/manage_hive,
		/datum/action/xeno_action/onclick/send_thoughts,
		/datum/action/xeno_action/activable/info_marker/queen,
		/datum/action/xeno_action/onclick/autoweeding_toggle,
	)
	tier = 0

	melee_damage_lower = XENO_DAMAGE_TIER_4
	melee_damage_upper = XENO_DAMAGE_TIER_6
	melee_vehicle_damage = XENO_DAMAGE_TIER_9 //Queen and Ravs have extra multiplier when dealing damage in multitile_interaction.dm
	max_health = XENO_HEALTH_QUEEN
	plasma_gain = XENO_PLASMA_GAIN_TIER_7
	plasma_max = XENO_PLASMA_TIER_10
	xeno_explosion_resistance = XENO_EXPLOSIVE_ARMOR_TIER_10
	armor_deflection = XENO_ARMOR_TIER_2
	evasion = XENO_EVASION_NONE
	speed = XENO_SPEED_QUEEN

	build_time_mult = BUILD_TIME_MULT_BUILDER

	is_intelligent = 1
	evolution_allowed = FALSE
	caste_desc = "The Queen, in all her glory."
	spit_types = list(/datum/ammo/xeno/toxin/queen, /datum/ammo/xeno/acid/spatter)
	can_hold_facehuggers = 0
	can_hold_eggs = CAN_HOLD_ONE_HAND
	acid_level = 2
	weed_level = WEED_LEVEL_STANDARD
	can_be_revived = FALSE

	behavior_delegate_type = /datum/behavior_delegate/queen

	tackle_min = 2
	tackle_max = 6
	tackle_chance = 55

	aura_strength = XENO_PHERO_STRENGTH_VERY_STRONG
	tacklestrength_min = 5
	tacklestrength_max = 6

	minimum_xeno_playtime = 9 HOURS
	minimum_evolve_time = 0

	minimap_icon = "xenoqueen"
	minimap_background = "xeno_ruler"

	royal_caste = TRUE

	organ_type = /obj/item/organ/xeno/queen
	organ_regen_time = 10 MINUTES

/proc/update_living_queens() // needed to update when you change a queen to a different hive
	var/datum/hive_status/hive
	outer_loop:
		for(var/hivenumber in GLOB.hive_datum)
			hive = GLOB.hive_datum[hivenumber]
			if(hive.living_xeno_queen)
				if(hive.living_xeno_queen.hivenumber == hive.hivenumber)
					continue
			for(var/mob/living/carbon/xenomorph/queen/Q in GLOB.living_xeno_list)
				if(Q.hivenumber == hive.hivenumber && !should_block_game_interaction(Q))
					hive.living_xeno_queen = Q
					xeno_message(SPAN_XENOANNOUNCE("A new Queen has risen to lead the Hive! Rejoice!"),3,hive.hivenumber)
					continue outer_loop
			hive.living_xeno_queen = null

/mob/hologram/queen
	name = "Queen Eye"
	action_icon_state = "queen_exit"
	motion_sensed = TRUE

	color = "#a800a8"

	hud_possible = list(XENO_STATUS_HUD)

	var/mob/is_watching

	var/hivenumber = XENO_HIVE_NORMAL
	var/next_point = 0

	var/point_delay = 1 SECONDS


/mob/hologram/queen/Initialize(mapload, mob/living/carbon/xenomorph/queen/Q)
	if(!Q)
		return INITIALIZE_HINT_QDEL

	if(!istype(Q))
		stack_trace("Tried to initialize a /mob/hologram/queen on type ([Q.type])")
		return INITIALIZE_HINT_QDEL

	if(!Q.ovipositor)
		return INITIALIZE_HINT_QDEL

	// Make sure to turn off any previous overwatches
	Q.overwatch(stop_overwatch = TRUE)

	. = ..()
	RegisterSignal(Q, COMSIG_MOB_PRE_CLICK, PROC_REF(handle_overwatch))
	RegisterSignal(Q, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR, PROC_REF(exit_hologram))
	RegisterSignal(Q, COMSIG_XENO_OVERWATCH_XENO, PROC_REF(start_watching))
	RegisterSignal(Q, list(
		COMSIG_XENO_STOP_OVERWATCH,
		COMSIG_XENO_STOP_OVERWATCH_XENO
	), PROC_REF(stop_watching))
	RegisterSignal(Q, COMSIG_MOB_REAL_NAME_CHANGED, PROC_REF(on_name_changed))
	RegisterSignal(Q, COMSIG_XENO_SET_HIVE, PROC_REF(on_hive_change))
	RegisterSignal(src, COMSIG_MOVABLE_TURF_ENTER, PROC_REF(turf_weed_only))

	apply_hive(Q.hive)
	Q.sight |= SEE_TURFS|SEE_OBJS

/// The Queen's hive is still the old one when COMSIG_XENO_SET_HIVE fires.
/mob/hologram/queen/proc/on_hive_change(mob/living/carbon/xenomorph/queen/queen, datum/hive_status/old_hive, datum/hive_status/new_hive)
	SIGNAL_HANDLER
	if(old_hive == new_hive)
		return
	remove_from_all_mob_huds()
	apply_hive(new_hive)

/mob/hologram/queen/proc/apply_hive(datum/hive_status/hive)
	hivenumber = hive.hivenumber
	color = hive.color || initial(color)
	med_hud_set_status()
	add_to_all_mob_huds()

/mob/hologram/queen/proc/exit_hologram()
	SIGNAL_HANDLER

	var/obj/structure/tent/tent = locate() in ((get_turf(linked_mob)).contents)

	var/atom/movable/screen/plane_master/roof/roof_plane = linked_mob.hud_used.plane_masters["[ROOF_PLANE]"]

	if(!tent)
		roof_plane?.invisibility = 0
	else if (roof_plane?.invisibility == 0)
		roof_plane?.invisibility = INVISIBILITY_MAXIMUM

	qdel(src)

/mob/hologram/queen/handle_move(mob/living/carbon/xenomorph/X, NewLoc, direct)
	if(is_watching && (turf_weed_only(src, is_watching.loc) & COMPONENT_TURF_DENY_MOVEMENT))
		return COMPONENT_OVERRIDE_MOVE

	X.overwatch(stop_overwatch = TRUE)

	return ..()


/mob/hologram/queen/proc/set_watch_target(mob/target)
	SHOULD_CALL_PARENT(TRUE)
	if(is_watching == target)
		return
	is_watching = target
	SEND_SIGNAL(src, COMSIG_QUEEN_EYE_TARGET_CHANGED)

/mob/hologram/queen/proc/start_watching(mob/living/carbon/xenomorph/X, mob/living/carbon/xenomorph/target)
	SIGNAL_HANDLER
	forceMove(target)
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(target_watching_qdeleted))
	set_watch_target(target)
	return

// able to stop watching here before the loc is set to null
/mob/hologram/queen/proc/target_watching_qdeleted(mob/living/carbon/xenomorph/target)
	SIGNAL_HANDLER
	stop_watching(linked_mob, target)

/mob/hologram/queen/proc/stop_watching(mob/living/carbon/xenomorph/X, mob/living/carbon/xenomorph/target)
	SIGNAL_HANDLER
	if(target)
		if(loc == target)
			var/turf/T = get_turf(target)

			if(T)
				forceMove(T)
		UnregisterSignal(target, COMSIG_PARENT_QDELETING)

	if(!isturf(loc) || (turf_weed_only(src, loc) & COMPONENT_TURF_DENY_MOVEMENT))
		forceMove(X.loc)

	set_watch_target(null)
	X.reset_view()
	return

/mob/hologram/queen/proc/on_name_changed(mob/parent, old_name, new_name)
	SIGNAL_HANDLER
	name = "[initial(src.name)] ([new_name])"

/mob/hologram/queen/proc/turf_weed_only(mob/self, turf/crossing_turf)
	SIGNAL_HANDLER

	if(!crossing_turf)
		return COMPONENT_TURF_DENY_MOVEMENT

	if(istype(crossing_turf, /turf/closed/wall))
		var/turf/closed/wall/crossing_wall = crossing_turf
		if(crossing_wall.turf_flags & TURF_HULL && !istype(crossing_wall, /turf/closed/wall/mineral/bone_resin/burrowable))
			return COMPONENT_TURF_DENY_MOVEMENT

	var/list/turf_area = range(3, crossing_turf)

	var/obj/effect/alien/weeds/nearby_weeds = locate() in turf_area
	if(nearby_weeds && HIVE_ALLIED_TO_HIVE(nearby_weeds.hivenumber, hivenumber))
		var/obj/effect/alien/crossing_turf_weeds = locate() in crossing_turf
		if(crossing_turf_weeds)
			crossing_turf_weeds.update_icon() //randomizes the icon of the turf when crossed over*/
		return COMPONENT_TURF_ALLOW_MOVEMENT

	return COMPONENT_TURF_DENY_MOVEMENT

/mob/hologram/queen/proc/handle_overwatch(mob/living/carbon/xenomorph/queen/Q, atom/A, mods)
	SIGNAL_HANDLER

	var/turf/T = get_turf(A)
	if(!istype(T))
		return

	if(mods[SHIFT_CLICK] && mods[MIDDLE_CLICK])
		if(next_point > world.time)
			return COMPONENT_INTERRUPT_CLICK

		next_point = world.time + point_delay

		var/message = SPAN_XENONOTICE("[Q] points at [A].")

		to_chat(Q, message)
		for(var/mob/living/carbon/xenomorph/X in viewers(7, src))
			if(X == Q)
				continue
			to_chat(X, message)

		var/obj/effect/overlay/temp/point/big/queen/point = new(T, src, A)
		point.setup_hive_point(Q, A)

		return COMPONENT_INTERRUPT_CLICK

	if(!mods[CTRL_CLICK])
		return

	if(isxeno(A))
		var/mob/living/carbon/xenomorph/X = A
		if(X.ally_of_hivenumber(hivenumber))
			Q.overwatch(A)
		return COMPONENT_INTERRUPT_CLICK

	if(!(turf_weed_only(src, T) & COMPONENT_TURF_ALLOW_MOVEMENT))
		return

	move_eye_to(Q, T)
	return COMPONENT_INTERRUPT_CLICK

/// Check the actual weeds, since the minimap can still show recently destroyed tiles.
/mob/hologram/queen/proc/jump_to_weeds(mob/living/carbon/xenomorph/queen/queen, turf/destination)
	if(queen != linked_mob || !queen.ovipositor || queen.hivenumber != hivenumber || !queen.check_state(TRUE))
		return FALSE
	if(destination?.weeds?.hivenumber != hivenumber || !SSmapping.same_z_map(queen.z, destination.z))
		return FALSE
	if(!(turf_weed_only(src, destination) & COMPONENT_TURF_ALLOW_MOVEMENT))
		return FALSE
	move_eye_to(queen, destination)
	return TRUE

/mob/hologram/queen/proc/move_eye_to(mob/living/carbon/xenomorph/queen/queen, turf/destination)
	forceMove(destination)
	if(is_watching)
		queen.overwatch(stop_overwatch = TRUE)

/mob/hologram/queen/handle_view(mob/M, atom/target)
	if(M.client)
		M.client.perspective = EYE_PERSPECTIVE

		if(is_watching)
			M.client.set_eye(is_watching)
		else
			M.client.set_eye(src)

	return COMPONENT_OVERRIDE_VIEW

/mob/hologram/queen/Destroy()
	if(linked_mob)
		var/mob/living/carbon/xenomorph/queen/Q = linked_mob
		if(Q.ovipositor)
			give_action(linked_mob, /datum/action/xeno_action/onclick/eye)

		linked_mob.sight &= ~(SEE_TURFS|SEE_OBJS)

	remove_from_all_mob_huds()
	is_watching = null

	return ..()

/mob/living/carbon/xenomorph/queen
	AUTOWIKI_SKIP(TRUE)

	caste_type = XENO_CASTE_QUEEN
	name = XENO_CASTE_QUEEN
	desc = "A huge, looming alien creature. The biggest and the baddest."
	icon_size = 64
	icon_state = "Queen Walking"
	plasma_types = list(PLASMA_ROYAL)
	attacktext = "bites"
	attack_sound = null
	friendly = "nuzzles"
	wall_smash = 0
	pixel_x = -29 //new offsets for the much bigger sprite.
	old_x = -29
	xenonid_pixel_x = -16
	mob_size = MOB_SIZE_IMMOBILE
	drag_delay = 6 //pulling a big dead xeno is hard
	tier = 0 //Queen doesn't count towards population limit.
	hive_pos = XENO_QUEEN
	small_explosives_stun = FALSE
	pull_speed = 3 //screech/neurodragging is cancer, at the very absolute least get some runner to do it for teamwork
	claw_type = CLAW_TYPE_VERY_SHARP
	fire_immunity = FIRE_IMMUNITY_NO_DAMAGE|FIRE_IMMUNITY_NO_IGNITE
	water_config = /datum/water_overlay_config/xeno/large

	icon_xeno = 'icons/mob/xenos/castes/tier_4/queen.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_4/queen.dmi'

	acid_overlay = icon('icons/mob/xenos/castes/tier_4/queen.dmi', "Queen-Spit")

	weed_food_icon = 'icons/mob/xenos/weeds_64x64.dmi'
	weed_food_states = list("Queen_1","Queen_2","Queen_3")
	weed_food_states_flipped = list("Queen_1","Queen_2","Queen_3")

	tileoffset = 0
	viewsize = 12

	bubble_icon = "alienroyal"

	skull = /obj/item/skull/queen
	pelt = /obj/item/pelt/queen

	inherent_verbs = list(
		/mob/living/carbon/xenomorph/proc/claw_toggle,
		/mob/living/carbon/xenomorph/proc/construction_toggle,
		/mob/living/carbon/xenomorph/proc/destruction_toggle,
		/mob/living/carbon/xenomorph/proc/unnesting_toggle,
		/mob/living/carbon/xenomorph/proc/set_orders,
		/mob/living/carbon/xenomorph/proc/rename_tunnel,
		/mob/living/carbon/xenomorph/proc/set_hugger_reserve_for_morpher,
	)

	var/list/mobile_abilities = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/place_construction/not_primary, //normally fifth macro but not as important for queen
		/datum/action/xeno_action/activable/corrosive_acid,
		/datum/action/xeno_action/onclick/emit_pheromones,
		/datum/action/xeno_action/activable/gut,
		/datum/action/xeno_action/onclick/plant_weeds, //first macro, and fits near the resin structure buttons
		/datum/action/xeno_action/onclick/choose_resin/queen_macro, //fourth macro
		/datum/action/xeno_action/activable/secrete_resin/queen_macro, //fifth macro
		/datum/action/xeno_action/onclick/grow_ovipositor,
		/datum/action/xeno_action/onclick/queen_word,
		/datum/action/xeno_action/onclick/manage_hive,
		/datum/action/xeno_action/onclick/send_thoughts,
		/datum/action/xeno_action/activable/info_marker/queen,
		/datum/action/xeno_action/onclick/screech, //custom macro, Screech
		/datum/action/xeno_action/activable/xeno_spit/queen_macro, //third macro
		/datum/action/xeno_action/onclick/shift_spits, //second macro
		/datum/action/xeno_action/onclick/autoweeding_toggle,
	)

	var/breathing_counter = 0
	var/ovipositor = FALSE //whether the Queen is attached to an ovipositor
	var/ovi_timer = 20 SECONDS
	var/queen_ability_cooldown = 0
	var/egg_amount = 0 //amount of eggs inside the queen
	var/screech_sound_effect_list = list('sound/voice/alien_queen_screech.ogg') //the noise the Queen makes when she screeches. Done this way for VV purposes.
	var/queen_ovipositor_icon
	var/queen_standing_icon
	var/datum/component/tacmap/tacmap

	/// Whether queen has completed normal maturity
	var/queen_aged = FALSE
	/// Normal maturity timer
	var/queen_age_timer_id = TIMER_ID_NULL
	/// Temporary maturity timer
	var/queen_age_temp_timer_id = TIMER_ID_NULL

	/// Whether the queen does some basics in life because its a mindless roundstart queen
	var/auto_queen = FALSE
	COOLDOWN_DECLARE(auto_queen_action)

/mob/living/carbon/xenomorph/queen/handle_death(cause, gibbed)
	playsound(loc, 'sound/voice/alien_queen_died.ogg', 75, 0)

	if(ovipositor)
		dismount_ovipositor(TRUE)

	if(GLOB.hive_datum[hivenumber].stored_larva)
		GLOB.hive_datum[hivenumber].stored_larva = floor(GLOB.hive_datum[hivenumber].stored_larva * 0.5) //Lose half on dead queen

		var/list/players_with_xeno_pref = get_alien_candidates(GLOB.hive_datum[hivenumber])
		if(players_with_xeno_pref && istype(GLOB.hive_datum[hivenumber].hive_location, /obj/effect/alien/resin/special/pylon/core))
			var/turf/larva_spawn = get_turf(GLOB.hive_datum[hivenumber].hive_location)
			var/count = 0
			while(GLOB.hive_datum[hivenumber].stored_larva > 0 && count < length(players_with_xeno_pref)) // still some left
				var/mob/xeno_candidate = players_with_xeno_pref[++count]
				var/mob/living/carbon/xenomorph/larva/new_xeno = new /mob/living/carbon/xenomorph/larva(larva_spawn)
				new_xeno.set_hive_and_update(hivenumber)

				new_xeno.generate_name()
				if(!SSticker.mode.transfer_xeno(xeno_candidate, new_xeno))
					qdel(new_xeno)
					break

				new_xeno.visible_message(SPAN_XENODANGER("A larva suddenly burrows out of the ground!"),
				SPAN_XENODANGER("You burrow out of the ground after feeling an immense tremor through the hive, which quickly fades into complete silence..."))

				GLOB.hive_datum[hivenumber].stored_larva--
				GLOB.hive_datum[hivenumber].hive_ui.update_burrowed_larva()
			if(count)
				message_alien_candidates(players_with_xeno_pref, dequeued = count)

	if(hive && hive.living_xeno_queen == src)
		notify_ghosts(header = "Queen Death", message = "The Queen has been slain!", source = src, action = NOTIFY_ORBIT)
		SScmtv.spectate_event("Queen Death", src)
		xeno_message(SPAN_XENOANNOUNCE("A sudden tremor ripples through the hive... the Queen has been slain! Vengeance!"), 3, hivenumber)
		if(!hive.hive_flags_locked)
			hive.hive_flags = initial(hive.hive_flags)
		hive.set_living_xeno_queen(null)
		//on the off chance there was somehow two queen alive
		for(var/mob/living/carbon/xenomorph/queen/other_queen in GLOB.living_xeno_list)
			if(!QDELETED(other_queen) && other_queen != src && other_queen.hivenumber == hivenumber)
				hive.set_living_xeno_queen(other_queen)
				break
		hive.on_queen_death()
		hive.handle_xeno_leader_pheromones()
		if(SSticker.mode)
			INVOKE_ASYNC(SSticker.mode, TYPE_PROC_REF(/datum/game_mode, check_queen_status), hivenumber)
			LAZYADD(SSticker.mode.dead_queens, "<br>[!isnull(full_designation) ? full_designation : "?"] was [src] [SPAN_BOLDNOTICE("(DIED)")]")

/obj/item/organ/xeno/queen
	name = "queen heart"
	icon_state = "heart_t3"
	item_state = "heart_t3"
	research_value = 8000

	xeno_organ_flags = XENO_ORGAN_ROYAL|XENO_ORGAN_HARDENED|XENO_ORGAN_TACHYCARDIA|XENO_ORGAN_ACID|XENO_ORGAN_SUPPORT


/mob/living/carbon/xenomorph/queen/set_resting(new_resting, silent, instant)
	if(ovipositor && new_resting)
		return
	return ..()

/mob/living/carbon/xenomorph/queen/corrupted
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_CORRUPTED

/mob/living/carbon/xenomorph/queen/bug_hunt
	AUTOWIKI_SKIP(TRUE)
	counts_for_slots = FALSE
	counts_for_roundend = FALSE
	gib_on_ghost = FALSE

	var/const/build_clearance = 3
	var/list/build_area
	var/build_blocker

/mob/living/carbon/xenomorph/queen/bug_hunt/mount_ovipositor()
	..()
	qdel(get_action(src, /datum/action/xeno_action/onclick/remove_eggsac))

/mob/living/carbon/xenomorph/queen/bug_hunt/dismount_ovipositor(instant_dismount)
	return

/mob/living/carbon/xenomorph/queen/bug_hunt/remove_predrop_building()
	..()
	QDEL_NULL_LIST(current_building_nodes)
	set_resin_build_order(list(/datum/resin_construction/resin_turf/wall, /datum/resin_construction/resin_obj/door))
	var/datum/action/xeno_action/onclick/choose_resin/choose_resin = locate() in actions
	choose_resin?.update_button_icon(selected_resin)
	choose_resin?.update_static_data(src)
	var/datum/action/xeno_action/activable/secrete_resin/remote/queen/projected_resin = locate() in actions
	if(projected_resin)
		projected_resin.thick = FALSE

/mob/living/carbon/xenomorph/queen/bug_hunt/can_build_resin(turf/build_turf, resin_type)
	if(!istype(SSticker.mode, /datum/game_mode/bug_hunt))
		return TRUE
	if(resin_type && SSobjectives.first_drop_complete && !(resin_type in resin_build_order))
		return FALSE

	var/list/nearby = range(build_clearance, build_turf)
	if(locate(/obj/vehicle/multitile/apc/command/movierecon) in nearby)
		to_chat(src, SPAN_XENOWARNING("We cannot shape resin within [build_clearance] tiles of an APC."))
		return FALSE
	for(var/mob/living/carbon/human/human in nearby)
		if(human.stat == DEAD)
			continue
		to_chat(src, SPAN_XENOWARNING("We cannot shape resin within [build_clearance] tiles of a tallhost."))
		return FALSE
	return TRUE

/mob/living/carbon/xenomorph/queen/bug_hunt/wait_for_resin_build(turf/build_turf, wait_time, obj/effect/alien/weeds/alien_weeds)
	if(!wait_time || !istype(SSticker.mode, /datum/game_mode/bug_hunt))
		return ..()
	if(action_busy)
		return SECRETE_RESIN_FAIL

	build_area = RANGE_TURFS(build_clearance, build_turf)
	for(var/turf/tile as anything in build_area)
		RegisterSignal(tile, COMSIG_TURF_ENTERED, PROC_REF(on_build_area_entered))
	for(var/obj/vehicle/multitile/apc/command/movierecon/apc in GLOB.command_apc_list)
		RegisterSignal(apc, COMSIG_MOVABLE_MOVED, PROC_REF(on_apc_moved))

	. = ..()

	for(var/turf/tile as anything in build_area)
		UnregisterSignal(tile, COMSIG_TURF_ENTERED)
	for(var/obj/vehicle/multitile/apc/command/movierecon/apc in GLOB.command_apc_list)
		UnregisterSignal(apc, COMSIG_MOVABLE_MOVED)
	build_area = null

	if(!build_blocker)
		return .
	var/blocker = build_blocker
	build_blocker = null
	if(alien_weeds && QDELETED(alien_weeds))
		REMOVE_TRAIT(src, TRAIT_INTERRUPT_DOAFTER, REF(src))
		return SECRETE_RESIN_INTERRUPT
	to_chat(src, SPAN_XENOWARNING("[blocker] moved too close to our construction!"))
	return SECRETE_RESIN_FAIL

/mob/living/carbon/xenomorph/queen/bug_hunt/proc/on_build_area_entered(turf/source, mob/living/carbon/human/human)
	SIGNAL_HANDLER
	if(build_blocker || !istype(human) || human.stat == DEAD)
		return
	build_blocker = "A tallhost"
	ADD_TRAIT(src, TRAIT_INTERRUPT_DOAFTER, REF(src))

/mob/living/carbon/xenomorph/queen/bug_hunt/proc/on_apc_moved(obj/vehicle/multitile/apc/command/movierecon/apc)
	SIGNAL_HANDLER
	if(build_blocker || !length(apc.locs & build_area))
		return
	build_blocker = "An APC"
	ADD_TRAIT(src, TRAIT_INTERRUPT_DOAFTER, REF(src))

/mob/living/carbon/xenomorph/queen/bug_hunt/Login()
	. = ..()
	to_chat(src, SPAN_XENOANNOUNCE("You are the off-map support Queen. You are permanently on your ovipositor and cannot detach or enter the battlefield."))

/mob/living/carbon/xenomorph/queen/bug_hunt/Logout()
	. = ..()
	SetSleeping(0)
	aghosted = TRUE
	auto_queen = TRUE

/mob/living/carbon/xenomorph/queen/forsaken
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_FORSAKEN

/mob/living/carbon/xenomorph/queen/forsaken/combat_ready
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_FORSAKEN
	queen_aged = TRUE

/mob/living/carbon/xenomorph/queen/alpha
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_ALPHA

/mob/living/carbon/xenomorph/queen/bravo
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_BRAVO

/mob/living/carbon/xenomorph/queen/charlie
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_CHARLIE

/mob/living/carbon/xenomorph/queen/delta
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_DELTA

/mob/living/carbon/xenomorph/queen/k_series
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_K_SERIES

/mob/living/carbon/xenomorph/queen/mutated
	AUTOWIKI_SKIP(TRUE)

	hivenumber = XENO_HIVE_MUTATED

/mob/living/carbon/xenomorph/queen/combat_ready
	AUTOWIKI_SKIP(FALSE)
	queen_aged = TRUE

/mob/living/carbon/xenomorph/queen/Initialize()
	. = ..()
	SStracking.set_leader("hive_[hivenumber]", src)
	if(!should_block_game_interaction(src))//so admins can safely spawn Queens in Thunderdome for tests.
		xeno_message(SPAN_XENOANNOUNCE("A new Queen has risen to lead the Hive! Rejoice!"),3,hivenumber)
		notify_ghosts(header = "New Queen", message = "A new Queen has risen.", source = src, action = NOTIFY_ORBIT)
	playsound(loc, 'sound/voice/alien_queen_command.ogg', 75, 0)
	set_resin_build_order(GLOB.resin_build_order_drone)
	for(var/datum/action/xeno_action/action in actions)
		// Also update the choose_resin icon since it resets
		if(istype(action, /datum/action/xeno_action/onclick/choose_resin))
			var/datum/action/xeno_action/onclick/choose_resin/choose_resin_ability = action
			choose_resin_ability.update_button_icon(selected_resin)
			break // Don't need to keep looking

	if(hive.dynamic_evolution && !queen_aged)
		queen_age_timer_id = addtimer(CALLBACK(src, PROC_REF(make_combat_effective)), XENO_QUEEN_AGE_TIME, TIMER_UNIQUE|TIMER_STOPPABLE)
	else
		make_combat_effective()

	AddComponent(/datum/component/footstep, 2 , 35, 11, 4, "alien_footstep_large")
	if(hive.hivenumber == XENO_HIVE_NORMAL)
		tacmap = AddComponent(/datum/component/tacmap, has_drawing_tools=TRUE, minimap_flag=get_minimap_flag_for_faction(hive.hivenumber), has_update=TRUE, drawing=TRUE)
	RegisterSignal(src, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(check_block))
	SSticker.mode?.on_queen_spawn(hive.hivenumber)

/mob/living/carbon/xenomorph/queen/proc/check_block(mob/queen, turf/new_loc)
	SIGNAL_HANDLER
	if(body_position == LYING_DOWN || stat == UNCONSCIOUS)
		return
	for(var/mob/living/carbon/xenomorph/xeno in new_loc.contents)
		if(xeno.stat == DEAD)
			continue
		if(xeno.pass_flags.flags_pass & (PASS_MOB_THRU_XENO|PASS_MOB_THRU) || xeno.flags_pass_temp & PASS_MOB_THRU)
			continue
		if(xeno.hivenumber == hivenumber && !(queen.client?.prefs?.toggle_prefs & TOGGLE_AUTO_SHOVE_OFF))
			xeno.KnockDown((5 DECISECONDS) / GLOBAL_STATUS_MULTIPLIER)
			playsound(src, 'sound/weapons/alien_knockdown.ogg', 25, 1)

/mob/living/carbon/xenomorph/queen/generate_name()
	if(!nicknumber)
		generate_and_set_nicknumber()
	var/name_prefix = hive.prefix
	if(queen_aged)
		age_xeno()
		switch(age)
			if(XENO_YOUNG)
				name = "[name_prefix]Young Queen" //Young
			if(XENO_NORMAL)
				name = "[name_prefix]Queen"  //Regular
			if(XENO_MATURE)
				name = "[name_prefix]Empress"  //Mature
			if(XENO_ELDER)
				name = "[name_prefix]Elder Empress"  //Elite
			if(XENO_ANCIENT)
				name = "[name_prefix]Ancient Empress" //Ancient
			if(XENO_PRIME)
				name = "[name_prefix]Prime Empress" //Prime
	else
		age = XENO_NORMAL
		if(client)
			hud_update()

		name = "[name_prefix]Immature Queen"

	var/name_client_prefix = ""
	var/name_client_postfix = ""
	if(client)
		name_client_prefix = "[(client.xeno_prefix||client.xeno_postfix) ? client.xeno_prefix : "XX"]-"
		name_client_postfix = client.xeno_postfix ? ("-"+client.xeno_postfix) : ""
		if(client?.prefs?.show_queen_name)
			name += " (" + replacetext((name_client_prefix + name_client_postfix), "-","") + ")"


	full_designation = "[name_client_prefix][nicknumber][name_client_postfix]"

	//Update linked data so they show up properly
	change_real_name(src, name)

/mob/living/carbon/xenomorph/queen/set_hive_and_update(new_hivenumber)
	if(!..())
		return FALSE
	update_living_queens()

/// Signal handler for COMSIG_MOB_TAKE_DAMAGE intended to extend temporary maturity by XENO_QUEEN_TEMP_AGE_EXTENSION up to XENO_QUEEN_TEMP_AGE_DURATION
/mob/living/carbon/xenomorph/queen/proc/on_take_damage(owner, damage_data, damage_type)
	SIGNAL_HANDLER
	if(queen_age_temp_timer_id == TIMER_ID_NULL)
		CRASH("[src] called on_take_damage when not temporarily mature!")
	if(damage_data["enviro"])
		return
	var/damage = damage_data["damage"]
	if(damage < 5)
		return
	var/new_duration = min(timeleft(queen_age_temp_timer_id) + XENO_QUEEN_TEMP_AGE_EXTENSION, XENO_QUEEN_TEMP_AGE_DURATION)
	queen_age_temp_timer_id = addtimer(CALLBACK(src, PROC_REF(refresh_combat_effective)), new_duration, TIMER_OVERRIDE|TIMER_UNIQUE|TIMER_STOPPABLE|TIMER_NO_HASH_WAIT)

/// Performs all updates to abilities, name, and health depending on maturity
/mob/living/carbon/xenomorph/queen/proc/refresh_combat_effective()
	if(queen_age_temp_timer_id != TIMER_ID_NULL && isnull(timeleft(queen_age_temp_timer_id)))
		queen_age_temp_timer_id = TIMER_ID_NULL
		UnregisterSignal(src, COMSIG_MOB_TAKE_DAMAGE)

	refresh_combat_abilities()
	recalculate_actions()
	recalculate_health()
	generate_name()

/// Matures the queen either permanently or temporarily
/mob/living/carbon/xenomorph/queen/proc/make_combat_effective(temporary=FALSE)
	if(temporary)
		if(timeleft(queen_age_timer_id) <= XENO_QUEEN_TEMP_AGE_DURATION)
			// Just give them full maturity
			temporary = FALSE
		else
			var/already_temp_mature = queen_age_temp_timer_id != TIMER_ID_NULL
			if(!already_temp_mature)
				RegisterSignal(src, COMSIG_MOB_TAKE_DAMAGE, PROC_REF(on_take_damage))
			queen_age_temp_timer_id = addtimer(CALLBACK(src, PROC_REF(refresh_combat_effective)), XENO_QUEEN_TEMP_AGE_DURATION, TIMER_OVERRIDE|TIMER_UNIQUE|TIMER_STOPPABLE|TIMER_NO_HASH_WAIT)
			if(already_temp_mature)
				return

	if(!temporary)
		queen_aged = TRUE
		if(queen_age_timer_id != TIMER_ID_NULL)
			deltimer(queen_age_timer_id)
			queen_age_timer_id = TIMER_ID_NULL
		if(queen_age_temp_timer_id != TIMER_ID_NULL)
			deltimer(queen_age_temp_timer_id)
			queen_age_temp_timer_id = TIMER_ID_NULL
			UnregisterSignal(src, COMSIG_MOB_TAKE_DAMAGE)

	refresh_combat_effective()

/mob/living/carbon/xenomorph/queen/proc/end_temporary_maturity()
	if(queen_age_temp_timer_id == TIMER_ID_NULL)
		return
	deltimer(queen_age_temp_timer_id)
	queen_age_temp_timer_id = TIMER_ID_NULL
	UnregisterSignal(src, COMSIG_MOB_TAKE_DAMAGE)
	refresh_combat_effective()

/// When not on ovipositor, refreshes all mobile_abilities including mature_actions if applicable
/mob/living/carbon/xenomorph/queen/proc/refresh_combat_abilities()
	if(ovipositor)
		return

	for(var/datum/action/xeno_action/action in actions)
		action.hide_from(src)
		// Also update the choose_resin icon since it resets
		if(istype(action, /datum/action/xeno_action/onclick/choose_resin))
			var/datum/action/xeno_action/onclick/choose_resin/choose_resin_ability = action
			choose_resin_ability.update_button_icon(selected_resin)

	var/list/abilities_to_give = mobile_abilities.Copy()

	if(!queen_aged && queen_age_temp_timer_id == TIMER_ID_NULL)
		var/datum/caste_datum/queen/queen_caste = caste
		abilities_to_give -= queen_caste.mature_actions

	for(var/path in abilities_to_give)
		give_action(src, path)


/mob/living/carbon/xenomorph/queen/recalculate_health()
	. = ..()
	if(!queen_aged && queen_age_temp_timer_id == TIMER_ID_NULL)
		maxHealth *= YOUNG_QUEEN_HEALTH_MULTIPLIER

	if(health > maxHealth)
		health = maxHealth

/mob/living/carbon/xenomorph/queen/Destroy()
	tacmap = null
	if(observed_xeno)
		overwatch(observed_xeno, TRUE)

	if(hive && hive.living_xeno_queen == src)
		var/mob/living/carbon/xenomorph/queen/next_queen = null
		for(var/mob/living/carbon/xenomorph/queen/queen in hive.totalXenos)
			if(!should_block_game_interaction(queen) && queen != src && !QDELETED(queen))
				next_queen = queen
				break
		hive.set_living_xeno_queen(next_queen) // either null or a queen

	return ..()

/mob/living/carbon/xenomorph/queen/Life(delta_time)
	..()

	if(stat != DEAD)
		if(++breathing_counter >= rand(22, 27)) //Increase the breathing variable each tick. Play it at random intervals.
			playsound(loc, pick('sound/voice/alien_queen_breath1.ogg', 'sound/voice/alien_queen_breath2.ogg'), 15, 1, 4)
			breathing_counter = 0 //Reset the counter

		if(observed_xeno)
			if(observed_xeno.stat == DEAD || QDELETED(observed_xeno))
				overwatch(observed_xeno, TRUE)

		if(ovipositor && !is_mob_incapacitated(TRUE))
			egg_amount += 0.07 //one egg approximately every 30 seconds
			if(egg_amount >= 1)
				if(isturf(loc))
					var/turf/T = loc
					if(length(T.contents) <= 25) //so we don't end up with a million object on that turf.
						egg_amount--
						new /obj/item/xeno_egg(loc, hivenumber)
			overlays -= acid_overlay

		// Grant temporary maturity if near the hive_location for early game
		if(!queen_aged)
			// Explicitly requires queen to not be inside something (e.g. a tunnel)
			var/near_hive = hive?.hive_location && loc == get_turf(src) && (get_area(hive.hive_location) == get_area(src) || get_dist(hive.hive_location, src) <= 10)
			if(near_hive && ROUND_TIME < XENO_QUEEN_AGE_TIME * 2 && !is_mob_incapacitated(TRUE))
				make_combat_effective(temporary=TRUE)
			else if(queen_age_temp_timer_id != TIMER_ID_NULL)
				var/alert_time = timeleft(queen_age_temp_timer_id) - XENO_QUEEN_TEMP_AGE_EXTENSION * 0.5
				if(alert_time >= 0 && alert_time < delta_time SECONDS) // Only display once at a threshold within delta_time
					balloon_alert(src, "our maturity wanes soon!", text_color = "#7d32bb")

		// Perform some basics if clientless
		if(!client && auto_queen)
			INVOKE_ASYNC(src, PROC_REF(auto_behavior))

/// Perform some basics automatically: Pheros, local weeds, ovi, and leaders
/mob/living/carbon/xenomorph/queen/proc/auto_behavior()
	if(action_busy)
		return

	if(!current_aura)
		// Not emitting pheros
		emit_pheromones(XENO_PHERO_RECOVERY)
		return

	if(!ovipositor)
		var/turf/current_position = get_turf(src)
		if(current_position && !current_position.weeds && loc == current_position)
			// Not on weeds
			var/datum/action/xeno_action/onclick/plant_weeds/weed_action = get_action(src, /datum/action/xeno_action/onclick/plant_weeds)
			if(weed_action)
				weed_action.use_ability()
			return

		// Not on ovi
		var/datum/action/xeno_action/onclick/grow_ovipositor/ovi_action = get_action(src, /datum/action/xeno_action/onclick/grow_ovipositor)
		if(ovi_action)
			ovi_action.use_ability()
		return

	if(hive)
		if(length(hive.open_xeno_leader_positions))
			// Open leader slots
			var/mob/living/carbon/xenomorph/xeno = SAFEPICK(GLOB.living_xeno_list)
			if(xeno && xeno.hive_pos == NORMAL_XENO && xeno.tier > 0)
				hive.add_hive_leader(xeno)
			return

/mob/living/carbon/xenomorph/queen/Login()
	. = ..()
	auto_queen = FALSE

/mob/living/carbon/xenomorph/queen/get_status_tab_items()
	. = ..()
	var/stored_larvae = GLOB.hive_datum[hivenumber].stored_larva
	var/xeno_leader_num = hive?.queen_leader_limit - length(hive?.open_xeno_leader_positions)

	. += "Pooled Larvae: [stored_larvae]"
	. += "Leaders: [xeno_leader_num] / [hive?.queen_leader_limit]"
	. += "Royal Resin: [hive?.buff_points]"
	if(!queen_aged)
		if(queen_age_timer_id != TIMER_ID_NULL)
			. += "Maturity: [time2text(timeleft(queen_age_timer_id), "mm:ss")] remaining"
		if(queen_age_temp_timer_id != TIMER_ID_NULL)
			. += "Temporary Maturity: [time2text(timeleft(queen_age_temp_timer_id), "mm:ss")] remaining"

/mob/living/carbon/xenomorph/queen/handle_screech_act(mob/self, mob/living/carbon/xenomorph/queen/queen)
	return COMPONENT_SCREECH_ACT_CANCEL

/mob/living/carbon/xenomorph/queen/proc/screech_ready()
	to_chat(src, SPAN_WARNING("We feel our throat muscles vibrate. We are ready to screech again."))
	for(var/Z in actions)
		var/datum/action/A = Z
		A.update_button_icon()

/mob/living/carbon/xenomorph/queen/proc/queen_gut(atom/target)
	if(!iscarbon(target))
		return FALSE
	if(HAS_TRAIT(target, TRAIT_HAULED))
		to_chat(src, SPAN_XENOWARNING("[target] needs to be released first."))
		return FALSE
	var/mob/living/carbon/victim = target

	if(get_dist(src, victim) > 1)
		return FALSE

	if(!check_state())
		return FALSE

	if(issynth(victim))
		var/obj/limb/head/synthhead = victim.get_limb("head")
		if(synthhead.status & LIMB_DESTROYED)
			return FALSE

	if(isxeno(victim))
		var/mob/living/carbon/xenomorph/xeno = victim
		if(hivenumber == xeno.hivenumber)
			to_chat(src, SPAN_WARNING("We can't bring ourselves to harm a fellow sister to this magnitude."))
			return FALSE

	var/turf/cur_loc = victim.loc
	if(!istype(cur_loc))
		return FALSE

	if(action_busy)
		return FALSE

	if(!check_plasma(200))
		return FALSE

	visible_message(SPAN_XENOWARNING("[src] begins slowly lifting [victim] into the air."),
	SPAN_XENOWARNING("We begin focusing our anger as we slowly lift [victim] into the air."))
	if(do_after(src, 80, INTERRUPT_ALL, BUSY_ICON_HOSTILE, victim))
		if(!victim)
			return FALSE
		if(victim.loc != cur_loc)
			return FALSE
		if(!check_plasma(200))
			return FALSE

		use_plasma(200)

		visible_message(SPAN_XENODANGER("[src] viciously smashes and wrenches [victim] apart!"),
		SPAN_XENODANGER("We suddenly unleash pure anger on [victim], instantly wrenching \him apart!"))
		emote("roar")

		attack_log += text("\[[time_stamp()]\] <font color='red'>gibbed [key_name(victim)]</font>")
		victim.attack_log += text("\[[time_stamp()]\] <font color='orange'>was gibbed by [key_name(src)]</font>")
		victim.gib(create_cause_data("Queen gutting", src)) //Splut

		stop_pulling()
		return TRUE

/mob/living/carbon/xenomorph/queen/death(cause, gibbed)
	if(src == hive?.living_xeno_queen)
		UnregisterSignal(src, COMSIG_MOVABLE_PRE_MOVE)
		hive.xeno_queen_timer = world.time + XENO_QUEEN_DEATH_DELAY

		// Reset the banished ckey list
		if(length(hive.banished_ckeys))
			for(var/mob/living/carbon/xenomorph/target_xeno in hive.totalXenos)
				if(!target_xeno.ckey)
					continue
				for(var/mob_name in hive.banished_ckeys)
					if(target_xeno.ckey == hive.banished_ckeys[mob_name])
						target_xeno.banished = FALSE
						target_xeno.hud_update_banished()
						target_xeno.lock_evolve = FALSE
			hive.banished_ckeys = list()

	icon = queen_standing_icon
	return ..()

/mob/living/carbon/xenomorph/queen/proc/mount_ovipositor()
	if(ovipositor)
		return //sanity check
	ADD_TRAIT(src, TRAIT_IMMOBILIZED, OVIPOSITOR_TRAIT)
	set_body_position(STANDING_UP)
	set_resting(FALSE)
	ovipositor = TRUE

	// Change the existing nodes to be YELLOW.
	for(var/obj/effect/alien/resin/building_node/build_node as anything in current_building_nodes)
		build_node.ovi_node = TRUE
		QDEL_NULL_LIST(build_node.fill_spots)
		build_node.create_node_image(src)

	set_resin_build_order(GLOB.resin_build_order_ovipositor) // This needs to occur before we update the abilities so we can update the choose resin icon
	for(var/datum/action/xeno_action/action in actions)
		action.hide_from(src)
		// Also update the choose_resin icon since it resets
		if(istype(action, /datum/action/xeno_action/onclick/choose_resin))
			var/datum/action/xeno_action/onclick/choose_resin/choose_resin_ability = action
			choose_resin_ability.update_button_icon(selected_resin)

	var/list/immobile_abilities = list(
		// These already have their placement locked in:
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/place_construction/not_primary,
		/datum/action/xeno_action/onclick/emit_pheromones,
		/datum/action/xeno_action/onclick/choose_resin/queen_macro, //fourth macro
		/datum/action/xeno_action/onclick/queen_word,
		/datum/action/xeno_action/onclick/manage_hive,
		/datum/action/xeno_action/onclick/send_thoughts,
		/datum/action/xeno_action/activable/info_marker/queen,
		// Screech is typically new for this list, but its possible they never ovi and it then is forced here:
		/datum/action/xeno_action/onclick/screech, //custom macro, Screech
		// These are new and their arrangement matters:
		/datum/action/xeno_action/onclick/remove_eggsac,
		/datum/action/xeno_action/onclick/set_xeno_lead,
		/datum/action/xeno_action/activable/queen_heal, //first macro
		/datum/action/xeno_action/activable/queen_give_plasma, //second macro
		/datum/action/xeno_action/activable/expand_weeds, //third macro
		/datum/action/xeno_action/activable/secrete_resin/remote/queen, //fifth macro
		/datum/action/xeno_action/onclick/eye,
	)

	for(var/path in immobile_abilities)
		give_action(src, path)

	ADD_TRAIT(src, TRAIT_ABILITY_NO_PLASMA_TRANSFER, TRAIT_SOURCE_ABILITY("Ovipositor"))
	ADD_TRAIT(src, TRAIT_ABILITY_OVIPOSITOR, TRAIT_SOURCE_ABILITY("Ovipositor"))

	extra_build_dist = IGNORE_BUILD_DISTANCE
	egg_planting_range = 3
	anchored = TRUE
	resting = FALSE
	update_icons()
	bubble_icon_x_offset = 32
	bubble_icon_y_offset = 32

	for(var/mob/living/carbon/xenomorph/leader in hive.xeno_leader_list)
		leader.handle_xeno_leader_pheromones()

	xeno_message(SPAN_XENOANNOUNCE("The Queen has grown an ovipositor, evolution progress resumed."), 3, hivenumber)

	START_PROCESSING(SShive_status, hive.hive_ui)

	SEND_SIGNAL(src, COMSIG_QUEEN_MOUNT_OVIPOSITOR)

/mob/living/carbon/xenomorph/queen/proc/dismount_ovipositor(instant_dismount)
	set waitfor = 0
	if(!instant_dismount)
		if(observed_xeno)
			overwatch(observed_xeno, TRUE)
		flick("ovipositor_dismount", src)
		sleep(5)
	else
		flick("ovipositor_dismount_destroyed", src)
		sleep(5)

	if(!ovipositor)
		return
	ovipositor = FALSE
	REMOVE_TRAIT(src, TRAIT_IMMOBILIZED, OVIPOSITOR_TRAIT)
	update_icons()
	bubble_icon_x_offset = initial(bubble_icon_x_offset)
	bubble_icon_y_offset = initial(bubble_icon_y_offset)
	new /obj/ovipositor(loc)

	if(observed_xeno)
		overwatch(observed_xeno, TRUE)
	zoom_out()

	set_resin_build_order(GLOB.resin_build_order_drone) // This needs to occur before we update the abilities so we can update the choose resin icon
	refresh_combat_abilities()

	REMOVE_TRAIT(src, TRAIT_ABILITY_NO_PLASMA_TRANSFER, TRAIT_SOURCE_ABILITY("Ovipositor"))
	REMOVE_TRAIT(src, TRAIT_ABILITY_OVIPOSITOR, TRAIT_SOURCE_ABILITY("Ovipositor"))

	recalculate_actions()

	egg_amount = 0
	extra_build_dist = initial(extra_build_dist)
	egg_planting_range = initial(egg_planting_range)
	for(var/datum/action/xeno_action/action in actions)
		if(istype(action, /datum/action/xeno_action/onclick/grow_ovipositor))
			var/datum/action/xeno_action/onclick/grow_ovipositor/ovi_ability = action
			ovi_ability.apply_cooldown()
			break
	anchored = FALSE

	for(var/mob/living/carbon/xenomorph/L in hive.xeno_leader_list)
		L.handle_xeno_leader_pheromones()

	if(!instant_dismount)
		xeno_message(SPAN_XENOANNOUNCE("The Queen has shed her ovipositor, evolution progress paused."), 3, hivenumber)

	// Adapt the nodes to be normal building nodes.
	for(var/obj/effect/alien/resin/building_node/build_node as anything in current_building_nodes)
		build_node.ovi_node = FALSE
		if(!build_node.temp_disable)
			build_node.setup_fill_spots()
		build_node.create_node_image(src)

	SEND_SIGNAL(src, COMSIG_QUEEN_DISMOUNT_OVIPOSITOR, instant_dismount)

/mob/living/carbon/xenomorph/queen/handle_special_state()
	if(ovipositor)
		return TRUE
	return FALSE

/mob/living/carbon/xenomorph/queen/handle_special_wound_states(severity)
	. = ..()
	if(ovipositor)
		return "Queen_ovipositor_[severity]" // I don't actually have it, but maybe one day.

/mob/living/carbon/xenomorph/queen/gib(datum/cause_data/cause = create_cause_data("gibbing", src))
	death(cause, 1)

/datum/behavior_delegate/queen
	name = "Queen Behavior Delegate"

/datum/behavior_delegate/queen/on_update_icons()
	if(bound_xeno.stat == DEAD)
		return

	var/mob/living/carbon/xenomorph/queen/Queen = bound_xeno
	if(Queen.ovipositor)
		Queen.icon = Queen.queen_ovipositor_icon
		Queen.icon_state = "[Queen.get_strain_name()] Queen Ovipositor"
		return TRUE

	// Switch icon back and then let normal icon behavior happen
	Queen.icon = Queen.queen_standing_icon

/mob/living/carbon/xenomorph/queen/alter_ghost(mob/dead/observer/ghost)
	ghost.icon = queen_standing_icon
	return ..()

#undef XENO_QUEEN_AGE_TIME
#undef XENO_QUEEN_TEMP_AGE_DURATION
#undef XENO_QUEEN_TEMP_AGE_EXTENSION
#undef XENO_QUEEN_DEATH_DELAY
#undef YOUNG_QUEEN_HEALTH_MULTIPLIER

/datum/caste_datum/queen/get_preview_actions()
	return ..() | mature_actions

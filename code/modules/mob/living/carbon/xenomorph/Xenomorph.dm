//Xenomorph "generic" parent, does not actually appear in game
//Many of these defines aren't referenced in the castes and so are assumed to be defaulted
//Castes are all merely subchildren of this parent
//Just about ALL the procs are tied to the parent, not to the children
//This is so they can be easily transferred between them without copypasta

//All this stuff was written by Absynth.... and god help us
//Edited by Apop - 11JUN16

#define DEBUG_XENO 0

#if DEBUG_XENO
/mob/verb/debug_xeno_mind()
	set name =  "Debug Xeno Mind"
	set category = "Debug"
	set desc = "Shows whether or not a mine is contained within the xenomorph list."

	if(SSticker.current_state != GAME_STATE_PLAYING || !SSticker.mode)
		to_chat(src, SPAN_WARNING("The round is either not ready, or has already finished."))
		return
	if(mind in SSticker.mode.xenomorphs)
		to_chat(src, SPAN_DEBUG("[src] mind is in the xenomorph list. Mind key is [mind.key]."))
		to_chat(src, SPAN_DEBUG("Current mob is: [mind.current]. Original mob is: [mind.original]."))
	else
		to_chat(src, SPAN_DEBUG("This xenomorph is not in the xenomorph list."))
#endif

#undef DEBUG_XENO

/mob/living/carbon/xenomorph
	//// ALL OLD SS13 VARS
	name = "Drone"
	desc = "What the hell is THAT?"
	layer = BIG_XENO_LAYER
	voice_name = "xenomorph"
	speak_emote = list("hisses")
	attacktext = "claws"
	attack_sound = null
	friendly = "nuzzles"
	wall_smash = 0
	universal_understand = 0
	universal_speak = 0
	mob_size = MOB_SIZE_XENO
	hand = 1 //Make right hand active by default. 0 is left hand, mob defines it as null normally
	see_in_dark = 12
	see_invisible = SEE_INVISIBLE_LIVING
	hud_possible = list(
		HEALTH_HUD_XENO,
		PLASMA_HUD,
		SPECIAL_HUD,
		PHEROMONE_HUD,
		QUEEN_OVERWATCH_HUD,
		ARMOR_HUD_XENO,
		XENO_STATUS_HUD,
		XENO_BANISHED_HUD,
		XENO_HOSTILE_ACID,
		XENO_HOSTILE_SLOW,
		XENO_HOSTILE_TAG,
		XENO_HOSTILE_TAG_SPREAD,
		XENO_HOSTILE_FREEZE,
		HUNTER_HUD,
		NEW_PLAYER_HUD,
		)
	unacidable = TRUE
	rebounds = TRUE
	faction = FACTION_XENOMORPH
	gender = NEUTER
	icon_size = 48
	black_market_value = KILL_MENDOZA
	///How much to horizontally adjust the sprites of held item onmobs by. Based on icon size. Most xenos have hands about the same height as a human's.
	var/xeno_inhand_item_offset
	dead_black_market_value = 50
	light_system = MOVABLE_LIGHT
	var/obj/item/clothing/suit/wear_suit = null
	var/obj/item/clothing/head/head = null
	var/obj/item/r_store = null
	var/obj/item/l_store = null
	// Mob we are hauling
	var/datum/weakref/hauled_mob
	var/haul_timer

	var/obj/item/iff_tag/iff_tag = null

	/// Timer for dodge_threshold
	var/last_projectile_time = 0
	/// Counts how many bullets hit xeno before dodge_threshold occurs.
	var/projectiles_counted = 0
	/// Guaranteed bullet dodge every X bullet shoot (don't work when you are laying down or UNCONSCIOUS)
	var/dodge_threshold = 0

	//////////////////////////////////////////////////////////////////
	//
	// Core Stats
	//
	// Self-Explanatory.
	//
	//////////////////////////////////////////////////////////////////
	var/datum/caste_datum/caste // Used to extract determine ALL Xeno stats.
	/// Whether the most recent step displaced a body blocker
	var/bodyblock_pushed = FALSE
	var/speaking_key = "x"
	var/speaking_noise = "alien_talk"
	slash_verb = "slash"
	slashes_verb = "slashes"
	var/slash_sound = "alien_claw_flesh"
	health = 5
	maxHealth = 5
	health_threshold_dead = -100 // What negative healthy they die in.
	var/gib_chance  = 5 // % chance of them exploding when taking damage. Goes up with damage inflicted.
	speed = -0.5 // Speed. Positive makes you go slower. (1.5 is equivalent to FAT mutation)
	can_crawl = FALSE
	melee_damage_lower = 5
	melee_damage_upper = 10
	var/melee_vehicle_damage = 10
	var/claw_type = CLAW_TYPE_NORMAL
	var/plasma_stored = 10
	var/plasma_max = 10
	var/plasma_gain = 5
	var/cooldown_reduction_percentage = 0 // By what % cooldown are reduced by. 1 => No cooldown. Should normally be clamped at 50%

	var/death_fontsize = 3

	var/small_explosives_stun = TRUE // Have to put this here, otherwise it can't be strain specific
	var/counts_for_slots = TRUE
	var/counts_for_roundend = TRUE
	var/gib_on_ghost = TRUE
	var/disconnect_gib_timer
	var/refunds_larva_if_banished = TRUE // Do we refund a larva if they die pre-drop or when banished.
	var/can_hivemind_speak = TRUE

	// Tackles
	var/tackle_min = 2
	var/tackle_max = 6
	var/tackle_chance = 35
	var/tacklestrength_min = 2
	var/tacklestrength_max = 3

	var/last_hit_time = 0

	var/crit_grace_time = 1 SECONDS
	var/next_grace_time = 0

	var/evasion = 0   // RNG "Armor"

	// Armor
	var/armor_deflection = 10 // Most important: "max armor"
	var/armor_deflection_buff = 0 // temp buffs to armor
	var/armor_deflection_debuff = 0 //temp debuffs to armor
	var/armor_explosive_buff = 0  // temp buffs to explosive armor
	var/armor_integrity = 100  // Current health % of our armor
	var/armor_integrity_max = 100
	var/armor_integrity_last_damage_time = 0
	var/armor_integrity_immunity_time = 0

	var/melee_vulnerability_mult = 0

	var/pull_multiplier = 1
	var/aura_strength = 0 // Pheromone strength
	var/weed_level = WEED_LEVEL_STANDARD
	var/acid_level = 0
	var/fire_immunity = FIRE_IMMUNITY_NONE

	/// The xeno's strain, if they've taken one.
	var/datum/xeno_strain/strain = null

	// Hive-related vars
	var/datum/hive_status/hive
	hivenumber = XENO_HIVE_NORMAL
	var/hive_pos = NORMAL_XENO // The position of the xeno in the hive (0 = normal xeno; 1 = queen; 2+ = hive leader)

	// Variables that can be mutated
	var/ability_speed_modifier = 0 //Things that add on top of our base speed, based on what powers we are using

	// Progression-related
	var/age_prefix = ""
	var/age = 0  //This will track their age level. -1 means cannot age
	var/show_age_prefix = TRUE
	var/show_name_numbers = TRUE
	var/show_only_numbers = FALSE
	var/evolution_stored = 0 //How much evolution they have stored
	var/evolution_threshold = 200
	COOLDOWN_DECLARE(tier_one_evolution_time)
	var/tier = 1 //This will track their "tier" to restrict/limit evolutions
	var/time_of_birth

	var/hardcore = 0 //Set to 1 in New() when Whiskey Outpost is active. Prevents queen evolution and deactivates dchat death messages

	///Can the xeno rest and passively heal?
	var/can_heal = TRUE

	//Naming variables
	var/caste_type = "Drone"
	var/nicknumber = 0 //The number after the name. Saved right here so it transfers between castes.
	var/full_designation = ""

	//This list of inherent verbs lets us take any proc basically anywhere and add them.
	//If they're not a xeno subtype it might crash or do weird things, like using human verb procs
	//It should add them properly on New() and should reset/readd them on evolves
	var/list/inherent_verbs = list()

	//Leader vars
	var/leader_aura_strength = 0 //Pheromone strength inherited from Queen
	var/leader_current_aura = "" //Pheromone type inherited from Queen

	/// this is the resin mark that is currently being tracked by the xeno
	var/obj/effect/alien/resin/marker/tracked_marker
	///The type of minimap this xeno has access too
	var/datum/action/minimap/minimap_type = /datum/action/minimap/xeno
	var/datum/weakref/minimap_ref

	//water overlay configuration the xeno uses
	water_config = /datum/water_overlay_config/xeno/medium

	//////////////////////////////////////////////////////////////////
	//
	// Modifiers
	//
	// These are used by strains/mutators to buff/debuff a xeno's
	//   stats. They can be mutated and are persistent between
	// upgrades, but not evolutions (which are just a new Xeno)
	// Strains that wish to change these should use the defines
	// in xeno_defines.dm, NOT snowflake values
	//
	//////////////////////////////////////////////////////////////////
	var/damage_modifier = 0
	var/health_modifier = 0
	var/armor_modifier = 0
	var/explosivearmor_modifier = 0
	var/plasmapool_modifier = 0
	var/plasmagain_modifier = 0
	var/tackle_chance_modifier = 0
	var/tackle_min_modifier = 0
	var/tackle_max_modifier = 0
	var/regeneration_multiplier = 1
	var/speed_modifier = 0
	var/phero_modifier = 0
	var/alist/received_phero_caps = alist()
	var/acid_modifier = 0
	var/weed_modifier = 0
	var/evasion_modifier = 0
	var/attack_speed_modifier = 0
	var/armor_integrity_modifier = 0

	var/list/modifier_sources
	COOLDOWN_DECLARE(next_strain_reset)

	//////////////////////////////////////////////////////////////////
	//
	// Intrinsic State - well-ish modularized
	//
	// State used by all Xeno mobs.
	//
	//////////////////////////////////////////////////////////////////
	var/xeno_mobhud = FALSE //whether the xeno mobhud is activated or not.
	var/xeno_hostile_hud = FALSE // 'Hostile' HUD - the verb Xenos use to see tags, etc on humans
	var/execute_hud = FALSE // Crit HUD, only visible to vampire lurkers
	var/list/plasma_types = list() //The types of plasma the caste contains
	var/list/xeno_shields = list() // List of /datum/xeno_shield that holds all active shields on the Xeno.
	var/acid_splash_cooldown = 5 SECONDS //Time it takes between acid splash retaliate procs
	var/acid_splash_last //Last recorded time that an acid splash procced
	var/mob/living/carbon/xenomorph/observed_xeno // Overwatched xeno for xeno hivemind vision
	var/need_weeds = TRUE // Do we need weeds to regen HP?
	var/datum/behavior_delegate/behavior_delegate = null // Holds behavior delegate. Governs all 'unique' hooked behavior of the Xeno. Set by caste datums and strains.
	var/datum/action/xeno_action/activable/selected_ability // Our currently selected ability
	var/datum/action/xeno_action/activable/queued_action // Action to perform on the next click.
	var/queued_action_timer = TIMER_ID_NULL
	var/is_zoomed = FALSE
	var/list/spit_types
	/// Caste-based spit windup
	var/spit_windup = FALSE
	/// Caste-based spit windup duration (if applicable)
	var/spit_delay = 0
	var/tileoffset = 0 	// How much your view will be offset in the direction that you zoom?
	var/viewsize = 0	//What size your view will be changed to when you zoom?
	var/banished = FALSE // Banished xenos can be attacked by all other xenos
	var/lock_evolve = FALSE //Prevents evolve/devolve (used when banished)
	var/list/tackle_counter
	var/evolving = FALSE // Whether the xeno is in the process of evolving
	/// The damage dealt by a xeno whenever they take damage near someone
	var/acid_blood_damage = 25
	var/nocrit = FALSE
	var/deselect_timer = 0 // Much like Carbon.last_special is a short tick record to prevent accidental deselects of abilities
	var/got_evolution_message = FALSE
	var/pounce_distance = 0

	// Life reduction variables.
	var/life_slow_reduction = -1.5

	/// Organ. Set by caste. A xeno without their organ receives a 0.5x multiplier to max plasma/health.
	var/obj/item/organ/xeno/organ
	/// Organ regeneration timer
	var/organ_regen_timer = TIMER_ID_NULL

	var/obj/item/skull/skull = /obj/item/skull
	var/obj/item/pelt/pelt = /obj/item/pelt

	///Prefix for damage states caste.caste_type by default
	var/damage_state_prefix

	/// The last bitfield of flags used for add_minimap_marker()
	var/last_minimap_flags = NONE


	//////////////////////////////////////////////////////////////////
	//
	// Misc. State - poorly modularized
	//
	// This is a messy section comprising state that really shouldn't
	//   exist on the base Xeno type, but is anyway due to the messy
	// way the game's interaction system was architected.
	// Suffice it to say, the alternative to storing all this here
	// is a bunch of messy typecasts and/or snowflake checks in many, many procs
	// affected integrally by this state, instead of being defined in
	// an easily modularizable way. So, here you go.
	//
	//////////////////////////////////////////////////////////////////

	var/tunnel = FALSE
	/// for check on lurker invisibility
	/// For drones/hivelords. Extends the maximum build range they have
	var/extra_build_dist = 0
	/// tiles from self you can plant eggs.
	var/egg_planting_range = 1
	var/can_stack_builds = FALSE
	var/list/resin_build_order
	/// Which resin structure to build when we secrete resin, defaults to null.
	var/selected_resin
	/// which special structure to build when we place constructions
	var/selected_construction = XENO_STRUCTURE_CORE
	/// If leader what mark you will place when you make one
	var/selected_mark
	/// The ammo datum for our spit projectiles. We're born with this, it changes sometimes.
	var/datum/ammo/xeno/ammo = null
	var/tunnel_delay = 0
	/// List of placeable the xenomorph has access to.
	var/list/available_fruits = list()
	/// If we have current_fruits that are limited, e.g. fruits
	var/list/current_fruits = list()
	/// Limit to that amount
	var/max_placeable = 0
	/// the typepath of the placeable we wanna put down
	var/obj/effect/alien/resin/fruit/selected_fruit = null
	var/list/built_structures = list()

	/// Designer related
	var/obj/effect/alien/resin/design/selected_design = null
	var/list/available_design = list()
	var/list/current_design = list()

	/// All building nodes this creature holds, for deletion on death or transfer on d/evolution.
	var/list/obj/effect/alien/resin/building_node/current_building_nodes

	var/max_design_nodes = 0
	var/selected_design_mark

	var/front_armor
	var/side_armor

	var/icon_xeno
	var/icon_xenonid
	var/xenonid_pixel_x
	var/xenonid_pixel_y
	/// Stores the overlay icon for spitting/drooling when acid-based abilities are selected
	var/acid_overlay
	/// Base spit animation for castes with a separate crawling pose.
	var/spit_overlay_state
	var/mutable_appearance/spit_standing_overlay
	var/mutable_appearance/spit_crawling_overlay

	bubble_icon = "alien"

	/////////////////////////////////////////////////////////////////////
	//
	// Phero related vars
	//
	//////////////////////////////////////////////////////////////////
	var/ignores_pheromones = FALSE // title, ignores ALL pheros
	var/current_aura = null //"claw", "armor", "regen", "speed"
	var/frenzy_new = 0 // Tally vars used in Xeno Life() for Pheromones
	var/warding_new = 0
	var/recovery_new = 0
	var/frenzy_aura = 0 //Strength of aura we are affected by. NOT THE ONE WE ARE EMITTING
	var/warding_aura = 0
	var/recovery_aura = 0
	/// Lazy list of pheros to ignore
	var/list/ignore_aura = null

	//////////////////////////////////////////////////////////////////
	//
	// Vars that should be deleted
	//
	//////////////////////////////////////////////////////////////////
	var/burrow_timer = 200
	var/tunnel_timer = 20

	//Burrower Vars
	var/used_tremor = 0
	// Burrowers
	var/used_burrow = 0
	var/used_tunnel = 0

	//Taken from update_icon for all xeno's
	var/list/overlays_standing[X_TOTAL_LAYERS]

	var/atom/movable/vis_obj/wound_icon_holder
	var/atom/movable/vis_obj/xeno_pack/backpack_icon_holder
	/// Shared by manual Hunt/Stalk toggles from the HUD and hotkey.
	COOLDOWN_DECLARE(movement_intent_cooldown)
	var/queued_movement_toggle = TIMER_ID_NULL
	/// Whether walk intent is currently providing the crawl effects.
	var/xeno_crawling = FALSE
	/// The current landing hit a drop pounce target.
	var/wall_cling_pounce = FALSE
	/// Whether the Hide ability is active.
	var/xeno_hide_active = FALSE
	/// The world.time when the xeno was created. Carries over between strains and evolving
	var/creation_time = 0

	// facehugger stuff
	/// cooldown between dropping facehuggers
	var/hugger_drop_cooldown = 0
	/// cooldown between throwing facehuggers
	var/hugger_throw_cooldown = 0


/mob/living/carbon/xenomorph/Initialize(mapload, mob/living/carbon/xenomorph/old_xeno, hivenumber, tier_one_evolution_time)
	if(old_xeno && old_xeno.hivenumber)
		src.hivenumber = old_xeno.hivenumber
	else if(hivenumber)
		src.hivenumber = hivenumber

	damage_state_prefix = caste_type

	set_languages(list(LANGUAGE_XENOMORPH, LANGUAGE_HIVEMIND)) // The hive may alter this list

	var/datum/hive_status/hive = GLOB.hive_datum[src.hivenumber]
	if(hive)
		hive.add_xeno(src)

	wound_icon_holder = new(null, src)
	vis_contents += wound_icon_holder

	AddComponent(/datum/component/seethrough_mob)

	///Handle transferring things from the old Xeno if we have one in the case of evolve, devolve etc.
	AddComponent(/datum/component/deevolve_cooldown, old_xeno)
	if(old_xeno)
		src.nicknumber = old_xeno.nicknumber
		src.life_kills_total = old_xeno.life_kills_total
		src.life_damage_taken_total = old_xeno.life_damage_taken_total
		src.evolution_stored = old_xeno.evolution_stored

		for(var/datum/language/language as anything in old_xeno.languages)
			add_language(language.name)//Make sure to keep languages (mostly for event Queens that know English)

		//Carry over intents & targeted limb to the new Xeno
		set_movement_intent(old_xeno.m_intent)
		a_intent_change(old_xeno.a_intent)

		//If we're holding things drop them
		for(var/obj/item/item in old_xeno.contents) //Drop stuff
			old_xeno.drop_inv_item_on_ground(item)
		if(old_xeno.hauled_mob?.resolve())
			old_xeno.release_haul(old_xeno.hauled_mob.resolve())

		if(old_xeno.iff_tag)
			iff_tag = old_xeno.iff_tag
			iff_tag.forceMove(src)
			old_xeno.iff_tag = null

	if(hive)
		for(var/trait in hive.hive_inherited_traits)
			ADD_TRAIT(src, trait, TRAIT_SOURCE_HIVE)

	//Set caste stuff
	if(!caste_type || !GLOB.xeno_datum_list[caste_type])
		CRASH("Attempted to create a new xenomorph [src] without caste datum.")
	caste = GLOB.xeno_datum_list[caste_type]
	if(caste.can_push_bodyblockers())
		AddElement(/datum/element/bodyblock)

	// Evolving does not regenerate the organ, maintain the timer
	if(old_xeno && old_xeno.organ_regen_timer != TIMER_ID_NULL)
		var/regen_time_left = timeleft(old_xeno.organ_regen_timer)
		organ_regen_timer = addtimer(CALLBACK(src, PROC_REF(finish_organ_regen)), regen_time_left, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT|TIMER_STOPPABLE)
	else
		create_xeno_organ()

	//Fire immunity check signals
	RegisterSignal(src, list(COMSIG_LIVING_FLAMER_CROSSED, COMSIG_LIVING_FLAMER_FLAMED), PROC_REF(flamer_crossed))
	RegisterSignal(src, COMSIG_MOB_STATCHANGE, PROC_REF(update_crawl_on_stat))

	if(caste.spit_types && length(caste.spit_types))
		ammo = GLOB.ammo_list[caste.spit_types[1]]

	acid_splash_cooldown = caste.acid_splash_cooldown

	if(caste.adjust_size_x != 1)
		var/matrix/matrix = matrix()
		matrix.Scale(caste.adjust_size_x, caste.adjust_size_y)
		apply_transform(matrix)

	behavior_delegate = new caste.behavior_delegate_type()
	behavior_delegate.bound_xeno = src
	behavior_delegate.add_to_xeno()
	resin_build_order = caste.resin_build_order

	job = caste.caste_type // Used for tracking the caste playtime

	if(mob_size < MOB_SIZE_BIG)
		mob_flags |= SQUEEZE_UNDER_VEHICLES

	GLOB.living_xeno_list += src
	GLOB.xeno_mob_list += src
	xeno_inhand_item_offset = (icon_size - 32) * 0.5
	// More setup stuff for names, abilities etc
	update_icon_source()
	generate_name()
	add_inherent_verbs()
	add_abilities()
	create_reagents(100)
	regenerate_icons()

	toggle_xeno_hostilehud()
	recalculate_everything()
	toggle_xeno_mobhud() //This is a verb, but fuck it, it just werks

	// Create empty overlays so they aren't loaded mid-combat
	for(var/i in HUD_PAIN_STATES_XENO)
		overlay_fullscreen("xeno_pain", /atom/movable/screen/fullscreen/xeno_pain, i)
		clear_fullscreen("xeno_pain")

	. = ..()

	set_movement_intent(m_intent)
	if(old_xeno?.xeno_hide_active)
		var/datum/action/xeno_action/onclick/xenohide/hide = get_action(src, /datum/action/xeno_action/onclick/xenohide)
		if(hide)
			hide.use_ability()

					//Set leader to the new mob
	if(old_xeno && hive && IS_XENO_LEADER(old_xeno))
		hive.replace_hive_leader(old_xeno, src)

	//Begin SStracking
	SStracking.start_tracking("hive_[src.hivenumber]", src)

	//WO GAMEMODE
	if(SSticker?.mode?.hardcore)
		hardcore = TRUE
	time_of_birth = world.time

	//Minimap
	if(hivenumber != XENO_HIVE_TUTORIAL)
		last_minimap_flags = get_minimap_flag_for_faction(hivenumber)
		INVOKE_NEXT_TICK(src, PROC_REF(update_minimap_icon))
		RegisterSignal(src, COMSIG_MOB_STAT_SET_ALIVE, PROC_REF(update_minimap_icon))

	//Sight
	sight |= SEE_MOBS
	see_invisible = SEE_INVISIBLE_LIVING
	see_in_dark = 12

	if(client)
		set_lighting_alpha_from_prefs(client)
	else
		lighting_alpha = LIGHTING_PLANE_ALPHA_MOSTLY_INVISIBLE

	// Only handle free slots if the xeno is not in tdome
	if(hive && !should_block_game_interaction(src))
		var/selected_caste = GLOB.xeno_datum_list[caste_type]?.type
		hive.used_slots[selected_caste]++

	//Statistics
	var/area/current_area = get_area(src)
	if(current_area && current_area.statistic_exempt)
		statistic_exempt = TRUE
	if(GLOB.round_statistics && !statistic_exempt)
		GLOB.round_statistics.track_new_participant(faction, 1)

	// This can happen if a xeno gets made before the game starts
	if (hive && hive.hive_ui)
		hive.hive_ui.update_all_xeno_data()

	if(hive.hivenumber != XENO_HIVE_NORMAL)
		remove_verb(src, /mob/living/carbon/xenomorph/verb/view_tacmaps)

	if(hive.see_humans_on_tacmap)
		update_minimap_see_humans()
	else
		minimap_ref = WEAKREF(new minimap_type(hive_number=hive.hivenumber))
		var/datum/action/minimap/ref = minimap_ref.resolve()
		ref.give_to(src, ref)
		RegisterSignal(hive, COMSIG_XENO_REVEAL_TACMAP, PROC_REF(update_minimap_see_humans))

	creation_time = world.time

	if(old_xeno && old_xeno.caste_type == caste_type)
		tier_one_evolution_time = old_xeno.tier_one_evolution_time
	if(tier_one_evolution_time > world.time)
		set_tier_one_evolution_time(tier_one_evolution_time)
	else if(tier_one_evolution_time)
		src.tier_one_evolution_time = tier_one_evolution_time
		give_action(src, /datum/action/xeno_action/onclick/evolve)

	Decorate()

	RegisterSignal(src, COMSIG_MOB_SCREECH_ACT, PROC_REF(handle_screech_act))
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_XENO_SPAWN, src)

/mob/living/carbon/xenomorph/proc/set_tier_one_evolution_time(ready_at)
	tier_one_evolution_time = ready_at
	addtimer(CALLBACK(src, PROC_REF(evolve_message)), COOLDOWN_TIMELEFT(src, tier_one_evolution_time), TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)

/mob/living/carbon/xenomorph/proc/update_minimap_see_humans()
	var/datum/action/minimap/ref
	if(minimap_ref)
		ref = minimap_ref.resolve()
		ref.remove_from(src)

	minimap_ref = WEAKREF(new /datum/action/minimap/xeno/see_humans)
	ref = minimap_ref.resolve()
	ref.minimap_flags |= get_minimap_flag_for_faction(hive.hivenumber)
	ref.give_to(src, ref)

/mob/living/carbon/xenomorph/proc/handle_screech_act(mob/self, mob/living/carbon/xenomorph/queen/queen)
	SIGNAL_HANDLER
	if(queen.can_not_harm(src))
		return COMPONENT_SCREECH_ACT_CANCEL

/// Adds a minimap marker (always removes first if possible) for this xeno using the provided flags.
/// If flags is falsey, it will use get_minimap_flag_for_faction for this xeno
/mob/living/carbon/xenomorph/proc/add_minimap_marker(flags)
	SSminimaps.remove_marker(src)

	if(!flags)
		flags = get_minimap_flag_for_faction(hivenumber)
	last_minimap_flags = flags

	if(QDELETED(src) || stat == DEAD)
		return

	var/image/background = image('icons/ui_icons/map_blips.dmi', null, caste.minimap_background)
	var/image/xeno = image('icons/ui_icons/map_blips.dmi', null, caste.minimap_icon)
	background.overlays += xeno
	if(IS_XENO_LEADER(src))
		var/image/overlay = image('icons/ui_icons/map_blips.dmi', null, "xenoleader")
		background.overlays += overlay
	SSminimaps.add_marker(src, flags, background)

/mob/living/carbon/xenomorph/initialize_pass_flags(datum/pass_flags_container/PF)
	..()
	if (PF)
		PF.flags_pass = PASS_MOB_IS_XENO
		PF.flags_can_pass_all = PASS_MOB_THRU_XENO|PASS_AROUND|PASS_HIGH_OVER_ONLY

/mob/living/carbon/xenomorph/BlockedPassDirs(atom/movable/mover, target_dir)
	if(xeno_crawling && ismob(mover))
		return NO_BLOCKED_MOVEMENT
	return ..()

/mob/living/carbon/xenomorph/proc/can_crawl_on_walk()
	return caste.can_crawl_with_size(mob_size)

/mob/living/carbon/xenomorph/set_movement_intent(new_intent)
	// A forced switch (like pouncin) supersedes the queued toggle.
	if(queued_movement_toggle != TIMER_ID_NULL && (new_intent != m_intent || stat != CONSCIOUS))
		deltimer(queued_movement_toggle)
		queued_movement_toggle = TIMER_ID_NULL
	. = ..()
	if(!caste)
		return
	var/should_crawl = stat == CONSCIOUS && new_intent == MOVE_INTENT_WALK && can_crawl_on_walk()
	if(should_crawl == xeno_crawling)
		return
	xeno_crawling = should_crawl
	if(xeno_crawling)
		LoadComponent(/datum/component/wall_cling/xeno)
		add_temp_pass_flags(PASS_FLAGS_CRAWLER|PASS_MOB_THRU)
	else
		wall_cling?.release(new_intent == MOVE_INTENT_RUN && stat == CONSCIOUS && !is_mob_incapacitated() && !HAS_TRAIT(src, TRAIT_LAUNCHED))
		remove_temp_pass_flags(PASS_FLAGS_CRAWLER|PASS_MOB_THRU)
	update_xeno_hide_layer()
	update_icons()

/mob/living/carbon/xenomorph/proc/update_crawl_on_stat()
	SIGNAL_HANDLER
	set_movement_intent(m_intent)

/mob/living/carbon/xenomorph/proc/update_xeno_hide_layer()
	var/crawl_layer = SSticker.mode?.xeno_crawl_layer || XENO_HIDING_LAYER
	if(xeno_crawling)
		layer = crawl_layer
	else if(xeno_hide_active)
		layer = XENO_HIDING_LAYER
	else if(layer == XENO_HIDING_LAYER || layer == crawl_layer)
		layer = initial(layer)
		update_layer()
	var/mob/living/carbon/human/hauled_human = hauled_mob?.resolve()
	if(hauled_human)
		hauled_human.update_haul_layer()
	update_wounds()

/mob/living/carbon/xenomorph/initialize_pain()
	pain = new /datum/pain/xeno(src)

/mob/living/carbon/xenomorph/initialize_stamina()
	stamina = new /datum/stamina/none(src)

/// Signal handler for COMSIG_LIVING_FLAMER_CROSSED and COMSIG_LIVING_FLAMER_FLAMED to check fire_immunity result
/mob/living/carbon/xenomorph/proc/flamer_crossed(mob/living/target, datum/reagent/applied_reagent)
	SIGNAL_HANDLER

	var/protection = is_wall_clinging_here() ? COMPONENT_NO_IGNITE : NONE
	if(applied_reagent?.fire_penetrating && !(fire_immunity & FIRE_IMMUNITY_IGNORE_PEN))
		return protection

	// Burrowed xenos also cannot be ignited
	var/burrowed = HAS_TRAIT(src, TRAIT_ABILITY_BURROWED)

	if((fire_immunity & FIRE_IMMUNITY_NO_DAMAGE) || burrowed)
		protection |= COMPONENT_NO_BURN
	if((fire_immunity & FIRE_IMMUNITY_NO_IGNITE) || burrowed)
		protection |= COMPONENT_NO_IGNITE
	if(fire_immunity & FIRE_IMMUNITY_XENO_FRENZY)
		protection |= COMPONENT_XENO_FRENZY
	return protection

/mob/living/carbon/xenomorph/proc/get_reflection_chance(obj/projectile/bullet)
	return

//Off-load this proc so it can be called freely
//Since Xenos change names like they change shoes, we need somewhere to hammer in all those legos
//We set their name first, then update their real_name AND their mind name
//Off-load this proc so it can be called freely
//Since Xenos change names like they change shoes, we need somewhere to hammer in all those legos
//We set their name first, then update their real_name AND their mind name
/mob/living/carbon/xenomorph/proc/generate_name()
	//We don't have a nicknumber yet, assign one to stick with us
	if(!nicknumber)
		generate_and_set_nicknumber()
	// Even if we don't have the hive datum we usually still have the hive number
	var/datum/hive_status/in_hive = hive
	if(!in_hive)
		in_hive = GLOB.hive_datum[hivenumber]

	//Im putting this in here, because this proc gets called when a player inhabits a SSD xeno and it needs to go somewhere (sorry)
	hud_set_marks()
	hud_set_design_marks()

	var/name_prefix = in_hive.prefix
	var/name_client_prefix = ""
	var/name_client_postfix = ""
	var/number_decorator = ""
	if(client)
		name_client_prefix = "[(client.xeno_prefix||client.xeno_postfix) ? client.xeno_prefix : "XX"]-"
		name_client_postfix = client.xeno_postfix ? ("-"+client.xeno_postfix) : ""
		age_xeno()
	full_designation = "[name_client_prefix][nicknumber][name_client_postfix]"

	var/age_display = show_age_prefix ? age_prefix : ""
	var/name_display = ""
	// Rare easter egg
	if(nicknumber == 666)
		number_decorator = "Infernal "
	if(show_name_numbers)
		name_display = show_only_numbers ? " ([nicknumber])" : " ([name_client_prefix][nicknumber][name_client_postfix])"
	name = "[name_prefix][number_decorator][age_display][caste.display_name || caste.caste_type][name_display]"

	//Update linked data so they show up properly
	change_real_name(src, name)

	// Since we updated our name we should update the info in the UI
	in_hive.hive_ui.update_xeno_info()

/mob/living/carbon/xenomorph/proc/set_lighting_alpha_from_prefs(client/xeno_client)
	var/vision_level = xeno_client?.prefs?.xeno_vision_level_pref
	switch(vision_level)
		if(XENO_VISION_LEVEL_NO_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_VISIBLE
		if(XENO_VISION_LEVEL_MID_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_SOMEWHAT_INVISIBLE
		if(XENO_VISION_LEVEL_FULL_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_INVISIBLE
	update_sight()
	if(hud_used)
		var/atom/movable/screen/xenonightvision/screenobj = (locate() in hud_used.infodisplay)
		screenobj.update_icon(src)

/mob/living/carbon/xenomorph/proc/set_lighting_alpha(level)
	switch(level)
		if(XENO_VISION_LEVEL_NO_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_VISIBLE
		if(XENO_VISION_LEVEL_MID_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_SOMEWHAT_INVISIBLE
		if(XENO_VISION_LEVEL_HIGH_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_MOSTLY_INVISIBLE
		if(XENO_VISION_LEVEL_FULL_NVG)
			lighting_alpha = LIGHTING_PLANE_ALPHA_INVISIBLE
	update_sight()
	var/atom/movable/screen/xenonightvision/screenobj = (locate() in hud_used.infodisplay)
	screenobj.update_icon(src)

/mob/living/carbon/xenomorph/proc/get_vision_level()
	switch(lighting_alpha)
		if(LIGHTING_PLANE_ALPHA_INVISIBLE)
			return XENO_VISION_LEVEL_FULL_NVG
		if(LIGHTING_PLANE_ALPHA_SOMEWHAT_INVISIBLE)
			return XENO_VISION_LEVEL_MID_NVG
		if(LIGHTING_PLANE_ALPHA_VISIBLE)
			return XENO_VISION_LEVEL_NO_NVG

/mob/living/carbon/xenomorph/get_examine_text(mob/user)
	. = ..()
	if(HAS_TRAIT(src, TRAIT_SIMPLE_DESC))
		return list(desc)

	if(isxeno(user) && caste && caste.caste_desc)
		. += caste.caste_desc

	if(l_hand)
		. += "It's holding[l_hand.get_examine_line(user)] in its left hand."

	if(r_hand)
		. += "It's holding[r_hand.get_examine_line(user)] in its right hand."

	if(stat == DEAD)
		. += "It is DEAD. Kicked the bucket. Off to that great hive in the sky."
	else if(stat == UNCONSCIOUS)
		. += "It quivers a bit, but barely moves."
	else
		var/percent = (health / maxHealth * 100)
		switch(percent)
			if(95 to 101)
				. += "It looks quite healthy."
			if(75 to 94)
				. += "It looks slightly injured."
			if(50 to 74)
				. += "It looks injured."
			if(25 to 49)
				. += "It bleeds with sizzling wounds."
			if(1 to 24)
				. += "It is heavily injured and limping badly."

	if(isxeno(user))
		var/mob/living/carbon/xenomorph/xeno = user
		if(hivenumber != xeno.hivenumber)
			. += "It appears to belong to [hive?.name ? "the [hive.name]" : "a different hive"]."

	if(isxeno(user) || isobserver(user))
		if(strain)
			. += "It has specialized into a [strain.name]."

	if(iff_tag)
		. += SPAN_NOTICE("It has an IFF tag sticking out of its carapace.")
	if(isnull(organ) && !isnull(caste.organ_type))
		. += "It seems to have its carapace cut open."

/mob/living/carbon/xenomorph/Destroy()
	GLOB.living_xeno_list -= src
	GLOB.xeno_mob_list -= src
	var/mob/living/carbon/human/user = hauled_mob?.resolve()
	if(user)
		user.handle_unhaul()
		hauled_mob = null

	if(tracked_marker)
		tracked_marker.xenos_tracking -= src
		tracked_marker = null

	if(mind)
		mind.name = name //Grabs the name when the xeno is getting deleted, to reference through hive status later.
	if(IS_XENO_LEADER(src)) //Strip them from the Xeno leader list, if they are indexed in here
		hive.remove_hive_leader(src, light_mode = TRUE)
	SStracking.stop_tracking("hive_[hivenumber]", src)

	hive?.remove_xeno(src)
	remove_from_all_mob_huds()

	observed_xeno = null
	wear_suit = null
	head = null
	r_store = null
	l_store = null
	ammo = null
	selected_ability = null
	clear_queued_action()
	remove_xeno_shield()

	if(organ_regen_timer != TIMER_ID_NULL)
		deltimer(organ_regen_timer)

	QDEL_NULL(organ)
	QDEL_NULL(strain)
	QDEL_NULL(behavior_delegate)

	built_structures = null

	vis_contents -= wound_icon_holder
	QDEL_NULL(wound_icon_holder)
	if(backpack_icon_holder)
		vis_contents -= backpack_icon_holder
		QDEL_NULL(backpack_icon_holder)

	QDEL_NULL(iff_tag)
	QDEL_NULL_LIST(current_building_nodes)

	if(hardcore)
		attack_log?.Cut() // Completely clear out attack_log to limit mem usage if we fail to delete

	return ..()

/mob/living/carbon/xenomorph/slip(slip_source_name, stun_level, weaken_level, run_only, override_noslip, slide_steps)
	return FALSE

/mob/living/carbon/xenomorph/start_pulling(atom/movable/AM, lunge, no_msg)
	if(SEND_SIGNAL(AM, COMSIG_MOVABLE_XENO_START_PULLING, src) & COMPONENT_ALLOW_PULL)
		return do_pull(AM, lunge, no_msg)

	if(HAS_TRAIT(src,TRAIT_ABILITY_BURROWED))
		return
	if(!isliving(AM))
		return FALSE
	var/mob/living/L = AM
	if(L.buckled)
		return FALSE //to stop xeno from pulling marines on roller beds.
	if(!L.is_xeno_grabbable())
		return FALSE
	var/atom/A = AM.handle_barriers(src)
	if(A != AM)
		A.attack_alien(src)
		xeno_attack_delay(src)
		return FALSE
	return ..()

/mob/living/carbon/xenomorph/pull_response(mob/puller)
	if(stat == DEAD)
		return TRUE
	if(legcuffed)
		return TRUE
	if(has_species(puller, "Human"))
		var/mob/living/carbon/human/human_puller = puller
		return human_puller.ally_of_hivenumber(hivenumber)
	if(issynth(puller) && (mob_size >= 4 || istype(src, /mob/living/carbon/xenomorph/warrior)))
		var/mob/living/carbon/human/synthetic/puller_synth = puller
		if(puller_synth.ally_of_hivenumber(hivenumber))
			return TRUE
		puller.apply_effect(1, DAZE)
		shake_camera(puller, 2, 1)
		playsound(puller.loc, 'sound/weapons/alien_claw_block.ogg', 25, 1)
		var/facing = get_dir(src, puller)
		throw_carbon(puller, facing, 1, SPEED_SLOW, shake_camera = FALSE, immobilize = FALSE)
		puller.apply_effect(get_xeno_stun_duration(puller, 1), WEAKEN)
		puller.visible_message(SPAN_WARNING("[puller] tried to pull [src] but instead gets whacked in the chest!"))
		return FALSE
	return TRUE

/mob/living/carbon/xenomorph/resist_grab(moving_resist)
	if(!pulledby)
		return
	if(pulledby.grab_level)
		visible_message(SPAN_DANGER("[src] has broken free of [pulledby]'s grip!"), null, null, 5)
	pulledby.stop_pulling()
	. = 1


/mob/living/carbon/xenomorph/proc/rename_tunnel(obj/structure/tunnel/tunnel_target in oview(1))
	set name = "Rename Tunnel"
	set desc = "Rename the tunnel."
	set category = null

	if(!istype(tunnel_target))
		return

	var/new_name = strip_html(input("Change the description of the tunnel:", "Tunnel Description") as text|null)
	new_name = replace_non_alphanumeric_plus(new_name)
	if(new_name)
		new_name = "[new_name] ([get_area_name(tunnel_target)])"
		log_admin("[key_name(src)] has renamed the tunnel \"[tunnel_target.tunnel_desc]\" as \"[new_name]\".")
		msg_admin_niche("[src]/([key_name(src)]) has renamed the tunnel \"[tunnel_target.tunnel_desc]\" as \"[new_name]\".")
		tunnel_target.tunnel_desc = "[new_name]"
	return

/mob/living/carbon/xenomorph/proc/finish_organ_regen()
	organ_regen_timer = TIMER_ID_NULL
	create_xeno_organ()

/// Initializes the xenomorph organ
/mob/living/carbon/xenomorph/proc/create_xeno_organ()
	if(organ_regen_timer != TIMER_ID_NULL)
		deltimer(organ_regen_timer)
	organ_regen_timer = TIMER_ID_NULL
	if(!QDELETED(organ))
		UnregisterSignal(organ, list(COMSIG_PARENT_QDELETING, COMSIG_XENO_ORGAN_REMOVED))

	if(caste.organ_type)
		var/obj/item/organ/xeno/organ = new caste.organ_type() //give
		organ.forceMove(src)
		organ.hivenumber = hivenumber
		organ.caste_origin = caste_type
		if(caste.plasma_max > 0)
			organ.xeno_organ_flags |= XENO_ORGAN_PLASMA
		RegisterSignal(organ, list(COMSIG_PARENT_QDELETING, COMSIG_XENO_ORGAN_REMOVED), PROC_REF(trigger_regenerate_organ))
		src.organ = organ
		recalculate_stats()

/// Regenerates the organ over time, based on caste statistics
/mob/living/carbon/xenomorph/proc/trigger_regenerate_organ()
	SIGNAL_HANDLER
	if(QDELING(src))
		return
	if(!QDELETED(organ))
		UnregisterSignal(organ, list(COMSIG_PARENT_QDELETING, COMSIG_XENO_ORGAN_REMOVED))
	organ = null
	if(stat == DEAD || isnull(caste.organ_type))
		return
	organ_regen_timer = addtimer(CALLBACK(src, PROC_REF(finish_organ_regen)), caste.organ_regen_time, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT|TIMER_STOPPABLE)
	recalculate_stats()
	var/amt_to_death = health - health_threshold_dead
	adjustBruteLoss(amt_to_death - 5)
	updatehealth()

/mob/living/carbon/xenomorph/prepare_huds()
	..()
	//updating all the mob's hud images
	med_hud_set_health()
	med_hud_set_armor()
	hud_set_plasma()
	hud_set_pheromone()
	hud_set_marks()
	hud_set_design_marks()


	//and display them
	add_to_all_mob_huds()
	var/datum/mob_hud/MH = GLOB.huds[MOB_HUD_XENO_INFECTION]
	MH.add_hud_to(src, src)

// Transfer any observing players over to the xeno's new body (`target`) on evolve/de-evolve.
/mob/living/carbon/xenomorph/transfer_observers_to(atom/target)
	if(!istype(target) || target == src || !get_turf(target))
		return

	. = ..()

	for(var/mob/dead/observer/observer as anything in observers)
		observer.do_observe(target)

/mob/living/carbon/xenomorph/check_improved_pointing()
	//xeno leaders get a big arrow and less cooldown
	if(hive_pos != NORMAL_XENO)
		return TRUE

///get_eye_protection()
///Returns a number between -1 to 2
/mob/living/carbon/xenomorph/get_eye_protection()
	return EYE_PROTECTION_WELDING

/mob/living/carbon/xenomorph/get_pull_multiplier()
	return pull_multiplier

/mob/living/carbon/xenomorph/proc/set_faction(new_faction = FACTION_XENOMORPH)
	faction = new_faction

//Call this function to set the hive and do other cleanup
/mob/living/carbon/xenomorph/proc/set_hive_and_update(new_hivenumber = XENO_HIVE_NORMAL)
	var/datum/hive_status/new_hive = GLOB.hive_datum[new_hivenumber]
	if(!new_hive)
		return FALSE

	for(var/trait in _status_traits) // They can't keep getting away with this!!!
		REMOVE_TRAIT(src, trait, TRAIT_SOURCE_HIVE)

	SEND_SIGNAL(src, COMSIG_XENO_SET_HIVE, hive, new_hive)
	new_hive.add_xeno(src)

	for(var/trait in new_hive.hive_inherited_traits)
		ADD_TRAIT(src, trait, TRAIT_SOURCE_HIVE)

	if(!QDELETED(organ))
		organ.hivenumber = new_hivenumber

	if(new_hive.see_humans_on_tacmap)
		update_minimap_see_humans()

	generate_name()

	lock_evolve = FALSE
	banished = FALSE
	hud_update_banished()

	recalculate_everything()

	// Update the hive status UI
	new_hive.hive_ui.update_all_xeno_data()

	return TRUE


//*********************************************************//
// ******************** Strain Procs **********************//
//*********************************************************//

//Call this proc when major changes happen - evolutions, upgrades, mutators getting removed
/mob/living/carbon/xenomorph/proc/recalculate_everything()
	recalculate_stats()
	recalculate_actions()
	recalculate_pheromones()
	recalculate_maturation()
	update_icon_source()
	if(hive && hive.living_xeno_queen && hive.living_xeno_queen == src)
		hive.recalculate_hive() //Recalculating stuff around Queen maturing


/mob/living/carbon/xenomorph/proc/recalculate_stats()
	recalculate_health()
	recalculate_plasma()
	recalculate_speed()
	recalculate_armor()
	recalculate_damage()
	recalculate_evasion()
	recalculate_tackle()

/mob/living/carbon/xenomorph/proc/recalculate_tackle()
	tackle_min = caste.tackle_min + tackle_min_modifier
	tackle_max = caste.tackle_max + tackle_max_modifier
	tackle_chance = caste.tackle_chance + tackle_chance_modifier
	tacklestrength_min = caste.tacklestrength_min
	tacklestrength_max = caste.tacklestrength_max

/mob/living/carbon/xenomorph/proc/recalculate_health()
	var/new_max_health = nocrit ? health_modifier + maxHealth : health_modifier + caste.max_health
	if(hive)
		new_max_health += hive.hive_stat_modifier_flat["health"]
		new_max_health *= hive.hive_stat_modifier_multiplier["health"]
	if(isnull(organ) && !isnull(caste.organ_type))
		new_max_health *= 0.5
	if(new_max_health == maxHealth)
		return
	var/currentHealthRatio = 1
	if(health < maxHealth)
		currentHealthRatio = health / maxHealth
	maxHealth = new_max_health
	health = floor(maxHealth * currentHealthRatio + 0.5)//Restore our health ratio, so if we're full, we continue to be full, etc. Rounding up (hence the +0.5)
	if(health > maxHealth)
		health = maxHealth

/mob/living/carbon/xenomorph/proc/recalculate_plasma()
	var/new_plasma_max = max(caste.plasma_max + plasmapool_modifier, 0)

	plasma_gain = plasmagain_modifier + caste.plasma_gain
	if(hive)
		if(new_plasma_max) // Don't have a hive grant additive plasma to a xeno with no plasma
			new_plasma_max += hive.hive_stat_modifier_flat["plasmapool"]
		new_plasma_max *= hive.hive_stat_modifier_multiplier["plasmapool"]
		plasma_gain += hive.hive_stat_modifier_flat["plasmagain"]
		plasma_gain *= hive.hive_stat_modifier_multiplier["plasmagain"]
	if(isnull(organ) && !isnull(caste.organ_type))
		new_plasma_max *= 0.5
	if(new_plasma_max == plasma_max)
		return

	var/plasma_ratio = 0
	if(plasma_max > 0)
		plasma_ratio = plasma_stored / plasma_max

	plasma_max = new_plasma_max
	plasma_stored = floor(plasma_max * plasma_ratio + 0.5) //Restore our plasma ratio, so if we're full, we continue to be full, etc. Rounding up (hence the +0.5)
	if(plasma_stored > plasma_max)
		plasma_stored = plasma_max

/mob/living/carbon/xenomorph/proc/recalculate_speed()
	recalculate_move_delay = TRUE
	speed = speed_modifier
	if(hive)
		speed += hive.hive_stat_modifier_flat["speed"]
		speed *= hive.hive_stat_modifier_multiplier["speed"]
	if(caste)
		speed += caste.speed
	SEND_SIGNAL(src, COMSIG_XENO_RECALCULATE_SPEED)

/mob/living/carbon/xenomorph/proc/recalculate_armor()
	//We are calculating it in a roundabout way not to give anyone 100% armor deflection, so we're dividing the differences
	armor_deflection = armor_modifier + floor(100 - (100 - caste.armor_deflection))
	armor_explosive_buff = explosivearmor_modifier
	if(hive)
		armor_deflection += hive.hive_stat_modifier_flat["armor"]
		armor_deflection *= hive.hive_stat_modifier_multiplier["armor"]
		armor_explosive_buff += hive.hive_stat_modifier_flat["explosivearmor"]
		armor_explosive_buff *= hive.hive_stat_modifier_multiplier["explosivearmor"]

/mob/living/carbon/xenomorph/proc/recalculate_damage()
	melee_damage_lower = damage_modifier
	melee_damage_upper = damage_modifier
	melee_vehicle_damage = damage_modifier
	if(caste)
		melee_damage_lower += caste.melee_damage_lower
		melee_damage_upper += caste.melee_damage_upper
		melee_vehicle_damage += caste.melee_vehicle_damage
	if(hive)
		melee_damage_lower += hive.hive_stat_modifier_flat["damage"]
		melee_damage_upper += hive.hive_stat_modifier_flat["damage"]
		melee_vehicle_damage += hive.hive_stat_modifier_flat["damage"]
		melee_damage_lower *= hive.hive_stat_modifier_multiplier["damage"]
		melee_damage_upper *= hive.hive_stat_modifier_multiplier["damage"]
		melee_vehicle_damage *= hive.hive_stat_modifier_multiplier["damage"]

/mob/living/carbon/xenomorph/proc/recalculate_evasion()
	if(caste)
		evasion = evasion_modifier + caste.evasion
	if(hive)
		evasion += hive.hive_stat_modifier_flat["evasion"]
		evasion *= hive.hive_stat_modifier_multiplier["evasion"]

/mob/living/carbon/xenomorph/proc/recalculate_actions()
	recalculate_acid()
	recalculate_weeds()
	// Modified on subtypes
	pull_multiplier = initial(pull_multiplier)

/mob/living/carbon/xenomorph/proc/recalculate_acid()
	if(caste)
		acid_level = caste.acid_level
	if(acid_level == 0)
		return //Caste does not use acid
	for(var/datum/action/xeno_action/activable/corrosive_acid/acid in actions)
		if(istype(acid))
			acid_level = caste.acid_level + acid_modifier
			if(acid_level > 3)
				acid_level = 3
			if(acid.level == acid_level)
				return //nothing to update, we're at the same level
			else
				//We are setting the new acid level and updating our action
				acid.level = acid_level
				acid.update_level()

/mob/living/carbon/xenomorph/proc/recalculate_weeds()
	if(!caste || caste.weed_level == 0)
		return //Caste does not use weeds
	weed_level = caste.weed_level + weed_modifier
	if(weed_level < WEED_LEVEL_STANDARD)
		weed_level = WEED_LEVEL_STANDARD//need to maintain the minimum in case something goes really wrong

/mob/living/carbon/xenomorph/proc/recalculate_pheromones()
	if(caste.aura_strength > 0)
		aura_strength = caste.aura_strength + phero_modifier
	else
		caste.aura_strength = 0
	if(aura_strength == 0 && current_aura)
		current_aura = null
		to_chat(src, SPAN_XENOWARNING("We lose our pheromones."))

	// Also recalculate received pheros now
	for(var/capped_aura in received_phero_caps)
		switch(capped_aura)
			if(XENO_PHERO_FRENZY)
				frenzy_new = min(frenzy_new, received_phero_caps[capped_aura])
			if(XENO_PHERO_WARDING)
				warding_new = min(warding_new, received_phero_caps[capped_aura])
			if(XENO_PHERO_RECOVERY)
				recovery_new = min(recovery_new, received_phero_caps[capped_aura])

/mob/living/carbon/xenomorph/proc/recalculate_maturation()
	evolution_threshold =  caste.evolution_threshold

/mob/living/carbon/xenomorph/rejuvenate()
	if(stat == DEAD && !QDELETED(src))
		GLOB.living_xeno_list += src

		if(hive)
			hive.add_xeno(src)
			hive.hive_ui.update_all_xeno_data()

	armor_integrity = 100
	UnregisterSignal(src, COMSIG_XENO_PRE_HEAL)
	..()
	hud_update()
	plasma_stored = plasma_max
	for(var/datum/action/xeno_action/XA in actions)
		XA.end_cooldown()

	if(QDELETED(organ))
		create_xeno_organ()

/mob/living/carbon/xenomorph/resist_fire()
	adjust_fire_stacks(XENO_FIRE_RESIST_AMOUNT, min_stacks = 0)
	apply_effect(4, WEAKEN)
	visible_message(SPAN_DANGER("[src] rolls on the floor, trying to put themselves out!"),
		SPAN_NOTICE("You stop, drop, and roll!"), null, 5)

	if(istype(get_turf(src), /turf/open/gm/river) || istype(get_turf(src), /turf/open/beach/coastline) || istype(get_turf(src), /turf/open/gm/coast))
		ExtinguishMob()

	if(fire_stacks > 0)
		return

	visible_message(SPAN_DANGER("[src] has successfully extinguished themselves!"),
		SPAN_NOTICE("We extinguish ourselves."), null, 5)

/mob/living/carbon/xenomorph/resist_restraints()
	if(!legcuffed)
		return
	var/breakouttime = legcuffed.breakouttime

	next_move = world.time + 10 SECONDS
	last_special = world.time + 1 SECONDS

	var/displaytime = max(1, floor(breakouttime / 600)) //Minutes
	visible_message(SPAN_DANGER("<b>[src] attempts to remove [legcuffed]!</b>"),
		SPAN_WARNING("We attempt to remove [legcuffed]. (This will take around [displaytime] minute\s and we must stand still)"))
	if(!do_after(src, breakouttime, INTERRUPT_NO_NEEDHAND ^ INTERRUPT_RESIST, BUSY_ICON_HOSTILE))
		return
	if(!legcuffed || buckled)
		return
	visible_message(SPAN_DANGER("<b>[src] manages to remove [legcuffed]!</b>"), SPAN_NOTICE("We successfully remove [legcuffed]."))
	drop_inv_item_on_ground(legcuffed)

/mob/living/carbon/xenomorph/IgniteMob(force)
	// Force xenos out of hiding if something tried to ignite it (like walking over fire)
	if(xeno_hide_active)
		var/datum/action/xeno_action/onclick/xenohide/hide = get_action(src, /datum/action/xeno_action/onclick/xenohide)
		if (hide)
			INVOKE_ASYNC(hide, TYPE_PROC_REF(/datum/action/xeno_action/onclick/xenohide, use_ability))
			visible_message(SPAN_DANGER("[src] is forced out of hiding by the flames!"), SPAN_DANGER("We are forced out of hiding by the flames!"))

	var/penetrating = fire_reagent?.fire_penetrating && !(fire_immunity & FIRE_IMMUNITY_IGNORE_PEN)
	if(!force && !penetrating)
		if((fire_immunity & FIRE_IMMUNITY_NO_IGNITE) || HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
			return IGNITE_FAILED

	. = ..()

	if (. & IGNITE_IGNITED)
		RegisterSignal(src, COMSIG_XENO_PRE_HEAL, PROC_REF(cancel_heal))
		if(!(fire_immunity & FIRE_IMMUNITY_NO_DAMAGE) || penetrating || force)
			INVOKE_ASYNC(src, TYPE_PROC_REF(/mob, emote), "roar")

/mob/living/carbon/xenomorph/ExtinguishMob()
	. = ..()
	if (.)
		UnregisterSignal(src, COMSIG_XENO_PRE_HEAL)
		handle_luminosity()

/mob/living/carbon/xenomorph/proc/cancel_heal()
	SIGNAL_HANDLER
	return COMPONENT_CANCEL_XENO_HEAL

/mob/living/carbon/xenomorph/proc/set_resin_build_order(list/build_order)
	resin_build_order = build_order
	if(length(resin_build_order))
		selected_resin = resin_build_order[1]

/mob/living/carbon/xenomorph/ghostize(can_reenter_corpse = TRUE, aghosted = FALSE, transfer = FALSE)
	. = ..()
	if(. && istype(SSticker.mode, /datum/game_mode/bug_hunt) && gib_on_ghost && !aghosted && !transfer && !QDELETED(src))
		gib()
		return .
	if(. && !can_reenter_corpse && !transfer && stat != DEAD && !QDELETED(src) && !should_block_game_interaction(src))
		handle_ghost_message()
	if(selected_ability)
		selected_ability.action_deselect()
		if(selected_ability.charge_time)
			selected_ability.stop_charging_ability()
		set_selected_ability(null)

/mob/living/carbon/xenomorph/proc/handle_ghost_message()
	notify_ghosts("[src] ([get_strain_name()] [caste_type]) has ghosted and their body is up for grabs!", source = src)

/mob/living/carbon/xenomorph/larva/handle_ghost_message()
	if(locate(/obj/effect/alien/resin/special/pylon/core) in range(2, get_turf(src)))
		return
	return ..()

/mob/living/carbon/xenomorph/handle_blood_splatter(splatter_dir, duration)
	var/color_override
	if(special_blood)
		var/datum/reagent/D = GLOB.chemical_reagents_list[special_blood]
		if(D)
			color_override = D.color
	new /obj/effect/bloodsplatter/xenosplatter(loc, splatter_dir, duration, color_override)

/mob/living/carbon/xenomorph/Collide(atom/movable/movable_atom)
	. = ..()
	if(behavior_delegate)
		behavior_delegate.on_collide(movable_atom)

/mob/living/carbon/xenomorph/proc/scuttle(obj/structure/current_structure)
	if (mob_size != MOB_SIZE_SMALL)
		return FALSE

	var/move_dir = get_dir(src, current_structure)
	for(var/atom/movable/atom in get_turf(src))
		if(atom != current_structure && atom.density && atom.BlockedExitDirs(src, move_dir))
			to_chat(src, SPAN_WARNING("[atom] prevents us from squeezing under [current_structure]!"))
			return FALSE
	for(var/atom/movable/atom in get_turf(current_structure))
		if(atom != current_structure && atom.density && atom.BlockedPassDirs(src, move_dir))
			to_chat(src, SPAN_WARNING("[atom] prevents us from squeezing under [current_structure]!"))
			return FALSE
	// Is it an airlock?
	if(istype(current_structure, /obj/structure/machinery/door/airlock))
		var/obj/structure/machinery/door/airlock/current_airlock = current_structure
		if(current_airlock.locked || current_airlock.welded) //Can't pass through airlocks that have been bolted down or welded
			to_chat(src, SPAN_WARNING("[current_airlock] is locked down tight. We can't squeeze underneath!"))
			return FALSE
	visible_message(SPAN_WARNING("[src] scuttles underneath [current_structure]!"),
	SPAN_WARNING("We squeeze and scuttle underneath [current_structure]."), max_distance = 5)
	forceMove(current_structure.loc)
	return TRUE

///Generate a new unused nicknumber for the current hive, if hive doesn't exist return 0
/mob/living/carbon/xenomorph/proc/generate_and_set_nicknumber()
	if(!hive)
		//If hive doesn't exist make it 0
		nicknumber = 0
		return
	var/datum/hive_status/hive_status = hive
	if(length(hive_status.available_nicknumbers))
		nicknumber = pick_n_take(hive_status.available_nicknumbers)
	else
		//If we somehow use all 999 numbers fallback on 0
		nicknumber = 0

/proc/setup_xenomorph(mob/living/carbon/xenomorph/target, mob/new_player/new_player, is_late_join = FALSE)
	new_player.spawning = TRUE
	new_player.close_spawn_windows()
	new_player.client.prefs.copy_all_to(target, new_player.job, is_late_join = FALSE)

	if(new_player.mind)
		new_player.mind_initialize()
		new_player.mind.transfer_to(target, TRUE)

	qdel(new_player)

/mob/living/carbon/xenomorph/drop_inv_item_on_ground(obj/item/object, nomoveupdate, force)
	if(istype(object, /obj/item/clothing/mask/facehugger) && !force)
		if(world.time < hugger_drop_cooldown)
			to_chat(src, SPAN_WARNING("We must wait before dropping another facehugger."))
			return null
		hugger_drop_cooldown = world.time + 2.5 SECONDS
	return ..()

/mob/living/carbon/xenomorph/throw_item(atom/target)
	var/obj/item/object = get_active_hand()
	if(istype(object, /obj/item/clothing/mask/facehugger))
		if(world.time < hugger_throw_cooldown)
			to_chat(src, SPAN_WARNING("We must wait before throwing another facehugger."))
			return
		hugger_throw_cooldown = world.time + 2.5 SECONDS
		var/old_range = object.throw_range
		object.throw_range = get_throw_range(object)
		. = ..()
		object.throw_range = old_range
		return
	return ..()

/mob/living/carbon/xenomorph/proc/get_throw_range(obj/item/I)
	return 1

/mob/living/carbon/xenomorph/can_mount(mob/living/user, target_mounting = FALSE)
	return FALSE

/mob/living/carbon/xenomorph/carry_target(mob/living/carbon/target, target_mounting = FALSE)
	if(!ismob(target))
		return
	if(target.is_mob_incapacitated())
		if(target_mounting)
			to_chat(target, SPAN_XENOWARNING("You cannot mount [src]!"))
			return
		to_chat(src, SPAN_XENOWARNING("[target] cannot mount us!"))
		return
	visible_message(SPAN_NOTICE("[target_mounting ? "[target] starts to mount [src]..." : "[src] starts hoisting [target] onto [p_their()] back..."]"),
	SPAN_NOTICE("[target_mounting ? "[target] starts to mount on our back..." : "We start to lift [target] onto our back..."]"))
	if(!do_after(target_mounting ? target : src, 5 SECONDS, NONE, BUSY_ICON_HOSTILE, target_mounting ? src : target))
		visible_message(SPAN_WARNING("[target_mounting ? "[target] fails to mount on [src]!" : "[src] fails to carry [target]!"]"))
		return
	//Second check to make sure they're still valid to be carried
	if(target.is_mob_incapacitated())
		return
	buckle_mob(target, usr, target_hands_needed = 1)

/mob/living/carbon/xenomorph/MouseDrop_T(atom/dropping, mob/user)
	. = ..()
	if(isxeno(user))
		return

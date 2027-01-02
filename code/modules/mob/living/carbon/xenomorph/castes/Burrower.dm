//burrower is COMBAT support
/datum/caste_datum/burrower
	caste_type = XENO_CASTE_BURROWER
	playstyle = "Dig linked tunnel entrances for the hive and hide facehuggers in resin traps. Burrow to approach underground, then surface and use Tremor to disrupt enemies around you."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab,
		/datum/action/xeno_action/activable/corrosive_acid,
		/datum/action/xeno_action/activable/place_construction/not_primary,
		/datum/action/xeno_action/onclick/build_tunnel,
		/datum/action/xeno_action/onclick/emit_pheromones,
		/datum/action/xeno_action/onclick/plant_weeds, //first macro
		/datum/action/xeno_action/onclick/place_trap, //second macro
		/datum/action/xeno_action/activable/burrow, //third macro
		/datum/action/xeno_action/onclick/tremor, //fourth macro
		/datum/action/xeno_action/onclick/rupture, //fifth macro
		/datum/action/xeno_action/active_toggle/toggle_meson_vision,
		/datum/action/xeno_action/onclick/autoweeding_toggle,
		)
	tier = 2

	melee_damage_lower = XENO_DAMAGE_TIER_2
	melee_damage_upper = XENO_DAMAGE_TIER_3
	melee_vehicle_damage = XENO_DAMAGE_TIER_3
	max_health = XENO_HEALTH_TIER_6
	plasma_gain = XENO_PLASMA_GAIN_TIER_10
	plasma_max = XENO_PLASMA_TIER_8
	xeno_explosion_resistance = XENO_EXPLOSIVE_ARMOR_TIER_4
	armor_deflection = XENO_ARMOR_TIER_2
	evasion = XENO_EVASION_NONE
	speed = XENO_SPEED_TIER_4

	deevolves_to = list(XENO_CASTE_DRONE)
	caste_desc = "A digger and trapper."
	acid_level = 2
	weed_level = WEED_LEVEL_STANDARD
	evolution_allowed = FALSE

	behavior_delegate_type = /datum/behavior_delegate/burrower_base

	tackle_min = 3
	tackle_max = 5
	tackle_chance = 40
	tacklestrength_min = 4
	tacklestrength_max = 5

	aura_strength = XENO_PHERO_STRENGTH_NORMAL

	tunnel_cooldown = 7 SECONDS

	minimum_evolve_time = 7 MINUTES

	minimap_icon = "burrower"

	organ_type = /obj/item/organ/xeno/burrower

/mob/living/carbon/xenomorph/burrower
	caste_type = XENO_CASTE_BURROWER
	name = XENO_CASTE_BURROWER
	desc = "A beefy alien with sharp claws."
	icon = 'icons/mob/xenos/castes/tier_2/burrower.dmi'
	icon_size = 64
	icon_state = "Burrower Walking"
	plasma_types = list(PLASMA_PHEROMONE)
	layer = MOB_LAYER
	plasma_stored = 100
	pixel_x = -12
	old_x = -12
	xenonid_pixel_x = -16
	base_pixel_x = 0
	base_pixel_y = -20
	tier = 2


	inherent_verbs = list(
		/mob/living/carbon/xenomorph/proc/vent_crawl,
		/mob/living/carbon/xenomorph/proc/rename_tunnel,
		/mob/living/carbon/xenomorph/proc/set_hugger_reserve_for_morpher,
	)

	icon_xeno = 'icons/mob/xenos/castes/tier_2/burrower.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_2/burrower.dmi'

	weed_food_icon = 'icons/mob/xenos/weeds_64x64.dmi'
	weed_food_states = list("Burrower_1","Burrower_2","Burrower_3")
	weed_food_states_flipped = list("Burrower_1","Burrower_2","Burrower_3")

	skull = /obj/item/skull/burrower
	pelt = /obj/item/pelt/burrower

/obj/item/organ/xeno/burrower
	name = "burrower heart"
	icon_state = "heart_t2"
	item_state = "heart_t2"
	research_value = 1500

	xeno_organ_flags = XENO_ORGAN_STRONG|XENO_ORGAN_SUPPORT

/mob/living/carbon/xenomorph/burrower/ex_act(severity, direction, datum/cause_data/cause_data, pierce=0, enviro=FALSE)
	if(HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
		return
	..()

/mob/living/carbon/xenomorph/burrower/attack_hand()
	if(HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
		return
	..()

/mob/living/carbon/xenomorph/burrower/attackby()
	if(HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
		return
	. = ..()

/mob/living/carbon/xenomorph/burrower/get_projectile_hit_chance()
	. = ..()
	if(HAS_TRAIT(src, TRAIT_ABILITY_BURROWED))
		return 0

/datum/behavior_delegate/burrower_base
	name = "Base Burrower Behavior Delegate"

/datum/action/xeno_action/onclick/tremor/use_ability(atom/target)
	var/mob/living/carbon/xenomorph/burrower_tremor = owner

	if(HAS_TRAIT(burrower_tremor, TRAIT_ABILITY_BURROWED))
		to_chat(burrower_tremor, SPAN_XENOWARNING("We must be above ground to do this."))
		return

	if(burrower_tremor.is_ventcrawling)
		to_chat(burrower_tremor, SPAN_XENOWARNING("We must be above ground to do this."))
		return

	if(!action_cooldown_check())
		return

	if(!burrower_tremor.check_state())
		return

	if(!check_and_use_plasma_owner())
		return

	playsound(burrower_tremor, 'sound/effects/alien_footstep_charge3.ogg', 75, 0)
	to_chat(burrower_tremor, SPAN_XENOWARNING("We dig ourselves into the ground and cause tremors."))
	var/list/impact_area = range(impact_radius, burrower_tremor)
	show_radial_telegraph(get_turf(burrower_tremor), impact_area, impact_radius, /obj/effect/xenomorph/xeno_telegraph/attack/brown/high_gallop, 0.35 SECONDS, "#D79600")
	scatter_smoke_plumes(impact_area)

	for(var/mob/living/carbon/carbon_target in range(7, burrower_tremor))
		to_chat(carbon_target, SPAN_WARNING("You struggle to remain on your feet as the ground shakes beneath you!"))
		shake_camera(carbon_target, 2, 3)
		if(get_dist(burrower_tremor, carbon_target) <= impact_radius && !burrower_tremor.can_not_harm(carbon_target))
			if(carbon_target.mob_size >= MOB_SIZE_BIG)
				carbon_target.apply_effect(slow_duration, SLOW)
			else
				carbon_target.apply_effect(knockdown_duration, WEAKEN)
			to_chat(carbon_target, SPAN_WARNING("The violent tremors make you lose your footing!"))

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/build_tunnel/use_ability(atom/A)
	var/mob/living/carbon/xenomorph/xenomorph = owner
	if(!xenomorph.check_state())
		return

	if(xenomorph.action_busy)
		to_chat(xenomorph, SPAN_XENOWARNING("We should finish up what we're doing before digging."))
		return

	var/turf/turf = xenomorph.loc
	if(!istype(turf)) //logic
		to_chat(xenomorph, SPAN_XENOWARNING("We can't do that from there."))
		return

	var/area/current_area = get_area(turf)
	if(!turf.can_dig_xeno_tunnel() || !is_ground_level(turf.z) || current_area.flags_area & AREA_NOTUNNEL)
		to_chat(xenomorph, SPAN_XENOWARNING("We scrape around, but we can't seem to dig through that kind of floor."))
		return

	if(locate(/obj/structure/tunnel) in xenomorph.loc)
		to_chat(xenomorph, SPAN_XENOWARNING("There already is a tunnel here."))
		return

	if(locate(/obj/structure/machinery/sentry_holder/landing_zone) in xenomorph.loc)
		to_chat(xenomorph, SPAN_XENOWARNING("We can't dig a tunnel with this object in the way."))
		return

	if(xenomorph.tunnel_delay)
		to_chat(xenomorph, SPAN_XENOWARNING("We are not ready to dig a tunnel again."))
		return

	if(xenomorph.get_active_hand())
		to_chat(xenomorph, SPAN_XENOWARNING("We need an empty claw for this!"))
		return

	if(!xenomorph.check_plasma(plasma_cost))
		return

	var/area/AR = get_area(turf)

	if(isnull(AR) || !(AR.is_resin_allowed))
		if(!AR || AR.flags_area & AREA_UNWEEDABLE)
			to_chat(xenomorph, SPAN_XENOWARNING("This area is unsuited to host the hive!"))
			return
		to_chat(xenomorph, SPAN_XENOWARNING("It's too early to spread the hive this far."))
		return

	xenomorph.visible_message(SPAN_XENONOTICE("[xenomorph] begins digging out a tunnel entrance."),
	SPAN_XENONOTICE("We begin digging out a tunnel entrance."), null, 5)
	if(!do_after(xenomorph, 10 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(xenomorph, SPAN_WARNING("Our tunnel caves in as we stop digging it."))
		return
	if(!xenomorph.check_plasma(plasma_cost))
		return
	xenomorph.visible_message(SPAN_XENONOTICE("\The [xenomorph] digs out a tunnel entrance."),
	SPAN_XENONOTICE("We dig out an entrance to the tunnel network."), null, 5)

	var/obj/structure/tunnel/tunnelobj = new(turf, xenomorph.hivenumber)
	xenomorph.tunnel_delay = 1
	addtimer(CALLBACK(src, PROC_REF(cooldown_end)), 4 MINUTES)
	var/msg = strip_html(input("Add a description to the tunnel:", "Tunnel Description") as text|null)
	msg = replace_non_alphanumeric_plus(msg)
	var/description
	if(msg)
		description = msg
		msg = "[msg] ([get_area_name(tunnelobj)])"
		log_admin("[key_name(xenomorph)] has named a new tunnel \"[msg]\".")
		msg_admin_niche("[xenomorph]/([key_name(xenomorph)]) has named a new tunnel \"[msg]\".")
		tunnelobj.tunnel_desc = "[msg]"

	if(xenomorph.hive.living_xeno_queen || xenomorph.hive.allow_no_queen_actions)
		for(var/mob/living/carbon/xenomorph/target_for_message as anything in xenomorph.hive.totalXenos)
			var/overwatch_target = XENO_OVERWATCH_TARGET_HREF
			var/overwatch_src = XENO_OVERWATCH_SRC_HREF
			to_chat(target_for_message, SPAN_XENOANNOUNCE("Hive: A new tunnel[description ? " ([description])" : ""] has been created by [xenomorph] (<a href='byond://?src=\ref[target_for_message];[overwatch_target]=\ref[xenomorph];[overwatch_src]=\ref[target_for_message]'>watch</a>) at <b>[get_area_name(tunnelobj)]</b>."))

	xenomorph.use_plasma(plasma_cost)
	to_chat(xenomorph, SPAN_NOTICE("We will be ready to dig a new tunnel in 4 minutes."))
	playsound(xenomorph.loc, 'sound/weapons/pierce.ogg', 25, 1)
	apply_cooldown()

	return ..()


/datum/action/xeno_action/onclick/build_tunnel/proc/cooldown_end()
	var/mob/living/carbon/xenomorph/xenomorph = owner
	to_chat(xenomorph, SPAN_NOTICE("We are ready to dig a tunnel again."))
	xenomorph.tunnel_delay = 0

/mob/living/carbon/xenomorph/burrower/try_fill_trap(obj/effect/alien/resin/trap/target)
	. = ..()
	if(.)
		target.set_state(RESIN_TRAP_ACID3)

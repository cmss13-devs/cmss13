/datum/caste_datum/spitter
	caste_type = XENO_CASTE_SPITTER
	playstyle = "Fight at range with acid spit and use Spray Acid to cover an approach. Charge Spit trades range for a stronger shot and gives you a brief burst of speed and armor."
	base_actions = list(
		/datum/action/xeno_action/onclick/toggle_seethrough,
		/datum/action/xeno_action/onclick/xeno_resting,
		/datum/action/xeno_action/onclick/release_haul,
		/datum/action/xeno_action/watch_xeno,
		/datum/action/xeno_action/activable/tail_stab/spitter,
		/datum/action/xeno_action/activable/corrosive_acid,
		/datum/action/xeno_action/activable/xeno_spit/spitter,
		/datum/action/xeno_action/onclick/charge_spit,
		/datum/action/xeno_action/activable/spray_acid/spitter,
	)
	tier = 2

	melee_damage_lower = XENO_DAMAGE_TIER_1
	melee_damage_upper = XENO_DAMAGE_TIER_3
	melee_vehicle_damage = XENO_DAMAGE_TIER_3
	max_health = XENO_HEALTH_TIER_7
	plasma_gain = XENO_PLASMA_GAIN_TIER_7
	plasma_max = XENO_PLASMA_TIER_6
	xeno_explosion_resistance = XENO_EXPLOSIVE_ARMOR_TIER_2
	armor_deflection = XENO_ARMOR_MOD_MED
	evasion = XENO_EVASION_NONE
	speed = XENO_SPEED_TIER_5

	available_strains = list(/datum/xeno_strain/dissolver)

	caste_desc = "Ptui!"
	spit_types = list(/datum/ammo/xeno/acid, /datum/ammo/xeno/acid/spatter)
	evolves_to = list(XENO_CASTE_PRAETORIAN, XENO_CASTE_BOILER, XENO_CASTE_DESPOILER)
	deevolves_to = list(XENO_CASTE_SENTINEL)
	acid_level = 2

	behavior_delegate_type = /datum/behavior_delegate/spitter_base

	tackle_min = 2
	tackle_max = 6
	tackle_chance = 45
	tacklestrength_min = 4
	tacklestrength_max = 5

	minimum_evolve_time = 9 MINUTES

	organ_type = /obj/item/organ/xeno/spitter

	minimap_icon = "spitter"

/mob/living/carbon/xenomorph/spitter
	caste_type = XENO_CASTE_SPITTER
	name = XENO_CASTE_SPITTER
	desc = "A gross, oozing alien of some kind."
	icon_size = 48
	icon_state = "Spitter Walking"
	pixel_x = -12
	old_x = -12
	xenonid_pixel_x = -9
	tier = 2
	inherent_verbs = list(
		/mob/living/carbon/xenomorph/proc/vent_crawl,
	)

	water_config = /datum/water_overlay_config/xeno/small/squatter

	icon_xeno = 'icons/mob/xenos/castes/tier_2/spitter.dmi'
	icon_xenonid = 'icons/mob/xenonids/castes/tier_2/spitter.dmi'

	acid_overlay = icon('icons/mob/xenos/castes/tier_2/spitter.dmi', "Spitter-Spit")

	weed_food_icon = 'icons/mob/xenos/weeds_48x48.dmi'
	mycelium_food_icon = 'icons/mob/pathogen/pathogen_weeds_48x48.dmi'
	weed_food_states = list("Spitter_1","Spitter_2","Spitter_3")
	weed_food_states_flipped = list("Spitter_1","Spitter_2","Spitter_3")

	skull = /obj/item/skull/spitter
	pelt = /obj/item/pelt/spitter

/obj/item/organ/xeno/spitter
	name = "spitter heart"
	icon_state = "heart_t2"
	item_state = "heart_t2"
	research_value = 2000

	xeno_organ_flags = XENO_ORGAN_STRONG|XENO_ORGAN_ACID

/datum/behavior_delegate/spitter_base
	name = "Spitter Behavior Delegate"

	// Used by append_to_start()
	var/speed_stat = 0
	var/armor_stat = 0
	var/charge_buff = FALSE

/datum/behavior_delegate/spitter_base/append_to_stat()
	ats_spitter()
	. = list()
	. += "Walking Speed: +[charge_buff ? (speed_stat * 100) : 0]%"
	. += "Armor Increase: +[charge_buff ? armor_stat : 0]"

/datum/behavior_delegate/spitter_base/proc/ats_spitter()
	var/datum/action/xeno_action/onclick/charge_spit/ability_action = get_action(bound_xeno, /datum/action/xeno_action/onclick/charge_spit)
	charge_buff = ability_action.buffs_active
	speed_stat = ability_action.speed_buff_amount
	armor_stat = ability_action.armor_buff_amount

/datum/action/xeno_action/onclick/charge_spit/use_ability(atom/target_atom)
	var/mob/living/carbon/xenomorph/zenomorf = owner

	if(!istype(zenomorf))
		return

	if(buffs_active)
		to_chat(zenomorf, SPAN_XENOHIGHDANGER("We cannot stack this!"))
		return

	XENO_ACTION_CHECK_USE_PLASMA(zenomorf)

	to_chat(zenomorf, SPAN_XENOHIGHDANGER("We accumulate acid in our glands. Our next spit will be stronger but shorter-ranged."))
	to_chat(zenomorf, SPAN_XENOWARNING("Additionally, we are slightly faster and more armored for a small amount of time."))
	zenomorf.create_custom_empower(icolor = "#93ec78", ialpha = 200, small_xeno = TRUE)
	zenomorf.balloon_alert(zenomorf, "our next spit will be stronger", text_color = "#93ec78")
	buffs_active = TRUE
	zenomorf.ammo = GLOB.ammo_list[/datum/ammo/xeno/acid/spatter] // shitcode is my city
	zenomorf.speed_modifier -= speed_buff_amount
	zenomorf.armor_modifier += armor_buff_amount
	zenomorf.recalculate_speed()
	zenomorf.recalculate_armor()
	start_duration_display(duration)

	var/datum/action/xeno_action/activable/xeno_spit/spitter/buffed_spit = get_action(zenomorf, /datum/action/xeno_action/activable/xeno_spit/spitter)
	buffed_spit.display_buffed = TRUE
	buffed_spit.better_spit = TRUE

	/// Though the ability's other buffs are supposed to last for its duration, it's only supposed to enhance one spit.
	RegisterSignal(zenomorf, COMSIG_XENO_POST_SPIT, PROC_REF(disable_spatter))

	addtimer(CALLBACK(src, PROC_REF(remove_effects)), duration)

	apply_cooldown()
	return ..()

/datum/action/xeno_action/onclick/charge_spit/proc/disable_spatter()
	SIGNAL_HANDLER
	var/mob/living/carbon/xenomorph/zenomorf = owner
	if(zenomorf.ammo == GLOB.ammo_list[/datum/ammo/xeno/acid/spatter])
		to_chat(zenomorf, SPAN_XENOWARNING("Our acid glands empty out and return back to normal. We will once more fire long-ranged weak spits."))
		zenomorf.balloon_alert(zenomorf, "our spits are back to normal", text_color = "#93ec78")
		zenomorf.ammo = GLOB.ammo_list[/datum/ammo/xeno/acid] // el codigo de mierda es mi ciudad
	UnregisterSignal(zenomorf, COMSIG_XENO_POST_SPIT)
	end_duration_display()

/datum/action/xeno_action/onclick/charge_spit/proc/remove_effects()
	var/mob/living/carbon/xenomorph/zenomorf = owner

	if(!istype(zenomorf))
		return

	var/datum/action/xeno_action/activable/xeno_spit/spitter/buffed_spit = get_action(zenomorf, /datum/action/xeno_action/activable/xeno_spit/spitter)
	buffed_spit.display_buffed = FALSE

	zenomorf.speed_modifier += speed_buff_amount
	zenomorf.armor_modifier -= armor_buff_amount
	zenomorf.recalculate_speed()
	zenomorf.recalculate_armor()
	to_chat(zenomorf, SPAN_XENOHIGHDANGER("We feel our movement speed slow down!"))
	disable_spatter()
	buffs_active = FALSE

/datum/action/xeno_action/activable/xeno_spit/spitter/use_ability(atom/target_atom)
	. = ..()
	display_buffed = FALSE

	if(better_spit) //We draw player attention to help them realize spit + spray combo exist.
		better_spit = FALSE
		var/datum/action/xeno_action/activable/spray_acid/spitter/buffed_spray = get_action(owner, /datum/action/xeno_action/activable/spray_acid/spitter)
		buffed_spray.display_buffed = TRUE

		addtimer(CALLBACK(src, PROC_REF(remove_visual)), 4 SECONDS)

/datum/action/xeno_action/activable/xeno_spit/spitter/proc/remove_visual()
	var/datum/action/xeno_action/activable/spray_acid/spitter/buffed_spray = get_action(owner, /datum/action/xeno_action/activable/spray_acid/spitter)
	buffed_spray.display_buffed = FALSE

/datum/action/xeno_action/activable/tail_stab/spitter/use_ability(atom/target_atom)
	var/target = ..()
	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		carbon_target.reagents.add_reagent("molecularacid", 2)
		carbon_target.reagents.set_source_mob(owner, /datum/reagent/toxin/molecular_acid)




/// Dropship weaponry ammunition
/obj/structure/ship_ammo
	icon = 'icons/obj/structures/props/dropship/dropship_ammo.dmi'
	density = TRUE
	anchored = TRUE
	throwpass = TRUE
	climbable = TRUE
	/// Delay between firing steps
	var/fire_mission_delay = 4
	/// Time to impact in deciseconds
	var/travelling_time = 100
	/// Tracks an active tactical laser mark during direct fire transit.
	var/laser_guided = FALSE
	/// Type of dropship equipment that accepts this type of ammo.
	var/obj/structure/dropship_equipment/equipment_type
	/// Ammunition count remaining
	var/ammo_count
	/// Maximal ammunition count
	var/max_ammo_count
	/// What to call the ammo in the ammo transferring message
	var/ammo_name = "round"
	var/ammo_id
	/// Whether the ammo inside this magazine can be transferred to another magazine.
	var/transferable_ammo = FALSE
	/// How many tiles the ammo can deviate from the laser target
	var/accuracy_range = 3
	/// Sound played mere seconds before impact
	var/warning_sound = 'sound/effects/rocketpod_fire.ogg'
	/// Volume of the sound played before impact
	var/warning_sound_volume = 70
	/// Ammunition expended each time this is fired
	var/ammo_used_per_firing = 1
	/// Maximum deviation allowed when the ammo is not longer guided by a laser
	var/max_inaccuracy = 6
	/// Cost to build in the fabricator, zero means unbuildable
	var/point_cost
	/// Mob that fired this ammunition (the pilot pressing the trigger)
	var/mob/source_mob
	var/combat_equipment = TRUE
	/// Whether this payload has a codex.
	var/has_ammo_stats = TRUE
	var/faction_exclusive //if this ammo is obtainable only by certain faction
	/// Category shown by the dropship part fabricator.
	var/fabricator_category = "Uncategorized"
	/// Broad ammo family shown on compatible equipment's fabricator tooltip.
	var/fabricator_ammo_family
	/// Brief description of the ammo for the dropship fabricator
	var/fabricator_summary
	/// Whether this ammo can break through cave roofs.
	var/cavebreaker = FALSE
	/// Whether this ammo can pierce metal roofs during direct fire.
	var/metalbreaker = FALSE
	/// Delay between simulated projectiles.
	var/shot_delay = 1 DECISECONDS
	/// Explosion damage (double it to get the real dmg since it does equal brute/burn)
	var/explosion_damage = 0
	/// Brute damage dealt by a direct projectile impact.
	var/directhit_damage = 0
	/// Explosion damage fall off per tile
	var/explosion_falloff = 0
	/// Explosion damage fall off multiplier
	var/explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	/// Fire area of effect
	var/incendiary_range = 0
	/// Fire damage over time
	var/incendiary_intensity = 0
	/// How many stacks the fire has
	var/incendiary_duration = 0
	/// Color of the fire
	var/incendiary_color = "#EE6515"
	/// Area of effect (currently only for gau/laser)
	var/spread_range = 0
	/// How many tiles in the spread_range gets picked and fired on
	var/spread_count = 0
	/// Visual projectile effect created when this ammo impacts
	var/impact_visual_type

/obj/structure/ship_ammo/update_icon()
	. = ..()

	var/ammo_stage = ammo_count / ammo_used_per_firing
	icon_state = "[initial(icon_state)]_[ammo_stage]"

	if (ammo_count == max_ammo_count)
		icon_state = initial(icon_state)

/obj/structure/ship_ammo/attack_alien(mob/living/carbon/xenomorph/current_xenomorph)
	if(unslashable)
		return XENO_NO_DELAY_ACTION
	current_xenomorph.animation_attack_on(src)
	playsound(src, 'sound/effects/metalhit.ogg', 25, 1)
	current_xenomorph.visible_message(SPAN_DANGER("[current_xenomorph] slashes at [src]!"),
	SPAN_DANGER("You slash at [src]!"), null, 5, CHAT_TYPE_XENO_COMBAT)
	update_health(rand(current_xenomorph.melee_damage_lower, current_xenomorph.melee_damage_upper))
	return XENO_ATTACK_ACTION

/obj/structure/ship_ammo/handle_tail_stab(mob/living/carbon/xenomorph/xeno, blunt_stab)
	if(unslashable || health <= 0)
		return TAILSTAB_COOLDOWN_NONE
	playsound(src, 'sound/effects/metalhit.ogg', 25, 1)
	update_health(xeno.melee_damage_upper)
	if(health <= 0)
		xeno.visible_message(SPAN_DANGER("[xeno] smashes [src] with its tail!"),
		SPAN_DANGER("We smash [src] with our tail!"), null, 5, CHAT_TYPE_XENO_COMBAT)
	else
		xeno.visible_message(SPAN_DANGER("[xeno] strikes [src] with its tail!"),
		SPAN_DANGER("We strike [src] with our tail!"), null, 5, CHAT_TYPE_XENO_COMBAT)
	xeno.tail_stab_animation(src, blunt_stab)
	return TAILSTAB_COOLDOWN_NORMAL

/obj/structure/ship_ammo/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/powerloader_clamp))
		var/obj/item/powerloader_clamp/PC = I
		if(!PC.linked_powerloader)
			qdel(PC)
			return FALSE
		if(PC.loaded)
			if(istype(PC.loaded, /obj/structure/ship_ammo))
				var/obj/structure/ship_ammo/SA = PC.loaded
				SA.transfer_ammo(src, user)
				return FALSE
		else
			if(ammo_count < 1)
				to_chat(user, SPAN_WARNING("\The [src] has run out of ammo, so you discard it!"))
				qdel(src)
				return FALSE

			if(ammo_name == "rocket")
				PC.grab_object(user, src, "ds_rocket", 'sound/machines/hydraulics_1.ogg')
			else
				PC.grab_object(user, src, "ds_ammo", 'sound/machines/hydraulics_1.ogg')
			update_icon()
			return FALSE
	else
		. = ..()


/obj/structure/ship_ammo/get_examine_text(mob/user)
	. = ..()
	if(equipment_type)
		. += SPAN_NOTICE("Can be loaded into the <b>[initial(equipment_type.name)]</b>.")
	. += SPAN_NOTICE("Can be moved with a <b>powerloader</b>.")
	if(laser_guided)
		. += SPAN_NOTICE("<b>IR laser guided</b>.")
	if(metalbreaker)
		. += SPAN_NOTICE("Can pierce through <b>metal ceilings</b> from suborbital direct fire.")
	if(has_ammo_stats)
		. += get_combat_stats_link("\[See combat statistics]")

/// Returns a clickable Combat Statistics label for payloads that have a stats page.
/obj/structure/ship_ammo/proc/get_combat_stats_link(label)
	if(!has_ammo_stats)
		return label
	return "<a href='byond://?src=[REF(src)];list_stats=1'>[label]</a>"

/obj/structure/ship_ammo/Topic(href, href_list)
	. = ..()
	if(.)
		return
	if(!ishuman(usr) && !isobserver(usr))
		return
	if(href_list["list_stats"])
		tgui_interact(usr)

/obj/structure/ship_ammo/tgui_interact(mob/user, datum/tgui/ui)
	if(!has_ammo_stats)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DropshipAmmoStats", name)
		ui.open()

/obj/structure/ship_ammo/ui_state(mob/user)
	return GLOB.always_state

/obj/structure/ship_ammo/ui_assets(mob/user)
	. = ..() || list()
	. += get_asset_datum(/datum/asset/spritesheet/dropship_ammo_lineart)

/obj/structure/ship_ammo/ui_data(mob/user)
	var/datum/asset/spritesheet/dropship_ammo_lineart/lineart = get_asset_datum(/datum/asset/spritesheet/dropship_ammo_lineart)
	var/art_state = "ammo-[initial(icon_state)]"
	return list(
		"name" = name,
		"desc" = desc,
		"icon" = lineart.sprites[art_state] ? art_state : null,
		"explosion_damage" = min(explosion_damage, EXPLOSION_MAX_POWER),
		"explosion_falloff" = max(explosion_falloff, explosion_damage / 100),
		"exponential" = explosion_falloff_shape == EXPLOSION_FALLOFF_SHAPE_EXPONENTIAL,
		"travel_time" = travelling_time / 10,
		"fire_mission_delay" = fire_mission_delay,
		"accuracy" = accuracy_range,
		"max_inaccuracy" = max_inaccuracy,
		"sentry" = istype(src, /obj/structure/ship_ammo/sentry),
		"incendiary_range" = incendiary_range,
		"incendiary_damage" = incendiary_intensity,
		"incendiary_ignite" = incendiary_intensity * FIRE_DAMAGE_PER_LEVEL,
		"incendiary_duration" = incendiary_duration,
		"incendiary_contact_damage" = floor(incendiary_intensity * 0.5),
		"spread_range" = spread_range,
		"spread_count" = spread_count,
		"impact_damage" = 0,
		"impact_kind" = "",
		"impact_blast" = 0,
		"penetration" = 0,
		"random_fire" = istype(src, /obj/structure/ship_ammo/laser_battery),
		"additional_effects" = istype(src, /obj/structure/ship_ammo/rocket/thermobaric) ? "Implosion pulls creatures within 5 tiles toward the impact point." : "",
	)

//what to show to the user that examines the weapon we're loaded on.
/obj/structure/ship_ammo/proc/show_loaded_desc()
	if(!ammo_count)
		return "It's loaded with an empty [get_combat_stats_link(name)]."
	var/loaded_ammo = get_combat_stats_link("\a [src]")
	if(max_ammo_count > 1)
		return "It's loaded with [loaded_ammo] containing <b>[ammo_count]</b> [ammo_name][ammo_count == 1 ? "" : "s"]."
	return "It's loaded with [loaded_ammo]."

/obj/structure/ship_ammo/proc/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from, mob/firing_mob)
	return

/obj/structure/ship_ammo/proc/create_impact_visual(turf/impact)
	if(!impact_visual_type)
		return
	var/obj/effect/overlay/temp/impact_visual = new impact_visual_type(impact, src)
	return impact_visual

/obj/structure/ship_ammo/proc/can_penetrate_ceiling(ceiling)
	if(ceiling == CEILING_NONE || ceiling == CEILING_GLASS || cavebreaker)
		return TRUE
	return metalbreaker && !CEILING_IS_PROTECTED(ceiling, CEILING_PROTECTION_TIER_2)

/obj/structure/ship_ammo/proc/can_fire_at(turf/impact, mob/user)
	return TRUE

/obj/structure/ship_ammo/proc/transfer_ammo(obj/structure/ship_ammo/target, mob/user)
	if(type != target.type)
		to_chat(user, SPAN_NOTICE("\The [src] and \the [target] use incompatible types of ammunition!"))
		return
	if(!transferable_ammo)
		to_chat(user, SPAN_NOTICE("\The [src] doesn't support [ammo_name] transfer!"))
		return
	var/obj/item/powerloader_clamp/PC
	if(istype(loc, /obj/item/powerloader_clamp))
		PC = loc
	if(ammo_count < 1)
		if(PC)
			PC.loaded = null
			PC.update_icon()
		to_chat(user, SPAN_WARNING("\The [src] has run out of ammo, so you discard it!"))
		forceMove(get_turf(loc))
		qdel(src)
	if(target.ammo_count >= target.max_ammo_count)
		to_chat(user, SPAN_WARNING("\The [target] is fully loaded!"))
		return

	var/transf_amt = min(target.max_ammo_count - target.ammo_count, ammo_count)
	target.ammo_count += transf_amt
	ammo_count -= transf_amt
	playsound(loc, 'sound/machines/hydraulics_1.ogg', 40, 1)
	to_chat(user, SPAN_NOTICE("You transfer [transf_amt] [ammo_name] to \the [target]."))
	src?.update_icon()
	target.update_icon()
	if(ammo_count < 1)
		if(PC)
			PC.loaded = null
			PC.update_icon()
		to_chat(user, SPAN_WARNING("\The [src] has run out of ammo, so you discard it!"))
		forceMove(get_turf(loc))
		qdel(src)
	else
		if(PC)
			if(ammo_name == "rocket")
				PC.update_icon("ds_rocket")
			else
				PC.update_icon("ds_ammo")


//30mm gun

/obj/structure/ship_ammo/heavygun
	fabricator_ammo_family = "30mm cannon rounds"
	fabricator_category = "GAU Cannon"
	name = "\improper PGU-100 Multi-Purpose 30mm ammo crate"
	fabricator_summary = "General-purpose cannon rounds for lightly armored targets."
	icon_state = "30mm_crate"
	impact_visual_type = /obj/effect/overlay/temp/cas_cannon_impact
	desc = "A crate full of PGU-100 30mm Multi-Purpose ammo designed to penetrate light (non-reinforced) structures, as well as shred infantry, IAVs, LAVs, IMVs, and MRAPs. Works in large areas for use on Class 4 and superior alien insectoid infestations, as well as fitting within the armaments allowed for use against a tier 4 insurgency as well as higher tiers. However, it lacks armor penetrating capabilities, for which Anti-Tank 30mm ammo is needed."
	equipment_type = /obj/structure/dropship_equipment/weapon/heavygun
	ammo_count = 400
	max_ammo_count = 400
	transferable_ammo = TRUE
	ammo_used_per_firing = 40
	point_cost = 275
	fire_mission_delay = 2
	var/bullet_spread_range = 3 //how far from the real impact turf can bullets land
	var/shrapnel_type = /datum/ammo/bullet/shrapnel/gau //For siming 30mm bullet impacts.
	directhit_damage = 105
	var/penetration = 10 //AP value pretty much

/obj/structure/ship_ammo/heavygun/ui_data(mob/user)
	. = ..()
	.["impact_damage"] = directhit_damage
	.["impact_kind"] = "brute per impact"
	.["impact_blast"] = EXPLOSION_THRESHOLD_VLOW
	.["penetration"] = penetration
	.["spread_range"] = bullet_spread_range
	.["spread_count"] = ammo_used_per_firing
	.["additional_effects"] = "Briefly knocks down targets on impact."

/obj/structure/ship_ammo/heavygun/get_examine_text(mob/user)
	. = ..()
	. += "It has [ammo_count] round\s."

/obj/structure/ship_ammo/heavygun/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from, mob/firing_mob)
	set waitfor = 0
	var/list/turf_list = RANGE_TURFS(bullet_spread_range, impact)

	for(var/i = 1 to ammo_used_per_firing)
		addtimer(CALLBACK(src, PROC_REF(fire_heavygun_shot), turf_list, fired_from, i, firing_mob), shot_delay * (i - 1))
	addtimer(CALLBACK(src, PROC_REF(play_heavygun_sound), impact), 1.1 SECONDS)

/obj/structure/ship_ammo/heavygun/proc/fire_heavygun_shot(list/turf/turf_list, obj/structure/dropship_equipment/weapon/fired_from, i, mob/firing_mob)
	var/turf/impact_tile = pick(turf_list)
	var/datum/cause_data/cause_data = create_cause_data(fired_from.name, firing_mob)

	create_impact_visual(impact_tile)

	impact_tile.ex_act(EXPLOSION_THRESHOLD_VLOW, pick(GLOB.alldirs), cause_data)
	create_shrapnel(impact_tile, 1, 0, 0, shrapnel_type, cause_data, FALSE, 100)
	for(var/atom/movable/explosion_effect in impact_tile)
		if(iscarbon(explosion_effect))
			var/mob/living/carbon/bullet_effect = explosion_effect
			explosion_effect.ex_act(EXPLOSION_THRESHOLD_VLOW, null, cause_data)
			bullet_effect.apply_armoured_damage(directhit_damage, ARMOR_BULLET, BRUTE, null, penetration)
		else
			explosion_effect.ex_act(EXPLOSION_THRESHOLD_VLOW)
	new /obj/effect/particle_effect/expl_particles(impact_tile)
	if((i - 1) % 3 == 0)
		playsound(impact_tile, 'sound/effects/gauimpact.ogg', 40, TRUE, 20)
	if((i - 1) % 6 == 0)
		impact_tile.ceiling_debris_check(1)

/obj/structure/ship_ammo/heavygun/proc/play_heavygun_sound(turf/impact)
	playsound(impact, 'sound/effects/gau.ogg', 100, TRUE, 60)


/obj/structure/ship_ammo/heavygun/antitank
	name = "\improper PGU-105 30mm Anti-tank ammo crate"
	fabricator_summary = "Armor piercing cannon rounds with a wider range and faster volley. Can penetrate metal ceilings with direct fire."
	icon_state = "30mm_crate_hv"
	desc = "A crate full of PGU-105 Specialized 30mm APFSDS Titanium-Tungsten alloy penetrators, made for countering peer and near peer APCs, IFVs, and MBTs in CAS support. It is designed to penetrate up to the equivalent 1350mm of RHA when launched from a GAU-21. It is much less effective against soft targets however, in which case 30mm ball ammunition is recommended. WARNING: discarding petals from the ammunition can be harmful if the dropship does not pull out at the needed speeds. Please consult page 3574 of the manual, available for order at any Armat store. It can pierce through metal ceilings."
	travelling_time = 60
	ammo_count = 500
	max_ammo_count = 500
	ammo_used_per_firing = 50
	bullet_spread_range = 4
	point_cost = 325
	fire_mission_delay = 2
	shrapnel_type = /datum/ammo/bullet/shrapnel/gau/at
	directhit_damage = 80 //how much damage is to be inflicted to a mob, this is here so that we can hit resting mobs.
	penetration = 40 //AP value pretty much
	shot_delay = 0.75 DECISECONDS
	metalbreaker = TRUE

/obj/structure/ship_ammo/heavygun/m90_minigun
	fabricator_ammo_family = "M90 minigun rounds"
	name = "\improper PGU-27A1 Multi-Purpose 35mm ammo crate"
	fabricator_summary = "General purpose ammunition for the twin M90 miniguns. Can be installed by hand."
	icon_state = "35mm_crate_bg"
	density = FALSE
	anchored = FALSE
	desc = "A crate full of PGU-27A1 35mm Multi-Purpose ammo designed to penetrate light (non-reinforced) structures, as well as shred infantry, IAVs, LAVs, IMVs, and MRAPs. Works in large areas for use on Class 4 and superior alien insectoid infestations, as well as fitting within the armaments allowed for use against a tier 4 insurgency as well as higher tiers."
	equipment_type = /obj/structure/dropship_equipment/weapon/heavygun/m90_minigun
	travelling_time = 20
	accuracy_range = 1
	bullet_spread_range = 2
	directhit_damage = 100
	penetration = 30
	shot_delay = 0.75 DECISECONDS
	metalbreaker = TRUE

/obj/structure/ship_ammo/heavygun/m90_minigun/update_icon()
	icon_state = initial(icon_state)

/obj/structure/ship_ammo/heavygun/m90_minigun/attack_hand(mob/user)
	if(!ishuman(user) || !isturf(loc) || anchored || check_pickup_blocked(user))
		return ..()
	if(user.buckled || user.is_mob_restrained() || user.is_mob_incapacitated(TRUE))
		return

	var/obj/item/m35_ammo_crate/crate = new(get_turf(src))
	crate.desc = desc
	if(!user.put_in_hands(crate, drop_on_fail = FALSE))
		qdel(crate)
		to_chat(user, SPAN_WARNING("You need a free hand to pick up [src]."))
		return
	crate.stored_ammo = src
	forceMove(crate)
	return TRUE

// Hand held item version
/obj/item/m35_ammo_crate
	name = "\improper PGU-27A1 Multi-Purpose 35mm ammo crate"
	desc = "A crate of 35mm ammunition for the M90 twin rotary cannons."
	icon = 'icons/obj/structures/props/dropship/dropship_ammo.dmi'
	icon_state = "35mm_crate_bg"
	item_state = "heavygun_bg"
	item_icons = list(
		WEAR_L_HAND = 'icons/mob/humans/onmob/inhands/items/dropship_ammo_lefthand.dmi',
		WEAR_R_HAND = 'icons/mob/humans/onmob/inhands/items/dropship_ammo_righthand.dmi',
	)
	w_class = SIZE_HUGE
	/// The original crate, with its current round count.
	var/obj/structure/ship_ammo/heavygun/m90_minigun/stored_ammo

/obj/item/m35_ammo_crate/get_examine_text(mob/user)
	. = ..()
	if(!stored_ammo)
		return .
	if(stored_ammo.equipment_type)
		. += SPAN_NOTICE("Can be loaded into the <b>[initial(stored_ammo.equipment_type.name)]</b>.")
	. += "It has [stored_ammo.ammo_count] round\s."
	if(stored_ammo.has_ammo_stats)
		. += "<a href='byond://?src=\ref[stored_ammo];list_stats=1'>\[See combat statistics]</a>"

/obj/item/m35_ammo_crate/Destroy()
	QDEL_NULL(stored_ammo)
	return ..()

/obj/item/m35_ammo_crate/dropped(mob/user)
	. = ..()
	if(!QDELETED(src) && stored_ammo && isturf(loc))
		var/obj/structure/ship_ammo/heavygun/m90_minigun/ammo = stored_ammo
		stored_ammo = null
		ammo.forceMove(loc)
		qdel(src)

//laser battery

/obj/structure/ship_ammo/laser_battery
	fabricator_ammo_family = "Laser batteries"
	fabricator_category = "Laser Cannon"
	spread_range = 3
	spread_count = 16
	incendiary_range = 1
	incendiary_duration = 5
	incendiary_intensity = 75
	incendiary_color = "#EE6515"
	name = "\improper BTU-17/LW Hi-Cap Laser Battery"
	fabricator_summary = "Powers laser strikes that set the target area on fire."
	icon_state = "laser_battery"
	desc = "A high-capacity laser battery used to power laser beam weapons."
	travelling_time = 10
	ammo_count = 100
	max_ammo_count = 100
	equipment_type = /obj/structure/dropship_equipment/weapon/laser_beam_gun
	ammo_name = "charge"
	transferable_ammo = TRUE
	accuracy_range = 1
	ammo_used_per_firing = 10
	max_inaccuracy = 1
	warning_sound = 'sound/effects/nightvision.ogg'
	point_cost = 200
	fire_mission_delay = 4 //very good but long cooldown


/obj/structure/ship_ammo/laser_battery/get_examine_text(mob/user)
	. = ..()
	. += "It's at [floor(100*ammo_count/max_ammo_count)]% charge."


/obj/structure/ship_ammo/laser_battery/show_loaded_desc()
	if(ammo_count)
		var/loaded_ammo = get_combat_stats_link("\a [src]")
		return "It's loaded with [loaded_ammo] at <b>[floor(100 * ammo_count / max_ammo_count)]%</b> charge."
	return ..()


/obj/structure/ship_ammo/laser_battery/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	set waitfor = 0
	new /obj/effect/overlay/temp/cas_laser_impact(impact)
	var/list/turf_list = RANGE_TURFS(spread_range, impact) //This is its area of effect
	playsound(impact, 'sound/effects/pred_vision.ogg', 20, 1)
	for(var/i=1 to spread_count) //This is how many tiles within that area of effect will be randomly ignited
		var/turf/U = pick(turf_list)
		turf_list -= U
		fire_spread_recur(U, create_cause_data(fired_from.name, source_mob), incendiary_range, null, incendiary_duration, incendiary_intensity, incendiary_color)//Very, very intense, but goes out very quick

	if(!ammo_count && !QDELETED(src))
		qdel(src) //deleted after last laser beam is fired and impact the ground.


//Rockets

/obj/structure/ship_ammo/rocket
	fabricator_ammo_family = "Rockets"
	fabricator_category = "Rocket Pod"
	name = "abstract rocket"
	icon_state = "single"
	icon = 'icons/obj/structures/props/dropship/dropship_ammo64.dmi'
	impact_visual_type = /obj/effect/overlay/temp/cas_rocket_impact
	equipment_type = /obj/structure/dropship_equipment/weapon/rocket_pod
	ammo_count = 1
	max_ammo_count = 1
	ammo_name = "rocket"
	ammo_id = ""
	bound_width = 64
	bound_height = 32
	travelling_time = 60 //faster than 30mm rounds
	max_inaccuracy = 5
	point_cost = 0
	fire_mission_delay = 4
	laser_guided = TRUE

/obj/structure/ship_ammo/rocket/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	qdel(src)

//this one is air-to-air only
/obj/structure/ship_ammo/rocket/widowmaker
	explosion_damage = 300
	explosion_falloff = 40
	explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	name = "\improper AIM-224B 'Widowmaker'"
	fabricator_summary = "Fast high-explosive payload for general purpose strikes."
	desc = "The AIM-224B missile is a retrofit of the latest in air-to-air missile technology. Earning the nickname of 'Widowmaker' from various dropship pilots after improvements to its guidance warhead prevents it from being jammed leading to its high kill rate. Not well suited for ground bombardment but its high velocity makes it reach its target quickly. This one has been modified to be a free-fall bomb as a result of dropship ammo shortages."
	icon_state = "single"
	travelling_time = 30 //not powerful, but reaches target fast
	ammo_id = ""
	point_cost = 300

/obj/structure/ship_ammo/rocket/widowmaker/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(3)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, explosion_damage, explosion_falloff, explosion_falloff_shape, null, create_cause_data(initial(name), source_mob)), 0.5 SECONDS) //Your standard HE splash damage rocket. Good damage, good range, good speed, it's an all rounder
	QDEL_IN(src, 0.5 SECONDS)

/obj/structure/ship_ammo/rocket/banshee
	incendiary_range = 4
	incendiary_duration = 15
	incendiary_intensity = 50
	incendiary_color = "#00b8ff"
	explosion_damage = 175
	explosion_falloff = 20
	explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	name = "\improper AGM-227 'Banshee'"
	fabricator_summary = "An incendiary payload with a wide blast radius that can clear out large areas."
	desc = "The AGM-227 missile is a mainstay of the overhauled dropship fleet against any mobile or armored ground targets. It's earned the nickname of 'Banshee' from the sudden wail that it emits right before hitting a target. Useful to clear out large areas."
	icon_state = "banshee"
	ammo_id = "b"
	point_cost = 300

/obj/structure/ship_ammo/rocket/banshee/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(3)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, explosion_damage, explosion_falloff, explosion_falloff_shape, null, create_cause_data(initial(name), source_mob)), 0.5 SECONDS) //Small explosive power with a small fall off for a big explosion range
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(fire_spread), impact, create_cause_data(initial(name), source_mob), incendiary_range, incendiary_duration, incendiary_intensity, incendiary_color), 0.5 SECONDS) //Very intense but the fire doesn't last very long
	QDEL_IN(src, 0.5 SECONDS)

/obj/structure/ship_ammo/rocket/keeper
	explosion_damage = 450
	explosion_falloff = 100
	explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_EXPONENTIAL
	name = "\improper GBU-67 'Keeper II'"
	fabricator_summary = "An extremely fast and accurate anti-tank payload with a devastating explosion that has a tight blast radius. Can penetrate metal ceilings with direct fire."
	desc = "The GBU-67 'Keeper II' is the latest in a generation of laser guided weaponry that spans all the way back to the 20th century. Earning its nickname from a shortening of 'Peacekeeper' which comes from the program that developed its guidance system and the various uses of it during peacekeeping conflicts. Its payload is designed to devastate armored targets. It can pierce through metal ceilings."
	icon_state = "paveway"
	travelling_time = 20 //A fast payload due to its very tight blast zone
	ammo_id = "k"
	point_cost = 300
	accuracy_range = 2
	max_inaccuracy = 3
	metalbreaker = TRUE

/obj/structure/ship_ammo/rocket/keeper/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(3)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, explosion_damage, explosion_falloff, explosion_falloff_shape, null, create_cause_data(initial(name), source_mob)), 0.5 SECONDS) //Insane fall off combined with insane damage makes the Keeper useful for single targets, but very bad against multiple.
	QDEL_IN(src, 0.5 SECONDS)

/obj/structure/ship_ammo/rocket/harpoon
	explosion_damage = 150
	explosion_falloff = 16
	explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	name = "\improper AGM-184 'Harpoon II'"
	fabricator_summary = "A cheap payload with a low power, high radius explosion. Useful for clearing out structures."
	desc = "The AGM-184 Harpoon II is an Anti-Ship Missile, designed and used to effectively take down enemy ships with a huge blast wave with low explosive power. This one is modified to use ground signals and can be seen as a cheaper alternative to conventional ordnance."
	icon_state = "harpoon"
	ammo_id = "s"
	travelling_time = 50
	point_cost = 200
	fire_mission_delay = 4

/obj/structure/ship_ammo/rocket/harpoon/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(3)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, explosion_damage, explosion_falloff, explosion_falloff_shape, null, create_cause_data(initial(name), source_mob)), 0.5 SECONDS)
	QDEL_IN(src, 0.5 SECONDS)

/obj/structure/ship_ammo/rocket/napalm
	incendiary_range = 6
	incendiary_duration = 60
	incendiary_intensity = 30
	incendiary_color = "#EE6515"
	explosion_damage = 200
	explosion_falloff = 25
	explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	name = "\improper AGM-99 'Napalm'"
	fabricator_summary = "An enormous payload with a wide, long lasting incendiary blast zone. Useful for setting large swathes of areas on fire. Can not be used in a Firemission."
	desc = "The AGM-99 'Napalm' is an incendiary missile used to turn specific targeted areas into giant balls of fire for a long time."
	icon_state = "napalm"
	ammo_id = "n"
	point_cost = 500
	fire_mission_delay = 0 //0 means unusable

/obj/structure/ship_ammo/rocket/napalm/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(3)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, explosion_damage, explosion_falloff, explosion_falloff_shape, null, create_cause_data(initial(name), source_mob)), 0.5 SECONDS)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(fire_spread), impact, create_cause_data(initial(name), source_mob), incendiary_range, incendiary_duration, incendiary_intensity, incendiary_color), 0.5 SECONDS) //Color changed into napalm's color to better convey how intense the fire actually is.
	QDEL_IN(src, 0.5 SECONDS)

/obj/structure/ship_ammo/rocket/thermobaric
	/// Blast power of the first and second stages of the detonation.
	var/initial_blast_power = 50
	var/secondary_blast_power = 75
	incendiary_range = 4
	incendiary_duration = 25
	incendiary_intensity = 50
	incendiary_color = "#c96500"
	name = "\improper BLU-200 'Dragon's Breath'"
	fabricator_summary = "A thermobaric payload that pulls in nearby targets with the initial blast, before igniting the area with the subsequent explosion. Useful when combined with other payloads."
	desc = "The BLU-200 'Dragon's Breath' is a thermobaric fuel-air bomb. The aerosolized fuel mixture creates a vacuum when ignited causing serious damage to those in its way."
	icon_state = "dragon"
	ammo_id = "d"
	travelling_time = 50
	point_cost = 300

/obj/structure/ship_ammo/rocket/thermobaric/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(3)
	var/datum/cause_data/cause_data = create_cause_data(initial(name), source_mob)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, initial_blast_power, 50, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, cause_data), 0.5 SECONDS)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, secondary_blast_power, 25, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, cause_data), 0.9 SECONDS)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(fire_spread), impact, cause_data, incendiary_range, incendiary_duration, incendiary_intensity, incendiary_color), 0.9 SECONDS)
	for(var/mob/living/carbon/victim in orange(5, impact))
		victim.throw_atom(impact, 2, 15, src, TRUE) // Implosion throws affected towards center of vacuum
	QDEL_IN(src, 0.9 SECONDS)


//minirockets

/obj/structure/ship_ammo/minirocket
	fabricator_ammo_family = "Minirockets"
	fabricator_category = "Minirocket Pod"
	explosion_damage = 200
	explosion_falloff = 44
	explosion_falloff_shape = EXPLOSION_FALLOFF_SHAPE_LINEAR
	impact_visual_type = /obj/effect/overlay/temp/cas_minirocket_impact
	name = "\improper AGR-59 'Mini-Mike'"
	fabricator_summary = "General purpose explosive minirockets for repeated strikes."
	desc = "The AGR-59 'Mini-Mike' minirocket is a cheap and efficient means of putting hate down range. Though rockets lack a guidance package, it makes up for it in ammunition count."
	icon_state = "minirocket"
	equipment_type = /obj/structure/dropship_equipment/weapon/minirocket_pod
	ammo_count = 6
	max_ammo_count = 6
	ammo_name = "minirocket"
	travelling_time = 80 //faster than 30mm cannon, slower than real rockets
	transferable_ammo = TRUE
	point_cost = 300
	fire_mission_delay = 3 //high cooldown

/obj/structure/ship_ammo/minirocket/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	impact.ceiling_debris_check(2)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(cell_explosion), impact, explosion_damage, explosion_falloff, explosion_falloff_shape, null, create_cause_data(initial(name), source_mob)), 0.5 SECONDS)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(explosion_particles), impact, 4), 0.5 SECONDS)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(smoke_spread), impact, 1, /obj/effect/particle_effect/smoke, null, 1), 1 SECONDS)
	if(!ammo_count && loc)
		qdel(src) //deleted after last minirocket is fired and impact the ground.

/obj/structure/ship_ammo/minirocket/get_examine_text(mob/user)
	. = ..()
	. += "It has [ammo_count] minirocket\s."


/obj/structure/ship_ammo/minirocket/incendiary
	incendiary_range = 3
	incendiary_duration = 25
	incendiary_intensity = 20
	incendiary_color = "#EE6515"
	name = "\improper AGR-59-I 'Mini-Mike'"
	fabricator_summary = "Explosive minirockets that also leave lingering fire."
	desc = "The AGR-59-I 'Mini-Mike' incendiary minirocket is a cheap and efficient means of putting hate down range AND setting them on fire! Though rockets lack a guidance package, it makes up for it in ammunition count."
	icon_state = "minirocket_inc"
	point_cost = 500
	fire_mission_delay = 3 //high cooldown

/obj/structure/ship_ammo/minirocket/incendiary/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	..()
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(fire_spread), impact, create_cause_data(initial(name), source_mob), incendiary_range, incendiary_duration, incendiary_intensity, incendiary_color), 0.5 SECONDS)

/obj/structure/ship_ammo/sentry
	fabricator_ammo_family = "Air deployable sentries"
	fabricator_category = "Launch Bay"
	has_ammo_stats = FALSE
	name = "\improper A/C-49-P Air Deployable Sentry"
	fabricator_summary = "Deploys an automated turret via drop pod."
	desc = "An omni-directional sentry, capable of defending an area from lightly armored hostile incursion."
	icon_state = "launchable_sentry"
	equipment_type = /obj/structure/dropship_equipment/weapon/launch_bay
	ammo_count = 1
	max_ammo_count = 1
	ammo_name = "area denial sentry"
	travelling_time = 0 // handled by droppod
	point_cost = 1 //handled in vehicle_part_fabricator.dm under omnisentry_price
	accuracy_range = 0 // pinpoint
	max_inaccuracy = 0
	fire_mission_delay = 0 //0 means unusable
	/// Special structures it needs to break with drop pod
	var/list/breakable_structures = list(/obj/structure/barricade, /obj/structure/surface/table)

/obj/structure/ship_ammo/sentry/detonate_on(turf/impact, obj/structure/dropship_equipment/weapon/fired_from)
	var/obj/structure/droppod/equipment/sentry/droppod = new(impact, /obj/structure/machinery/defenses/sentry/launchable, source_mob)
	droppod.special_structures_to_damage = breakable_structures
	droppod.special_structure_damage = 500
	droppod.drop_time = 5 SECONDS
	droppod.launch(impact)
	qdel(src)

/obj/structure/ship_ammo/sentry/can_fire_at(turf/impact, mob/user)
	for(var/obj/structure/machinery/defenses/def in range(4, impact))
		to_chat(user, SPAN_WARNING("The selected drop site is too close to another deployed defense!"))
		return FALSE
	if(istype(impact, /turf/closed))
		to_chat(user, SPAN_WARNING("The selected drop site is a sheer wall!"))
		return FALSE
	return TRUE

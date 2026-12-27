#define RESIN_FIRE_STACKS_PER_HIT 10
#define RESIN_FIRE_SPREAD_MULTIPLIER 0.5
#define RESIN_FIRE_STACK_LIMIT 20
#define RESIN_FIRE_EMBER_THRESHOLD 5
#define RESIN_FIRE_LOW_THRESHOLD 2
#define RESIN_FIRE_SECONDS_PER_STACK 4
#define RESIN_FIRE_DAMAGE_PER_SECOND 10

/// Using vis_contents keeps the flames visible when wall damage rebuilds its overlays.
/atom/movable/vis_obj/resin_fire
	icon = 'icons/effects/fire.dmi'
	layer = WALL_OBJ_LAYER
	vis_flags = VIS_INHERIT_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/// A fuel's floor fire lifetime is independent of how many stacks remain on resin.
/datum/resin_fire_fuel
	var/datum/reagent/fuel
	var/datum/cause_data/cause
	var/variant
	var/level
	var/per_pat

/datum/resin_fire_fuel/New(obj/flamer_fire/fire, strength)
	..()
	fuel = fire.tied_reagent
	cause = fire.weapon_cause_data
	variant = fire.fire_variant
	level = fire.firelevel * strength
	per_pat = fuel.fire_type == FIRE_VARIANT_TYPE_B ? fire.firelevel_per_pat * strength : fire.firelevel_per_pat

/datum/resin_fire_fuel/proc/pat(stacks)
	var/previous_level = level
	level = max(0, level - per_pat)
	if(!level)
		return 0
	return stacks * level / previous_level

/datum/component/resin_fire
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	/// Tiles around a direct hit that catch fire. Set to 0 to disable spread.
	var/spread_radius = 1
	var/fire_stacks = 0
	/// BGel stacks burn first and deal double damage.
	var/gel_stacks = 0
	var/datum/resin_fire_fuel/gel
	var/datum/resin_fire_fuel/ordinary
	var/ordinary_sprite
	var/atom/movable/vis_obj/resin_fire/flames

/datum/component/resin_fire/Initialize(obj/flamer_fire/fire, ignition_source = RESIN_FIRE_DIRECT)
	if(!istype(parent, /turf/closed/wall/resin) && !istype(parent, /obj/structure/mineral_door/resin))
		return COMPONENT_INCOMPATIBLE

	flames = new()
	if(isturf(parent))
		var/turf/wall = parent
		wall.vis_contents += flames
	else
		var/obj/door = parent
		door.vis_contents += flames
	add_fuel(fire, ignition_source)
	START_PROCESSING(SSfastobj, src)

/datum/component/resin_fire/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_ATOM_ACID_SPRAY, PROC_REF(extinguish_gel))
	if(isturf(parent))
		RegisterSignal(parent, COMSIG_PRE_TURF_CHANGE, PROC_REF(on_wall_change))
	else
		RegisterSignal(parent, COMSIG_PARENT_QDELETING, PROC_REF(on_door_destroyed))

/datum/component/resin_fire/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, list(COMSIG_ATOM_ACID_SPRAY, COMSIG_PRE_TURF_CHANGE, COMSIG_PARENT_QDELETING))

/datum/component/resin_fire/InheritComponent(datum/component/component, i_am_original, obj/flamer_fire/fire, ignition_source = RESIN_FIRE_DIRECT)
	add_fuel(fire, ignition_source)

/datum/component/resin_fire/proc/add_fuel(obj/flamer_fire/fire, ignition_source)
	if(ignition_source == RESIN_FIRE_FLOOR_TRANSFER)
		fire.transfer_fuel_to_resin(src)
		return

	var/strength = ignition_source == RESIN_FIRE_SPREAD ? RESIN_FIRE_SPREAD_MULTIPLIER : 1
	apply_fuel(new /datum/resin_fire_fuel(fire, strength), RESIN_FIRE_STACKS_PER_HIT * strength, ignition_source)

	if(ignition_source != RESIN_FIRE_DIRECT || !fire.initial_burst || spread_radius <= 0)
		return
	var/turf/origin = get_turf(parent)
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = origin
		for(var/distance in 1 to spread_radius)
			neighbor = get_step(neighbor, direction)
			if(!neighbor)
				break
			fire.ignite_blocking_resin(neighbor, RESIN_FIRE_SPREAD)

/datum/component/resin_fire/proc/absorb_floor_fuel(datum/resin_fire_fuel/incoming)
	var/stacks = min(RESIN_FIRE_STACKS_PER_HIT, incoming.level * (1 / RESIN_FIRE_SECONDS_PER_STACK))
	apply_fuel(incoming, stacks, RESIN_FIRE_FLOOR_TRANSFER)

/datum/component/resin_fire/proc/apply_fuel(datum/resin_fire_fuel/incoming, stacks, ignition_source)
	var/is_gel = incoming.fuel.fire_type == FIRE_VARIANT_TYPE_B
	var/datum/resin_fire_fuel/current_fuel = is_gel ? gel : ordinary
	var/should_refresh = ignition_source == RESIN_FIRE_DIRECT || !current_fuel || current_fuel.level < incoming.level

	fire_stacks = min(RESIN_FIRE_STACK_LIMIT, fire_stacks + stacks)
	if(is_gel)
		if(should_refresh)
			gel = incoming
		gel_stacks = min(fire_stacks, gel_stacks + stacks)
	else if(should_refresh)
		ordinary = incoming
		switch(incoming.fuel.burn_sprite)
			if("red", "green", "blue")
				ordinary_sprite = incoming.fuel.burn_sprite
			else
				ordinary_sprite = "dynamic"
	update_fuels()

/datum/component/resin_fire/proc/update_fuels()
	if(!gel_stacks)
		gel = null
	if(fire_stacks == gel_stacks)
		ordinary = null
	var/palette = gel_stacks > 0 ? "green" : ordinary_sprite
	var/state = "resin_burning"
	if(fire_stacks <= RESIN_FIRE_LOW_THRESHOLD)
		state = "resin_low"
	else if(fire_stacks <= RESIN_FIRE_EMBER_THRESHOLD)
		state = "resin_embers"
	flames.icon_state = "[state]_[palette]"
	flames.color = palette == "dynamic" ? ordinary.fuel.burncolor : null

/// The component is deleted before the replacement turf exists.
/datum/component/resin_fire/proc/on_wall_change(turf/source, path, list/new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	if(ispath(path, /turf/open))
		post_change_callbacks += CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(spill_resin_fire), gel, ordinary)

/datum/component/resin_fire/proc/on_door_destroyed(obj/structure/mineral_door/resin/source)
	SIGNAL_HANDLER
	spill_resin_fire(gel, ordinary, get_turf(source))

/proc/spill_resin_fire(datum/resin_fire_fuel/gel, datum/resin_fire_fuel/ordinary, turf/tile)
	if(!istype(tile, /turf/open))
		return
	if(gel?.level > 0)
		new /obj/flamer_fire/residual(tile, gel, ordinary)
	else if(ordinary?.level > 0)
		new /obj/flamer_fire/residual(tile, ordinary)

/datum/component/resin_fire/proc/extinguish_gel(atom/source)
	SIGNAL_HANDLER
	if(gel_stacks > 0)
		remove_stacks(gel_stacks)

/datum/component/resin_fire/proc/pat()
	var/ordinary_stacks = ordinary ? ordinary.pat(fire_stacks - gel_stacks) : 0
	var/remaining_gel = gel ? gel.pat(gel_stacks) : 0
	set_stacks(ordinary_stacks + remaining_gel, remaining_gel)

/datum/component/resin_fire/proc/remove_stacks(amount)
	set_stacks(max(0, fire_stacks - amount), max(0, gel_stacks - amount))

/datum/component/resin_fire/proc/set_stacks(total, remaining_gel)
	fire_stacks = total
	gel_stacks = remaining_gel
	if(!fire_stacks)
		qdel(src)
		return
	update_fuels()

/datum/component/resin_fire/process(delta_time)
	var/atom/structure = parent
	var/burn_time = min(fire_stacks * RESIN_FIRE_SECONDS_PER_STACK, delta_time)
	var/bonus_time = min(gel_stacks * RESIN_FIRE_SECONDS_PER_STACK, burn_time)
	var/decay = FIRE_LEVEL_DECAY(burn_time, get_fire_smothering_strength(structure))
	if(gel)
		gel.level = max(0, gel.level - decay)
	if(ordinary)
		ordinary.level = max(0, ordinary.level - decay)
	remove_stacks(burn_time * (1 / RESIN_FIRE_SECONDS_PER_STACK))
	var/damage = (burn_time + bonus_time) * RESIN_FIRE_DAMAGE_PER_SECOND * RESIN_FIRE_DAMAGE_MULTIPLIER
	if(isturf(structure))
		var/turf/closed/wall/resin/wall = structure
		wall.take_damage(damage)
	else
		var/obj/structure/mineral_door/resin/door = structure
		door.take_damage(damage)

/datum/component/resin_fire/Destroy(force, silent)
	STOP_PROCESSING(SSfastobj, src)
	QDEL_NULL(flames)
	return ..()

#undef RESIN_FIRE_STACKS_PER_HIT
#undef RESIN_FIRE_SPREAD_MULTIPLIER
#undef RESIN_FIRE_STACK_LIMIT
#undef RESIN_FIRE_EMBER_THRESHOLD
#undef RESIN_FIRE_LOW_THRESHOLD
#undef RESIN_FIRE_SECONDS_PER_STACK
#undef RESIN_FIRE_DAMAGE_PER_SECOND

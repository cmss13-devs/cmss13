#define RESIN_FIRE_STACKS_PER_HIT 10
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

/datum/component/resin_fire
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	var/fire_stacks = 0
	/// BGel stacks burn first and deal double damage.
	var/gel_stacks = 0
	/// Each fuel keeps its own stacks when both are on the same structure.
	var/gel_level = 0
	var/gel_per_pat = 0
	var/ordinary_level = 0
	var/ordinary_per_pat = 0
	var/ordinary_sprite
	var/ordinary_color
	var/atom/movable/vis_obj/resin_fire/flames

/datum/component/resin_fire/Initialize(obj/flamer_fire/fire)
	if(!istype(parent, /turf/closed/wall/resin) && !istype(parent, /obj/structure/mineral_door/resin))
		return COMPONENT_INCOMPATIBLE

	flames = new()
	if(isturf(parent))
		var/turf/wall = parent
		wall.vis_contents += flames
	else
		var/obj/door = parent
		door.vis_contents += flames
	add_fuel(fire)
	START_PROCESSING(SSfastobj, src)

/datum/component/resin_fire/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_ATOM_ACID_SPRAY, PROC_REF(extinguish_gel))

/datum/component/resin_fire/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, COMSIG_ATOM_ACID_SPRAY)

/datum/component/resin_fire/InheritComponent(datum/component/component, i_am_original, obj/flamer_fire/fire)
	add_fuel(fire)

/datum/component/resin_fire/proc/add_fuel(obj/flamer_fire/fire)
	var/datum/reagent/fuel = fire.tied_reagent
	fire_stacks = min(RESIN_FIRE_STACK_LIMIT, fire_stacks + RESIN_FIRE_STACKS_PER_HIT)
	if(fuel.fire_type == FIRE_VARIANT_TYPE_B)
		gel_stacks = min(fire_stacks, gel_stacks + RESIN_FIRE_STACKS_PER_HIT)
		gel_level = fire.firelevel
		gel_per_pat = fire.firelevel_per_pat
	else
		ordinary_level = fire.firelevel
		ordinary_per_pat = fire.firelevel_per_pat
		switch(fuel.burn_sprite)
			if("red", "green", "blue")
				ordinary_sprite = fuel.burn_sprite
			else
				ordinary_sprite = "dynamic"
		ordinary_color = fuel.burncolor
	update_flames()

/datum/component/resin_fire/proc/update_flames()
	var/palette = gel_stacks > 0 ? "green" : ordinary_sprite
	var/state = "resin_burning"
	if(fire_stacks <= RESIN_FIRE_LOW_THRESHOLD)
		state = "resin_low"
	else if(fire_stacks <= RESIN_FIRE_EMBER_THRESHOLD)
		state = "resin_embers"
	flames.icon_state = "[state]_[palette]"
	flames.color = palette == "dynamic" ? ordinary_color : null

/datum/component/resin_fire/proc/extinguish_gel(atom/source)
	SIGNAL_HANDLER
	if(gel_stacks > 0)
		remove_stacks(gel_stacks)

/datum/component/resin_fire/proc/pat()
	// Pats reduces every type of fire on a resin structure
	var/ordinary_stacks = stacks_after_pat(fire_stacks - gel_stacks, ordinary_level, ordinary_per_pat)
	var/remaining_gel = stacks_after_pat(gel_stacks, gel_level, gel_per_pat)
	ordinary_level = max(0, ordinary_level - ordinary_per_pat)
	gel_level = max(0, gel_level - gel_per_pat)
	set_stacks(ordinary_stacks + remaining_gel, remaining_gel)

/datum/component/resin_fire/proc/stacks_after_pat(stacks, level, per_pat)
	if(!stacks || level <= per_pat)
		return 0
	return stacks * (level - per_pat) / level

/datum/component/resin_fire/proc/remove_stacks(amount)
	set_stacks(max(0, fire_stacks - amount), max(0, gel_stacks - amount))

/datum/component/resin_fire/proc/set_stacks(total, gel)
	fire_stacks = total
	gel_stacks = gel
	if(!fire_stacks)
		qdel(src)
		return
	update_flames()

/datum/component/resin_fire/process(delta_time)
	var/atom/structure = parent
	var/burn_time = min(fire_stacks * RESIN_FIRE_SECONDS_PER_STACK, delta_time)
	var/bonus_time = min(gel_stacks * RESIN_FIRE_SECONDS_PER_STACK, burn_time)
	var/weather_strength = get_fire_smothering_strength(structure)
	gel_level = max(0, gel_level - FIRE_LEVEL_DECAY(bonus_time, weather_strength))
	ordinary_level = max(0, ordinary_level - FIRE_LEVEL_DECAY(burn_time - bonus_time, weather_strength))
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
#undef RESIN_FIRE_STACK_LIMIT
#undef RESIN_FIRE_EMBER_THRESHOLD
#undef RESIN_FIRE_LOW_THRESHOLD
#undef RESIN_FIRE_SECONDS_PER_STACK
#undef RESIN_FIRE_DAMAGE_PER_SECOND
